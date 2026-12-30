import AppKit
import CoreGraphics
import Foundation
import ImageIO
import IslandCore
import Observation
import UniformTypeIdentifiers

/// Event-driven pasteboard watcher (checks on app activation and island expansion, zero background polling).
/// Filters concealed/transient password-manager entries and persists image snapshots on disk with automatic cleanup.
@MainActor @Observable public final class PasteboardMonitor {
    @ObservationIgnored private let store: ClipboardHistoryStore
    @ObservationIgnored public let imageStorageDirectory: URL
    @ObservationIgnored public var excludedBundleIDsProvider: @MainActor () -> Set<String>
    @ObservationIgnored public var autoCleanTrackingLinksProvider: @MainActor () -> Bool
    @ObservationIgnored public var onOTPDetected: (@MainActor (String) -> Void)?
    @ObservationIgnored private var lastChangeCount: Int
    @ObservationIgnored private var workspaceObserver: NSObjectProtocol?
    @ObservationIgnored private var activeObserver: NSObjectProtocol?

    public init(
        store: ClipboardHistoryStore,
        imageStorageDirectory: URL? = nil,
        excludedBundleIDsProvider: @escaping @MainActor () -> Set<String> = {
            ClipboardPrivacyFilter.defaultExcludedBundleIDs
        },
        autoCleanTrackingLinksProvider: @escaping @MainActor () -> Bool = { false }
    ) {
        self.store = store
        self.imageStorageDirectory =
            imageStorageDirectory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Lunula/ClipboardImages", isDirectory: true)
        self.excludedBundleIDsProvider = excludedBundleIDsProvider
        self.autoCleanTrackingLinksProvider = autoCleanTrackingLinksProvider
        self.lastChangeCount = NSPasteboard.general.changeCount
        store.onImageRemoved = { [weak self] fileName in
            self?.deleteImageFile(fileName)
        }
    }

    public func start() {
        guard workspaceObserver == nil else { return }
        lastChangeCount = NSPasteboard.general.changeCount
        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.checkNow() }
        }
        activeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.checkNow() }
        }
    }

    public func stop() {
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
        }
        if let activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
        }
        workspaceObserver = nil
        activeObserver = nil
    }

    public func checkNow() {
        checkNow(
            pasteboard: .general,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
    }

    public func checkNow(pasteboard pb: NSPasteboard, frontmostBundleID: String?) {
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        let typeNames = Set((pb.types ?? []).map(\.rawValue))
        if ClipboardPrivacyFilter.shouldSkip(
            pasteboardTypes: typeNames,
            frontmostBundleID: frontmostBundleID,
            excludedBundleIDs: excludedBundleIDsProvider())
        {
            return
        }

        if let copied = pb.string(forType: .string),
            !copied.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            let recorded: String
            if autoCleanTrackingLinksProvider(),
                let cleaned = ClipboardSmartTransform.cleanTrackingURL(copied)
            {
                recorded = cleaned
                if pb === NSPasteboard.general {
                    pb.clearContents()
                    pb.setString(cleaned, forType: .string)
                    lastChangeCount = pb.changeCount
                }
            } else {
                recorded = copied
            }
            store.record(recorded)
            if let otp = ClipboardOTPDetector.extractCode(from: recorded) {
                onOTPDetected?(otp)
            }
            return
        }

        if let image = NSImage(pasteboard: pb),
            let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        {
            let storageDir = imageStorageDirectory
            Task.detached(priority: .utility) { [weak self] in
                guard let saved = Self.saveImageSnapshot(cgImage, to: storageDir) else { return }
                await MainActor.run { [weak self] in
                    self?.store.recordImage(
                        fileName: saved.fileName,
                        width: saved.width,
                        height: saved.height,
                        summaryText: "Image \(saved.width)×\(saved.height)")
                }
            }
        }
    }

    public func imageURL(forFileName fileName: String) -> URL {
        let safeName = URL(fileURLWithPath: fileName).lastPathComponent
        return imageStorageDirectory.appendingPathComponent(safeName)
    }

    public func loadImage(fileName: String) -> NSImage? {
        NSImage(contentsOf: imageURL(forFileName: fileName))
    }

    @discardableResult
    public func copyImageToPasteboard(fileName: String, pasteboard pb: NSPasteboard = .general) -> Bool {
        guard let image = loadImage(fileName: fileName) else { return false }
        pb.clearContents()
        let wrote = pb.writeObjects([image])
        if pb === NSPasteboard.general {
            lastChangeCount = pb.changeCount
        }
        return wrote
    }

    public func deleteImageFile(_ fileName: String) {
        let url = imageURL(forFileName: fileName)
        try? FileManager.default.removeItem(at: url)
    }

    public func extractTextFromImage(fileName: String) async throws -> String {
        let url = imageURL(forFileName: fileName)
        return try await Task.detached(priority: .userInitiated) {
            try ShelfConverter.extractText(from: url)
        }.value
    }

    public func scanQRCodeFromImage(fileName: String) async throws -> String? {
        let url = imageURL(forFileName: fileName)
        return try await Task.detached(priority: .userInitiated) {
            try ShelfConverter.detectBarcodes(in: url).first
        }.value
    }

    public func copyPlainText(_ text: String, pasteboard pb: NSPasteboard = .general) {
        pb.clearContents()
        pb.setString(text, forType: .string)
        if pb === NSPasteboard.general {
            lastChangeCount = pb.changeCount
        }
    }

    private nonisolated static func saveImageSnapshot(
        _ cgImage: CGImage, to storageDir: URL
    ) -> (fileName: String, width: Int, height: Int)? {
        let maxEdge = 1024
        let srcW = cgImage.width
        let srcH = cgImage.height
        guard srcW > 0, srcH > 0 else { return nil }

        let targetCG: CGImage
        let outW: Int
        let outH: Int
        if max(srcW, srcH) > maxEdge {
            let scale = Double(maxEdge) / Double(max(srcW, srcH))
            outW = max(1, Int((Double(srcW) * scale).rounded()))
            outH = max(1, Int((Double(srcH) * scale).rounded()))
            if let ctx = CGContext(
                data: nil, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            {
                ctx.interpolationQuality = .high
                ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: outW, height: outH))
                targetCG = ctx.makeImage() ?? cgImage
            } else {
                targetCG = cgImage
            }
        } else {
            outW = srcW
            outH = srcH
            targetCG = cgImage
        }

        do {
            try FileManager.default.createDirectory(at: storageDir, withIntermediateDirectories: true)
            let fileName = "clip-\(UUID().uuidString.prefix(8)).png"
            let url = storageDir.appendingPathComponent(fileName)
            guard
                let dest = CGImageDestinationCreateWithURL(
                    url as CFURL, UTType.png.identifier as CFString, 1, nil)
            else { return nil }
            CGImageDestinationAddImage(dest, targetCG, nil)
            guard CGImageDestinationFinalize(dest) else { return nil }
            return (fileName, outW, outH)
        } catch {
            return nil
        }
    }
}

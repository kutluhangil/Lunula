import AppKit
import Foundation
import IslandCore
import IslandServices
import Testing

@Suite("v4.3 Services (QR Scanner & Pasteboard Auto-Clean)")
struct V43ServicesTests {
    @Test("ShelfConverter.detectBarcodes round-trips a generated QR code image")
    func qrRoundTrip() throws {
        let payload = "https://lunula.kutluhangil.dev"
        let qr = try #require(QRCodeGenerator.makeImage(from: payload, dimension: 280))
        let tiff = try #require(qr.tiffRepresentation)
        let rep = try #require(NSBitmapImageRep(data: tiff))
        let png = try #require(rep.representation(using: .png, properties: [:]))

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("lunula-qr-test-\(UUID().uuidString).png")
        try png.write(to: tmp)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let decoded = try ShelfConverter.detectBarcodes(in: tmp)
        #expect(decoded.contains(payload))
    }

    @Test("PasteboardMonitor auto-cleans tracking query parameters when opted in")
    @MainActor
    func pasteboardAutoCleanLinks() {
        let suite = UserDefaults(suiteName: "lunula.test.pbclean.\(UUID().uuidString)")!
        let store = ClipboardHistoryStore(defaults: suite, time: SystemTime())
        let monitor = PasteboardMonitor(
            store: store,
            autoCleanTrackingLinksProvider: { true })

        let pb = NSPasteboard(name: NSPasteboard.Name("lunula.test.\(UUID().uuidString)"))
        pb.clearContents()
        pb.setString("https://lunula.kutluhangil.dev/?utm_source=x&fbclid=123&page=2", forType: .string)

        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.apple.Safari")
        #expect(store.entries.first?.text == "https://lunula.kutluhangil.dev/?page=2")
    }
}

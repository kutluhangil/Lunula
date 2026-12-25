import AppKit
import Foundation
import IslandCore
import IslandCoreTestSupport
import Testing

@testable import IslandServices

@Suite @MainActor struct PasteboardMonitorTests {
    private func makeStore() -> ClipboardHistoryStore {
        let suite = "com.kutluhangul.lunula.tests.pb.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return ClipboardHistoryStore(
            defaults: defaults, time: ManualTime(start: Date(timeIntervalSince1970: 1_700_000_000)))
    }

    private func makeTempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("lunula-pb-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test func skipsConcealedPasteboardAndAdvancesChangeCount() throws {
        let store = makeStore()
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let pb = NSPasteboard.withUniqueName()
        defer { pb.releaseGlobally() }

        let monitor = PasteboardMonitor(
            store: store,
            imageStorageDirectory: dir,
            excludedBundleIDsProvider: { ClipboardPrivacyFilter.defaultExcludedBundleIDs })

        pb.clearContents()
        pb.setString("super-secret-password", forType: .string)
        pb.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))

        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.apple.Safari")
        #expect(store.entries.isEmpty)

        // Calling again with same changeCount must stay skipped (changeCount advanced).
        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.apple.Safari")
        #expect(store.entries.isEmpty)

        // Excluded app bundle ID is also skipped.
        pb.clearContents()
        pb.setString("vault-secret", forType: .string)
        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.1password.1password")
        #expect(store.entries.isEmpty)

        // Normal copy records text.
        pb.clearContents()
        pb.setString("hello lunula", forType: .string)
        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.apple.Safari")
        #expect(store.entries.count == 1)
        #expect(store.entries[0].text == "hello lunula")
    }

    @Test func recordsImageEntryToDiskCopiesBackAndCleansUpOnRemove() async throws {
        let store = makeStore()
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let pb = NSPasteboard.withUniqueName()
        defer { pb.releaseGlobally() }

        let monitor = PasteboardMonitor(
            store: store,
            imageStorageDirectory: dir,
            excludedBundleIDsProvider: { [] })

        let image = NSImage(size: NSSize(width: 64, height: 48))
        image.lockFocus()
        NSColor.systemBlue.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: 64, height: 48)).fill()
        image.unlockFocus()

        pb.clearContents()
        pb.writeObjects([image])

        monitor.checkNow(pasteboard: pb, frontmostBundleID: "com.apple.Preview")
        await waitUntil { !store.entries.isEmpty }
        #expect(store.entries.count == 1)
        guard case .image(let fileName, let width, let height) = store.entries[0].kind else {
            Issue.record("Expected image clipboard entry")
            return
        }
        #expect(width > 0 && height > 0)
        let savedURL = monitor.imageURL(forFileName: fileName)
        #expect(FileManager.default.fileExists(atPath: savedURL.path()))
        #expect(monitor.loadImage(fileName: fileName) != nil)

        // Copy image back to a clean pasteboard.
        let targetPB = NSPasteboard.withUniqueName()
        defer { targetPB.releaseGlobally() }
        #expect(monitor.copyImageToPasteboard(fileName: fileName, pasteboard: targetPB))
        #expect(NSImage(pasteboard: targetPB) != nil)

        // Removing the entry must delete the PNG from disk.
        store.remove(store.entries[0].id)
        #expect(!FileManager.default.fileExists(atPath: savedURL.path()))
    }
}

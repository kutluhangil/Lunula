import Foundation
import IslandCoreTestSupport
import Testing

@testable import IslandCore

@Suite @MainActor struct ClipboardHistoryTests {
    private func makeDefaults() -> UserDefaults {
        let suite = "com.kutluhangul.lunula.tests.clip.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func privacyFilterSkipsConcealedTransientAndPasswordManagers() {
        #expect(
            ClipboardPrivacyFilter.shouldSkip(
                pasteboardTypes: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"],
                frontmostBundleID: "com.apple.Safari",
                excludedBundleIDs: ClipboardPrivacyFilter.defaultExcludedBundleIDs))
        #expect(
            ClipboardPrivacyFilter.shouldSkip(
                pasteboardTypes: ["org.nspasteboard.TransientType"],
                frontmostBundleID: "com.apple.TextEdit",
                excludedBundleIDs: ClipboardPrivacyFilter.defaultExcludedBundleIDs))
        #expect(
            ClipboardPrivacyFilter.shouldSkip(
                pasteboardTypes: ["public.utf8-plain-text"],
                frontmostBundleID: "com.1password.1password",
                excludedBundleIDs: ClipboardPrivacyFilter.defaultExcludedBundleIDs))
        #expect(
            ClipboardPrivacyFilter.shouldSkip(
                pasteboardTypes: ["public.utf8-plain-text"],
                frontmostBundleID: "com.apple.Passwords",
                excludedBundleIDs: ClipboardPrivacyFilter.defaultExcludedBundleIDs))
        #expect(
            !ClipboardPrivacyFilter.shouldSkip(
                pasteboardTypes: ["public.utf8-plain-text"],
                frontmostBundleID: "com.apple.Safari",
                excludedBundleIDs: ClipboardPrivacyFilter.defaultExcludedBundleIDs))
    }

    @Test func legacyClipboardJSONDecodesAsTextKind() throws {
        let json = """
            [{
                "id": "11111111-1111-1111-1111-111111111111",
                "text": "https://lunula.app",
                "isPinned": true,
                "createdAt": 1000,
                "smartKind": { "plainText": {} }
            }]
            """
        let decoded = try JSONDecoder().decode([ClipboardEntry].self, from: Data(json.utf8))
        #expect(decoded.count == 1)
        #expect(decoded[0].kind == .text)
        #expect(decoded[0].text == "https://lunula.app")
        #expect(decoded[0].isPinned == true)
    }

    @Test func recordImageAndCleanupCallbacksFireOnRemoveClearAndTrim() {
        let defaults = makeDefaults()
        let time = ManualTime(start: Date(timeIntervalSince1970: 1_700_000_000))
        let store = ClipboardHistoryStore(defaults: defaults, time: time)
        var removedFiles: [String] = []
        store.onImageRemoved = { removedFiles.append($0) }

        store.recordImage(fileName: "shot-1.png", width: 800, height: 600, summaryText: "Image 800×600")
        #expect(store.entries.count == 1)
        #expect(store.entries[0].kind == .image(fileName: "shot-1.png", width: 800, height: 600))

        // Pin one image and add another unpinned image, then clear unpinned.
        let pinnedID = store.entries[0].id
        store.togglePin(pinnedID)
        store.recordImage(fileName: "shot-2.png", width: 640, height: 480, summaryText: "Image 640×480")
        store.clearUnpinned()

        #expect(removedFiles == ["shot-2.png"])
        #expect(store.entries.count == 1)
        #expect(store.entries[0].id == pinnedID)

        // Removing the pinned entry cleans up its image too.
        store.remove(pinnedID)
        #expect(removedFiles == ["shot-2.png", "shot-1.png"])

        // Overflowing maxUnpinned trims oldest unpinned image and triggers cleanup.
        store.recordImage(fileName: "oldest.png", width: 100, height: 100, summaryText: "Oldest")
        for idx in 0..<ClipboardHistoryStore.maxUnpinned {
            store.record("text-\(idx)")
        }
        #expect(removedFiles.contains("oldest.png"))
    }

    @Test func filteredEntriesMatchesCaseAndDiacriticInsensitively() {
        let defaults = makeDefaults()
        let time = ManualTime(start: Date(timeIntervalSince1970: 1_700_000_000))
        let store = ClipboardHistoryStore(defaults: defaults, time: time)
        store.record("İstanbul Çentik Tasarımı")
        store.record("https://github.com/kutluhangil/Lunula")

        #expect(store.filteredEntries(query: "  ").count == 2)
        #expect(store.filteredEntries(query: "centik").count == 1)
        #expect(store.filteredEntries(query: "LUNULA").count == 1)
    }
}

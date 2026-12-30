import Foundation
import Testing

@testable import IslandCore

@Suite struct VoiceTeleprompterTests {
    @Test func voiceMatcherAdvancesSmoothlyWithDiacriticsAndAvoidsDistantJumps() {
        let script =
            "Merhaba arkadaşlar bugün MacBook çentik adasında ses takipli yeni prompter özelliğini inceliyoruz ve çentik deneyimini test ediyoruz."
        let tokens = VoiceTeleprompterMatcher.tokenize(script)
        #expect(tokens.count == 17)

        var idx = 0
        idx = VoiceTeleprompterMatcher.matchWordIndex(
            tokens: tokens, transcript: "merhaba arkadaslar bugun", currentIndex: idx)
        #expect(idx == 2)

        // Inflected suffix ("çentikte") matches "çentik" near currentIndex, not the second "çentik" at index 13.
        idx = VoiceTeleprompterMatcher.matchWordIndex(
            tokens: tokens, transcript: "merhaba arkadaslar bugun macbook centikte adasinda", currentIndex: idx)
        #expect(idx == 5)

        idx = VoiceTeleprompterMatcher.matchWordIndex(
            tokens: tokens, transcript: "adasinda ses takipli yeni prompter ozelligini", currentIndex: idx)
        #expect(idx == 10)
        #expect(VoiceTeleprompterMatcher.progress(wordIndex: idx, totalCount: tokens.count) > 0.5)
    }

    @MainActor @Test func teleprompterStoreSupportsMultiDocumentLibraryAndLegacyMigration() {
        let suiteName = "test.teleprompter.lib.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("Legacy opening speech", forKey: "teleprompter.script.v1")
        let store = TeleprompterStore(defaults: defaults)
        #expect(store.documents.count == 1)
        #expect(store.script == "Legacy opening speech")

        let secondID = store.addDocument(title: "Demo Pitch", body: "Second script body")
        #expect(store.documents.count == 2)
        #expect(store.selectedDocumentID == secondID)
        #expect(store.script == "Second script body")

        let reloaded = TeleprompterStore(defaults: defaults)
        #expect(reloaded.documents.count == 2)
        #expect(reloaded.selectedDocumentID == secondID)
        #expect(reloaded.script == "Second script body")

        reloaded.removeDocument(secondID)
        #expect(reloaded.documents.count == 1)
        #expect(reloaded.script == "Legacy opening speech")
    }
}

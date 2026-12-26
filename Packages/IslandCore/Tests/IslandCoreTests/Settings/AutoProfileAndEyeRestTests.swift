import Foundation
import IslandCoreTestSupport
import Testing

@testable import IslandCore

@Suite struct AutoProfileAndEyeRestTests {
    @Test func autoProfileRulesClassifyCodingPresentingBalancedAndIgnoreSelf() {
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.apple.dt.Xcode") == .coding)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.microsoft.VSCode") == .coding)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.jetbrains.intellij") == .coding)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.apple.iWork.Keynote") == .presenting)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "us.zoom.xos") == .presenting)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.obsproject.obs-studio") == .presenting)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.apple.Safari") == .balanced)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "com.kutluhangul.lunula") == nil)
        #expect(AutoProfileRules.recommendedProfile(forBundleID: "   ") == nil)
    }

    @Test @MainActor func eyeRestControllerTriggersEveryCycleAndStopsCleanly() {
        let time = ManualTime()
        let controller = EyeRestController(time: time, intervalSeconds: 1200)
        var firedCount = 0
        controller.onCue = { firedCount += 1 }

        controller.start()
        #expect(controller.isRunning == true)

        time.advance(by: 1199)
        #expect(firedCount == 0)

        time.advance(by: 1)
        #expect(firedCount == 1)
        #expect(controller.cuesTriggered == 1)

        controller.snooze(minutes: 5)
        time.advance(by: 299)
        #expect(firedCount == 1)
        time.advance(by: 1)
        #expect(firedCount == 2)

        controller.stop()
        #expect(controller.isRunning == false)
        time.advance(by: 3600)
        #expect(firedCount == 2)
    }

    @Test func settingsRoundTripAndDecodeLegacyPayloadForAutoProfileAndEyeRest() throws {
        let legacy = try JSONDecoder().decode(IslandSettings.self, from: Data("{}".utf8))
        #expect(legacy.autoProfileEnabled == false)
        #expect(legacy.eyeRestEnabled == false)

        var custom = IslandSettings.default
        custom.autoProfileEnabled = true
        custom.eyeRestEnabled = true
        let encoded = try JSONEncoder().encode(custom)
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: encoded)
        #expect(decoded.autoProfileEnabled == true)
        #expect(decoded.eyeRestEnabled == true)
    }
}

import Foundation
import IslandCore
import IslandCoreTestSupport
import Testing

@testable import Lunula

@MainActor @Suite struct IntentsTests {
    @Test func showActivityIntentAddsCustomActivity() async throws {
        let custom = CustomActivityController(time: ManualTime())
        let intent = ShowActivityIntent()
        intent.id = "deploy"
        intent.title = "Yayın"
        intent.accentHex = "34C759"
        _ = try await intent.perform(using: custom)
        #expect(custom.activities.first?.accent == RGBAColor(hex: "34C759"))
    }

    @Test func invalidAccentHexThrows() async {
        let intent = ShowActivityIntent()
        intent.id = "x"
        intent.title = "t"
        intent.accentHex = "nothex"
        await #expect(throws: IntentError.self) {
            _ = try await intent.perform(using: CustomActivityController(time: ManualTime()))
        }
    }

    @Test func updateUnknownIDThrowsNotFound() async {
        let intent = UpdateActivityIntent()
        intent.id = "missing"
        intent.title = "t"
        await #expect(throws: IntentError.self) {
            _ = try await intent.perform(using: CustomActivityController(time: ManualTime()))
        }
    }

    @Test func startTimerIntentStartsTimer() async throws {
        let timer = TimerController(time: ManualTime(), defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let intent = StartTimerIntent()
        intent.minutes = 10
        _ = try await intent.perform(using: timer)
        #expect(timer.current?.duration == 600)
    }

    @Test func quickActionIntentsInvokeBridgeHandlers() {
        var awakeToggled = false
        var micToggled = false
        var pomodoroStarted = false
        var switchedProfile: WorkspaceProfile?

        let bridge = LunulaQuickActionBridge(
            toggleKeepAwake: { awakeToggled = true },
            toggleMicMute: { micToggled = true },
            startPomodoro: { pomodoroStarted = true },
            switchProfile: { switchedProfile = $0 })

        ToggleKeepAwakeIntent().perform(using: bridge)
        ToggleMicMuteIntent().perform(using: bridge)
        StartPomodoroIntent().perform(using: bridge)
        let profileIntent = SwitchWorkspaceProfileIntent()
        profileIntent.profile = .coding
        profileIntent.perform(using: bridge)

        #expect(awakeToggled == true)
        #expect(micToggled == true)
        #expect(pomodoroStarted == true)
        #expect(switchedProfile == .coding)
    }
}

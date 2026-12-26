import AppIntents
import IslandCore

@MainActor
final class LunulaQuickActionBridge {
    let toggleKeepAwake: @MainActor () -> Void
    let toggleMicMute: @MainActor () -> Void
    let startPomodoro: @MainActor () -> Void
    let switchProfile: @MainActor (WorkspaceProfile) -> Void

    init(
        toggleKeepAwake: @escaping @MainActor () -> Void,
        toggleMicMute: @escaping @MainActor () -> Void,
        startPomodoro: @escaping @MainActor () -> Void,
        switchProfile: @escaping @MainActor (WorkspaceProfile) -> Void
    ) {
        self.toggleKeepAwake = toggleKeepAwake
        self.toggleMicMute = toggleMicMute
        self.startPomodoro = startPomodoro
        self.switchProfile = switchProfile
    }
}

enum WorkspaceProfileAppEnum: String, AppEnum {
    case balanced
    case coding
    case presenting
    case focus

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent.profile.type")

    static let caseDisplayRepresentations: [WorkspaceProfileAppEnum: DisplayRepresentation] = [
        .balanced: DisplayRepresentation(title: "settings.profile.balanced"),
        .coding: DisplayRepresentation(title: "settings.profile.coding"),
        .presenting: DisplayRepresentation(title: "settings.profile.presenting"),
        .focus: DisplayRepresentation(title: "settings.profile.focus"),
    ]

    var workspaceProfile: WorkspaceProfile {
        switch self {
        case .balanced: .balanced
        case .coding: .coding
        case .presenting: .presenting
        case .focus: .focus
        }
    }
}

struct ToggleKeepAwakeIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.keepAwake.title"
    static let supportedModes: IntentModes = .background

    @Dependency private var actions: LunulaQuickActionBridge

    @MainActor func perform() async throws -> some IntentResult {
        perform(using: actions)
        return .result()
    }

    @MainActor func perform(using actions: LunulaQuickActionBridge) {
        actions.toggleKeepAwake()
    }
}

struct ToggleMicMuteIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.micMute.title"
    static let supportedModes: IntentModes = .background

    @Dependency private var actions: LunulaQuickActionBridge

    @MainActor func perform() async throws -> some IntentResult {
        perform(using: actions)
        return .result()
    }

    @MainActor func perform(using actions: LunulaQuickActionBridge) {
        actions.toggleMicMute()
    }
}

struct StartPomodoroIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.pomodoro.title"
    static let supportedModes: IntentModes = .background

    @Dependency private var actions: LunulaQuickActionBridge

    @MainActor func perform() async throws -> some IntentResult {
        perform(using: actions)
        return .result()
    }

    @MainActor func perform(using actions: LunulaQuickActionBridge) {
        actions.startPomodoro()
    }
}

struct SwitchWorkspaceProfileIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.profile.title"
    static let supportedModes: IntentModes = .background

    @Parameter(title: "intent.param.profile") var profile: WorkspaceProfileAppEnum

    @Dependency private var actions: LunulaQuickActionBridge

    @MainActor func perform() async throws -> some IntentResult {
        perform(using: actions)
        return .result()
    }

    @MainActor func perform(using actions: LunulaQuickActionBridge) {
        actions.switchProfile(profile.workspaceProfile)
    }
}

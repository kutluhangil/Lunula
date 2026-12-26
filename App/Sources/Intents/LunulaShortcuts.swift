import AppIntents

struct LunulaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ShowActivityIntent(), phrases: ["Show activity in \(.applicationName)"],
            shortTitle: "intent.show.title", systemImageName: "sparkles")
        AppShortcut(
            intent: StartTimerIntent(), phrases: ["Start a timer in \(.applicationName)"],
            shortTitle: "intent.timer.title", systemImageName: "timer")
        AppShortcut(
            intent: ToggleIslandIntent(), phrases: ["Toggle \(.applicationName)"], shortTitle: "intent.toggle.title",
            systemImageName: "capsule")
        AppShortcut(
            intent: ToggleKeepAwakeIntent(), phrases: ["Toggle Keep Awake in \(.applicationName)"],
            shortTitle: "intent.keepAwake.title", systemImageName: "cup.and.saucer.fill")
        AppShortcut(
            intent: ToggleMicMuteIntent(), phrases: ["Toggle microphone in \(.applicationName)"],
            shortTitle: "intent.micMute.title", systemImageName: "mic.slash.fill")
        AppShortcut(
            intent: StartPomodoroIntent(), phrases: ["Start Pomodoro in \(.applicationName)"],
            shortTitle: "intent.pomodoro.title", systemImageName: "flame.fill")
        AppShortcut(
            intent: SwitchWorkspaceProfileIntent(), phrases: ["Switch workspace profile in \(.applicationName)"],
            shortTitle: "intent.profile.title", systemImageName: "slider.horizontal.3")
    }
}

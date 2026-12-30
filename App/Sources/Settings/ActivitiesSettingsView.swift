import AppKit
import IslandCore
import IslandDesign
import IslandServices
import SwiftUI

public struct ActivitiesSettingsView: View {
    public static let features: [IslandFeature] = Array(IslandFeature.allCases)

    private enum LocationMode: Hashable {
        case automatic, manual
    }

    let settings: SettingsStore
    let permission: @MainActor (IslandFeature) -> PermissionState?
    let request: @MainActor (IslandFeature) -> Void
    let extraPermission: @MainActor (ExtraPermissionKind) -> PermissionState
    let requestExtraPermission: @MainActor (ExtraPermissionKind) -> Void
    let searchWeatherCity: @MainActor (String) async -> [GeoPlace]
    let agentBridgePort: @MainActor () -> UInt16?
    let connectedLogSources: @MainActor () -> Set<AgentLogSourceKind>
    let pickLogSource: @MainActor (AgentLogSourceKind) -> Void
    let disconnectLogSource: @MainActor (AgentLogSourceKind) -> Void
    let refreshExchangeRates: @MainActor () async -> Void

    @State private var locationMode: LocationMode = .automatic
    @State private var cityQuery = ""
    @State private var cityResults: [GeoPlace] = []
    @State private var isSearchingCity = false
    @State private var hasSearchedCity = false
    @State private var copiedClaudeHook = false
    @State private var copiedInstaller = false
    @State private var isRefreshingFX = false

    public init(
        settings: SettingsStore,
        permission: @escaping @MainActor (IslandFeature) -> PermissionState?,
        request: @escaping @MainActor (IslandFeature) -> Void,
        searchWeatherCity: @escaping @MainActor (String) async -> [GeoPlace] = { _ in [] },
        extraPermission: @escaping @MainActor (ExtraPermissionKind) -> PermissionState = { _ in .notRequested },
        requestExtraPermission: @escaping @MainActor (ExtraPermissionKind) -> Void = { _ in },
        agentBridgePort: @escaping @MainActor () -> UInt16? = { nil },
        connectedLogSources: @escaping @MainActor () -> Set<AgentLogSourceKind> = { [] },
        pickLogSource: @escaping @MainActor (AgentLogSourceKind) -> Void = { _ in },
        disconnectLogSource: @escaping @MainActor (AgentLogSourceKind) -> Void = { _ in },
        refreshExchangeRates: @escaping @MainActor () async -> Void = {}
    ) {
        self.settings = settings
        self.permission = permission
        self.request = request
        self.searchWeatherCity = searchWeatherCity
        self.extraPermission = extraPermission
        self.requestExtraPermission = requestExtraPermission
        self.agentBridgePort = agentBridgePort
        self.connectedLogSources = connectedLogSources
        self.pickLogSource = pickLogSource
        self.disconnectLogSource = disconnectLogSource
        self.refreshExchangeRates = refreshExchangeRates
        if case .city(let name, _, _) = settings.settings.weatherLocation {
            _locationMode = State(initialValue: .manual)
            _cityQuery = State(initialValue: name)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("settings.activities.intro")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Palette.textSecondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                activityRow(
                    feature: .nowPlaying,
                    titleKey: "settings.feature.nowPlaying",
                    descriptionKey: "settings.feature.nowPlaying.desc",
                    symbol: "music.note",
                    permissionState: permission(.nowPlaying) ?? .unavailable,
                    permissionName: String(localized: "settings.permission.automation")
                ) {
                    VStack(alignment: .leading, spacing: 6) {
                        #if LUNULA_SPOTIFY
                            PermissionRow(
                                name: "Spotify",
                                state: extraPermission(.spotify),
                                onRequest: { requestExtraPermission(.spotify) },
                                onOpenSettings: { NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.spotify)) }
                            )
                        #endif

                        PermissionRow(
                            name: String(localized: "settings.permission.audioCapture"),
                            state: extraPermission(.audioTap),
                            onRequest: { requestExtraPermission(.audioTap) },
                            onOpenSettings: { NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.audioTap)) }
                        )

                        HStack(spacing: 12) {
                            Text("settings.nowPlaying.liveSpectrum")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            Toggle("", isOn: valueBinding(\.liveAudioSpectrumEnabled))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }

                        Text("settings.nowPlaying.liveSpectrum.note")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Palette.textSecondary)

                        HStack(spacing: 12) {
                            Text("settings.nowPlaying.hideWhenFrontmost")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            Toggle("", isOn: valueBinding(\.hideNowPlayingWhenAppFrontmost))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .timer,
                    titleKey: "settings.feature.timer",
                    descriptionKey: "settings.feature.timer.desc",
                    symbol: "timer",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Text("settings.timer.pomodoroFocus")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { Int(settings.settings.pomodoroPlan.focus / 60) },
                                    set: { m in settings.update { $0.pomodoroPlan.focus = TimeInterval(m * 60) } }
                                ),
                                items: [15, 25, 30, 45, 50].map {
                                    (value: $0, label: String(localized: "settings.timer.minutesShort \($0)"))
                                }
                            )
                        }
                        HStack(spacing: 12) {
                            Text("settings.timer.pomodoroShortBreak")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { Int(settings.settings.pomodoroPlan.shortBreak / 60) },
                                    set: { m in settings.update { $0.pomodoroPlan.shortBreak = TimeInterval(m * 60) } }
                                ),
                                items: [5, 10, 15].map {
                                    (value: $0, label: String(localized: "settings.timer.minutesShort \($0)"))
                                }
                            )
                        }
                        HStack(spacing: 12) {
                            Text("settings.timer.pomodoroLongBreak")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { Int(settings.settings.pomodoroPlan.longBreak / 60) },
                                    set: { m in settings.update { $0.pomodoroPlan.longBreak = TimeInterval(m * 60) } }
                                ),
                                items: [15, 20, 30].map {
                                    (value: $0, label: String(localized: "settings.timer.minutesShort \($0)"))
                                }
                            )
                        }
                        HStack(spacing: 12) {
                            Text("settings.timer.pomodoroCycles")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { settings.settings.pomodoroPlan.focusSessionsBeforeLongBreak },
                                    set: { c in settings.update { $0.pomodoroPlan.focusSessionsBeforeLongBreak = c } }
                                ),
                                items: [2, 3, 4, 6].map { (value: $0, label: "\($0)×") }
                            )
                        }

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("settings.timer.eyeRest")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Text("settings.timer.eyeRest.subtitle")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Palette.textTertiary)
                            }
                            Spacer()
                            Toggle("", isOn: valueBinding(\.eyeRestEnabled))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }

                        HStack(spacing: 12) {
                            Text("settings.timer.ambient")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: valueBinding(\.ambientSoundscape),
                                items: [
                                    (value: .off, label: String(localized: "settings.timer.ambient.off")),
                                    (value: .brownNoise, label: String(localized: "settings.timer.ambient.brown")),
                                    (value: .pinkNoise, label: String(localized: "settings.timer.ambient.pink")),
                                    (value: .rain, label: String(localized: "settings.timer.ambient.rain")),
                                    (value: .focusHum, label: String(localized: "settings.timer.ambient.hum")),
                                ]
                            )
                        }

                        HStack(spacing: 12) {
                            Text("settings.timer.ambientFollowsPomodoro")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            Toggle("", isOn: valueBinding(\.ambientFollowsPomodoro))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .calendar,
                    titleKey: "settings.feature.calendar",
                    descriptionKey: "settings.feature.calendar.desc",
                    symbol: "calendar",
                    permissionState: permission(.calendar) ?? .notRequested,
                    permissionName: String(localized: "settings.permission.calendar")
                ) {
                    VStack(alignment: .leading, spacing: 6) {
                        PermissionRow(
                            name: String(localized: "settings.permission.reminders"),
                            state: extraPermission(.reminders),
                            onRequest: { requestExtraPermission(.reminders) },
                            onOpenSettings: { NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.reminders)) }
                        )
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .weather,
                    titleKey: "settings.feature.weather",
                    descriptionKey: "settings.feature.weather.desc",
                    symbol: "cloud.sun.fill",
                    permissionState: permission(.weather) ?? .notRequested,
                    permissionName: String(localized: "settings.permission.location")
                ) {
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Text("settings.weather.unit")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)

                            Spacer()

                            LunulaSegmentPicker(
                                selection: valueBinding(\.temperatureUnit),
                                items: [
                                    (value: .system, label: String(localized: "settings.weather.unit.system")),
                                    (value: .celsius, label: "°C"),
                                    (value: .fahrenheit, label: "°F"),
                                ]
                            )
                        }

                        HStack(spacing: 12) {
                            Text("settings.weather.location")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)

                            Spacer()

                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { locationMode },
                                    set: { mode in
                                        locationMode = mode
                                        if mode == .automatic {
                                            settings.update { $0.weatherLocation = .automatic }
                                            cityResults = []
                                            hasSearchedCity = false
                                        }
                                    }
                                ),
                                items: [
                                    (
                                        value: LocationMode.automatic,
                                        label: String(localized: "settings.weather.location.automatic")
                                    ),
                                    (
                                        value: LocationMode.manual,
                                        label: String(localized: "settings.weather.location.manual")
                                    ),
                                ]
                            )
                        }

                        if locationMode == .manual {
                            weatherCityPicker
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .shelf,
                    titleKey: "settings.feature.shelf",
                    descriptionKey: "settings.feature.shelf.desc",
                    symbol: "tray.fill",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Text("settings.shelf.copies")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            Toggle("", isOn: valueBinding(\.shelfCopiesFiles))
                                .toggleStyle(.lunulaSwitch)
                        }

                        HStack(spacing: 12) {
                            Text("settings.shelf.floatingBasket")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: Binding(
                                    get: { settings.settings.floatingBasketTrigger },
                                    set: { mode in
                                        settings.update {
                                            $0.floatingBasketTrigger = mode
                                            $0.floatingShelfBasket = (mode != .off)
                                        }
                                    }
                                ),
                                items: [
                                    (
                                        value: FloatingBasketTrigger.always,
                                        label: String(localized: "settings.shelf.floatingBasket.always")
                                    ),
                                    (
                                        value: FloatingBasketTrigger.shake,
                                        label: String(localized: "settings.shelf.floatingBasket.shake")
                                    ),
                                    (
                                        value: FloatingBasketTrigger.off,
                                        label: String(localized: "settings.shelf.floatingBasket.off")
                                    ),
                                ]
                            )
                        }

                        HStack(spacing: 12) {
                            Text("settings.shelf.retention")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            LunulaSegmentPicker(
                                selection: valueBinding(\.shelfRetentionDays),
                                items: [
                                    (value: Optional(1), label: String(localized: "settings.shelf.retention.1")),
                                    (value: Optional(7), label: String(localized: "settings.shelf.retention.7")),
                                    (value: Optional(30), label: String(localized: "settings.shelf.retention.30")),
                                    (value: nil, label: String(localized: "settings.shelf.retention.never")),
                                ]
                            )
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .battery,
                    titleKey: "settings.feature.battery",
                    descriptionKey: "settings.feature.battery.desc",
                    symbol: "battery.100.bolt",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Text("settings.appearance.fullChargeThreshold")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)

                            Spacer()

                            LunulaSegmentPicker(
                                selection: valueBinding(\.fullChargeThreshold),
                                items: [
                                    (value: 80, label: "80%"),
                                    (value: 85, label: "85%"),
                                    (value: 90, label: "90%"),
                                    (value: 95, label: "95%"),
                                    (value: 100, label: "100%"),
                                ]
                            )
                        }

                        HStack(spacing: 12) {
                            Text("settings.battery.bluetoothAlerts")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Palette.textSecondary)
                            Spacer()
                            Toggle("", isOn: valueBinding(\.bluetoothAlertsEnabled))
                                .toggleStyle(.lunulaSwitch)
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .downloads,
                    titleKey: "settings.feature.downloads",
                    descriptionKey: "settings.feature.downloads.desc",
                    symbol: "arrow.down.circle.fill",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    Text("settings.activities.downloadsNote")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Palette.textSecondary)
                        .padding(.leading, 52)
                        .padding(.trailing, 12)
                        .padding(.bottom, 10)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .privacyIndicator,
                    titleKey: "settings.feature.privacyIndicator",
                    descriptionKey: "settings.feature.privacyIndicator.desc",
                    symbol: "camera.fill",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    VStack(alignment: .leading, spacing: 6) {
                        PermissionRow(
                            name: String(localized: "settings.permission.camera"),
                            state: extraPermission(.camera),
                            onRequest: { requestExtraPermission(.camera) },
                            onOpenSettings: { NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.camera)) }
                        )

                        PermissionRow(
                            name: String(localized: "settings.permission.screenCapture"),
                            state: extraPermission(.screenCapture),
                            onRequest: { requestExtraPermission(.screenCapture) },
                            onOpenSettings: { NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.screenCapture)) }
                        )

                        PermissionRow(
                            name: String(localized: "settings.permission.speechRecognition"),
                            state: extraPermission(.speechRecognition),
                            onRequest: { requestExtraPermission(.speechRecognition) },
                            onOpenSettings: {
                                NSWorkspace.shared.open(PermissionRow.extraSettingsURL(.speechRecognition))
                            }
                        )

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("settings.privacy.meetingTeleprompter")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Text("settings.privacy.meetingTeleprompter.subtitle")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Palette.textTertiary)
                            }
                            Spacer()
                            Toggle("", isOn: valueBinding(\.meetingTeleprompterNudgeEnabled))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }
                        .padding(.top, 4)
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                Divider().background(Palette.hairline)

                activityRow(
                    feature: .customActivities,
                    titleKey: "settings.feature.customActivities",
                    descriptionKey: "settings.feature.customActivities.desc",
                    symbol: "sparkles",
                    permissionState: .unavailable,
                    permissionName: nil
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        if let port = agentBridgePort() {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Palette.signalGreen)
                                    .frame(width: 6, height: 6)
                                Text("settings.customActivities.bridgeActive \(Int(port))")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Palette.signalGreen)
                            }
                        }

                        Text("settings.customActivities.hooksHint")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Palette.textSecondary)

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("settings.customActivities.agentPrivacyMode")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Text("settings.customActivities.agentPrivacyMode.subtitle")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Palette.textTertiary)
                            }
                            Spacer()
                            Toggle("", isOn: valueBinding(\.agentPrivacyMode))
                                .toggleStyle(.lunulaSwitch)
                                .fixedSize()
                        }

                        Divider().background(Palette.hairline)

                        // Burnrate AI Command Center settings
                        VStack(alignment: .leading, spacing: 10) {
                            Text("settings.burnrate.sectionTitle")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Palette.amberGold)

                            HStack(spacing: 12) {
                                Text("settings.burnrate.animationStyle")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Spacer()
                                Picker("", selection: valueBinding(\.agentAnimationStyle)) {
                                    Text("settings.burnrate.anim.brandVector").tag(AgentAnimationStyle.brandVector)
                                    Text("settings.burnrate.anim.pixelMascot").tag(AgentAnimationStyle.pixelMascot)
                                    Text("settings.burnrate.anim.off").tag(AgentAnimationStyle.off)
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 240)
                            }

                            HStack(spacing: 12) {
                                Text("settings.burnrate.compactMetric")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Spacer()
                                Picker("", selection: valueBinding(\.agentCompactMetric)) {
                                    Text("settings.burnrate.metric.apiCost").tag(AgentCompactMetric.apiCost)
                                    Text("settings.burnrate.metric.quota").tag(AgentCompactMetric.quotaPercent)
                                    Text("settings.burnrate.metric.elapsed").tag(AgentCompactMetric.elapsed)
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 240)
                            }

                            HStack(spacing: 12) {
                                Text("settings.burnrate.currency")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Spacer()
                                Picker("", selection: valueBinding(\.aiCurrency)) {
                                    Text("USD ($)").tag(AICurrency.usd)
                                    Text("TRY (₺)").tag(AICurrency.try)
                                    Text("EUR (€)").tag(AICurrency.eur)
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 190)

                                Button {
                                    guard !isRefreshingFX else { return }
                                    isRefreshingFX = true
                                    Task { @MainActor in
                                        await refreshExchangeRates()
                                        isRefreshingFX = false
                                    }
                                } label: {
                                    Text(
                                        isRefreshingFX
                                            ? "settings.burnrate.refreshingFX"
                                            : "settings.burnrate.refreshFX")
                                }
                                .buttonStyle(.lunulaSecondary)
                            }

                            HStack(spacing: 12) {
                                Text("settings.burnrate.planPreset")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Spacer()
                                Picker("", selection: valueBinding(\.aiPlanPreset)) {
                                    ForEach(AIPlanPreset.allCases) { plan in
                                        Text(plan.label).tag(plan)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 200)
                            }

                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("settings.burnrate.soundCues")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(Palette.textSecondary)
                                    Text("settings.burnrate.soundCues.subtitle")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(Palette.textTertiary)
                                }
                                Spacer()
                                Picker(
                                    "",
                                    selection: Binding(
                                        get: {
                                            settings.settings.agentSoundCuesEnabled
                                                ? settings.settings.agentSoundPack : .off
                                        },
                                        set: { pack in
                                            settings.update {
                                                $0.agentSoundPack = pack
                                                $0.agentSoundCuesEnabled = (pack != .off)
                                            }
                                        }
                                    )
                                ) {
                                    Text("settings.burnrate.soundPack.subtle").tag(AgentSoundPack.subtle)
                                    Text("settings.burnrate.soundPack.retro").tag(AgentSoundPack.retro8Bit)
                                    Text("settings.burnrate.anim.off").tag(AgentSoundPack.off)
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 210)
                            }

                            VStack(alignment: .leading, spacing: 5) {
                                Text("settings.burnrate.logFolders")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textSecondary)
                                Text("settings.burnrate.logFolders.subtitle")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(Palette.textTertiary)
                                let connected = connectedLogSources()
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 6)], spacing: 6) {
                                    ForEach(AgentLogSourceKind.allCases) { kind in
                                        let isOn = connected.contains(kind)
                                        Button {
                                            if isOn {
                                                disconnectLogSource(kind)
                                            } else {
                                                pickLogSource(kind)
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Circle()
                                                    .fill(isOn ? Palette.signalGreen : Palette.textTertiary)
                                                    .frame(width: 6, height: 6)
                                                Text("~/\(kind.defaultRelativePath)")
                                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                                    .lineLimit(1)
                                                Spacer(minLength: 2)
                                                Text(
                                                    isOn
                                                        ? "settings.burnrate.connected"
                                                        : "settings.burnrate.connect"
                                                )
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundColor(isOn ? Palette.signalGreen : Palette.amberGold)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 5)
                                            .background(Palette.obsidian, in: RoundedRectangle(cornerRadius: 7))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(Self.claudeCodeHookSnippet, forType: .string)
                                copiedClaudeHook = true
                            } label: {
                                Text(
                                    copiedClaudeHook
                                        ? "settings.customActivities.copied"
                                        : "settings.customActivities.copyClaudeHook")
                            }
                            .buttonStyle(.lunulaSecondary)

                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(Self.hookInstallerCommand, forType: .string)
                                copiedInstaller = true
                            } label: {
                                Text(
                                    copiedInstaller
                                        ? "settings.customActivities.copied"
                                        : "settings.customActivities.copyHookInstaller")
                            }
                            .buttonStyle(.lunulaSecondary)

                            Button {
                                if let url = Self.testActivityURL {
                                    NSWorkspace.shared.open(url)
                                }
                            } label: {
                                Text("settings.customActivities.testActivity")
                            }
                            .buttonStyle(.lunulaSecondary)
                        }
                    }
                    .padding(.leading, 52)
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }
            }
            .background(Palette.inkRaised)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Palette.hairline, lineWidth: 0.5)
            )
        }
    }

    // MARK: - Weather City Picker

    private var weatherCityPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                TextField(String(localized: "settings.weather.city.placeholder"), text: $cityQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Palette.textPrimary)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Palette.obsidian)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Palette.hairline, lineWidth: 0.5)
                    )
                    .onSubmit(performCitySearch)

                Button(action: performCitySearch) {
                    if isSearchingCity {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 16, height: 16)
                    } else {
                        Text("settings.weather.city.search")
                    }
                }
                .buttonStyle(.lunulaSecondary)
                .disabled(cityQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSearchingCity)
            }

            if !cityResults.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(cityResults.prefix(4).enumerated()), id: \.offset) { idx, place in
                        if idx > 0 { Divider().background(Palette.hairline) }
                        Button {
                            settings.update {
                                $0.weatherLocation = .city(
                                    name: place.name, latitude: place.latitude, longitude: place.longitude)
                            }
                            cityQuery = place.name
                            cityResults = []
                            hasSearchedCity = false
                        } label: {
                            HStack {
                                Text([place.name, place.country].compactMap { $0 }.joined(separator: ", "))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Palette.textPrimary)
                                Spacer()
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Palette.textSecondary)
                                    .opacity(isSelectedCity(place) ? 1 : 0)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(Palette.obsidian)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Palette.hairline, lineWidth: 0.5)
                )
            } else if hasSearchedCity && !isSearchingCity {
                Text("settings.weather.city.noResults")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Palette.textSecondary)
            }
        }
    }

    private func isSelectedCity(_ place: GeoPlace) -> Bool {
        if case .city(let name, let lat, let lon) = settings.settings.weatherLocation {
            return name == place.name && abs(lat - place.latitude) < 0.01 && abs(lon - place.longitude) < 0.01
        }
        return false
    }

    private func performCitySearch() {
        let trimmed = cityQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSearchingCity = true
        hasSearchedCity = false
        Task { @MainActor in
            let results = await searchWeatherCity(trimmed)
            cityResults = results
            isSearchingCity = false
            hasSearchedCity = true
        }
    }

    // MARK: - Activity Row Helper

    private func activityRow<Content: View>(
        feature: IslandFeature,
        titleKey: LocalizedStringKey,
        descriptionKey: LocalizedStringKey,
        symbol: String,
        permissionState: PermissionState,
        permissionName: String?,
        @ViewBuilder subContent: () -> Content = { EmptyView() }
    ) -> some View {
        let isEnabled = isOn(feature)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Palette.inkPressed)

                    Image(systemName: symbol)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(isEnabled ? Palette.textPrimary : Palette.textTertiary)
                }
                .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(titleKey)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Palette.textPrimary)

                    Text(descriptionKey)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Palette.textSecondary)

                    PermissionRow(
                        name: permissionName,
                        state: permissionState,
                        onRequest: { request(feature) },
                        onOpenSettings: {
                            NSWorkspace.shared.open(Self.settingsURL(feature))
                        }
                    )
                    .padding(.top, 4)
                }

                Spacer()

                Toggle("", isOn: featureBinding(feature))
                    .toggleStyle(.lunulaSwitch)
                    .offset(y: 4)
            }
            .padding(12)

            if isEnabled {
                subContent()
            }
        }
    }

    private func isOn(_ feature: IslandFeature) -> Bool {
        settings.settings.enabledFeatures.contains(feature)
            && (feature != .downloads || settings.settings.downloadsAlertsOptedIn)
    }

    private func featureBinding(_ feature: IslandFeature) -> Binding<Bool> {
        Binding(
            get: { isOn(feature) },
            set: { on in
                settings.update {
                    if on { $0.enabledFeatures.insert(feature) } else { $0.enabledFeatures.remove(feature) }
                    if feature == .downloads { $0.downloadsAlertsOptedIn = on }
                }
            }
        )
    }

    private func valueBinding<T>(_ keyPath: WritableKeyPath<IslandSettings, T>) -> Binding<T> {
        Binding(
            get: { settings.settings[keyPath: keyPath] },
            set: { value in settings.update { $0[keyPath: keyPath] = value } }
        )
    }

    public static func settingsURL(_ feature: IslandFeature) -> URL {
        switch feature {
        case .calendar: PermissionRow.settingsURL("Privacy_Calendars")
        case .weather: PermissionRow.settingsURL("Privacy_LocationServices")
        default: PermissionRow.settingsURL("Privacy_Automation")
        }
    }

    public static let testActivityURL = URL(
        string:
            "lunula://activity/show?id=lunula-test&title=Claude%20Code&subtitle=Build%20passing&symbol=sparkles&accent=32D74B&duration=12"
    )

    public static let hookInstallerCommand =
        "curl -fsSL https://raw.githubusercontent.com/kutluhangil/Lunula/main/examples/hooks/install-hooks.sh | bash -s -- --all"

    public static let claudeCodeHookSnippet = """
        {
          "hooks": {
            "PreToolUse": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }] }],
            "Notification": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }] }],
            "Stop": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }] }]
          }
        }
        """
}

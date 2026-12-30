import AppKit
import Foundation
import IslandCore
import SwiftUI

public struct AudioOutputDeviceItem: Identifiable, Equatable, Sendable {
    public var id: UInt32
    public var name: String
    public var isCurrent: Bool

    public init(id: UInt32, name: String, isCurrent: Bool) {
        self.id = id
        self.name = name
        self.isCurrent = isCurrent
    }
}

public struct WirelessBatteryItem: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var level: Int
    public var detailText: String?

    public init(id: String, name: String, level: Int, detailText: String? = nil) {
        self.id = id
        self.name = name
        self.level = level
        self.detailText = detailText
    }
}

public struct MountedDriveItem: Identifiable, Equatable, Sendable {
    public var id: String { url.path() }
    public var name: String
    public var url: URL

    public init(name: String, url: URL) {
        self.name = name
        self.url = url
    }
}

public enum RemindersSyncState: Equatable, Sendable {
    case notConnected, connected, denied
}

public struct AppleReminderItem: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var isCompleted: Bool
    public var dueDate: Date?
    public var listTitle: String?

    public init(id: String, title: String, isCompleted: Bool, dueDate: Date? = nil, listTitle: String? = nil) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.dueDate = dueDate
        self.listTitle = listTitle
    }
}

public struct SystemStatsItem: Equatable, Sendable {
    public var cpuPercent: Int
    public var memoryPercent: Int
    public var memoryUsedGB: Double
    public var memoryTotalGB: Double
    public var wirelessBatteries: [WirelessBatteryItem]
    public var mountedDrives: [MountedDriveItem]
    public var downloadRateText: String
    public var uploadRateText: String
    public var diskFreeGB: Double
    public var diskTotalGB: Double
    public var diskUsedPercent: Int
    public var batteryCycleCount: Int?
    public var batteryHealthPercent: Int?
    public var wifiSummaryText: String?
    public var todayDataTotalText: String

    public init(
        cpuPercent: Int = 0, memoryPercent: Int = 0, memoryUsedGB: Double = 0, memoryTotalGB: Double = 0,
        wirelessBatteries: [WirelessBatteryItem] = [], mountedDrives: [MountedDriveItem] = [],
        downloadRateText: String = "0 KB/s", uploadRateText: String = "0 KB/s",
        diskFreeGB: Double = 0, diskTotalGB: Double = 0, diskUsedPercent: Int = 0,
        batteryCycleCount: Int? = nil, batteryHealthPercent: Int? = nil,
        wifiSummaryText: String? = nil, todayDataTotalText: String = "0 KB"
    ) {
        self.cpuPercent = cpuPercent
        self.memoryPercent = memoryPercent
        self.memoryUsedGB = memoryUsedGB
        self.memoryTotalGB = memoryTotalGB
        self.wirelessBatteries = wirelessBatteries
        self.mountedDrives = mountedDrives
        self.downloadRateText = downloadRateText
        self.uploadRateText = uploadRateText
        self.diskFreeGB = diskFreeGB
        self.diskTotalGB = diskTotalGB
        self.diskUsedPercent = diskUsedPercent
        self.batteryCycleCount = batteryCycleCount
        self.batteryHealthPercent = batteryHealthPercent
        self.wifiSummaryText = wifiSummaryText
        self.todayDataTotalText = todayDataTotalText
    }
}

/// System utility actions and state injected by CompositionRoot into IslandFeatures without importing IslandServices.
public struct QuickToolsActions {
    public var isKeepAwakeActive: @MainActor () -> Bool = { false }
    public var toggleKeepAwake: @MainActor () -> Void = {}
    public var activateKeepAwake: @MainActor (TimeInterval?) -> Void = { _ in }
    public var isMicMuted: @MainActor () -> Bool = { false }
    public var toggleMicMute: @MainActor () -> Void = {}
    public var outputDevices: @MainActor () -> [AudioOutputDeviceItem] = { [] }
    public var selectOutputDevice: @MainActor (UInt32) -> Void = { _ in }
    public var pickColor: @MainActor () -> Void = {}
    public var notes: @MainActor () -> [QuickNote] = { [] }
    public var addNote: @MainActor (String) -> Void = { _ in }
    public var updateNote: @MainActor (UUID, String) -> Void = { _, _ in }
    public var toggleNotePin: @MainActor (UUID) -> Void = { _ in }
    public var removeNote: @MainActor (UUID) -> Void = { _ in }
    public var clipboardEntries: @MainActor () -> [ClipboardEntry] = { [] }
    public var toggleClipboardPin: @MainActor (UUID) -> Void = { _ in }
    public var removeClipboardEntry: @MainActor (UUID) -> Void = { _ in }
    public var clearUnpinnedClipboard: @MainActor () -> Void = {}
    public var snippets: @MainActor () -> [TextSnippet] = { [] }
    public var addSnippet: @MainActor (String, String) -> Void = { _, _ in }
    public var removeSnippet: @MainActor (UUID) -> Void = { _ in }
    public var teleprompterScript: @MainActor () -> String = { "" }
    public var setTeleprompterScript: @MainActor (String) -> Void = { _ in }
    public var teleprompterSpeed: @MainActor () -> Double = { 24 }
    public var setTeleprompterSpeed: @MainActor (Double) -> Void = { _ in }
    public var systemStats: @MainActor () -> SystemStatsItem = { SystemStatsItem() }
    public var ejectDrive: @MainActor (URL) -> Void = { _ in }
    public var openURL: @MainActor (URL) -> Void = { _ in }
    public var pinnedApps: @MainActor () -> [PinnedApp] = { [] }
    public var launchApp: @MainActor (String) -> Void = { _ in }
    public var pickAndPinApp: @MainActor () -> Void = {}
    public var removePinnedApp: @MainActor (String) -> Void = { _ in }
    public var pinnedShortcuts: @MainActor () -> [PinnedShortcut] = { [] }
    public var addShortcut: @MainActor (String) -> Void = { _ in }
    public var removeShortcut: @MainActor (UUID) -> Void = { _ in }
    public var reminders: @MainActor () -> [QuickReminderItem] = { [] }
    public var addReminder: @MainActor (String) -> Void = { _ in }
    public var toggleReminder: @MainActor (UUID) -> Void = { _ in }
    public var removeReminder: @MainActor (UUID) -> Void = { _ in }
    public var appleRemindersState: @MainActor () -> RemindersSyncState = { .notConnected }
    public var appleReminders: @MainActor () -> [AppleReminderItem] = { [] }
    public var connectAppleReminders: @MainActor () -> Void = {}
    public var addAppleReminder: @MainActor (String) -> Void = { _ in }
    public var toggleAppleReminder: @MainActor (String) -> Void = { _ in }
    public var removeAppleReminder: @MainActor (String) -> Void = { _ in }
    public var stockQuotes: @MainActor () -> [StockQuote] = { [] }
    public var refreshStocks: @MainActor () -> Void = {}
    public var addStockSymbol: @MainActor (String) -> Void = { _ in }
    public var removeStockSymbol: @MainActor (String) -> Void = { _ in }
    public var aiProviders: @MainActor () -> [AIProviderUsage] = { [] }
    public var pendingApprovals: @MainActor () -> [AgentApprovalRequest] = { [] }
    public var resolveApproval: @MainActor (String, Bool) -> Void = { _, _ in }
    public var focusStreakDays: @MainActor () -> Int = { 0 }
    public var focusLast7Days: @MainActor () -> [FocusDayEntry] = { [] }
    public var timerMascot: @MainActor () -> TimerMascot = { .none }
    public var pillVerticalOffset: @MainActor () -> Double = { 0 }
    public var hideNotchBar: @MainActor () -> Bool = { false }
    public var useGlassCards: @MainActor () -> Bool = { false }
    public var expandedWidth: @MainActor () -> Double = { 520 }
    public var toggleDetachedPopover: @MainActor () -> Void = {}
    public var startKeyboardCleaningLock: @MainActor () -> Void = {}
    public var activeLyricLine: @MainActor (NowPlayingSnapshot) -> String? = { _ in nil }
    public var activeLyricLines: @MainActor (NowPlayingSnapshot) -> (active: String, next: String?)? = { _ in nil }
    public var enabledQuickTools: @MainActor () -> [String] = { QuickToolID.defaultEnabledOrder }
    public var visualStyle: @MainActor () -> IslandVisualStyle = { .lunula }
    public var surfaceMaterial: @MainActor () -> IslandSurfaceMaterial = { .obsidian }
    public var waterDropletEffect: @MainActor () -> Bool = { true }
    public var dropletTension: @MainActor () -> DropletTension = { .zero }
    public var compactWingLyrics: @MainActor () -> Bool = { true }
    public var audioSpectrumBands: @MainActor () -> [Double] = { [] }
    public var liveAudioSpectrumEnabled: @MainActor () -> Bool = { false }
    public var quickAIMessages: @MainActor () -> [QuickAIMessage] = { [] }
    public var isQuickAIGenerating: @MainActor () -> Bool = { false }
    public var quickAIError: @MainActor () -> String? = { nil }
    public var askQuickAI: @MainActor (String) -> Void = { _ in }
    public var clearQuickAI: @MainActor () -> Void = {}
    public var isMirrorAuthorized: @MainActor () -> Bool = { false }
    public var isMirrorDenied: @MainActor () -> Bool = { false }
    public var startMirrorPreview: @MainActor () async -> NSView? = { nil }
    public var stopMirrorPreview: @MainActor () -> Void = {}
    public var isScreenRecording: @MainActor () -> Bool = { false }
    public var startScreenRecording: @MainActor (Bool) -> Void = { _ in }
    public var stopScreenRecording: @MainActor () -> Void = {}
    public var dropletSensitivity: @MainActor () -> DropletSensitivity = { .balanced }
    public var recordingStartedAt: @MainActor () -> Date? = { nil }
    public var startScreenRecordingCrop: @MainActor (Bool, Bool) -> Void = { _, _ in }
    public var latestClipboardText: @MainActor () -> String? = { nil }
    public var cancelQuickAI: @MainActor () -> Void = {}
    public var filteredClipboardEntries: @MainActor (String) -> [ClipboardEntry] = { _ in [] }
    public var clipboardImage: @MainActor (String) -> NSImage? = { _ in nil }
    public var copyClipboardImage: @MainActor (String) -> Void = { _ in }
    public var ocrClipboardImage: @MainActor (String) async -> String? = { _ in nil }
    public var excludedClipboardCount: @MainActor () -> Int = { 0 }
    public var generateQRCode: @MainActor (String) -> NSImage? = { _ in nil }
    public var isDictating: @MainActor () -> Bool = { false }
    public var isDictationDenied: @MainActor () -> Bool = { false }
    public var dictationTranscript: @MainActor () -> String = { "" }
    public var dictationAudioLevel: @MainActor () -> Float = { 0 }
    public var dictationLocale: @MainActor () -> String = { "tr-TR" }
    public var setDictationLocale: @MainActor (String) -> Void = { _ in }
    public var startDictation: @MainActor () -> Void = {}
    public var stopDictation: @MainActor () -> Void = {}
    public var clearDictation: @MainActor () -> Void = {}
    public var activeCallApp: @MainActor () -> String? = { nil }
    public var systemOutputVolume: @MainActor () -> Float? = { nil }
    public var setSystemOutputVolume: @MainActor (Float) -> Void = { _ in }
    public var applyWorkspaceProfile: @MainActor (WorkspaceProfile) -> Void = { _ in }
    public var ambientSoundscape: @MainActor () -> AmbientSoundscape = { .off }
    public var isAmbientPlaying: @MainActor () -> Bool = { false }
    public var setAmbientSoundscape: @MainActor (AmbientSoundscape) -> Void = { _ in }
    public var totpAccounts: @MainActor () -> [TOTPAccount] = { [] }
    public var totpCode: @MainActor (TOTPAccount, Date) -> String? = { _, _ in nil }
    public var isTOTPUnlocked: @MainActor () -> Bool = { true }
    public var totpRequiresTouchID: @MainActor () -> Bool = { false }
    public var setTOTPRequireTouchID: @MainActor (Bool) -> Void = { _ in }
    public var unlockTOTP: @MainActor () -> Void = {}
    public var addTOTPAccountURI: @MainActor (String) -> Bool = { _ in false }
    public var addTOTPAccountManual: @MainActor (String, String, String) -> Bool = { _, _, _ in false }
    public var removeTOTPAccount: @MainActor (UUID) -> Void = { _ in }
    public var compactIconTabs: @MainActor () -> Bool = { false }
    public var teleprompterDocuments: @MainActor () -> [TeleprompterDocument] = { [] }
    public var selectedTeleprompterID: @MainActor () -> UUID? = { nil }
    public var selectTeleprompterDocument: @MainActor (UUID) -> Void = { _ in }
    public var addTeleprompterDocument: @MainActor (String) -> Void = { _ in }
    public var removeTeleprompterDocument: @MainActor (UUID) -> Void = { _ in }
    public var agentPrivacyMode: @MainActor () -> Bool = { false }
    public var setAgentPrivacyMode: @MainActor (Bool) -> Void = { _ in }
    public var completedAgentDecisions: @MainActor () -> [AgentDecisionRecord] = { [] }
    public var clearCompletedAgentDecisions: @MainActor () -> Void = {}
    public var agentAnimationStyle: @MainActor () -> AgentAnimationStyle = { .brandVector }
    public var activeAgentSessions: @MainActor () -> [AgentSessionState] = { [] }
    public var aiBurnSummary: @MainActor (AIProviderKind?, BurnratePeriod) -> ProviderBurnSummary = {
        provider, period in
        ProviderBurnSummary(
            provider: provider, period: period, tokens: 0, inputTokens: 0, outputTokens: 0, cacheTokens: 0,
            costUSD: 0, fiveHourWindow: nil, sevenDayWindow: nil, dailySeries: [], topProjects: [])
    }
    public var aiCurrency: @MainActor () -> AICurrency = { .usd }
    public var setAICurrency: @MainActor (AICurrency) -> Void = { _ in }
    public var aiExchangeRates: @MainActor () -> AIExchangeRates = { .default }
    public var refreshAIExchangeRates: @MainActor () async -> Void = {}
    public var aiPlanPreset: @MainActor () -> AIPlanPreset = { .claudeMax5x }
    public var setAIPlanPreset: @MainActor (AIPlanPreset) -> Void = { _ in }
    public var activateSourceApp: @MainActor (String?) -> Void = { _ in }
    public var scanAgentLogsNow: @MainActor () -> Void = {}
    public var connectedAgentLogCount: @MainActor () -> Int = { 0 }
    public var meetingTeleprompterNudgeEnabled: @MainActor () -> Bool = { false }
    public var scanQRClipboardImage: @MainActor (String) async -> String? = { _ in nil }
    public var copyPlainText: @MainActor (String) -> Void = { _ in }
    public var autoCleanTrackingLinks: @MainActor () -> Bool = { false }
    public var setAutoCleanTrackingLinks: @MainActor (Bool) -> Void = { _ in }
    public var podcastSkipMode: @MainActor () -> Bool = { false }
    public var setPodcastSkipMode: @MainActor (Bool) -> Void = { _ in }
    public var worldClocks: @MainActor () -> [WorldClockReading] = { [] }
    public var worldClockPresets: @MainActor () -> [WorldClockCity] = { WorldClockCity.presets }
    public var toggleWorldClock: @MainActor (WorldClockCity) -> Void = { _ in }
    public var pendingQuestions: @MainActor () -> [AgentQuestionRequest] = { [] }
    public var answerQuestion: @MainActor (String, String?) -> Void = { _, _ in }
    public var pendingPlans: @MainActor () -> [AgentPlanReviewRequest] = { [] }
    public var resolvePlanReview: @MainActor (String, Bool) -> Void = { _, _ in }
    public var quickAIPrivacyBadge: @MainActor () -> (isLocal: Bool, label: String) = { (true, "On-Device") }
    public var externalIdleStyle: @MainActor () -> ExternalIdleStyle = { .hidden }
    public var liveFeedSources: @MainActor () -> [LiveFeedSource] = { [] }
    public var liveFeedItems: @MainActor () -> [LiveFeedItem] = { [] }
    public var isLiveFeedLoading: @MainActor () -> Bool = { false }
    public var refreshLiveFeed: @MainActor () -> Void = {}
    public var toggleLiveFeedPreset: @MainActor (LiveFeedSource) -> Void = { _ in }
    public var addLiveFeedSource: @MainActor (String) -> Void = { _ in }
    public var removeLiveFeedSource: @MainActor (String) -> Void = { _ in }
    public var refreshSystemStats: @MainActor () -> Void = {}

    public init(
        isKeepAwakeActive: @escaping @MainActor () -> Bool = { false },
        toggleKeepAwake: @escaping @MainActor () -> Void = {},
        activateKeepAwake: @escaping @MainActor (TimeInterval?) -> Void = { _ in },
        isMicMuted: @escaping @MainActor () -> Bool = { false },
        toggleMicMute: @escaping @MainActor () -> Void = {},
        outputDevices: @escaping @MainActor () -> [AudioOutputDeviceItem] = { [] },
        selectOutputDevice: @escaping @MainActor (UInt32) -> Void = { _ in },
        pickColor: @escaping @MainActor () -> Void = {},
        notes: @escaping @MainActor () -> [QuickNote] = { [] },
        addNote: @escaping @MainActor (String) -> Void = { _ in },
        updateNote: @escaping @MainActor (UUID, String) -> Void = { _, _ in },
        toggleNotePin: @escaping @MainActor (UUID) -> Void = { _ in },
        removeNote: @escaping @MainActor (UUID) -> Void = { _ in },
        clipboardEntries: @escaping @MainActor () -> [ClipboardEntry] = { [] },
        toggleClipboardPin: @escaping @MainActor (UUID) -> Void = { _ in },
        removeClipboardEntry: @escaping @MainActor (UUID) -> Void = { _ in },
        clearUnpinnedClipboard: @escaping @MainActor () -> Void = {},
        snippets: @escaping @MainActor () -> [TextSnippet] = { [] },
        addSnippet: @escaping @MainActor (String, String) -> Void = { _, _ in },
        removeSnippet: @escaping @MainActor (UUID) -> Void = { _ in },
        teleprompterScript: @escaping @MainActor () -> String = { "" },
        setTeleprompterScript: @escaping @MainActor (String) -> Void = { _ in },
        teleprompterSpeed: @escaping @MainActor () -> Double = { 24 },
        setTeleprompterSpeed: @escaping @MainActor (Double) -> Void = { _ in },
        systemStats: @escaping @MainActor () -> SystemStatsItem = { SystemStatsItem() },
        ejectDrive: @escaping @MainActor (URL) -> Void = { _ in },
        openURL: @escaping @MainActor (URL) -> Void = { _ in },
        pinnedApps: @escaping @MainActor () -> [PinnedApp] = { [] },
        launchApp: @escaping @MainActor (String) -> Void = { _ in },
        pickAndPinApp: @escaping @MainActor () -> Void = {},
        removePinnedApp: @escaping @MainActor (String) -> Void = { _ in },
        pinnedShortcuts: @escaping @MainActor () -> [PinnedShortcut] = { [] },
        addShortcut: @escaping @MainActor (String) -> Void = { _ in },
        removeShortcut: @escaping @MainActor (UUID) -> Void = { _ in },
        reminders: @escaping @MainActor () -> [QuickReminderItem] = { [] },
        addReminder: @escaping @MainActor (String) -> Void = { _ in },
        toggleReminder: @escaping @MainActor (UUID) -> Void = { _ in },
        removeReminder: @escaping @MainActor (UUID) -> Void = { _ in },
        appleRemindersState: @escaping @MainActor () -> RemindersSyncState = { .notConnected },
        appleReminders: @escaping @MainActor () -> [AppleReminderItem] = { [] },
        connectAppleReminders: @escaping @MainActor () -> Void = {},
        addAppleReminder: @escaping @MainActor (String) -> Void = { _ in },
        toggleAppleReminder: @escaping @MainActor (String) -> Void = { _ in },
        removeAppleReminder: @escaping @MainActor (String) -> Void = { _ in },
        stockQuotes: @escaping @MainActor () -> [StockQuote] = { [] },
        refreshStocks: @escaping @MainActor () -> Void = {},
        addStockSymbol: @escaping @MainActor (String) -> Void = { _ in },
        removeStockSymbol: @escaping @MainActor (String) -> Void = { _ in },
        aiProviders: @escaping @MainActor () -> [AIProviderUsage] = { [] },
        pendingApprovals: @escaping @MainActor () -> [AgentApprovalRequest] = { [] },
        resolveApproval: @escaping @MainActor (String, Bool) -> Void = { _, _ in },
        focusStreakDays: @escaping @MainActor () -> Int = { 0 },
        focusLast7Days: @escaping @MainActor () -> [FocusDayEntry] = { [] },
        timerMascot: @escaping @MainActor () -> TimerMascot = { .none },
        pillVerticalOffset: @escaping @MainActor () -> Double = { 0 },
        hideNotchBar: @escaping @MainActor () -> Bool = { false },
        useGlassCards: @escaping @MainActor () -> Bool = { false },
        expandedWidth: @escaping @MainActor () -> Double = { 520 },
        toggleDetachedPopover: @escaping @MainActor () -> Void = {},
        startKeyboardCleaningLock: @escaping @MainActor () -> Void = {},
        activeLyricLine: @escaping @MainActor (NowPlayingSnapshot) -> String? = { _ in nil },
        activeLyricLines: @escaping @MainActor (NowPlayingSnapshot) -> (active: String, next: String?)? = { _ in nil },
        enabledQuickTools: @escaping @MainActor () -> [String] = { QuickToolID.defaultEnabledOrder },
        visualStyle: @escaping @MainActor () -> IslandVisualStyle = { .lunula },
        surfaceMaterial: @escaping @MainActor () -> IslandSurfaceMaterial = { .obsidian },
        waterDropletEffect: @escaping @MainActor () -> Bool = { true },
        dropletTension: @escaping @MainActor () -> DropletTension = { .zero },
        compactWingLyrics: @escaping @MainActor () -> Bool = { true },
        audioSpectrumBands: @escaping @MainActor () -> [Double] = { [] },
        liveAudioSpectrumEnabled: @escaping @MainActor () -> Bool = { false },
        quickAIMessages: @escaping @MainActor () -> [QuickAIMessage] = { [] },
        isQuickAIGenerating: @escaping @MainActor () -> Bool = { false },
        quickAIError: @escaping @MainActor () -> String? = { nil },
        askQuickAI: @escaping @MainActor (String) -> Void = { _ in },
        clearQuickAI: @escaping @MainActor () -> Void = {},
        isMirrorAuthorized: @escaping @MainActor () -> Bool = { false },
        isMirrorDenied: @escaping @MainActor () -> Bool = { false },
        startMirrorPreview: @escaping @MainActor () async -> NSView? = { nil },
        stopMirrorPreview: @escaping @MainActor () -> Void = {},
        isScreenRecording: @escaping @MainActor () -> Bool = { false },
        startScreenRecording: @escaping @MainActor (Bool) -> Void = { _ in },
        stopScreenRecording: @escaping @MainActor () -> Void = {},
        dropletSensitivity: @escaping @MainActor () -> DropletSensitivity = { .balanced },
        recordingStartedAt: @escaping @MainActor () -> Date? = { nil },
        startScreenRecordingCrop: @escaping @MainActor (Bool, Bool) -> Void = { _, _ in },
        latestClipboardText: @escaping @MainActor () -> String? = { nil },
        cancelQuickAI: @escaping @MainActor () -> Void = {},
        filteredClipboardEntries: @escaping @MainActor (String) -> [ClipboardEntry] = { _ in [] },
        clipboardImage: @escaping @MainActor (String) -> NSImage? = { _ in nil },
        copyClipboardImage: @escaping @MainActor (String) -> Void = { _ in },
        ocrClipboardImage: @escaping @MainActor (String) async -> String? = { _ in nil },
        excludedClipboardCount: @escaping @MainActor () -> Int = { 0 },
        generateQRCode: @escaping @MainActor (String) -> NSImage? = { _ in nil },
        isDictating: @escaping @MainActor () -> Bool = { false },
        isDictationDenied: @escaping @MainActor () -> Bool = { false },
        dictationTranscript: @escaping @MainActor () -> String = { "" },
        dictationAudioLevel: @escaping @MainActor () -> Float = { 0 },
        dictationLocale: @escaping @MainActor () -> String = { "tr-TR" },
        setDictationLocale: @escaping @MainActor (String) -> Void = { _ in },
        startDictation: @escaping @MainActor () -> Void = {},
        stopDictation: @escaping @MainActor () -> Void = {},
        clearDictation: @escaping @MainActor () -> Void = {},
        activeCallApp: @escaping @MainActor () -> String? = { nil },
        systemOutputVolume: @escaping @MainActor () -> Float? = { nil },
        setSystemOutputVolume: @escaping @MainActor (Float) -> Void = { _ in },
        applyWorkspaceProfile: @escaping @MainActor (WorkspaceProfile) -> Void = { _ in },
        ambientSoundscape: @escaping @MainActor () -> AmbientSoundscape = { .off },
        isAmbientPlaying: @escaping @MainActor () -> Bool = { false },
        setAmbientSoundscape: @escaping @MainActor (AmbientSoundscape) -> Void = { _ in },
        totpAccounts: @escaping @MainActor () -> [TOTPAccount] = { [] },
        totpCode: @escaping @MainActor (TOTPAccount, Date) -> String? = { _, _ in nil },
        isTOTPUnlocked: @escaping @MainActor () -> Bool = { true },
        totpRequiresTouchID: @escaping @MainActor () -> Bool = { false },
        setTOTPRequireTouchID: @escaping @MainActor (Bool) -> Void = { _ in },
        unlockTOTP: @escaping @MainActor () -> Void = {},
        addTOTPAccountURI: @escaping @MainActor (String) -> Bool = { _ in false },
        addTOTPAccountManual: @escaping @MainActor (String, String, String) -> Bool = { _, _, _ in false },
        removeTOTPAccount: @escaping @MainActor (UUID) -> Void = { _ in },
        compactIconTabs: @escaping @MainActor () -> Bool = { false },
        teleprompterDocuments: @escaping @MainActor () -> [TeleprompterDocument] = { [] },
        selectedTeleprompterID: @escaping @MainActor () -> UUID? = { nil },
        selectTeleprompterDocument: @escaping @MainActor (UUID) -> Void = { _ in },
        addTeleprompterDocument: @escaping @MainActor (String) -> Void = { _ in },
        removeTeleprompterDocument: @escaping @MainActor (UUID) -> Void = { _ in },
        agentPrivacyMode: @escaping @MainActor () -> Bool = { false },
        setAgentPrivacyMode: @escaping @MainActor (Bool) -> Void = { _ in },
        completedAgentDecisions: @escaping @MainActor () -> [AgentDecisionRecord] = { [] },
        clearCompletedAgentDecisions: @escaping @MainActor () -> Void = {},
        agentAnimationStyle: @escaping @MainActor () -> AgentAnimationStyle = { .brandVector },
        activeAgentSessions: @escaping @MainActor () -> [AgentSessionState] = { [] },
        aiBurnSummary: @escaping @MainActor (AIProviderKind?, BurnratePeriod) -> ProviderBurnSummary = {
            provider, period in
            ProviderBurnSummary(
                provider: provider, period: period, tokens: 0, inputTokens: 0, outputTokens: 0, cacheTokens: 0,
                costUSD: 0, fiveHourWindow: nil, sevenDayWindow: nil, dailySeries: [], topProjects: [])
        },
        aiCurrency: @escaping @MainActor () -> AICurrency = { .usd },
        setAICurrency: @escaping @MainActor (AICurrency) -> Void = { _ in },
        aiExchangeRates: @escaping @MainActor () -> AIExchangeRates = { .default },
        refreshAIExchangeRates: @escaping @MainActor () async -> Void = {},
        aiPlanPreset: @escaping @MainActor () -> AIPlanPreset = { .claudeMax5x },
        setAIPlanPreset: @escaping @MainActor (AIPlanPreset) -> Void = { _ in },
        activateSourceApp: @escaping @MainActor (String?) -> Void = { _ in },
        scanAgentLogsNow: @escaping @MainActor () -> Void = {},
        connectedAgentLogCount: @escaping @MainActor () -> Int = { 0 },
        meetingTeleprompterNudgeEnabled: @escaping @MainActor () -> Bool = { false },
        scanQRClipboardImage: @escaping @MainActor (String) async -> String? = { _ in nil },
        copyPlainText: @escaping @MainActor (String) -> Void = { _ in },
        autoCleanTrackingLinks: @escaping @MainActor () -> Bool = { false },
        setAutoCleanTrackingLinks: @escaping @MainActor (Bool) -> Void = { _ in },
        podcastSkipMode: @escaping @MainActor () -> Bool = { false },
        setPodcastSkipMode: @escaping @MainActor (Bool) -> Void = { _ in },
        worldClocks: @escaping @MainActor () -> [WorldClockReading] = { [] },
        worldClockPresets: @escaping @MainActor () -> [WorldClockCity] = { WorldClockCity.presets },
        toggleWorldClock: @escaping @MainActor (WorldClockCity) -> Void = { _ in },
        pendingQuestions: @escaping @MainActor () -> [AgentQuestionRequest] = { [] },
        answerQuestion: @escaping @MainActor (String, String?) -> Void = { _, _ in },
        pendingPlans: @escaping @MainActor () -> [AgentPlanReviewRequest] = { [] },
        resolvePlanReview: @escaping @MainActor (String, Bool) -> Void = { _, _ in },
        quickAIPrivacyBadge: @escaping @MainActor () -> (isLocal: Bool, label: String) = { (true, "On-Device") },
        externalIdleStyle: @escaping @MainActor () -> ExternalIdleStyle = { .hidden },
        liveFeedSources: @escaping @MainActor () -> [LiveFeedSource] = { [] },
        liveFeedItems: @escaping @MainActor () -> [LiveFeedItem] = { [] },
        isLiveFeedLoading: @escaping @MainActor () -> Bool = { false },
        refreshLiveFeed: @escaping @MainActor () -> Void = {},
        toggleLiveFeedPreset: @escaping @MainActor (LiveFeedSource) -> Void = { _ in },
        addLiveFeedSource: @escaping @MainActor (String) -> Void = { _ in },
        removeLiveFeedSource: @escaping @MainActor (String) -> Void = { _ in },
        refreshSystemStats: @escaping @MainActor () -> Void = {}
    ) {
        self.isKeepAwakeActive = isKeepAwakeActive
        self.toggleKeepAwake = toggleKeepAwake
        self.activateKeepAwake = activateKeepAwake
        self.isMicMuted = isMicMuted
        self.toggleMicMute = toggleMicMute
        self.outputDevices = outputDevices
        self.selectOutputDevice = selectOutputDevice
        self.pickColor = pickColor
        self.notes = notes
        self.addNote = addNote
        self.updateNote = updateNote
        self.toggleNotePin = toggleNotePin
        self.removeNote = removeNote
        self.clipboardEntries = clipboardEntries
        self.toggleClipboardPin = toggleClipboardPin
        self.removeClipboardEntry = removeClipboardEntry
        self.clearUnpinnedClipboard = clearUnpinnedClipboard
        self.snippets = snippets
        self.addSnippet = addSnippet
        self.removeSnippet = removeSnippet
        self.teleprompterScript = teleprompterScript
        self.setTeleprompterScript = setTeleprompterScript
        self.teleprompterSpeed = teleprompterSpeed
        self.setTeleprompterSpeed = setTeleprompterSpeed
        self.systemStats = systemStats
        self.ejectDrive = ejectDrive
        self.openURL = openURL
        self.pinnedApps = pinnedApps
        self.launchApp = launchApp
        self.pickAndPinApp = pickAndPinApp
        self.removePinnedApp = removePinnedApp
        self.pinnedShortcuts = pinnedShortcuts
        self.addShortcut = addShortcut
        self.removeShortcut = removeShortcut
        self.reminders = reminders
        self.addReminder = addReminder
        self.toggleReminder = toggleReminder
        self.removeReminder = removeReminder
        self.appleRemindersState = appleRemindersState
        self.appleReminders = appleReminders
        self.connectAppleReminders = connectAppleReminders
        self.addAppleReminder = addAppleReminder
        self.toggleAppleReminder = toggleAppleReminder
        self.removeAppleReminder = removeAppleReminder
        self.stockQuotes = stockQuotes
        self.refreshStocks = refreshStocks
        self.addStockSymbol = addStockSymbol
        self.removeStockSymbol = removeStockSymbol
        self.aiProviders = aiProviders
        self.pendingApprovals = pendingApprovals
        self.resolveApproval = resolveApproval
        self.focusStreakDays = focusStreakDays
        self.focusLast7Days = focusLast7Days
        self.timerMascot = timerMascot
        self.pillVerticalOffset = pillVerticalOffset
        self.hideNotchBar = hideNotchBar
        self.useGlassCards = useGlassCards
        self.expandedWidth = expandedWidth
        self.toggleDetachedPopover = toggleDetachedPopover
        self.startKeyboardCleaningLock = startKeyboardCleaningLock
        self.activeLyricLine = activeLyricLine
        self.activeLyricLines = activeLyricLines
        self.enabledQuickTools = enabledQuickTools
        self.visualStyle = visualStyle
        self.surfaceMaterial = surfaceMaterial
        self.waterDropletEffect = waterDropletEffect
        self.dropletTension = dropletTension
        self.compactWingLyrics = compactWingLyrics
        self.audioSpectrumBands = audioSpectrumBands
        self.liveAudioSpectrumEnabled = liveAudioSpectrumEnabled
        self.quickAIMessages = quickAIMessages
        self.isQuickAIGenerating = isQuickAIGenerating
        self.quickAIError = quickAIError
        self.askQuickAI = askQuickAI
        self.clearQuickAI = clearQuickAI
        self.isMirrorAuthorized = isMirrorAuthorized
        self.isMirrorDenied = isMirrorDenied
        self.startMirrorPreview = startMirrorPreview
        self.stopMirrorPreview = stopMirrorPreview
        self.isScreenRecording = isScreenRecording
        self.startScreenRecording = startScreenRecording
        self.stopScreenRecording = stopScreenRecording
        self.dropletSensitivity = dropletSensitivity
        self.recordingStartedAt = recordingStartedAt
        self.startScreenRecordingCrop = startScreenRecordingCrop
        self.latestClipboardText = latestClipboardText
        self.cancelQuickAI = cancelQuickAI
        self.filteredClipboardEntries = filteredClipboardEntries
        self.clipboardImage = clipboardImage
        self.copyClipboardImage = copyClipboardImage
        self.ocrClipboardImage = ocrClipboardImage
        self.excludedClipboardCount = excludedClipboardCount
        self.generateQRCode = generateQRCode
        self.isDictating = isDictating
        self.isDictationDenied = isDictationDenied
        self.dictationTranscript = dictationTranscript
        self.dictationAudioLevel = dictationAudioLevel
        self.dictationLocale = dictationLocale
        self.setDictationLocale = setDictationLocale
        self.startDictation = startDictation
        self.stopDictation = stopDictation
        self.clearDictation = clearDictation
        self.activeCallApp = activeCallApp
        self.systemOutputVolume = systemOutputVolume
        self.setSystemOutputVolume = setSystemOutputVolume
        self.applyWorkspaceProfile = applyWorkspaceProfile
        self.ambientSoundscape = ambientSoundscape
        self.isAmbientPlaying = isAmbientPlaying
        self.setAmbientSoundscape = setAmbientSoundscape
        self.totpAccounts = totpAccounts
        self.totpCode = totpCode
        self.isTOTPUnlocked = isTOTPUnlocked
        self.totpRequiresTouchID = totpRequiresTouchID
        self.setTOTPRequireTouchID = setTOTPRequireTouchID
        self.unlockTOTP = unlockTOTP
        self.addTOTPAccountURI = addTOTPAccountURI
        self.addTOTPAccountManual = addTOTPAccountManual
        self.removeTOTPAccount = removeTOTPAccount
        self.compactIconTabs = compactIconTabs
        self.teleprompterDocuments = teleprompterDocuments
        self.selectedTeleprompterID = selectedTeleprompterID
        self.selectTeleprompterDocument = selectTeleprompterDocument
        self.addTeleprompterDocument = addTeleprompterDocument
        self.removeTeleprompterDocument = removeTeleprompterDocument
        self.agentPrivacyMode = agentPrivacyMode
        self.setAgentPrivacyMode = setAgentPrivacyMode
        self.completedAgentDecisions = completedAgentDecisions
        self.clearCompletedAgentDecisions = clearCompletedAgentDecisions
        self.agentAnimationStyle = agentAnimationStyle
        self.activeAgentSessions = activeAgentSessions
        self.aiBurnSummary = aiBurnSummary
        self.aiCurrency = aiCurrency
        self.setAICurrency = setAICurrency
        self.aiExchangeRates = aiExchangeRates
        self.refreshAIExchangeRates = refreshAIExchangeRates
        self.aiPlanPreset = aiPlanPreset
        self.setAIPlanPreset = setAIPlanPreset
        self.activateSourceApp = activateSourceApp
        self.scanAgentLogsNow = scanAgentLogsNow
        self.connectedAgentLogCount = connectedAgentLogCount
        self.meetingTeleprompterNudgeEnabled = meetingTeleprompterNudgeEnabled
        self.scanQRClipboardImage = scanQRClipboardImage
        self.copyPlainText = copyPlainText
        self.autoCleanTrackingLinks = autoCleanTrackingLinks
        self.setAutoCleanTrackingLinks = setAutoCleanTrackingLinks
        self.podcastSkipMode = podcastSkipMode
        self.setPodcastSkipMode = setPodcastSkipMode
        self.worldClocks = worldClocks
        self.worldClockPresets = worldClockPresets
        self.toggleWorldClock = toggleWorldClock
        self.pendingQuestions = pendingQuestions
        self.answerQuestion = answerQuestion
        self.pendingPlans = pendingPlans
        self.resolvePlanReview = resolvePlanReview
        self.quickAIPrivacyBadge = quickAIPrivacyBadge
        self.externalIdleStyle = externalIdleStyle
        self.liveFeedSources = liveFeedSources
        self.liveFeedItems = liveFeedItems
        self.isLiveFeedLoading = isLiveFeedLoading
        self.refreshLiveFeed = refreshLiveFeed
        self.toggleLiveFeedPreset = toggleLiveFeedPreset
        self.addLiveFeedSource = addLiveFeedSource
        self.removeLiveFeedSource = removeLiveFeedSource
        self.refreshSystemStats = refreshSystemStats
    }
}

extension EnvironmentValues {
    @Entry public var quickTools = QuickToolsActions()
}

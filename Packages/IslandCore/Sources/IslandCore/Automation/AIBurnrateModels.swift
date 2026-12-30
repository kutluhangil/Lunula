import Foundation

public enum AIProviderKind: String, Codable, Equatable, Hashable, Sendable, CaseIterable, Identifiable {
    case claude
    case antigravity
    case codex
    case gemini
    case cursor
    case copilot
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .claude: "Claude Code"
        case .antigravity: "Antigravity"
        case .codex: "Codex"
        case .gemini: "Gemini CLI"
        case .cursor: "Cursor"
        case .copilot: "Copilot CLI"
        case .other: "AI Agent"
        }
    }

    public var shortName: String {
        switch self {
        case .claude: "Claude"
        case .antigravity: "Antigravity"
        case .codex: "Codex"
        case .gemini: "Gemini"
        case .cursor: "Cursor"
        case .copilot: "Copilot"
        case .other: "AI"
        }
    }

    public var accentHex: String {
        switch self {
        case .claude: "D97757"
        case .antigravity: "F5D27A"
        case .codex: "10A37F"
        case .gemini: "8AB4FF"
        case .cursor: "A78BFA"
        case .copilot: "A371F7"
        case .other: "94A3B8"
        }
    }

    public var accentColor: RGBAColor {
        RGBAColor(hex: accentHex) ?? RGBAColor(red: 0.96, green: 0.82, blue: 0.48)
    }

    public static func canonical(from raw: String) -> AIProviderKind {
        let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.contains("claude") || lower.contains("anthropic") { return .claude }
        if lower.contains("antigravity") || lower == "agy" || lower.hasPrefix("agy-") { return .antigravity }
        if lower.contains("codex") || lower.contains("openai") { return .codex }
        if lower.contains("gemini") { return .gemini }
        if lower.contains("cursor") { return .cursor }
        if lower.contains("copilot") { return .copilot }
        return .other
    }
}

public enum AgentPhase: String, Codable, Equatable, Sendable, CaseIterable {
    case thinking
    case toolUse
    case awaitingApproval
    case compacting
    case done
    case error

    public var isActive: Bool {
        switch self {
        case .thinking, .toolUse, .awaitingApproval, .compacting:
            true
        case .done, .error:
            false
        }
    }

    public static func parse(_ raw: String?) -> AgentPhase {
        guard let raw else { return .thinking }
        let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch lower {
        case "thinking", "reasoning", "working", "running": return .thinking
        case "tooluse", "tool_use", "tool", "coding", "editing", "bash": return .toolUse
        case "awaitingapproval", "awaiting_approval", "approval", "permission", "waiting": return .awaitingApproval
        case "compacting", "compact": return .compacting
        case "done", "completed", "finished", "idle": return .done
        case "error", "failed": return .error
        default: return .thinking
        }
    }
}

/// Visual style for the animated AI agent avatar in the compact notch wings.
public enum AgentAnimationStyle: String, Codable, Equatable, Sendable, CaseIterable, Identifiable {
    case brandVector
    case pixelMascot
    case off

    public var id: String { rawValue }
}

/// Primary metric shown in the right compact notch wing while an AI coding agent is active.
public enum AgentCompactMetric: String, Codable, Equatable, Sendable, CaseIterable, Identifiable {
    case apiCost
    case quotaPercent
    case elapsed

    public var id: String { rawValue }
}

/// Subscription ceiling anchors in API-equivalent USD (aligned with Burnrate's forecast model).
public enum AIPlanPreset: String, Codable, Equatable, Sendable, CaseIterable, Identifiable {
    case claudePro
    case claudeMax5x
    case claudeMax20x
    case codexPlus
    case codexPro
    case antigravityPro
    case apiPayAsYouGo

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .claudePro: "Claude Pro"
        case .claudeMax5x: "Claude Max 5×"
        case .claudeMax20x: "Claude Max 20×"
        case .codexPlus: "ChatGPT Plus (Codex)"
        case .codexPro: "ChatGPT Pro (Codex)"
        case .antigravityPro: "Antigravity Pro"
        case .apiPayAsYouGo: "API Pay-as-you-go"
        }
    }

    public var fiveHourCeilingUSD: Double? {
        switch self {
        case .claudePro: 5.0
        case .claudeMax5x: 25.0
        case .claudeMax20x: 100.0
        case .codexPlus: 8.0
        case .codexPro: 40.0
        case .antigravityPro: 15.0
        case .apiPayAsYouGo: nil
        }
    }

    public var sevenDayCeilingUSD: Double? {
        switch self {
        case .claudePro: 35.0
        case .claudeMax5x: 175.0
        case .claudeMax20x: 700.0
        case .codexPlus: 50.0
        case .codexPro: 280.0
        case .antigravityPro: 100.0
        case .apiPayAsYouGo: nil
        }
    }

    public static func defaultCeiling(for provider: AIProviderKind, selectedPlan: AIPlanPreset) -> (
        fiveHour: Double?, sevenDay: Double?
    ) {
        switch provider {
        case .claude:
            switch selectedPlan {
            case .claudePro, .claudeMax5x, .claudeMax20x, .apiPayAsYouGo:
                return (selectedPlan.fiveHourCeilingUSD, selectedPlan.sevenDayCeilingUSD)
            default:
                return (AIPlanPreset.claudeMax5x.fiveHourCeilingUSD, AIPlanPreset.claudeMax5x.sevenDayCeilingUSD)
            }
        case .codex:
            switch selectedPlan {
            case .codexPlus, .codexPro, .apiPayAsYouGo:
                return (selectedPlan.fiveHourCeilingUSD, selectedPlan.sevenDayCeilingUSD)
            default:
                return (AIPlanPreset.codexPlus.fiveHourCeilingUSD, AIPlanPreset.codexPlus.sevenDayCeilingUSD)
            }
        case .antigravity, .gemini:
            if selectedPlan == .apiPayAsYouGo { return (nil, nil) }
            return (AIPlanPreset.antigravityPro.fiveHourCeilingUSD, AIPlanPreset.antigravityPro.sevenDayCeilingUSD)
        case .cursor, .copilot:
            if selectedPlan == .apiPayAsYouGo { return (nil, nil) }
            return (10.0, 60.0)
        case .other:
            return (selectedPlan.fiveHourCeilingUSD, selectedPlan.sevenDayCeilingUSD)
        }
    }
}

public struct AIQuotaWindow: Codable, Equatable, Sendable {
    public var label: String
    public var usedPercent: Int
    public var resetLabel: String?
    public var resetsAt: Date?
    public var isMeasured: Bool
    public var burnRateUSDPerHour: Double
    public var estimatedExhaustionMinutes: Int?

    public init(
        label: String,
        usedPercent: Int,
        resetLabel: String? = nil,
        resetsAt: Date? = nil,
        isMeasured: Bool = false,
        burnRateUSDPerHour: Double = 0,
        estimatedExhaustionMinutes: Int? = nil
    ) {
        self.label = label
        self.usedPercent = min(max(usedPercent, 0), 100)
        self.resetLabel = resetLabel
        self.resetsAt = resetsAt
        self.isMeasured = isMeasured
        self.burnRateUSDPerHour = max(0, burnRateUSDPerHour)
        self.estimatedExhaustionMinutes = estimatedExhaustionMinutes
    }

    public var remainingPercent: Int {
        max(0, 100 - usedPercent)
    }
}

public struct MeasuredProviderQuota: Codable, Equatable, Sendable {
    public var provider: AIProviderKind
    public var fiveHourPercent: Int?
    public var fiveHourResetLabel: String?
    public var fiveHourResetsAt: Date?
    public var sevenDayPercent: Int?
    public var sevenDayResetLabel: String?
    public var sevenDayResetsAt: Date?
    public var updatedAt: Date

    public init(
        provider: AIProviderKind,
        fiveHourPercent: Int? = nil,
        fiveHourResetLabel: String? = nil,
        fiveHourResetsAt: Date? = nil,
        sevenDayPercent: Int? = nil,
        sevenDayResetLabel: String? = nil,
        sevenDayResetsAt: Date? = nil,
        updatedAt: Date
    ) {
        self.provider = provider
        self.fiveHourPercent = fiveHourPercent.map { min(max($0, 0), 100) }
        self.fiveHourResetLabel = fiveHourResetLabel
        self.fiveHourResetsAt = fiveHourResetsAt
        self.sevenDayPercent = sevenDayPercent.map { min(max($0, 0), 100) }
        self.sevenDayResetLabel = sevenDayResetLabel
        self.sevenDayResetsAt = sevenDayResetsAt
        self.updatedAt = updatedAt
    }
}

public struct AgentSessionState: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var provider: AIProviderKind
    public var agentName: String
    public var phase: AgentPhase
    public var projectName: String?
    public var activeTool: String?
    public var commandPreview: String?
    public var sourceAppBundleID: String?
    public var sessionTokens: Int
    public var sessionCostUSD: Double
    public var startedAt: Date
    public var updatedAt: Date

    public init(
        id: String,
        provider: AIProviderKind,
        agentName: String,
        phase: AgentPhase,
        projectName: String? = nil,
        activeTool: String? = nil,
        commandPreview: String? = nil,
        sourceAppBundleID: String? = nil,
        sessionTokens: Int = 0,
        sessionCostUSD: Double = 0,
        startedAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.provider = provider
        self.agentName = agentName
        self.phase = phase
        self.projectName = projectName
        self.activeTool = activeTool
        self.commandPreview = commandPreview
        self.sourceAppBundleID = sourceAppBundleID
        self.sessionTokens = max(0, sessionTokens)
        self.sessionCostUSD = max(0, sessionCostUSD)
        self.startedAt = startedAt
        self.updatedAt = updatedAt
    }
}

public struct AIUsageEvent: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var provider: AIProviderKind
    public var model: String
    public var usage: AITokenUsage
    public var costUSD: Double
    public var projectName: String?
    public var timestamp: Date

    public init(
        id: String,
        provider: AIProviderKind,
        model: String,
        usage: AITokenUsage,
        costUSD: Double,
        projectName: String? = nil,
        timestamp: Date
    ) {
        self.id = id
        self.provider = provider
        self.model = model
        self.usage = usage
        self.costUSD = max(0, costUSD)
        self.projectName = projectName
        self.timestamp = timestamp
    }
}

public struct DailyBurnPoint: Identifiable, Equatable, Sendable {
    public var id: String { dayKey }
    public var dayKey: String
    public var costUSD: Double
    public var tokens: Int

    public init(dayKey: String, costUSD: Double, tokens: Int) {
        self.dayKey = dayKey
        self.costUSD = max(0, costUSD)
        self.tokens = max(0, tokens)
    }
}

public struct ProjectBurnSummary: Identifiable, Equatable, Sendable {
    public var id: String { projectName }
    public var projectName: String
    public var costUSD: Double
    public var tokens: Int

    public init(projectName: String, costUSD: Double, tokens: Int) {
        self.projectName = projectName
        self.costUSD = max(0, costUSD)
        self.tokens = max(0, tokens)
    }
}

public enum BurnratePeriod: String, Codable, Equatable, Sendable, CaseIterable, Identifiable {
    case today
    case sevenDays
    case thirtyDays

    public var id: String { rawValue }
}

public struct ProviderBurnSummary: Equatable, Sendable {
    public var provider: AIProviderKind?
    public var period: BurnratePeriod
    public var tokens: Int
    public var inputTokens: Int
    public var outputTokens: Int
    public var cacheTokens: Int
    public var costUSD: Double
    public var fiveHourWindow: AIQuotaWindow?
    public var sevenDayWindow: AIQuotaWindow?
    public var dailySeries: [DailyBurnPoint]
    public var topProjects: [ProjectBurnSummary]

    public init(
        provider: AIProviderKind?,
        period: BurnratePeriod,
        tokens: Int,
        inputTokens: Int,
        outputTokens: Int,
        cacheTokens: Int,
        costUSD: Double,
        fiveHourWindow: AIQuotaWindow?,
        sevenDayWindow: AIQuotaWindow?,
        dailySeries: [DailyBurnPoint],
        topProjects: [ProjectBurnSummary]
    ) {
        self.provider = provider
        self.period = period
        self.tokens = tokens
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheTokens = cacheTokens
        self.costUSD = costUSD
        self.fiveHourWindow = fiveHourWindow
        self.sevenDayWindow = sevenDayWindow
        self.dailySeries = dailySeries
        self.topProjects = topProjects
    }
}

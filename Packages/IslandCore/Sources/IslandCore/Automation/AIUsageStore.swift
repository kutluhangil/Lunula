import Foundation
import Observation

public struct AIProviderUsage: Identifiable, Codable, Equatable, Sendable {
    public var id: String { provider }
    public var provider: String
    public var tokensUsed: Int
    public var costUSD: Double
    public var windowLimitPercent: Int
    public var resetLabel: String?
    public var updatedAt: Date

    public init(
        provider: String,
        tokensUsed: Int,
        costUSD: Double,
        windowLimitPercent: Int,
        resetLabel: String? = nil,
        updatedAt: Date
    ) {
        self.provider = provider
        self.tokensUsed = max(0, tokensUsed)
        self.costUSD = max(0, costUSD)
        self.windowLimitPercent = min(max(windowLimitPercent, 0), 100)
        self.resetLabel = resetLabel
        self.updatedAt = updatedAt
    }

    public var remainingLimitPercent: Int {
        max(0, 100 - windowLimitPercent)
    }
}

public struct AgentApprovalRequest: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var agentName: String
    public var commandSummary: String
    public var requestedAt: Date

    public init(id: String, agentName: String, commandSummary: String, requestedAt: Date) {
        self.id = id
        self.agentName = agentName
        self.commandSummary = commandSummary
        self.requestedAt = requestedAt
    }
}

public struct AgentQuestionRequest: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var agentName: String
    public var question: String
    public var options: [String]
    public var requestedAt: Date

    public init(id: String, agentName: String, question: String, options: [String], requestedAt: Date) {
        self.id = id
        self.agentName = agentName
        self.question = question
        self.options = options
        self.requestedAt = requestedAt
    }
}

public struct AgentPlanReviewRequest: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var agentName: String
    public var title: String
    public var markdownSummary: String
    public var fileCount: Int?
    public var requestedAt: Date

    public init(
        id: String,
        agentName: String,
        title: String,
        markdownSummary: String,
        fileCount: Int? = nil,
        requestedAt: Date
    ) {
        self.id = id
        self.agentName = agentName
        self.title = title
        self.markdownSummary = markdownSummary
        self.fileCount = fileCount
        self.requestedAt = requestedAt
    }
}

public enum QuotaAlertLevel: String, Codable, Equatable, Sendable {
    case warning80
    case critical95
    case reset
}

public struct QuotaAlertEvent: Equatable, Sendable {
    public var provider: AIProviderKind
    public var windowLabel: String
    public var level: QuotaAlertLevel
    public var usedPercent: Int

    public init(provider: AIProviderKind, windowLabel: String, level: QuotaAlertLevel, usedPercent: Int) {
        self.provider = provider
        self.windowLabel = windowLabel
        self.level = level
        self.usedPercent = usedPercent
    }
}

public struct AgentDecisionRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var agentName: String
    public var commandSummary: String
    public var approved: Bool
    public var decidedAt: Date

    public init(id: String, agentName: String, commandSummary: String, approved: Bool, decidedAt: Date) {
        self.id = id
        self.agentName = agentName
        self.commandSummary = commandSummary
        self.approved = approved
        self.decidedAt = decidedAt
    }
}

/// Tracks AI coding assistant usage (Claude Code, Codex, Cursor, Copilot, Antigravity), pending approvals,
/// live agent sessions, API-equivalent cost ledger, 5h/7d quotas, and completed approval history.
@MainActor @Observable public final class AIUsageStore {
    static let storageKey = "ai.usage.v1"
    static let decisionsKey = "ai.decisions.v1"
    static let eventsKey = "ai.events.v1"
    static let quotasKey = "ai.quotas.v1"
    static let pendingApprovalsKey = "ai.pendingApprovals.v1"
    public static let maxCompletedDecisions = 15
    public static let maxStoredEvents = 4000
    public static let maxEventRetentionSeconds: TimeInterval = 35 * 86_400
    public static let maxPendingApprovalAgeSeconds: TimeInterval = 600

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let time: IslandTime
    public private(set) var providers: [AIProviderUsage] = []
    public private(set) var pendingApprovals: [AgentApprovalRequest] = []
    public private(set) var pendingQuestions: [AgentQuestionRequest] = []
    public private(set) var pendingPlans: [AgentPlanReviewRequest] = []
    public private(set) var completedDecisions: [AgentDecisionRecord] = []
    public private(set) var lastDecisions: [String: Bool] = [:]
    public private(set) var activeSessions: [AgentSessionState] = []
    public private(set) var usageEvents: [AIUsageEvent] = []
    public private(set) var measuredQuotas: [AIProviderKind: MeasuredProviderQuota] = [:]
    @ObservationIgnored private var seenEventIDs: Set<String> = []
    @ObservationIgnored private var lastNotifiedPercent: [String: Int] = [:]

    public init(defaults: UserDefaults, time: IslandTime) {
        self.defaults = defaults
        self.time = time
        if let data = defaults.data(forKey: Self.storageKey),
            let decoded = try? JSONDecoder().decode([AIProviderUsage].self, from: data)
        {
            providers = decoded
        } else {
            providers = [
                AIProviderUsage(
                    provider: "Claude Code", tokensUsed: 0, costUSD: 0, windowLimitPercent: 0, updatedAt: time.now),
                AIProviderUsage(
                    provider: "Antigravity", tokensUsed: 0, costUSD: 0, windowLimitPercent: 0, updatedAt: time.now),
                AIProviderUsage(
                    provider: "Codex", tokensUsed: 0, costUSD: 0, windowLimitPercent: 0, updatedAt: time.now),
                AIProviderUsage(
                    provider: "Cursor", tokensUsed: 0, costUSD: 0, windowLimitPercent: 0, updatedAt: time.now),
            ]
        }
        if let historyData = defaults.data(forKey: Self.decisionsKey),
            let decodedHistory = try? JSONDecoder().decode([AgentDecisionRecord].self, from: historyData)
        {
            completedDecisions = Array(decodedHistory.prefix(Self.maxCompletedDecisions))
        }
        if let eventsData = defaults.data(forKey: Self.eventsKey),
            let decodedEvents = try? JSONDecoder().decode([AIUsageEvent].self, from: eventsData)
        {
            usageEvents = decodedEvents
            seenEventIDs = Set(decodedEvents.map(\.id))
        }
        if let quotasData = defaults.data(forKey: Self.quotasKey),
            let decodedQuotas = try? JSONDecoder().decode([MeasuredProviderQuota].self, from: quotasData)
        {
            measuredQuotas = Dictionary(uniqueKeysWithValues: decodedQuotas.map { ($0.provider, $0) })
        }
        if let pendingData = defaults.data(forKey: Self.pendingApprovalsKey),
            let decodedPending = try? JSONDecoder().decode([AgentApprovalRequest].self, from: pendingData)
        {
            let cutoff = time.now.addingTimeInterval(-Self.maxPendingApprovalAgeSeconds)
            pendingApprovals = decodedPending.filter { $0.requestedAt >= cutoff }
        }
    }

    public static func redactedCommand(_ summary: String) -> String {
        let trimmed = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "••••••••" }
        if let colon = trimmed.firstIndex(of: ":"),
            trimmed.distance(from: trimmed.startIndex, to: colon) <= 18
        {
            let toolPrefix = String(trimmed[...colon])
            return "\(toolPrefix) ••••••••••••"
        }
        return "••••••••••••"
    }

    public func update(
        provider: String,
        tokensUsed: Int,
        costUSD: Double,
        windowLimitPercent: Int,
        resetLabel: String? = nil
    ) {
        let entry = AIProviderUsage(
            provider: provider,
            tokensUsed: tokensUsed,
            costUSD: costUSD,
            windowLimitPercent: windowLimitPercent,
            resetLabel: resetLabel,
            updatedAt: time.now)
        if let idx = providers.firstIndex(where: { $0.provider.caseInsensitiveCompare(provider) == .orderedSame }) {
            providers[idx] = entry
        } else {
            providers.append(entry)
        }
        persist()
    }

    public func recordUsageEvent(_ event: AIUsageEvent) {
        guard seenEventIDs.insert(event.id).inserted else { return }
        usageEvents.append(event)
        pruneEventsIfNeeded()
        syncProviderRow(for: event.provider)
        persistEvents()
    }

    public func recordUsageEvents(_ events: [AIUsageEvent]) {
        var changedProviders: Set<AIProviderKind> = []
        for event in events where seenEventIDs.insert(event.id).inserted {
            usageEvents.append(event)
            changedProviders.insert(event.provider)
        }
        guard !changedProviders.isEmpty else { return }
        pruneEventsIfNeeded()
        for provider in changedProviders {
            syncProviderRow(for: provider)
        }
        persistEvents()
    }

    public func updateQuota(
        provider: AIProviderKind,
        fiveHourPercent: Int? = nil,
        fiveHourResetLabel: String? = nil,
        fiveHourResetsAt: Date? = nil,
        sevenDayPercent: Int? = nil,
        sevenDayResetLabel: String? = nil,
        sevenDayResetsAt: Date? = nil
    ) {
        var existing =
            measuredQuotas[provider]
            ?? MeasuredProviderQuota(provider: provider, updatedAt: time.now)
        if let fiveHourPercent { existing.fiveHourPercent = min(max(fiveHourPercent, 0), 100) }
        if let fiveHourResetLabel { existing.fiveHourResetLabel = fiveHourResetLabel }
        if let fiveHourResetsAt { existing.fiveHourResetsAt = fiveHourResetsAt }
        if let sevenDayPercent { existing.sevenDayPercent = min(max(sevenDayPercent, 0), 100) }
        if let sevenDayResetLabel { existing.sevenDayResetLabel = sevenDayResetLabel }
        if let sevenDayResetsAt { existing.sevenDayResetsAt = sevenDayResetsAt }
        existing.updatedAt = time.now
        measuredQuotas[provider] = existing
        syncProviderRow(for: provider)
        persistQuotas()
    }

    public func upsertSession(_ session: AgentSessionState) {
        if let idx = activeSessions.firstIndex(where: { $0.id == session.id }) {
            var merged = session
            merged.startedAt = activeSessions[idx].startedAt
            if merged.sessionTokens == 0 { merged.sessionTokens = activeSessions[idx].sessionTokens }
            if merged.sessionCostUSD == 0 { merged.sessionCostUSD = activeSessions[idx].sessionCostUSD }
            if merged.projectName == nil { merged.projectName = activeSessions[idx].projectName }
            if merged.sourceAppBundleID == nil { merged.sourceAppBundleID = activeSessions[idx].sourceAppBundleID }
            activeSessions[idx] = merged
        } else {
            activeSessions.insert(session, at: 0)
        }
    }

    public func endSession(id: String) {
        activeSessions.removeAll { $0.id == id }
    }

    public func pruneStaleSessions(maxAge: TimeInterval = 300) {
        let cutoff = time.now.addingTimeInterval(-maxAge)
        activeSessions.removeAll { $0.updatedAt < cutoff }
    }

    public var totalTodayCostUSD: Double {
        let summary = burnSummary(provider: nil, period: .today, plan: .claudeMax5x)
        if summary.costUSD > 0 { return summary.costUSD }
        return providers.reduce(0) { $0 + $1.costUSD }
    }

    public func burnSummary(
        provider: AIProviderKind?,
        period: BurnratePeriod,
        plan: AIPlanPreset
    ) -> ProviderBurnSummary {
        let now = time.now
        let calendar = Calendar.current
        let periodStart: Date =
            switch period {
            case .today: calendar.startOfDay(for: now)
            case .sevenDays: now.addingTimeInterval(-7 * 86_400)
            case .thirtyDays: now.addingTimeInterval(-30 * 86_400)
            }

        let providerEvents = usageEvents.filter { event in
            if let provider { return event.provider == provider }
            return true
        }
        let inPeriod = providerEvents.filter {
            $0.timestamp >= periodStart && $0.timestamp <= now.addingTimeInterval(60)
        }

        var inputTokens = 0
        var outputTokens = 0
        var cacheTokens = 0
        var costUSD = 0.0
        var projectTotals: [String: (cost: Double, tokens: Int)] = [:]

        for event in inPeriod {
            inputTokens += event.usage.input
            outputTokens += event.usage.output
            cacheTokens += event.usage.cacheRead + event.usage.cacheWrite
            costUSD += event.costUSD
            if let project = event.projectName?.trimmingCharacters(in: .whitespacesAndNewlines), !project.isEmpty {
                let prev = projectTotals[project] ?? (0, 0)
                projectTotals[project] = (prev.cost + event.costUSD, prev.tokens + event.usage.total)
            }
        }

        // Fall back to direct provider hook totals when no granular ledger events have been ingested yet.
        var totalTokens = inputTokens + outputTokens + cacheTokens
        if totalTokens == 0 && costUSD == 0 {
            let matchingRows = providers.filter { row in
                guard let provider else { return true }
                return AIProviderKind.canonical(from: row.provider) == provider
            }
            totalTokens = matchingRows.reduce(0) { $0 + $1.tokensUsed }
            costUSD = matchingRows.reduce(0) { $0 + $1.costUSD }
        }

        // Build 14-day daily burn chart series (oldest -> today).
        let dayFormatter = DateFormatter()
        dayFormatter.calendar = calendar
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.dateFormat = "yyyy-MM-dd"

        var byDay: [String: (cost: Double, tokens: Int)] = [:]
        for event in providerEvents {
            let key = dayFormatter.string(from: event.timestamp)
            let prev = byDay[key] ?? (0, 0)
            byDay[key] = (prev.cost + event.costUSD, prev.tokens + event.usage.total)
        }
        let todayStart = calendar.startOfDay(for: now)
        let dailySeries: [DailyBurnPoint] = (0..<14).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) ?? todayStart
            let key = dayFormatter.string(from: day)
            let val = byDay[key] ?? (0, 0)
            return DailyBurnPoint(dayKey: key, costUSD: val.cost, tokens: val.tokens)
        }

        let topProjects =
            projectTotals
            .map { ProjectBurnSummary(projectName: $0.key, costUSD: $0.value.cost, tokens: $0.value.tokens) }
            .sorted { lhs, rhs in
                if lhs.costUSD != rhs.costUSD { return lhs.costUSD > rhs.costUSD }
                return lhs.tokens > rhs.tokens
            }
            .prefix(5)

        let windows = computeQuotaWindows(
            provider: provider, providerEvents: providerEvents, plan: plan, now: now)

        return ProviderBurnSummary(
            provider: provider,
            period: period,
            tokens: totalTokens,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheTokens: cacheTokens,
            costUSD: costUSD,
            fiveHourWindow: windows.fiveHour,
            sevenDayWindow: windows.sevenDay,
            dailySeries: dailySeries,
            topProjects: Array(topProjects))
    }

    private func computeQuotaWindows(
        provider: AIProviderKind?,
        providerEvents: [AIUsageEvent],
        plan: AIPlanPreset,
        now: Date
    ) -> (fiveHour: AIQuotaWindow?, sevenDay: AIQuotaWindow?) {
        let targetProvider = provider ?? .claude
        let fiveHourCutoff = now.addingTimeInterval(-5 * 3600)
        let sevenDayCutoff = now.addingTimeInterval(-7 * 86_400)
        let oneHourCutoff = now.addingTimeInterval(-3600)

        let fiveHourCost = providerEvents.filter { $0.timestamp >= fiveHourCutoff }.reduce(0.0) { $0 + $1.costUSD }
        let sevenDayCost = providerEvents.filter { $0.timestamp >= sevenDayCutoff }.reduce(0.0) { $0 + $1.costUSD }
        let lastHourCost = providerEvents.filter { $0.timestamp >= oneHourCutoff }.reduce(0.0) { $0 + $1.costUSD }

        let measured = provider.flatMap { measuredQuotas[$0] }
        let ceilings = AIPlanPreset.defaultCeiling(for: targetProvider, selectedPlan: plan)

        // Fallback to direct provider row percentage when no granular events or measured quota exist
        let rowFallback = providers.first {
            AIProviderKind.canonical(from: $0.provider) == targetProvider && $0.windowLimitPercent > 0
        }

        let fiveHourWindow: AIQuotaWindow?
        if let pct = measured?.fiveHourPercent {
            fiveHourWindow = AIQuotaWindow(
                label: "5h",
                usedPercent: pct,
                resetLabel: measured?.fiveHourResetLabel,
                resetsAt: measured?.fiveHourResetsAt,
                isMeasured: true,
                burnRateUSDPerHour: lastHourCost,
                estimatedExhaustionMinutes: nil)
        } else if let ceiling = ceilings.fiveHour, ceiling > 0 {
            let derivedPct = Int(((fiveHourCost / ceiling) * 100.0).rounded())
            let pct = fiveHourCost > 0 ? min(100, derivedPct) : (rowFallback?.windowLimitPercent ?? 0)
            let remainingUSD = max(0, ceiling - fiveHourCost)
            let exhaustMins: Int? =
                lastHourCost > 0.05 && remainingUSD > 0
                ? max(1, Int((remainingUSD / lastHourCost) * 60.0))
                : nil
            fiveHourWindow = AIQuotaWindow(
                label: "5h",
                usedPercent: pct,
                resetLabel: rowFallback?.resetLabel,
                resetsAt: nil,
                isMeasured: false,
                burnRateUSDPerHour: lastHourCost,
                estimatedExhaustionMinutes: exhaustMins)
        } else if let rowFallback {
            fiveHourWindow = AIQuotaWindow(
                label: "5h",
                usedPercent: rowFallback.windowLimitPercent,
                resetLabel: rowFallback.resetLabel,
                isMeasured: false,
                burnRateUSDPerHour: lastHourCost)
        } else {
            fiveHourWindow = nil
        }

        let sevenDayWindow: AIQuotaWindow?
        if let pct = measured?.sevenDayPercent {
            sevenDayWindow = AIQuotaWindow(
                label: "7d",
                usedPercent: pct,
                resetLabel: measured?.sevenDayResetLabel,
                resetsAt: measured?.sevenDayResetsAt,
                isMeasured: true,
                burnRateUSDPerHour: lastHourCost)
        } else if let ceiling = ceilings.sevenDay, ceiling > 0 {
            let derivedPct = min(100, Int(((sevenDayCost / ceiling) * 100.0).rounded()))
            sevenDayWindow = AIQuotaWindow(
                label: "7d",
                usedPercent: derivedPct,
                resetLabel: nil,
                isMeasured: false,
                burnRateUSDPerHour: lastHourCost)
        } else {
            sevenDayWindow = nil
        }

        return (fiveHourWindow, sevenDayWindow)
    }

    private func syncProviderRow(for provider: AIProviderKind) {
        let todayStart = Calendar.current.startOfDay(for: time.now)
        let todayEvents = usageEvents.filter { $0.provider == provider && $0.timestamp >= todayStart }
        let tokens = todayEvents.reduce(0) { $0 + $1.usage.total }
        let cost = todayEvents.reduce(0.0) { $0 + $1.costUSD }
        let measured = measuredQuotas[provider]
        let existing = providers.first { AIProviderKind.canonical(from: $0.provider) == provider }
        let pct = measured?.fiveHourPercent ?? existing?.windowLimitPercent ?? 0
        let reset = measured?.fiveHourResetLabel ?? existing?.resetLabel
        update(
            provider: provider.displayName,
            tokensUsed: max(tokens, existing?.tokensUsed ?? 0),
            costUSD: max(cost, existing?.costUSD ?? 0),
            windowLimitPercent: pct,
            resetLabel: reset)
    }

    private func pruneEventsIfNeeded() {
        let cutoff = time.now.addingTimeInterval(-Self.maxEventRetentionSeconds)
        if usageEvents.count > Self.maxStoredEvents || usageEvents.contains(where: { $0.timestamp < cutoff }) {
            usageEvents.removeAll { $0.timestamp < cutoff }
            if usageEvents.count > Self.maxStoredEvents {
                usageEvents.sort { $0.timestamp < $1.timestamp }
                usageEvents = Array(usageEvents.suffix(Self.maxStoredEvents))
            }
            seenEventIDs = Set(usageEvents.map(\.id))
        }
    }

    public func requestApproval(id: String, agentName: String, commandSummary: String) {
        let req = AgentApprovalRequest(
            id: id, agentName: agentName, commandSummary: commandSummary, requestedAt: time.now)
        if let idx = pendingApprovals.firstIndex(where: { $0.id == id }) {
            pendingApprovals[idx] = req
        } else {
            pendingApprovals.insert(req, at: 0)
        }
        persistPendingApprovals()
    }

    public func requestQuestion(id: String, agentName: String, question: String, options: [String]) {
        let cleanedOptions = options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !cleanedOptions.isEmpty else { return }
        let req = AgentQuestionRequest(
            id: id,
            agentName: agentName,
            question: question.trimmingCharacters(in: .whitespacesAndNewlines),
            options: Array(cleanedOptions.prefix(4)),
            requestedAt: time.now)
        if let idx = pendingQuestions.firstIndex(where: { $0.id == id }) {
            pendingQuestions[idx] = req
        } else {
            pendingQuestions.insert(req, at: 0)
        }
    }

    public func resolveQuestion(id: String) {
        pendingQuestions.removeAll { $0.id == id }
    }

    public func requestPlanReview(
        id: String, agentName: String, title: String, markdownSummary: String, fileCount: Int? = nil
    ) {
        let req = AgentPlanReviewRequest(
            id: id,
            agentName: agentName,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            markdownSummary: markdownSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            fileCount: fileCount,
            requestedAt: time.now)
        if let idx = pendingPlans.firstIndex(where: { $0.id == id }) {
            pendingPlans[idx] = req
        } else {
            pendingPlans.insert(req, at: 0)
        }
    }

    public func resolvePlanReview(id: String) {
        pendingPlans.removeAll { $0.id == id }
    }

    /// Evaluates whether a provider's 5h or 7d quota crossed 80%, 95%, or freshly reset.
    public func evaluateQuotaAlerts(for provider: AIProviderKind, fiveHourPercent: Int?, sevenDayPercent: Int?)
        -> [QuotaAlertEvent]
    {
        var alerts: [QuotaAlertEvent] = []
        let pairs: [(String, Int?)] = [("5h", fiveHourPercent), ("7d", sevenDayPercent)]
        for (label, maybePct) in pairs {
            guard let pct = maybePct else { continue }
            let clamped = min(max(pct, 0), 100)
            let key = "\(provider.rawValue):\(label)"
            let prev = lastNotifiedPercent[key] ?? 0
            if prev >= 50 && clamped < 15 {
                alerts.append(
                    QuotaAlertEvent(provider: provider, windowLabel: label, level: .reset, usedPercent: clamped))
            } else if prev < 95 && clamped >= 95 {
                alerts.append(
                    QuotaAlertEvent(provider: provider, windowLabel: label, level: .critical95, usedPercent: clamped))
            } else if prev < 80 && clamped >= 80 {
                alerts.append(
                    QuotaAlertEvent(provider: provider, windowLabel: label, level: .warning80, usedPercent: clamped))
            }
            lastNotifiedPercent[key] = clamped
        }
        return alerts
    }

    /// Formats a human-readable countdown until a rolling quota window resets (`1h 42m`, `18m`, `<1m`).
    public nonisolated static func formatResetCountdown(until resetDate: Date, now: Date) -> String? {
        let remaining = resetDate.timeIntervalSince(now)
        guard remaining > 0 else { return nil }
        let totalMinutes = Int(remaining / 60)
        if totalMinutes < 1 { return "<1m" }
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if hours >= 24 {
            let days = hours / 24
            let remHours = hours % 24
            return remHours > 0 ? "\(days)d \(remHours)h" : "\(days)d"
        }
        if hours > 0 {
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(mins)m"
    }

    /// Removes a pending approval. When `approved` is non-nil, records the user's decision in `completedDecisions`.
    public func resolveApproval(id: String, approved: Bool?) {
        let matched = pendingApprovals.first(where: { $0.id == id })
        pendingApprovals.removeAll { $0.id == id }
        persistPendingApprovals()
        if let approved {
            lastDecisions[id] = approved
            if let matched {
                let record = AgentDecisionRecord(
                    id: "\(matched.id)-\(Int(time.now.timeIntervalSince1970))",
                    agentName: matched.agentName,
                    commandSummary: matched.commandSummary,
                    approved: approved,
                    decidedAt: time.now)
                completedDecisions.insert(record, at: 0)
                if completedDecisions.count > Self.maxCompletedDecisions {
                    completedDecisions = Array(completedDecisions.prefix(Self.maxCompletedDecisions))
                }
                persistDecisions()
            }
        }
    }

    public func clearCompletedDecisions() {
        completedDecisions.removeAll()
        defaults.removeObject(forKey: Self.decisionsKey)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(providers) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }

    private func persistDecisions() {
        if let data = try? JSONEncoder().encode(completedDecisions) {
            defaults.set(data, forKey: Self.decisionsKey)
        }
    }

    private func persistEvents() {
        if let data = try? JSONEncoder().encode(usageEvents) {
            defaults.set(data, forKey: Self.eventsKey)
        }
    }

    private func persistQuotas() {
        let values = Array(measuredQuotas.values)
        if let data = try? JSONEncoder().encode(values) {
            defaults.set(data, forKey: Self.quotasKey)
        }
    }

    private func persistPendingApprovals() {
        if let data = try? JSONEncoder().encode(pendingApprovals) {
            defaults.set(data, forKey: Self.pendingApprovalsKey)
        }
    }
}

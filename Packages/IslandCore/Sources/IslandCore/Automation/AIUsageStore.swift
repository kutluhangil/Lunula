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
/// and completed approval history via loopback/URL hooks.
@MainActor @Observable public final class AIUsageStore {
    static let storageKey = "ai.usage.v1"
    static let decisionsKey = "ai.decisions.v1"
    public static let maxCompletedDecisions = 15

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let time: IslandTime
    public private(set) var providers: [AIProviderUsage] = []
    public private(set) var pendingApprovals: [AgentApprovalRequest] = []
    public private(set) var completedDecisions: [AgentDecisionRecord] = []
    public private(set) var lastDecisions: [String: Bool] = [:]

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

    public func requestApproval(id: String, agentName: String, commandSummary: String) {
        let req = AgentApprovalRequest(
            id: id, agentName: agentName, commandSummary: commandSummary, requestedAt: time.now)
        if let idx = pendingApprovals.firstIndex(where: { $0.id == id }) {
            pendingApprovals[idx] = req
        } else {
            pendingApprovals.insert(req, at: 0)
        }
    }

    /// Removes a pending approval. When `approved` is non-nil, records the user's decision in `completedDecisions`.
    public func resolveApproval(id: String, approved: Bool?) {
        let matched = pendingApprovals.first(where: { $0.id == id })
        pendingApprovals.removeAll { $0.id == id }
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
}

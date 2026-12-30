import Foundation
import IslandCore
import IslandCoreTestSupport
import Testing

@Suite struct AIBurnrateEngineTests {
    @Test func pricingCatalogComputesClaudeCodexAndAntigravityEquivalents() {
        let usage = AITokenUsage(input: 100_000, output: 50_000, cacheRead: 200_000, cacheWrite: 20_000)

        let claude = AIPricingCatalog.costUSD(for: usage, model: "anthropic/claude-opus-4-6-20260201")
        // (0.1*5 + 0.05*25 + 0.2*0.5 + 0.02*6.25) = 0.5 + 1.25 + 0.1 + 0.125 = 1.975
        #expect(claude != nil)
        #expect(abs((claude ?? 0) - 1.975) < 0.0001)

        let codex = AIPricingCatalog.costUSD(
            for: AITokenUsage(input: 1_000_000, output: 100_000), model: "gpt-5.3-codex")
        // 1.75 + 1.4 = 3.15
        #expect(abs((codex ?? 0) - 3.15) < 0.0001)

        let agy = AIPricingCatalog.costUSD(
            for: AITokenUsage(input: 1_000_000, output: 100_000), model: "gemini-pro-orchestrator-g1-pro")
        // Normalized to gemini-4-argon: 4.0 + 2.0 = 6.0
        #expect(abs((agy ?? 0) - 6.0) < 0.0001)

        // Unknown model stays nil (never silently zero)
        #expect(AIPricingCatalog.costUSD(for: usage, model: "unknown-mystery-99") == nil)
    }

    @Test func currencyFormattingSupportsUSDTRYAndEUR() {
        let rates = AIExchangeRates(tryPerUSD: 36.0, eurPerUSD: 0.90)
        #expect(AICurrency.usd.format(usd: 4.82, rates: rates) == "$4.82")
        #expect(AICurrency.try.format(usd: 10.0, rates: rates, compact: true) == "₺360")
        #expect(AICurrency.eur.format(usd: 10.0, rates: rates) == "€9.00")
        #expect(AICurrency.usd.format(usd: 0.002, rates: rates) == "<$0.01")
    }

    @MainActor
    @Test func burnSummaryComputesDerivedQuotasDailySeriesAndMeasuredOverrides() {
        let suiteName = "AIBurnrateEngineTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let time = ManualTime()
        let now = time.now
        let store = AIUsageStore(defaults: defaults, time: time)

        let event1 = AIUsageEvent(
            id: "evt-1",
            provider: .claude,
            model: "claude-opus-4-6",
            usage: AITokenUsage(input: 500_000, output: 200_000, cacheRead: 100_000, cacheWrite: 0),
            costUSD: 12.5,
            projectName: "Lunula",
            timestamp: now.addingTimeInterval(-600))
        let event2 = AIUsageEvent(
            id: "evt-2",
            provider: .antigravity,
            model: "gemini-4-neon",
            usage: AITokenUsage(input: 300_000, output: 100_000),
            costUSD: 3.0,
            projectName: "Burnrate",
            timestamp: now.addingTimeInterval(-1200))

        // Duplicate event1 should be deduplicated
        store.recordUsageEvents([event1, event1, event2])
        #expect(store.usageEvents.count == 2)

        let claudeSummary = store.burnSummary(provider: .claude, period: .today, plan: .claudeMax5x)
        #expect(claudeSummary.costUSD == 12.5)
        #expect(claudeSummary.tokens == 800_000)
        #expect(claudeSummary.dailySeries.count == 14)
        #expect(claudeSummary.topProjects.first?.projectName == "Lunula")
        // Max 5x 5h ceiling is $25 -> $12.5 = 50%
        #expect(claudeSummary.fiveHourWindow?.usedPercent == 50)
        #expect(claudeSummary.fiveHourWindow?.isMeasured == false)

        // Measured quota overrides derived percentage
        store.updateQuota(
            provider: .claude,
            fiveHourPercent: 74,
            fiveHourResetLabel: "2h 10m",
            sevenDayPercent: 41,
            sevenDayResetLabel: "Thu")
        let measuredSummary = store.burnSummary(provider: .claude, period: .today, plan: .claudeMax5x)
        #expect(measuredSummary.fiveHourWindow?.usedPercent == 74)
        #expect(measuredSummary.fiveHourWindow?.isMeasured == true)
        #expect(measuredSummary.sevenDayWindow?.usedPercent == 41)
    }

    @MainActor
    @Test func sessionLifecycleAndV42SettingsRoundTrip() throws {
        let suiteName = "AIBurnrateSessionTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let time = ManualTime()
        let now = time.now
        let store = AIUsageStore(defaults: defaults, time: time)

        store.upsertSession(
            AgentSessionState(
                id: "agy-1",
                provider: .antigravity,
                agentName: "Antigravity",
                phase: .thinking,
                projectName: "Lunula",
                activeTool: "read_file",
                sourceAppBundleID: "com.apple.Terminal",
                sessionTokens: 12_000,
                sessionCostUSD: 0.42,
                startedAt: now,
                updatedAt: now))
        #expect(store.activeSessions.count == 1)

        // Updating preserves startedAt and projectName
        time.advance(by: 15)
        store.upsertSession(
            AgentSessionState(
                id: "agy-1",
                provider: .antigravity,
                agentName: "Antigravity",
                phase: .toolUse,
                activeTool: "edit_file",
                startedAt: time.now,
                updatedAt: time.now))
        #expect(store.activeSessions.first?.phase == AgentPhase.toolUse)
        #expect(store.activeSessions.first?.startedAt == now)
        #expect(store.activeSessions.first?.projectName == "Lunula")

        store.endSession(id: "agy-1")
        #expect(store.activeSessions.isEmpty)

        var settings = IslandSettings.default
        #expect(settings.agentAnimationStyle == .brandVector)
        #expect(settings.aiCurrency == .usd)
        settings.agentAnimationStyle = .pixelMascot
        settings.aiCurrency = .try
        settings.aiPlanPreset = .claudeMax20x
        settings.agentCompactMetric = .quotaPercent
        settings.agentSoundCuesEnabled = false
        settings.meetingTeleprompterNudgeEnabled = true

        let encoded = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: encoded)
        #expect(decoded.agentAnimationStyle == .pixelMascot)
        #expect(decoded.aiCurrency == .try)
        #expect(decoded.aiPlanPreset == .claudeMax20x)
        #expect(decoded.agentCompactMetric == .quotaPercent)
        #expect(decoded.agentSoundCuesEnabled == false)
        #expect(decoded.meetingTeleprompterNudgeEnabled == true)
    }
}

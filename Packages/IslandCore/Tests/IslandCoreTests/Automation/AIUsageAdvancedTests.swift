import Foundation
import IslandCoreTestSupport
import Testing

@testable import IslandCore

@Suite struct AIUsageAdvancedTests {
    @MainActor @Test func recordsCompletedDecisionsSupportsClearAndRedactsCommandsInPrivacyMode() throws {
        let suiteName = "test.ai.advanced.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let clock = ManualTime()

        let store = AIUsageStore(defaults: defaults, time: clock)
        store.update(
            provider: "Antigravity",
            tokensUsed: 18_400,
            costUSD: 0.22,
            windowLimitPercent: 68,
            resetLabel: "3h 15m")
        let agy = store.providers.first(where: { $0.provider == "Antigravity" })
        #expect(agy?.windowLimitPercent == 68)
        #expect(agy?.remainingLimitPercent == 32)
        #expect(agy?.resetLabel == "3h 15m")

        store.requestApproval(id: "perm-1", agentName: "Claude Code", commandSummary: "Bash: git push origin main")
        store.requestApproval(id: "perm-2", agentName: "Copilot CLI", commandSummary: "rm -rf /tmp/cache")
        #expect(store.pendingApprovals.count == 2)

        store.resolveApproval(id: "perm-1", approved: true)
        clock.advance(by: 5)
        store.resolveApproval(id: "perm-2", approved: false)
        #expect(store.pendingApprovals.isEmpty)
        #expect(store.completedDecisions.count == 2)
        #expect(store.completedDecisions[0].agentName == "Copilot CLI" && store.completedDecisions[0].approved == false)
        #expect(store.completedDecisions[1].agentName == "Claude Code" && store.completedDecisions[1].approved == true)

        #expect(AIUsageStore.redactedCommand("Bash: git push --tags") == "Bash: ••••••••••••")
        #expect(AIUsageStore.redactedCommand("secret_token=abc") == "••••••••••••")

        let reloaded = AIUsageStore(defaults: defaults, time: clock)
        #expect(reloaded.completedDecisions.count == 2)
        reloaded.clearCompletedDecisions()
        #expect(reloaded.completedDecisions.isEmpty)

        var settings = IslandSettings.default
        settings.agentPrivacyMode = true
        let encoded = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: encoded)
        #expect(decoded.agentPrivacyMode == true)
    }
}

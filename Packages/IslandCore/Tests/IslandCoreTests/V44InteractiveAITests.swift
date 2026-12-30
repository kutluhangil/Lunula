import Foundation
import IslandCore
import IslandCoreTestSupport
import Testing

@Suite("v4.4 Interactive AI Control")
struct V44InteractiveAITests {
    @Test("Pending approvals survive app restart within freshness window")
    @MainActor
    func pendingApprovalsSurviveRestart() {
        let suite = UserDefaults(suiteName: "lunula.test.v44.restart.\(UUID().uuidString)")!
        let clock = ManualTime()

        let store1 = AIUsageStore(defaults: suite, time: clock)
        store1.requestApproval(id: "req-1", agentName: "Claude Code", commandSummary: "Bash: swift test")
        #expect(store1.pendingApprovals.count == 1)

        // Fresh reload within 10m keeps pending approval
        clock.advance(by: 120)
        let store2 = AIUsageStore(defaults: suite, time: clock)
        #expect(store2.pendingApprovals.first?.id == "req-1")

        // Stale reload (>10m) prunes expired approval
        clock.advance(by: 700)
        let store3 = AIUsageStore(defaults: suite, time: clock)
        #expect(store3.pendingApprovals.isEmpty)
    }

    @Test("Agent questions and plan reviews enqueue and resolve cleanly")
    @MainActor
    func questionAndPlanLifecycle() {
        let suite = UserDefaults(suiteName: "lunula.test.v44.qplan.\(UUID().uuidString)")!
        let store = AIUsageStore(defaults: suite, time: ManualTime())

        store.requestQuestion(
            id: "q-1",
            agentName: "Claude Code",
            question: "Which test runner?",
            options: ["Swift Testing", "XCTest", "Both"])
        #expect(store.pendingQuestions.count == 1)
        #expect(store.pendingQuestions.first?.options.count == 3)
        store.resolveQuestion(id: "q-1")
        #expect(store.pendingQuestions.isEmpty)

        store.requestPlanReview(
            id: "p-1",
            agentName: "Antigravity",
            title: "Refactor IslandCore",
            markdownSummary: "1. Update protocol\n2. Add tests",
            fileCount: 4)
        #expect(store.pendingPlans.first?.fileCount == 4)
        store.resolvePlanReview(id: "p-1")
        #expect(store.pendingPlans.isEmpty)
    }

    @Test("Quota threshold alerts fire once at 80%, 95%, and on reset")
    @MainActor
    func quotaThresholdAlerts() {
        let suite = UserDefaults(suiteName: "lunula.test.v44.quota.\(UUID().uuidString)")!
        let store = AIUsageStore(defaults: suite, time: ManualTime())

        #expect(store.evaluateQuotaAlerts(for: .claude, fiveHourPercent: 60, sevenDayPercent: 20).isEmpty)

        let warn = store.evaluateQuotaAlerts(for: .claude, fiveHourPercent: 82, sevenDayPercent: 25)
        #expect(warn.count == 1)
        #expect(warn.first?.level == .warning80)

        // Repeated 85% does not spam warning80 again
        #expect(store.evaluateQuotaAlerts(for: .claude, fiveHourPercent: 85, sevenDayPercent: 25).isEmpty)

        let crit = store.evaluateQuotaAlerts(for: .claude, fiveHourPercent: 96, sevenDayPercent: 25)
        #expect(crit.count == 1)
        #expect(crit.first?.level == .critical95)

        // Window resets back to 4% -> fires reset toast
        let reset = store.evaluateQuotaAlerts(for: .claude, fiveHourPercent: 4, sevenDayPercent: 25)
        #expect(reset.count == 1)
        #expect(reset.first?.level == .reset)
    }

    @Test("Reset countdown formats hours, minutes, and days cleanly")
    func resetCountdownFormatting() {
        let now = Date(timeIntervalSince1970: 1_767_096_000)
        #expect(AIUsageStore.formatResetCountdown(until: now.addingTimeInterval(6_120), now: now) == "1h 42m")
        #expect(AIUsageStore.formatResetCountdown(until: now.addingTimeInterval(900), now: now) == "15m")
        #expect(AIUsageStore.formatResetCountdown(until: now.addingTimeInterval(90_000), now: now) == "1d 1h")
        #expect(AIUsageStore.formatResetCountdown(until: now.addingTimeInterval(-10), now: now) == nil)
    }
}

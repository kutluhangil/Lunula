import AppKit
import IslandCore
import SwiftUI
import Testing

@testable import IslandFeatures

@Suite struct AgentNotchAvatarViewTests {
    @MainActor
    @Test func rendersAllProvidersPhasesAndAnimationStyles() {
        for style in AgentAnimationStyle.allCases {
            for provider in AIProviderKind.allCases {
                for phase in AgentPhase.allCases {
                    let view = AgentNotchAvatarView(provider: provider, phase: phase, style: style, size: 16)
                    let host = NSHostingView(rootView: view)
                    host.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
                    host.layoutSubtreeIfNeeded()
                    #expect(host.fittingSize.width >= 16)
                }
            }
        }
    }

    @MainActor
    @Test func agentHaloDerivationRespondsToActiveApprovalAndDonePhases() {
        let now = Date()
        func makeLayout(phase: AgentPhase) -> IslandLayout {
            let activity = Activity(
                id: ActivityID("claude-1"),
                priority: phase == .awaitingApproval ? .high : .normal,
                startedAt: now,
                updatedAt: now,
                expiresAt: now.addingTimeInterval(60),
                content: .custom(
                    CustomActivitySnapshot(
                        title: "Claude Code",
                        subtitle: "Lunula",
                        symbol: "sparkles",
                        progress: nil,
                        endsAt: now.addingTimeInterval(60),
                        badge: "$4.82",
                        agentProvider: .claude,
                        agentPhase: phase)),
                accent: AIProviderKind.claude.accentColor)
            return IslandLayout(primary: activity, detached: [], overflowCount: 0)
        }

        let approvalHalo = HaloDerivation.state(phase: .compact, layout: makeLayout(phase: .awaitingApproval), now: now)
        #expect(approvalHalo.mode == .pulse)

        let workingHalo = HaloDerivation.state(phase: .compact, layout: makeLayout(phase: .toolUse), now: now)
        #expect(workingHalo.mode == .ambient(breathing: true))

        let doneHalo = HaloDerivation.state(phase: .compact, layout: makeLayout(phase: .done), now: now)
        #expect(doneHalo.mode == .ambient(breathing: false))

        let bubble = BubbleView(activity: makeLayout(phase: .thinking).primary!, side: 32)
        let host = NSHostingView(rootView: bubble)
        host.frame = CGRect(x: 0, y: 0, width: 32, height: 32)
        host.layoutSubtreeIfNeeded()
        #expect(host.fittingSize.width >= 32)
    }

    @MainActor
    @Test func missionStripAndBurnrateDashboardRenderWithMultiProviderData() {
        let now = Date()
        let sessions = [
            AgentSessionState(
                id: "claude-1", provider: .claude, agentName: "Claude Code", phase: .toolUse,
                projectName: "Lunula", activeTool: "Edit", commandPreview: "ExpandedView.swift",
                sourceAppBundleID: "com.apple.Terminal", sessionTokens: 42_000, sessionCostUSD: 1.85,
                startedAt: now.addingTimeInterval(-90), updatedAt: now),
            AgentSessionState(
                id: "agy-1", provider: .antigravity, agentName: "Antigravity", phase: .thinking,
                projectName: "Burnrate", activeTool: "search_web", commandPreview: nil,
                sourceAppBundleID: "com.google.antigravity", sessionTokens: 18_000, sessionCostUSD: 0.44,
                startedAt: now.addingTimeInterval(-30), updatedAt: now),
        ]
        let strip = AgentMissionStripView(
            sessions: sessions, animationStyle: .brandVector, isPrivacyMode: false,
            currency: .usd, exchangeRates: .default, onJumpToApp: { _ in })
        let stripHost = NSHostingView(rootView: strip)
        stripHost.frame = CGRect(x: 0, y: 0, width: 480, height: 90)
        stripHost.layoutSubtreeIfNeeded()
        #expect(stripHost.fittingSize.height > 20)

        let summary = ProviderBurnSummary(
            provider: .claude, period: .today, tokens: 650_000, inputTokens: 300_000, outputTokens: 150_000,
            cacheTokens: 200_000, costUSD: 14.20,
            fiveHourWindow: AIQuotaWindow(
                label: "5h", usedPercent: 64, resetLabel: "1h 42m", isMeasured: true, burnRateUSDPerHour: 3.2),
            sevenDayWindow: AIQuotaWindow(label: "7d", usedPercent: 38, resetLabel: "Thu", isMeasured: false),
            dailySeries: (0..<14).map {
                DailyBurnPoint(dayKey: "2026-12-\(17 + $0)", costUSD: Double($0), tokens: $0 * 1000)
            },
            topProjects: [ProjectBurnSummary(projectName: "Lunula", costUSD: 9.40, tokens: 400_000)])

        let actions = QuickToolsActions(
            aiBurnSummary: { _, _ in summary },
            aiCurrency: { .usd },
            aiExchangeRates: { .default },
            connectedAgentLogCount: { 2 })
        let dashHost = NSHostingView(rootView: BurnrateDashboardSection().environment(\.quickTools, actions))
        dashHost.frame = CGRect(x: 0, y: 0, width: 280, height: 320)
        dashHost.layoutSubtreeIfNeeded()
        #expect(dashHost.fittingSize.height > 120)
    }
}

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
}

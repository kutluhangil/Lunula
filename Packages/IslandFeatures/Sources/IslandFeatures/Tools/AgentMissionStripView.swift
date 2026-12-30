import IslandCore
import IslandDesign
import SwiftUI

/// Compact live mission strip shown in the expanded island whenever one or more AI coding agents are running.
struct AgentMissionStripView: View {
    let sessions: [AgentSessionState]
    let animationStyle: AgentAnimationStyle
    let isPrivacyMode: Bool
    let currency: AICurrency
    let exchangeRates: AIExchangeRates
    let onJumpToApp: (String?) -> Void

    var body: some View {
        VStack(spacing: 4) {
            ForEach(sessions.prefix(3)) { session in
                HStack(spacing: 8) {
                    AgentNotchAvatarView(
                        provider: session.provider,
                        phase: session.phase,
                        style: animationStyle,
                        size: 16)

                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 5) {
                            Text(session.agentName)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textPrimary)
                                .lineLimit(1)
                            Text(phaseLabel(session.phase))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(phaseTint(session.phase, provider: session.provider))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    phaseTint(session.phase, provider: session.provider).opacity(0.16),
                                    in: Capsule())
                            if let project = session.projectName, !project.isEmpty {
                                Text(project)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                        }

                        if let detail = sessionDetail(session) {
                            Text(detail)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(Palette.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if session.sessionCostUSD > 0 {
                        Text(currency.format(usd: session.sessionCostUSD, rates: exchangeRates, compact: true))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Palette.amberGold)
                            .monospacedDigit()
                    }

                    Text(timerInterval: min(session.startedAt, .now)...Date.distantFuture, countsDown: false)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(Palette.textTertiary)
                        .monospacedDigit()

                    if session.sourceAppBundleID != nil {
                        Button {
                            onJumpToApp(session.sourceAppBundleID)
                        } label: {
                            Image(systemName: "arrow.up.forward.app")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                                .frame(width: 22, height: 22)
                                .background(Palette.inkPressed, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .help(String(localized: "tools.agent.jumpTerminal", bundle: .module))
                        .accessibilityLabel(Text("tools.agent.jumpTerminal", bundle: .module))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Palette.color(session.provider.accentColor).opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Palette.color(session.provider.accentColor).opacity(0.32), lineWidth: 1)
                )
            }
        }
    }

    private func sessionDetail(_ session: AgentSessionState) -> String? {
        let raw = [session.activeTool, session.commandPreview]
            .compactMap { $0?.isEmpty == false ? $0 : nil }
            .joined(separator: ": ")
        guard !raw.isEmpty else { return nil }
        return isPrivacyMode ? AIUsageStore.redactedCommand(raw) : raw
    }

    private func phaseLabel(_ phase: AgentPhase) -> LocalizedStringKey {
        switch phase {
        case .thinking: "tools.agent.phase.thinking"
        case .toolUse: "tools.agent.phase.toolUse"
        case .awaitingApproval: "tools.agent.phase.approval"
        case .compacting: "tools.agent.phase.compacting"
        case .done: "tools.agent.phase.done"
        case .error: "tools.agent.phase.error"
        }
    }

    private func phaseTint(_ phase: AgentPhase, provider: AIProviderKind) -> Color {
        switch phase {
        case .awaitingApproval: Palette.amberGold
        case .error: Palette.signalRed
        case .done: Palette.signalGreen
        case .thinking, .toolUse, .compacting: Palette.color(provider.accentColor)
        }
    }
}

import IslandCore
import IslandDesign
import SwiftUI

/// High-visibility interactive banner shown inside the expanded island whenever an AI coding agent
/// (Claude Code, Codex, Cursor) awaits a real-time Allow/Deny decision via the local loopback bridge.
struct AgentApprovalBannerView: View {
    let request: AgentApprovalRequest
    let extraPendingCount: Int
    let onApprove: () -> Void
    let onDeny: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.amberGold)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(request.agentName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    if extraPendingCount > 0 {
                        Text("+\(extraPendingCount)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.amberGold)
                            .monospacedDigit()
                    }
                }
                Text(request.commandSummary)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDeny) {
                HStack(spacing: 4) {
                    Text("tools.agent.deny", bundle: .module)
                        .font(.system(size: 11, weight: .semibold))
                    Text(verbatim: "⌘⌫")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .opacity(0.75)
                }
                .foregroundStyle(Palette.signalRed)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Palette.signalRed.opacity(0.18), in: Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onApprove) {
                HStack(spacing: 4) {
                    Text("tools.agent.approve", bundle: .module)
                        .font(.system(size: 11, weight: .semibold))
                    Text(verbatim: "⌘↩")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .opacity(0.75)
                }
                .foregroundStyle(Color.black)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Palette.signalGreen, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Palette.inkRaised)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Palette.amberGold.opacity(0.42), lineWidth: 0.75)
                )
        )
    }
}

import AppKit
import IslandCore
import IslandDesign
import SwiftUI

/// High-visibility interactive banner shown inside the expanded island whenever an AI coding agent
/// (Claude Code, Codex, Cursor, Copilot, Antigravity) awaits a real-time Allow/Deny decision.
struct AgentApprovalBannerView: View {
    let request: AgentApprovalRequest
    let extraPendingCount: Int
    var isPrivacyMode: Bool = false
    let onApprove: () -> Void
    let onDeny: () -> Void

    @State private var didCopyCommand = false

    var body: some View {
        let displayedCommand =
            isPrivacyMode ? AIUsageStore.redactedCommand(request.commandSummary) : request.commandSummary

        HStack(spacing: 8) {
            Image(systemName: isPrivacyMode ? "eye.slash.fill" : "checkmark.shield.fill")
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
                Text(displayedCommand)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(request.commandSummary, forType: .string)
                didCopyCommand = true
            } label: {
                Image(systemName: didCopyCommand ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(didCopyCommand ? Palette.signalGreen : Palette.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(Palette.inkPressed, in: Circle())
            }
            .buttonStyle(.plain)
            .help(String(localized: "tools.agent.copyCommand", bundle: .module))
            .accessibilityLabel(Text("tools.agent.copyCommand", bundle: .module))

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

/// Interactive 1-click multiple-choice question card pushed by AI coding agents (`POST /v1/question`).
struct AgentQuestionBannerView: View {
    let request: AgentQuestionRequest
    let onSelect: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.bubble.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.amberGold)
                Text(request.agentName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .buttonStyle(.plain)
            }
            Text(request.question)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(2)
            HStack(spacing: 6) {
                ForEach(Array(request.options.enumerated()), id: \.offset) { idx, option in
                    Button {
                        onSelect(option)
                    } label: {
                        Text(verbatim: "\(idx + 1). \(option)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Color.black)
                            .lineLimit(1)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Palette.amberGold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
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

/// Interactive Markdown plan review card pushed by AI coding agents (`POST /v1/plan`).
struct AgentPlanReviewBannerView: View {
    let request: AgentPlanReviewRequest
    let onApprove: () -> Void
    let onRevise: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.signalGreen)
                Text("\(request.agentName) · \(request.title)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                if let count = request.fileCount, count > 0 {
                    Text("\(count) files")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer()
                Button(action: onRevise) {
                    Text("tools.agent.revise", bundle: .module)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Palette.signalRed)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Palette.signalRed.opacity(0.18), in: Capsule())
                }
                .buttonStyle(.plain)
                Button(action: onApprove) {
                    Text("tools.agent.approve", bundle: .module)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Palette.signalGreen, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            Text(request.markdownSummary)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(3)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Palette.inkRaised)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Palette.signalGreen.opacity(0.42), lineWidth: 0.75)
                )
        )
    }
}

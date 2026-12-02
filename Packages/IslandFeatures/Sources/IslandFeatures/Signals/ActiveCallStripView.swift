import IslandDesign
import SwiftUI

/// Compact live call strip shown inside the expanded island during active Zoom/FaceTime/Teams/Slack/Discord calls,
/// offering instant Mic Mute and Camera Mirror access without switching windows.
struct ActiveCallStripView: View {
    let appName: String
    let isMicMuted: Bool
    let onToggleMic: () -> Void
    let onOpenMirror: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "phone.wave.2.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.signalGreen)

            Text(appName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button(action: onToggleMic) {
                HStack(spacing: 4) {
                    Image(systemName: isMicMuted ? "mic.slash.fill" : "mic.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(isMicMuted ? "call.micMuted" : "call.micLive", bundle: .module)
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    isMicMuted ? Palette.signalRed.opacity(0.24) : Palette.inkPressed,
                    in: Capsule()
                )
                .foregroundStyle(isMicMuted ? Palette.signalRed : Palette.textPrimary)
            }
            .buttonStyle(.plain)

            Button(action: onOpenMirror) {
                HStack(spacing: 4) {
                    Image(systemName: "web.camera")
                        .font(.system(size: 11, weight: .medium))
                    Text("tools.mirror", bundle: .module)
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Palette.inkPressed, in: Capsule())
                .foregroundStyle(Palette.textPrimary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Palette.inkRaised)
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(Palette.signalGreen.opacity(0.32), lineWidth: 0.5)
                )
        )
    }
}

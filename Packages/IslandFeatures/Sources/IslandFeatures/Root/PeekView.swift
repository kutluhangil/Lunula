import IslandCore
import IslandDesign
import SwiftUI

/// F — Peek / Hover preview (340 × 62 pt): 34×34 cover or leading icon on the left, symbol/status in the right wing,
/// and a single-line title + subtitle row along the bottom; empty while only inviting (B).
struct PeekView: View {
    let layout: IslandLayout
    var notchWidth: CGFloat = 188
    let notchHeight: CGFloat
    @Environment(\.nowPlayingActions) private var nowPlayingActions
    @Environment(\.quickTools) private var quickTools
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        if let primary = layout.primary {
            switch primary.content {
            case .nowPlaying(let track):
                nowPlayingPeek(track: track, accent: primary.accent)
            case .timer(let timer):
                genericPeek(
                    leading: { TimerCompactLeading(snapshot: timer) },
                    trailing: { TimerCompactTrailing(snapshot: timer) },
                    title: timer.label ?? "",
                    subtitle: nil)
            case .calendar(let event):
                genericPeek(
                    leading: { CalendarCompactLeading(event: event) },
                    trailing: { CalendarCompactTrailing(event: event) },
                    title: event.title,
                    subtitle: event.location)
            case .custom(let custom):
                genericPeek(
                    leading: { CustomCompactLeading(snapshot: custom, accent: primary.accent) },
                    trailing: { CustomCompactTrailing(snapshot: custom, accent: primary.accent) },
                    title: custom.title,
                    subtitle: custom.subtitle)
            }
        }
    }

    private func nowPlayingPeek(track: NowPlayingSnapshot, accent: RGBAColor?) -> some View {
        let style = quickTools.visualStyle()
        let combinedLabel = track.artist.isEmpty ? track.title : "\(track.title)  ·  \(track.artist)"
        return ZStack(alignment: .topLeading) {
            if style == .boring, !reduceTransparency, contrast != .increased {
                let glowTint = accent.map(Palette.color) ?? Palette.amberGold
                RadialGradient(
                    colors: [
                        glowTint.opacity(0.18),
                        glowTint.opacity(0.06),
                        .clear,
                    ],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: 180
                )
                .allowsHitTesting(false)
            }

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ArtworkImage(snapshot: track, side: 20, radius: 5, morphID: "hero-artwork")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Color.clear.frame(width: notchWidth)
                    if style != .alcove {
                        NowPlayingCompactTrailing(snapshot: track, accent: accent)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    } else {
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, Radii.expandedShoulder + Spacing.compactPadding)
                .frame(height: notchHeight)

                HStack(alignment: .center, spacing: 8) {
                    MarqueeText(text: combinedLabel, font: TypeToken.title.font, centered: true)
                        .foregroundStyle(Palette.textPrimary)
                        .frame(minWidth: 0, maxWidth: .infinity)

                    if style == .alcove {
                        HStack(alignment: .center, spacing: 6) {
                            if let duration = track.duration, duration > 0 {
                                if track.isPlaying {
                                    TimelineView(.periodic(from: .now, by: 1)) { context in
                                        let remaining = max(
                                            0, duration - NowPlayingProgress.position(track, at: context.date))
                                        Text(verbatim: "-\(IslandFormat.countdown(remaining))")
                                            .font(TypeToken.caption.font.monospacedDigit())
                                            .foregroundStyle(Palette.textSecondary)
                                            .lineLimit(1)
                                    }
                                } else {
                                    let remaining = max(0, duration - track.position)
                                    Text(verbatim: "-\(IslandFormat.countdown(remaining))")
                                        .font(TypeToken.caption.font.monospacedDigit())
                                        .foregroundStyle(Palette.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                            peekTransportButton(
                                track.isPlaying ? "pause.fill" : "play.fill",
                                AccessibilityLabels.playPause(isPlaying: track.isPlaying),
                                nowPlayingActions.playPause)
                        }
                        .fixedSize()
                    } else {
                        HStack(alignment: .center, spacing: 4) {
                            if style == .boring {
                                LiveAudioSpectrumLeafView(
                                    isPlaying: track.isPlaying,
                                    accent: accent,
                                    barWidth: 2.5,
                                    height: 12
                                )
                            }
                            HStack(spacing: 2) {
                                peekTransportButton(
                                    "backward.fill", AccessibilityLabels.previous, nowPlayingActions.previous)
                                peekTransportButton(
                                    track.isPlaying ? "pause.fill" : "play.fill",
                                    AccessibilityLabels.playPause(isPlaying: track.isPlaying),
                                    nowPlayingActions.playPause)
                                peekTransportButton("forward.fill", AccessibilityLabels.next, nowPlayingActions.next)
                            }
                        }
                        .fixedSize()
                    }
                }
                .padding(.horizontal, Radii.expandedShoulder + Spacing.compactPadding)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
        }
    }

    private func peekTransportButton(
        _ symbol: String, _ label: LocalizedStringResource, _ action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .frame(width: 22, height: 22)
                .background(Palette.inkPressed, in: Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.textPrimary)
        .accessibilityLabel(Text(label))
    }

    private func genericPeek<Leading: View, Trailing: View>(
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing,
        title: String,
        subtitle: String?
    ) -> some View {
        let combined: String = {
            if let subtitle, !subtitle.isEmpty {
                return title.isEmpty ? subtitle : "\(title)  ·  \(subtitle)"
            }
            return title
        }()
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                leading().frame(maxWidth: .infinity, alignment: .leading)
                Color.clear.frame(width: notchWidth)
                trailing().frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(height: notchHeight)

            if !combined.isEmpty {
                MarqueeText(text: combined, font: TypeToken.title.font, centered: true)
                    .foregroundStyle(Palette.textPrimary)
                    .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
        }
        .padding(.horizontal, Radii.expandedShoulder + Spacing.compactPadding)
    }
}

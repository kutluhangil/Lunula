import IslandCore
import IslandDesign
import SwiftUI

struct NowPlayingExpandedCard: View {
    let snapshot: NowPlayingSnapshot
    let accent: RGBAColor?
    @Environment(\.nowPlayingActions) private var actions
    @Environment(\.quickTools) private var quickTools
    @Environment(\.calendarActions) private var calendarActions
    @State private var showingUpNext = false
    @State private var upNextTracks: [UpNextTrack] = []
    @State private var isLoadingUpNext = false

    init(snapshot: NowPlayingSnapshot, accent: RGBAColor?) {
        self.snapshot = snapshot
        self.accent = accent
    }

    var body: some View {
        let style = quickTools.visualStyle()

        HStack(alignment: .center, spacing: style == .boring ? 10 : 12) {
            ArtworkImage(snapshot: snapshot, side: 64, radius: Radii.artworkLarge, morphID: "hero-artwork")
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        MarqueeText(text: snapshot.title, font: TypeToken.title.font, centered: false)
                            .foregroundStyle(Palette.textPrimary)
                        MarqueeText(text: snapshot.artist, font: TypeToken.body.font, centered: false)
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)

                    if quickTools.liveAudioSpectrumEnabled() || style == .boring {
                        LiveAudioSpectrumLeafView(
                            isPlaying: snapshot.isPlaying,
                            accent: accent,
                            barWidth: 3,
                            height: 18
                        )
                    }
                }
                NowPlayingProgressBar(snapshot: snapshot, accent: accent)
                    .padding(.top, style == .boring ? 4 : 6)
                if let pair = quickTools.activeLyricLines(snapshot)
                    ?? quickTools.activeLyricLine(snapshot).map({ ($0, nil) }),
                    !pair.active.isEmpty
                {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Image(systemName: "music.mic")
                                .font(.system(size: 11, weight: .medium))
                            Text(pair.active)
                                .font(TypeToken.body.font)
                                .foregroundStyle(Palette.textPrimary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        if let next = pair.next, !next.isEmpty {
                            Text(next)
                                .font(TypeToken.caption.font)
                                .foregroundStyle(Palette.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .padding(.leading, 15)
                        }
                    }
                    .padding(.top, 2)
                }
                let sources = actions.availableSources()
                if sources.count > 1 {
                    HStack(spacing: 4) {
                        ForEach(sources, id: \.self) { src in
                            let selected = src == snapshot.source
                            Button {
                                actions.selectSource(src)
                            } label: {
                                Text(Self.sourceLabel(src))
                                    .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(selected ? Palette.inkPressed : Color.clear, in: Capsule())
                                    .foregroundStyle(selected ? Palette.textPrimary : Palette.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                        if snapshot.source == .browser {
                            BrowserPlaybackSpeedControls(actions: actions)
                        }
                    }
                    .padding(.top, 2)
                }
                if style == .boring {
                    boringInlineTransportRow
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if style == .boring {
                boringTodayAgendaCard
            } else {
                trailingTransportColumn(style: style)
            }
        }
        .frame(maxWidth: .infinity)
        .contextMenu {
            if snapshot.source == .music {
                Button(action: actions.toggleFavorite) {
                    Text("nowPlaying.favorite", bundle: .module)
                }
            }
            Button {
                quickTools.setPodcastSkipMode(!quickTools.podcastSkipMode())
            } label: {
                Text("nowPlaying.podcastMode", bundle: .module)
            }
            Button(action: actions.toggleShuffle) {
                Text("nowPlaying.shuffle", bundle: .module)
            }
            Button(action: actions.cycleRepeat) {
                Text("nowPlaying.repeat", bundle: .module)
            }
            Menu {
                ForEach([25, 50, 75, 100], id: \.self) { level in
                    Button("\(level)%") {
                        actions.setVolume(level)
                    }
                }
            } label: {
                Text("nowPlaying.appVolume", bundle: .module)
            }
        }
    }

    private var boringInlineTransportRow: some View {
        let podcast = quickTools.podcastSkipMode()
        return HStack(spacing: 4) {
            HStack(spacing: 2) {
                if snapshot.source == .music {
                    favoriteButton(side: 24)
                    upNextButton(side: 24)
                }
                podcastToggleButton(side: 24, active: podcast)
                control(
                    podcast ? "gobackward.15" : "backward.fill",
                    AccessibilityLabels.previous,
                    side: 28,
                    podcast ? { @MainActor in seekRelative(-15) } : actions.previous)
                playPauseFilledButton(side: 30)
                control(
                    podcast ? "goforward.15" : "forward.fill",
                    AccessibilityLabels.next,
                    side: 28,
                    podcast ? { @MainActor in seekRelative(15) } : actions.next)
                secondaryControl("repeat", "nowPlaying.repeat", side: 24, actions.cycleRepeat)
            }
            if let volume = snapshot.soundVolume {
                Spacer(minLength: 4)
                NowPlayingVolumeSlider(volume: volume, accent: accent)
            }
        }
    }

    private func trailingTransportColumn(style: IslandVisualStyle) -> some View {
        let podcast = quickTools.podcastSkipMode()
        return VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 4) {
                if snapshot.source == .music {
                    favoriteButton(side: 26)
                    upNextButton(side: 26)
                }
                podcastToggleButton(side: 24, active: podcast)
                control(
                    podcast ? "gobackward.15" : "backward.fill",
                    AccessibilityLabels.previous,
                    podcast ? { @MainActor in seekRelative(-15) } : actions.previous)
                if style == .lunula {
                    playPauseFilledButton(side: 32)
                } else {
                    control(
                        snapshot.isPlaying ? "pause.fill" : "play.fill",
                        AccessibilityLabels.playPause(isPlaying: snapshot.isPlaying), actions.playPause)
                }
                control(
                    podcast ? "goforward.15" : "forward.fill",
                    AccessibilityLabels.next,
                    podcast ? { @MainActor in seekRelative(15) } : actions.next)
            }
            if let volume = snapshot.soundVolume {
                NowPlayingVolumeSlider(volume: volume, accent: accent)
            }
        }
    }

    private func seekRelative(_ delta: TimeInterval) {
        let current = snapshot.position(at: Date())
        let target = max(0, current + delta)
        let clamped: TimeInterval
        if let dur = snapshot.duration, dur > 0 {
            clamped = min(dur, target)
        } else {
            clamped = target
        }
        actions.seek(clamped)
    }

    private func podcastToggleButton(side: CGFloat, active: Bool) -> some View {
        Button {
            quickTools.setPodcastSkipMode(!active)
        } label: {
            Text("15s")
                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                .frame(width: side, height: side)
                .background(
                    active ? Palette.amberGold.opacity(0.22) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(active ? Palette.amberGold : Palette.textSecondary)
        .accessibilityLabel(Text("nowPlaying.podcastMode", bundle: .module))
    }

    private func favoriteButton(side: CGFloat) -> some View {
        Button(action: actions.toggleFavorite) {
            Image(systemName: "heart")
                .font(.system(size: 12, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .frame(width: side, height: side)
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.textSecondary)
        .accessibilityLabel(Text("nowPlaying.favorite", bundle: .module))
    }

    private func upNextButton(side: CGFloat) -> some View {
        Button {
            showingUpNext.toggle()
            if showingUpNext {
                isLoadingUpNext = true
                Task { @MainActor in
                    upNextTracks = await actions.upcomingTracks()
                    isLoadingUpNext = false
                }
            }
        } label: {
            Image(systemName: "list.bullet")
                .font(.system(size: 12, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .frame(width: side, height: side)
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(showingUpNext ? Palette.amberGold : Palette.textSecondary)
        .accessibilityLabel(Text("nowPlaying.upNext", bundle: .module))
        .popover(isPresented: $showingUpNext) {
            VStack(alignment: .leading, spacing: 6) {
                Text("nowPlaying.upNext", bundle: .module)
                    .font(TypeToken.caption.font.weight(.semibold))
                    .foregroundStyle(Palette.textPrimary)

                if isLoadingUpNext {
                    ProgressView()
                        .controlSize(.small)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                } else if upNextTracks.isEmpty {
                    Text("nowPlaying.upNext.empty", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textSecondary)
                        .padding(.vertical, 4)
                } else {
                    ForEach(Array(upNextTracks.enumerated()), id: \.element.id) { idx, track in
                        HStack(spacing: 6) {
                            Text("\(idx + 1)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(Palette.amberGold)
                                .frame(width: 14, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(track.title)
                                    .font(TypeToken.caption.font)
                                    .foregroundStyle(Palette.textPrimary)
                                    .lineLimit(1)
                                if !track.artist.isEmpty {
                                    Text(track.artist)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Palette.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }
            .padding(10)
            .frame(width: 224, alignment: .leading)
            .islandPopoverChrome(quickTools.surfaceMaterial())
        }
    }

    private func playPauseFilledButton(side: CGFloat = 32) -> some View {
        Button(action: actions.playPause) {
            Image(systemName: snapshot.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.obsidian)
                .frame(width: side, height: side)
                .background(Palette.textPrimary, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(AccessibilityLabels.playPause(isPlaying: snapshot.isPlaying)))
    }

    private func secondaryControl(
        _ symbol: String, _ key: LocalizedStringKey, side: CGFloat = 26, _ action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .frame(width: side, height: side)
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.textSecondary)
        .accessibilityLabel(Text(key, bundle: .module))
    }

    private var boringTodayAgendaCard: some View {
        let upcoming = calendarActions.upcomingToday()
        let fallback = calendarActions.nextEvent().map { [$0] } ?? []
        let events = Array((upcoming.isEmpty ? fallback : upcoming).prefix(2))

        return VStack(alignment: .leading, spacing: 4) {
            Text("calendar.today", bundle: .module)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.amberGold)
                .lineLimit(1)

            if events.isEmpty {
                Text("calendar.agenda.empty", bundle: .module)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(2)
            } else {
                ForEach(events, id: \.eventID) { event in
                    boringAgendaEventRow(event)
                }
            }
        }
        .padding(8)
        .frame(width: 126, alignment: .leading)
        .islandCard()
    }

    @ViewBuilder
    private func boringAgendaEventRow(_ event: EventSnapshot) -> some View {
        let row = VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Circle()
                    .fill(event.calendarColor.map(Palette.color) ?? Palette.signalOrange)
                    .frame(width: 5, height: 5)
                Text(event.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if event.isAllDay {
                Text("calendar.agenda.allDay", bundle: .module)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            } else {
                Text(event.start, format: .dateTime.hour().minute())
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())

        if let url = event.meetingLink?.url {
            Button {
                calendarActions.join(url)
            } label: {
                row
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(AccessibilityLabels.join))
        } else {
            row
        }
    }

    private func control(
        _ symbol: String, _ label: LocalizedStringResource, side: CGFloat = 32,
        _ action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(TypeToken.title.font)
                .symbolRenderingMode(.hierarchical)
                .frame(width: side, height: side)
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.textPrimary)
        .accessibilityLabel(Text(label))
    }

    private static func sourceLabel(_ source: MediaSourceID) -> String {
        switch source {
        case .music: "Music"
        case .spotify: "Spotify"
        case .browser: "Web"
        }
    }
}

/// Isolates 12.5 Hz `@Observable` spectrum band ticks so parent Now Playing cards never re-evaluate.
struct LiveAudioSpectrumLeafView: View {
    let isPlaying: Bool
    let accent: RGBAColor?
    let barWidth: CGFloat
    let height: CGFloat
    @Environment(\.quickTools) private var quickTools

    var body: some View {
        AudioSpectrumBarsView(
            levels: quickTools.audioSpectrumBands(),
            isPlaying: isPlaying,
            accent: accent,
            barWidth: barWidth,
            height: height
        )
    }
}

private struct BrowserPlaybackSpeedControls: View {
    let actions: NowPlayingActions
    private static let speeds: [Double] = [1.0, 1.25, 1.5, 2.0]
    @State private var speedIndex = 0

    var body: some View {
        HStack(spacing: 3) {
            Button {
                actions.skipBy(-10)
            } label: {
                Image(systemName: "gobackward.10")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(width: 20, height: 18)
                    .background(Palette.inkPressed, in: Capsule())
            }
            .buttonStyle(.plain)
            .help(String(localized: "nowPlaying.browser.skipBack", bundle: .module))

            Button {
                speedIndex = (speedIndex + 1) % Self.speeds.count
                actions.setPlaybackRate(Self.speeds[speedIndex])
            } label: {
                let speed = Self.speeds[speedIndex]
                Text(speed == floor(speed) ? "\(Int(speed))×" : String(format: "%.2g×", speed))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(speedIndex == 0 ? Palette.textSecondary : Palette.amberGold)
                    .padding(.horizontal, 6)
                    .frame(height: 18)
                    .background(Palette.inkPressed, in: Capsule())
            }
            .buttonStyle(.plain)
            .help(String(localized: "nowPlaying.browser.speed", bundle: .module))

            Button {
                actions.skipBy(10)
            } label: {
                Image(systemName: "goforward.10")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(width: 20, height: 18)
                    .background(Palette.inkPressed, in: Capsule())
            }
            .buttonStyle(.plain)
            .help(String(localized: "nowPlaying.browser.skipForward", bundle: .module))
        }
    }
}

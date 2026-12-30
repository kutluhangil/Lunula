import AppKit
import IslandCore
import SwiftUI

/// Playback commands and artwork lookup injected by the App; no-ops by default (previews, tests).
public struct NowPlayingActions {
    public var playPause: @MainActor () -> Void = {}
    public var next: @MainActor () -> Void = {}
    public var previous: @MainActor () -> Void = {}
    public var seek: @MainActor (TimeInterval) -> Void = { _ in }
    public var toggleShuffle: @MainActor () -> Void = {}
    public var cycleRepeat: @MainActor () -> Void = {}
    public var toggleFavorite: @MainActor () -> Void = {}
    public var setVolume: @MainActor (Int) -> Void = { _ in }
    public var artwork: @MainActor (String) -> NSImage? = { _ in nil }
    /// Scrubbing ticks (every 10 s boundary).
    public var haptic: @MainActor (HapticKind) -> Void = { _ in }
    /// "Allow" on the permission card: the only path to the system Automation prompt.
    public var requestConsent: @MainActor (MediaSourceID) -> Void = { _ in }
    public var availableSources: @MainActor () -> [MediaSourceID] = { [] }
    public var selectSource: @MainActor (MediaSourceID) -> Void = { _ in }
    public var upcomingTracks: @MainActor () async -> [UpNextTrack] = { [] }
    public var setPlaybackRate: @MainActor (Double) -> Void = { _ in }
    public var skipBy: @MainActor (TimeInterval) -> Void = { _ in }

    public init(
        playPause: @escaping @MainActor () -> Void, next: @escaping @MainActor () -> Void,
        previous: @escaping @MainActor () -> Void, seek: @escaping @MainActor (TimeInterval) -> Void,
        toggleShuffle: @escaping @MainActor () -> Void = {},
        cycleRepeat: @escaping @MainActor () -> Void = {},
        toggleFavorite: @escaping @MainActor () -> Void = {},
        setVolume: @escaping @MainActor (Int) -> Void = { _ in },
        artwork: @escaping @MainActor (String) -> NSImage?, haptic: @escaping @MainActor (HapticKind) -> Void,
        requestConsent: @escaping @MainActor (MediaSourceID) -> Void,
        availableSources: @escaping @MainActor () -> [MediaSourceID] = { [] },
        selectSource: @escaping @MainActor (MediaSourceID) -> Void = { _ in },
        upcomingTracks: @escaping @MainActor () async -> [UpNextTrack] = { [] },
        setPlaybackRate: @escaping @MainActor (Double) -> Void = { _ in },
        skipBy: @escaping @MainActor (TimeInterval) -> Void = { _ in }
    ) {
        self.requestConsent = requestConsent
        self.playPause = playPause
        self.next = next
        self.previous = previous
        self.seek = seek
        self.toggleShuffle = toggleShuffle
        self.cycleRepeat = cycleRepeat
        self.toggleFavorite = toggleFavorite
        self.setVolume = setVolume
        self.artwork = artwork
        self.haptic = haptic
        self.availableSources = availableSources
        self.selectSource = selectSource
        self.upcomingTracks = upcomingTracks
        self.setPlaybackRate = setPlaybackRate
        self.skipBy = skipBy
    }

    init() {}
}

extension EnvironmentValues {
    @Entry public var nowPlayingActions = NowPlayingActions()
}

enum NowPlayingProgress {
    static func fraction(position: TimeInterval, duration: TimeInterval?) -> Double {
        guard let duration, duration > 0 else { return 0 }
        return min(max(position / duration, 0), 1)
    }

    /// Position extrapolated from the last scripted read while playing.
    static func position(_ s: NowPlayingSnapshot, at now: Date) -> TimeInterval {
        s.position + (s.isPlaying ? max(0, now.timeIntervalSince(s.positionTimestamp)) : 0)
    }
}

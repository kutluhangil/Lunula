import Foundation

public enum HomeCard: Hashable, Sendable {
    case permission(MediaSourceID)
    case nowPlaying, meeting, timer, weather, nextEvent, timerQuickStart, calendarAccess
    case aiBurnrate, worldClock
}

public struct HomeInputs: Equatable, Sendable {
    public var pendingPermission: MediaSourceID?
    public var hasNowPlaying: Bool
    public var hasImminentMeeting: Bool
    public var hasRunningTimer: Bool
    public var hasWeather: Bool
    public var hasUpcomingEvent: Bool
    public var calendarAccessUndetermined: Bool
    public var hasAIBurnrate: Bool
    public var hasWorldClock: Bool
    public var enabledCards: Set<HomeCardKind>
    public var cardOrder: [HomeCardKind]

    public init(
        pendingPermission: MediaSourceID?, hasNowPlaying: Bool, hasImminentMeeting: Bool, hasRunningTimer: Bool,
        hasWeather: Bool, hasUpcomingEvent: Bool, calendarAccessUndetermined: Bool,
        hasAIBurnrate: Bool = false, hasWorldClock: Bool = false,
        enabledCards: Set<HomeCardKind> = HomeCardKind.defaultEnabled,
        cardOrder: [HomeCardKind] = HomeCardKind.defaultOrder
    ) {
        self.pendingPermission = pendingPermission
        self.hasNowPlaying = hasNowPlaying
        self.hasImminentMeeting = hasImminentMeeting
        self.hasRunningTimer = hasRunningTimer
        self.hasWeather = hasWeather
        self.hasUpcomingEvent = hasUpcomingEvent
        self.calendarAccessUndetermined = calendarAccessUndetermined
        self.hasAIBurnrate = hasAIBurnrate
        self.hasWorldClock = hasWorldClock
        self.enabledCards = enabledCards
        self.cardOrder = HomeCardKind.normalizedOrder(cardOrder)
    }
}

/// Expanded home layout (spec §6.7): one hero card plus at most two tiles, honoring user card visibility & order.
public enum HomeComposer {
    public static func compose(_ i: HomeInputs) -> (hero: HomeCard?, tiles: [HomeCard]) {
        let hero: HomeCard? =
            if let source = i.pendingPermission {
                .permission(source)
            } else if i.hasNowPlaying && i.enabledCards.contains(.nowPlaying) {
                .nowPlaying
            } else if i.hasImminentMeeting && i.enabledCards.contains(.calendar) {
                .meeting
            } else if i.hasRunningTimer && i.enabledCards.contains(.timer) {
                .timer
            } else if i.hasWeather && i.enabledCards.contains(.weather) {
                .weather
            } else {
                nil
            }

        var tiles: [HomeCard] = []
        let ordered = HomeCardKind.normalizedOrder(i.cardOrder)
        for kind in ordered where i.enabledCards.contains(kind) {
            switch kind {
            case .weather:
                if i.hasWeather { tiles.append(.weather) }
            case .calendar:
                if i.hasUpcomingEvent {
                    tiles.append(.nextEvent)
                } else if i.calendarAccessUndetermined {
                    tiles.append(.calendarAccess)
                }
            case .timer:
                if !i.hasRunningTimer { tiles.append(.timerQuickStart) }
            case .aiBurnrate:
                if i.hasAIBurnrate { tiles.append(.aiBurnrate) }
            case .worldClock:
                if i.hasWorldClock { tiles.append(.worldClock) }
            case .nowPlaying:
                break
            }
        }
        return (hero, Array(tiles.filter { $0 != hero }.prefix(2)))
    }
}

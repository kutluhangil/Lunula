import IslandCore
import IslandDesign
import SwiftUI

/// Same pattern as ActivityContentView: one switch, generic fallback until feature tasks bind their cards.
struct HomeCardView: View {
    let card: HomeCard

    init(card: HomeCard) { self.card = card }

    @Environment(\.islandLayout) private var layout
    @Environment(\.nowPlayingActions) private var nowPlaying
    @Environment(\.calendarActions) private var calendar
    @Environment(\.weatherInfo) private var weather
    @Environment(\.quickTools) private var quickTools

    var body: some View {
        switch card {
        case .timerQuickStart:
            TimerQuickStartTile()
        case .weather:
            if let current = weather.current() {
                WeatherTileView(snapshot: current.snapshot, units: current.units)
            } else {
                fallbackCard
            }
        case .calendarAccess:
            CalendarAccessTile()
        case .meeting:
            if let activity = layout.primaryCalendarActivity, case .calendar(let event) = activity.content {
                CalendarExpandedCard(event: event)
            } else if let event = calendar.nextEvent() {
                CalendarExpandedCard(event: event)
            } else {
                fallbackCard
            }
        case .nextEvent:
            if let event = calendar.nextEvent() { NextEventTile(event: event) } else { fallbackCard }
        case .permission(let source):
            PermissionCard(source: source) { nowPlaying.requestConsent(source) }
        case .nowPlaying:
            if let activity = layout.activity("nowPlaying"), case .nowPlaying(let track) = activity.content {
                NowPlayingExpandedCard(snapshot: track, accent: activity.accent)
            } else {
                fallbackCard
            }
        case .timer:
            if case .timer(let snapshot)? = layout.activity(TimerSnapshot.activityID)?.content {
                TimerExpandedCard(snapshot: snapshot)
            } else {
                fallbackCard
            }
        case .aiBurnrate:
            aiBurnrateTile
        case .worldClock:
            worldClockTile
        }
    }

    private var aiBurnrateTile: some View {
        let summary = quickTools.aiBurnSummary(nil, .today)
        let currency = quickTools.aiCurrency()
        let rates = quickTools.aiExchangeRates()
        let activeCount = quickTools.activeAgentSessions().count
        let costText = currency.format(usd: summary.costUSD, rates: rates, compact: true)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.amberGold)
                Text(verbatim: activeCount > 0 ? "AI ×\(activeCount)" : "Burnrate")
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.textSecondary)
                Spacer(minLength: 2)
                if let w5 = summary.fiveHourWindow {
                    Text(verbatim: "5h \(w5.usedPercent)%")
                        .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(w5.usedPercent >= 80 ? Palette.amberGold : Palette.signalGreen)
                }
            }
            Text(verbatim: costText)
                .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .islandCard()
    }

    private var worldClockTile: some View {
        let readings = Array(quickTools.worldClocks().prefix(2))
        return VStack(alignment: .leading, spacing: 3) {
            if readings.isEmpty {
                fallbackCard
            } else {
                ForEach(readings) { reading in
                    HStack(spacing: 6) {
                        Text(reading.city.name)
                            .font(TypeToken.caption.font)
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(verbatim: reading.timeText)
                            .font(TypeToken.caption.font.monospacedDigit())
                            .foregroundStyle(Palette.textPrimary)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .islandCard()
    }

    private var fallbackCard: some View {
        let (symbol, title) = Self.fallback(card)
        return
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: symbol).font(TypeToken.title.font)
                Text(title, bundle: .module).font(TypeToken.caption.font).foregroundStyle(Palette.textSecondary)
            }
            .foregroundStyle(Palette.textPrimary)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(12)
            .islandCard()
    }

    static func fallback(_ card: HomeCard) -> (String, LocalizedStringKey) {
        switch card {
        case .permission: ("lock.open", "home.card.permission")
        case .nowPlaying: ("music.note", "home.card.nowPlaying")
        case .meeting: ("video", "home.card.meeting")
        case .timer: ("timer", "home.card.timer")
        case .weather: ("cloud.sun", "home.card.weather")
        case .nextEvent: ("calendar", "home.card.nextEvent")
        case .timerQuickStart: ("timer", "home.card.timerQuickStart")
        case .calendarAccess: ("calendar.badge.plus", "home.card.calendarAccess")
        case .aiBurnrate: ("flame.fill", "home.card.aiBurnrate")
        case .worldClock: ("globe", "home.card.worldClock")
        }
    }
}

extension EnvironmentValues {
    /// The current island layout, for home cards that show a live activity (timer, music).
    @Entry var islandLayout = IslandLayout.empty
}

extension IslandLayout {
    func activity(_ id: ActivityID) -> Activity? { ([primary].compactMap { $0 } + detached).first { $0.id == id } }

    var primaryCalendarActivity: Activity? {
        ([primary].compactMap { $0 } + detached).first { $0.kind == .calendar }
    }
}

extension TimerSnapshot {
    static let activityID: ActivityID = "timer"
}

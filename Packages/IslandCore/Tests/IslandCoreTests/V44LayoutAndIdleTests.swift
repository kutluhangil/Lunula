import Foundation
import Testing

@testable import IslandCore

@Suite("v4.4 Home Cards, External Idle & Sound Pack")
struct V44LayoutAndIdleTests {
    @Test func homeComposerHonorsDisabledCardsAndCustomOrder() {
        var inputs = HomeInputs(
            pendingPermission: nil,
            hasNowPlaying: true,
            hasImminentMeeting: false,
            hasRunningTimer: false,
            hasWeather: true,
            hasUpcomingEvent: true,
            calendarAccessUndetermined: false,
            hasAIBurnrate: true,
            hasWorldClock: true,
            enabledCards: [.nowPlaying, .aiBurnrate, .worldClock, .weather],
            cardOrder: [.worldClock, .aiBurnrate, .weather, .calendar, .timer, .nowPlaying]
        )

        let first = HomeComposer.compose(inputs)
        #expect(first.hero == .nowPlaying)
        #expect(first.tiles == [.worldClock, .aiBurnrate])

        // Disabling nowPlaying falls back to next enabled hero (weather)
        inputs.enabledCards.remove(.nowPlaying)
        let second = HomeComposer.compose(inputs)
        #expect(second.hero == .weather)
        #expect(second.tiles == [.worldClock, .aiBurnrate])
    }

    @Test func islandSettingsDecodesLegacyPayloadWithSafeV44Defaults() throws {
        let legacyJSON = #"{"agentSoundCuesEnabled": false, "expandedWidth": 560}"#
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: Data(legacyJSON.utf8))
        #expect(decoded.enabledHomeCards == HomeCardKind.defaultEnabled)
        #expect(decoded.homeCardOrder == HomeCardKind.defaultOrder)
        #expect(decoded.externalIdleStyle == .hidden)
        #expect(decoded.agentSoundPack == .off)

        var custom = IslandSettings.default
        custom.externalIdleStyle = .quotaRing
        custom.agentSoundPack = .retro8Bit
        custom.enabledHomeCards = [.nowPlaying, .aiBurnrate]
        custom.homeCardOrder = [.aiBurnrate, .worldClock]
        let roundTripped = try JSONDecoder().decode(IslandSettings.self, from: JSONEncoder().encode(custom))
        #expect(roundTripped.externalIdleStyle == .quotaRing)
        #expect(roundTripped.agentSoundPack == .retro8Bit)
        #expect(roundTripped.orderedEnabledHomeCards == [.aiBurnrate, .nowPlaying])
    }
}

import Foundation
import Testing

@testable import IslandCore

@Suite struct DragShakeAndTimingTests {
    @Test func dragShakeTriggersOnRapidReversalsAndIgnoresLinearDrag() {
        var linear = DragShakeDetector()
        for step in 0...10 {
            let triggered = linear.feed(x: Double(step * 30), y: 200, timestamp: Double(step) * 0.03)
            #expect(triggered == false)
        }

        var shaker = DragShakeDetector(minSegmentDistance: 20, windowSeconds: 0.55, requiredReversals: 3)
        #expect(shaker.feed(x: 100, y: 200, timestamp: 1.00) == false)
        #expect(shaker.feed(x: 140, y: 200, timestamp: 1.08) == false)  // initial direction +1
        #expect(shaker.feed(x: 90, y: 200, timestamp: 1.16) == false)  // reversal 1 (-1)
        #expect(shaker.feed(x: 145, y: 200, timestamp: 1.24) == false)  // reversal 2 (+1)
        #expect(shaker.feed(x: 95, y: 200, timestamp: 1.32) == true)  // reversal 3 (-1) -> triggered
        // Latches true until reset.
        #expect(shaker.feed(x: 96, y: 200, timestamp: 2.00) == true)
        shaker.reset()
        #expect(shaker.isTriggered == false)
    }

    @Test func customDwellAndExitGracePropagateThroughSettingsAndReducer() throws {
        var settings = IslandSettings.default
        settings.floatingBasketTrigger = .shake
        settings.hoverDwellMs = 200
        settings.exitGraceMs = 450
        settings.compactIconTabs = true

        let encoded = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: encoded)
        #expect(decoded.floatingBasketTrigger == .shake)
        #expect(decoded.hoverDwellMs == 200)
        #expect(decoded.exitGraceMs == 450)
        #expect(decoded.compactIconTabs == true)
        #expect(decoded.islandOptions.dwellDuration == 0.2)
        #expect(decoded.islandOptions.exitGraceDuration == 0.45)

        var state = IslandState()
        state.options = decoded.islandOptions
        let enterTx = IslandReducer.reduce(state, .pointerEnteredHotZone)
        #expect(enterTx.effects == [.schedule(.dwell, after: 0.2)])

        var peekState = enterTx.state
        peekState.phase = .peek
        let exitTx = IslandReducer.reduce(peekState, .pointerExitedIsland)
        #expect(exitTx.effects == [.schedule(.exitGrace, after: 0.45)])
    }
}

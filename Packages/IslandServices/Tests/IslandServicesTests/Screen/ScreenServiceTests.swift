import AppKit
import IslandCore
import IslandCoreTestSupport
import Testing

@testable import IslandServices

@MainActor @Suite struct ScreenServiceTests {
    func collect(
        _ s: ScreenService,
        expectedCount: Int? = nil,
        for ms: Int,
        trigger: @escaping @MainActor () async -> Void
    ) async -> [[ScreenDescriptor]] {
        var out: [[ScreenDescriptor]] = []
        // Subscribe before posting notifications so a fast notification cannot fire before subscription.
        let stream = s.updates()
        let task = Task { @MainActor in
            for await v in stream {
                out.append(v)
            }
        }
        await Task.yield()
        await trigger()
        let deadline = ContinuousClock.now + .milliseconds(ms)
        while ContinuousClock.now < deadline {
            if let expectedCount, out.count >= expectedCount { break }
            try? await Task.sleep(for: .milliseconds(15))
        }
        await Task.yield()
        task.cancel()
        _ = await task.value
        return out
    }
    @Test func descriptorChangeIsDebounced() async {  // Review Focus #1
        let c = NotificationCenter()
        let w = NotificationCenter()
        let s = ScreenService(center: c, workspaceCenter: w, debounce: .milliseconds(150), provider: { [.mbp14] })
        let collected = await collect(s, for: 600) {
            for _ in 0..<3 {
                c.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
        #expect(collected.count == 1)
    }
    @Test func geometryRecomputedOnScreenChange() async {  // Review Focus #1
        let c = NotificationCenter()
        let screens = ScreenBox([.mbp14])
        let s = ScreenService(
            center: c, workspaceCenter: NotificationCenter(), debounce: .milliseconds(20), provider: { screens.value })
        screens.value = [.mbp14, .external]
        let collected = await collect(s, expectedCount: 1, for: 2000) {
            c.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        }
        #expect(collected.last?.count == 2)
    }
    @Test func wakeTriggersRecompute() async {
        let w = NotificationCenter()
        let s = ScreenService(
            center: NotificationCenter(), workspaceCenter: w, debounce: .milliseconds(20), provider: { [.mbp14] })
        let collected = await collect(s, expectedCount: 1, for: 2000) {
            w.post(name: NSWorkspace.didWakeNotification, object: nil)
        }
        #expect(collected.count == 1)
    }
    @Test func updatesAfterStopFinishesImmediately() async {
        let s = ScreenService(
            center: NotificationCenter(), workspaceCenter: NotificationCenter(), provider: { [.mbp14] })
        s.stop()
        var count = 0
        for await _ in s.updates() { count += 1 }
        #expect(count == 0)
    }
    @Test(.enabled(if: !NSScreen.screens.isEmpty)) func liveScreensMapsEveryScreen() {
        #expect(ScreenService.liveScreens().count == NSScreen.screens.count)
    }
}

@MainActor private final class ScreenBox {
    var value: [ScreenDescriptor]
    init(_ value: [ScreenDescriptor]) { self.value = value }
}

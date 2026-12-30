import Foundation
import IslandCore
import IslandCoreTestSupport
import Testing

@testable import IslandServices

@MainActor @Suite struct NowPlayingCoordinatorTests {
    let time = ManualTime()
    let center = NotificationCenter()

    func make(_ sources: [NowPlayingSource], permissions: FakePermissions = FakePermissions()) -> NowPlayingCoordinator
    {
        NowPlayingCoordinator(
            sources: sources, center: center, time: time, accents: FakeAccents(), permissions: permissions)
    }

    @Test func mostRecentlyChangedSourceWins() async {
        let music = FakeSource(.music, playing: true)
        let spotify = FakeSource(.spotify, playing: false)
        let c = make([music, spotify])
        c.start()
        await waitUntil { c.snapshot?.source == .music }
        spotify.state = .playing
        center.post(name: spotify.notificationName, object: nil)
        await waitUntil { c.snapshot?.source == .spotify }
        #expect(c.snapshot?.source == .spotify)
    }

    @Test func pausedSourceExpiresAfter10Minutes() async {
        let music = FakeSource(.music, playing: false)
        let c = make([music])
        c.start()
        await waitUntil { c.activities.first?.expiresAt != nil }
        #expect(c.activities.first?.expiresAt == time.now.addingTimeInterval(600))
    }

    @Test func trackChangeRaisesAlertOnce() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        var alerts = 0
        c.onAlert = { _ in alerts += 1 }
        c.start()
        await waitUntil { c.snapshot?.trackID == "1" }
        music.trackID = "2"
        center.post(name: music.notificationName, object: nil)
        await waitUntil { alerts == 1 }
        center.post(name: music.notificationName, object: nil)
        await settle()
        #expect(alerts == 1)
    }

    @Test func verificationQueriesOnlyWhileExpanded() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        c.start()
        await waitUntil { music.queryCount > 0 }
        let base = music.queryCount
        time.advance(by: 30)
        await settle()
        #expect(music.queryCount == base)
        c.setExpanded(true)
        time.advance(by: 10)
        await waitUntil { music.queryCount == base + 1 }
        #expect(music.queryCount == base + 1)
    }

    @Test func commandsRoutedToActiveSource() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        c.start()
        await waitUntil { c.snapshot?.source == .music }
        await c.perform(.next)
        #expect(music.commands == [.next])
    }

    @Test func selectSourceSwitchesBetweenMusicAndBrowserSnapshots() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        c.start()
        await waitUntil { c.availableSources.contains(.music) }
        c.updateBrowserMedia(BrowserMediaUpdate(title: "Lo-Fi Radio", artist: "YouTube", isPlaying: true))
        #expect(c.availableSources.contains(.music))
        #expect(c.availableSources.contains(.browser))
        #expect(c.snapshot?.source == .browser)

        c.selectSource(.music)
        #expect(c.snapshot?.source == .music)

        c.selectSource(.browser)
        #expect(c.snapshot?.source == .browser)
    }

    @Test func notificationPayloadIsOnlyATrigger() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        c.start()
        await waitUntil { c.snapshot != nil }
        center.post(name: music.notificationName, object: nil, userInfo: ["Name": "SAHTE"])
        await settle()
        #expect(c.snapshot?.title == music.title)
    }

    @Test func consentNeededSkipsScriptAndAlertsOncePerSession() async {
        let music = FakeSource(.music, playing: true)
        let perms = FakePermissions([.music: .needsConsent])
        let c = make([music], permissions: perms)
        var kinds: [AlertKind] = []
        c.onAlert = { kinds.append($0.kind) }
        c.start()
        await waitUntil { c.pendingConsent == .music }
        center.post(name: music.notificationName, object: nil)
        await settle()
        #expect(music.queryCount == 0 && kinds == [.permissionNeeded] && c.pendingConsent == .music)
    }

    @Test func browserMediaUpdatesAndClearsWithoutAutomationPermission() {
        let perms = FakePermissions([.music: .notRunning])
        let c = make([], permissions: perms)
        c.updateBrowserMedia(
            BrowserMediaUpdate(
                title: "YouTube Video", artist: "Channel", album: nil, isPlaying: true, duration: 300, position: 12))
        #expect(c.snapshot?.source == .browser)
        #expect(c.snapshot?.title == "YouTube Video" && c.snapshot?.isPlaying == true)
        #expect(c.activities.count == 1)

        c.updateBrowserMedia(nil)
        #expect(c.snapshot == nil && c.activities.isEmpty)
    }

    @Test func browserPlaybackCommandsForwardToCallbackAndUpdateOptimisticState() async {
        let c = make([], permissions: FakePermissions([.music: .notRunning]))
        var forwarded: [PlaybackCommand] = []
        c.onBrowserCommand = { forwarded.append($0) }

        c.updateBrowserMedia(
            BrowserMediaUpdate(
                title: "Synthwave Mix", artist: "YouTube", album: nil, isPlaying: true, duration: 300, position: 10))
        await c.perform(.playPause)
        #expect(forwarded == [.playPause])
        #expect(c.snapshot?.isPlaying == false)

        await c.perform(.seek(75))
        #expect(forwarded == [.playPause, .seek(75)])
        #expect(c.snapshot?.position == 75)
    }

    @Test func hidesActivitiesWhileActivePlayerAppIsFrontmostAndParsesUpNextQueue() async {
        let music = FakeSource(.music, playing: true)
        let c = make([music])
        c.start()
        await waitUntil { c.activities.count == 1 }

        c.setHideWhenPlayerFrontmost(true)
        c.setFrontmostBundleID(music.bundleID)
        #expect(c.isHiddenBecausePlayerFrontmost == true)
        #expect(c.activities.isEmpty)

        c.setFrontmostBundleID("com.apple.dt.Xcode")
        #expect(c.isHiddenBecausePlayerFrontmost == false)
        #expect(c.activities.count == 1)

        let rawQueue = ScriptValue.list([
            .text("id-101\tMidnight City\tM83"),
            .text("id-102\tStarboy\tThe Weeknd"),
        ])
        let parsed = MusicScriptParser.parseUpNext(rawQueue)
        #expect(
            parsed == [
                UpNextTrack(id: "id-101", title: "Midnight City", artist: "M83"),
                UpNextTrack(id: "id-102", title: "Starboy", artist: "The Weeknd"),
            ])
    }
}

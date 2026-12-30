import AppKit
import IslandCore
import Observation

/// Event-driven Now Playing: player notifications only trigger a scripted re-read (payloads are never trusted);
/// the most recently started source wins; no polling except a 10 s check while the island is expanded.
@MainActor @Observable public final class NowPlayingCoordinator: ActivityProviding, AlertProviding {
    public static let activityID: ActivityID = "nowPlaying"
    static let pausedLifetime: TimeInterval = 600
    static let verificationInterval: TimeInterval = 10

    @ObservationIgnored private let sources: [NowPlayingSource]
    @ObservationIgnored private let center: NotificationCenter
    @ObservationIgnored private let time: IslandTime
    @ObservationIgnored private let accents: ArtworkAccentProviding
    @ObservationIgnored private let permissionChecker: AutomationPermissionChecking
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var latest: [MediaSourceID: NowPlayingSnapshot] = [:]
    @ObservationIgnored private var browserArtworkURL: URL?
    @ObservationIgnored private var activeID: MediaSourceID?
    @ObservationIgnored private var pausedSince: Date?
    @ObservationIgnored private var consentAlerted: Set<MediaSourceID> = []
    @ObservationIgnored private var verification: ScheduledToken?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var isExpanded = false
    @ObservationIgnored private var hideWhenPlayerFrontmost = false
    @ObservationIgnored private var frontmostBundleID: String?
    @ObservationIgnored public var onActivitiesChange: (@MainActor () -> Void)?
    @ObservationIgnored public var onAlert: (@MainActor (TransientAlert) -> Void)?
    @ObservationIgnored public var onBrowserCommand: (@MainActor (PlaybackCommand) -> Void)?

    public private(set) var snapshot: NowPlayingSnapshot?
    public private(set) var accent: RGBAColor?
    /// Raw artwork of the current track, fetched once per track (the accent is computed from the same bytes).
    public private(set) var artwork: (key: String, data: Data)?
    public private(set) var permissions: [MediaSourceID: AutomationPermission] = [:]
    public private(set) var pendingConsent: MediaSourceID?

    /// Ordered list of media sources currently reporting a live or paused track.
    public var availableSources: [MediaSourceID] {
        [MediaSourceID.music, .spotify, .browser].filter { latest[$0] != nil }
    }

    /// Explicitly switches the active media controller to another running source.
    public func selectSource(_ id: MediaSourceID) {
        guard let target = latest[id], activeID != id else { return }
        activeID = id
        snapshot = target
        accent = nil
        artwork = nil
        if let key = target.artworkKey {
            if let source = activeSource, source.id == id {
                loadAccent(for: key) { await source.artwork(for: target.trackID) }
            } else if id == .browser, let artworkURL = browserArtworkURL {
                loadAccent(for: key) { await Self.fetchArtwork(from: artworkURL) }
            }
        }
        onActivitiesChange?()
    }

    public init(
        sources: [NowPlayingSource], center: NotificationCenter = DistributedNotificationCenter.default(),
        time: IslandTime, accents: ArtworkAccentProviding, permissions: AutomationPermissionChecking
    ) {
        self.sources = sources
        self.center = center
        self.time = time
        self.accents = accents
        permissionChecker = permissions
    }

    public var isHiddenBecausePlayerFrontmost: Bool {
        guard hideWhenPlayerFrontmost,
            let frontmost = frontmostBundleID,
            let active = activeSource
        else { return false }
        return active.bundleID.caseInsensitiveCompare(frontmost) == .orderedSame
    }

    public func setHideWhenPlayerFrontmost(_ hide: Bool) {
        guard hideWhenPlayerFrontmost != hide else { return }
        let wasHidden = isHiddenBecausePlayerFrontmost
        hideWhenPlayerFrontmost = hide
        if wasHidden != isHiddenBecausePlayerFrontmost {
            onActivitiesChange?()
        }
    }

    public func setFrontmostBundleID(_ bundleID: String?) {
        guard frontmostBundleID != bundleID else { return }
        let wasHidden = isHiddenBecausePlayerFrontmost
        frontmostBundleID = bundleID
        if wasHidden != isHiddenBecausePlayerFrontmost {
            onActivitiesChange?()
        }
    }

    public func upcomingTracks() async -> [UpNextTrack] {
        guard let source = activeSource, permissions[source.id] == .granted else { return [] }
        return await source.upcomingTracks()
    }

    public var activities: [Activity] {
        guard let snapshot, !isHiddenBecausePlayerFrontmost else { return [] }
        let content = ActivityContent.nowPlaying(snapshot)
        return [
            Activity(
                id: Self.activityID, priority: ActivityPriorityRules.priority(for: content, now: time.now),
                startedAt: snapshot.positionTimestamp, updatedAt: snapshot.positionTimestamp,
                expiresAt: snapshot.isPlaying ? nil : pausedSince?.addingTimeInterval(Self.pausedLifetime),
                content: content, accent: accent)
        ]
    }

    public func start() {
        guard observers.isEmpty else { return }
        for source in sources {
            // Observe by name: unnamed distributed observation does not work in the sandbox.
            observers.append(
                center.addObserver(forName: source.notificationName, object: nil, queue: nil) { [weak self] _ in
                    Task { @MainActor [weak self] in await self?.refresh(source, triggeredByPlayer: true) }
                })
            Task { await refresh(source, triggeredByPlayer: false) }
        }
    }

    public func stop() {
        for observer in observers { center.removeObserver(observer) }
        observers = []
        verification?.cancel()
        verification = nil
        artworkTask?.cancel()
        artworkTask = nil
    }

    public func perform(_ command: PlaybackCommand) async {
        if activeID == .browser {
            onBrowserCommand?(command)
            if var current = latest[.browser] {
                switch command {
                case .playPause:
                    let currentPos = current.position(at: time.now)
                    current.position = currentPos
                    current.positionTimestamp = time.now
                    current.isPlaying.toggle()
                    latest[.browser] = current
                    snapshot = current
                    pausedSince = current.isPlaying ? nil : time.now
                    onActivitiesChange?()
                case .seek(let seconds):
                    current.position = max(0, seconds)
                    current.positionTimestamp = time.now
                    latest[.browser] = current
                    snapshot = current
                    onActivitiesChange?()
                default:
                    break
                }
            }
            return
        }
        guard let source = activeSource else { return }
        await source.perform(command)
        await refresh(source, triggeredByPlayer: false)
    }

    public func setExpanded(_ expanded: Bool) {
        isExpanded = expanded
        verification?.cancel()
        verification = nil
        if expanded { scheduleVerification() }
    }

    public func requestConsent(for id: MediaSourceID) async {
        guard let source = sources.first(where: { $0.id == id }) else { return }
        let result = await permissionChecker.requestConsent(for: source.bundleID)
        permissions[id] = result
        if result == .granted {
            if pendingConsent == id { pendingConsent = nil }
            await refresh(source, triggeredByPlayer: false)
        }
    }

    /// Updates or clears browser-sourced media (YouTube, YouTube Music, SoundCloud, etc.) pushed via `lunula://media/*`.
    public func updateBrowserMedia(_ update: BrowserMediaUpdate?) {
        guard let update else {
            browserArtworkURL = nil
            applySnapshot(nil, for: .browser, artworkFetcher: nil)
            return
        }
        let trackID = "browser:\(update.title)|\(update.artist)"
        let artworkURL = update.artworkURL
        browserArtworkURL = artworkURL
        let snap = NowPlayingSnapshot(
            source: .browser, trackID: trackID, title: update.title, artist: update.artist, album: update.album,
            artworkKey: artworkURL.map { "browser:\($0.absoluteString)" }, duration: update.duration,
            position: update.position, positionTimestamp: time.now, isPlaying: update.isPlaying)
        let fetcher: (@Sendable () async -> Data?)?
        if let artworkURL {
            fetcher = { await Self.fetchArtwork(from: artworkURL) }
        } else {
            fetcher = nil
        }
        applySnapshot(snap, for: .browser, artworkFetcher: fetcher)
    }

    private nonisolated static let artworkSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 5
        config.timeoutIntervalForResource = 8
        config.httpCookieAcceptPolicy = .never
        config.httpShouldSetCookies = false
        return URLSession(configuration: config, delegate: HTTPSOnlyRedirectDelegate.shared, delegateQueue: nil)
    }()

    private nonisolated static func fetchArtwork(from url: URL) async -> Data? {
        guard url.scheme?.lowercased() == "https", let host = url.host, !host.isEmpty else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        guard let (data, response) = try? await artworkSession.data(for: request),
            let http = response as? HTTPURLResponse,
            http.statusCode == 200,
            http.url?.scheme?.lowercased() == "https",
            http.mimeType?.lowercased().hasPrefix("image/") ?? false,
            data.count <= 2 * 1024 * 1024
        else { return nil }
        return data
    }

    // MARK: - Private

    private var activeSource: NowPlayingSource? { sources.first { $0.id == activeID } }

    private func scheduleVerification() {
        verification = time.schedule(after: Self.verificationInterval) { [weak self] in
            guard let self, isExpanded else { return }
            if let source = activeSource { Task { await self.refresh(source, triggeredByPlayer: false) } }
            scheduleVerification()
        }
    }

    private func refresh(_ source: NowPlayingSource, triggeredByPlayer: Bool) async {
        let permission = await permissionChecker.status(for: source.bundleID)
        permissions[source.id] = permission
        switch permission {
        case .notRunning:
            apply(nil, from: source)
            return
        case .denied:
            return  // shown in Settings' permission centre (T9.2), never as an alert
        case .needsConsent:
            pendingConsent = source.id
            // Only when the user is actually playing music, once per session; never at launch.
            if triggeredByPlayer, consentAlerted.insert(source.id).inserted {
                onAlert?(
                    TransientAlert(
                        id: UUID(), kind: .permissionNeeded, detail: .permission(source.id), tint: .neutral,
                        duration: 2.6, priority: .normal))
            }
            return
        case .granted:
            if pendingConsent == source.id { pendingConsent = nil }
        }
        apply(await source.snapshot(now: time.now), from: source)
    }

    private func apply(_ new: NowPlayingSnapshot?, from source: NowPlayingSource) {
        let activeOrSource = activeSource ?? source
        applySnapshot(new, for: source.id) {
            guard let id = new?.trackID else { return nil }
            return await activeOrSource.artwork(for: id)
        }
    }

    private func applySnapshot(
        _ new: NowPlayingSnapshot?, for sourceID: MediaSourceID,
        artworkFetcher: (@Sendable () async -> Data?)?
    ) {
        latest[sourceID] = new
        if new?.isPlaying == true || activeID == nil || (activeID == sourceID && new == nil) {
            activeID = new == nil ? latest.first(where: { $0.value.isPlaying })?.key ?? latest.keys.first : sourceID
        }
        let previous = snapshot
        let current = activeID.flatMap { latest[$0] }

        if let current, current.isPlaying {
            pausedSince = nil
        } else if current != nil, pausedSince == nil || previous?.trackID != current?.trackID {
            pausedSince = time.now
        }

        if let current, let previous, current.trackID != previous.trackID, !isHiddenBecausePlayerFrontmost {
            onAlert?(
                TransientAlert(
                    id: UUID(), kind: .trackChanged,
                    detail: .track(title: current.title, artist: current.artist, artworkKey: current.artworkKey),
                    tint: accent.map(SignalTint.accent) ?? .neutral, duration: 2.0, priority: .normal))
        }
        if current?.artworkKey != previous?.artworkKey {
            accent = nil
            artwork = nil
            if let current, let key = current.artworkKey {
                if let activeSource, activeSource.id == current.source {
                    loadAccent(for: key) { await activeSource.artwork(for: current.trackID) }
                } else if let artworkFetcher, current.source == sourceID {
                    loadAccent(for: key, fetch: artworkFetcher)
                }
            }
        }
        guard current != previous else { return }
        snapshot = current
        onActivitiesChange?()
    }

    private func loadAccent(for key: String, fetch: @escaping @Sendable () async -> Data?) {
        artworkTask?.cancel()
        artworkTask = Task {
            let data = await fetch()
            guard !Task.isCancelled, snapshot?.artworkKey == key else { return }
            artwork = data.map { (key, $0) }
            let color = await accents.accent(for: key) { data }
            guard !Task.isCancelled, snapshot?.artworkKey == key else { return }
            accent = color
            onActivitiesChange?()
        }
    }
}

private final class HTTPSOnlyRedirectDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    static let shared = HTTPSOnlyRedirectDelegate()

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        guard request.url?.scheme?.lowercased() == "https" else { return nil }
        return request
    }
}

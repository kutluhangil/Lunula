import Foundation
import IslandCore

/// On-demand HTTPS-only RSS/Atom feed fetcher. Zero background timers; runs only when the user opens or refreshes the Feed tab.
@MainActor public final class LiveFeedService {
    private let store: LiveFeedStore
    private let session: URLSession
    private var inFlightTask: Task<Void, Never>?

    public init(store: LiveFeedStore, session: URLSession? = nil) {
        self.store = store
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 8
            config.timeoutIntervalForResource = 10
            config.waitsForConnectivity = false
            self.session = URLSession(configuration: config)
        }
    }

    public func refreshAll() {
        let sources = store.sources
        guard !sources.isEmpty else {
            store.items = []
            store.isLoading = false
            return
        }
        inFlightTask?.cancel()
        store.isLoading = true
        let session = self.session
        inFlightTask = Task { @MainActor [weak self] in
            var aggregated: [LiveFeedItem] = []
            for source in sources {
                guard !Task.isCancelled, let url = source.url else { continue }
                var req = URLRequest(url: url)
                req.setValue("Lunula/4.4 (macOS RSS Micro-Feed)", forHTTPHeaderField: "User-Agent")
                do {
                    let (data, response) = try await session.data(for: req)
                    guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                        data.count <= 512_000
                    else { continue }
                    let parsed = RSSFeedParser.parse(data: data, sourceName: source.name, limit: 8)
                    aggregated.append(contentsOf: parsed)
                } catch {
                    continue
                }
            }
            guard let self, !Task.isCancelled else { return }
            self.store.items = Array(aggregated.prefix(24))
            self.store.isLoading = false
        }
    }
}

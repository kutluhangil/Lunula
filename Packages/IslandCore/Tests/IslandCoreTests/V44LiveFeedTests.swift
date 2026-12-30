import Foundation
import Testing

@testable import IslandCore

@Suite("v4.4 Live RSS & Atom Micro-Feed")
struct V44LiveFeedTests {
    @Test func parsesRSS20AndRejectsPlaintextHTTPLinks() {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <rss version="2.0">
              <channel>
                <title>Test Feed</title>
                <item>
                  <title>  Lunula 4.4   Released  </title>
                  <link>https://lunula.kutluhangil.dev/releases/4.4</link>
                  <pubDate>Tue, 30 Dec 2026 12:00:00 GMT</pubDate>
                </item>
                <item>
                  <title>Insecure Item</title>
                  <link>http://example.com/insecure</link>
                </item>
              </channel>
            </rss>
            """
        let items = RSSFeedParser.parse(data: Data(xml.utf8), sourceName: "HN")
        #expect(items.count == 2)
        #expect(items[0].title == "Lunula 4.4 Released")
        #expect(items[0].linkURL?.absoluteString == "https://lunula.kutluhangil.dev/releases/4.4")
        #expect(items[1].title == "Insecure Item")
        #expect(items[1].linkURL == nil)
    }

    @Test func parsesAtomEntriesWithHrefLinkAttribute() {
        let xml = """
            <?xml version="1.0" encoding="utf-8"?>
            <feed xmlns="http://www.w3.org/2005/Atom">
              <title>Swift.org</title>
              <entry>
                <title>Swift 6.2 Concurrency Guide</title>
                <link rel="alternate" href="https://www.swift.org/blog/swift-6-2/"/>
                <updated>2026-12-30T10:00:00Z</updated>
              </entry>
            </feed>
            """
        let items = RSSFeedParser.parse(data: Data(xml.utf8), sourceName: "Swift.org")
        #expect(items.count == 1)
        #expect(items[0].title == "Swift 6.2 Concurrency Guide")
        #expect(items[0].linkURL?.absoluteString == "https://www.swift.org/blog/swift-6-2/")
    }

    @MainActor @Test func storePersistsSourcesAndEnforcesHTTPS() {
        let suiteName = "lunula.livefeed.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = LiveFeedStore(defaults: defaults)
        #expect(store.sources.count == 1)
        #expect(store.addSource(name: "Bad", urlString: "http://insecure.example.com/rss") == false)
        #expect(store.addSource(name: "Custom", urlString: "https://example.com/feed.xml") == true)
        #expect(store.sources.count == 2)

        let reloaded = LiveFeedStore(defaults: defaults)
        #expect(reloaded.sources.count == 2)
        #expect(reloaded.sources.contains(where: { $0.name == "Custom" }))
    }
}

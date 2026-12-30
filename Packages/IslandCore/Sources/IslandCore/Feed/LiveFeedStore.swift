import Foundation
import Observation

#if canImport(FoundationXML)
    import FoundationXML
#endif

public struct LiveFeedSource: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var urlString: String

    public init(id: String? = nil, name: String, urlString: String) {
        self.id = id ?? urlString.lowercased()
        self.name = name
        self.urlString = urlString
    }

    public var url: URL? {
        guard let parsed = URL(string: urlString), parsed.scheme?.lowercased() == "https",
            let host = parsed.host, !host.isEmpty
        else { return nil }
        return parsed
    }

    public static let presets: [LiveFeedSource] = [
        LiveFeedSource(id: "hn", name: "Hacker News", urlString: "https://hnrss.org/frontpage?count=12"),
        LiveFeedSource(id: "swift", name: "Swift.org", urlString: "https://www.swift.org/atom.xml"),
        LiveFeedSource(id: "sport", name: "BBC Sport", urlString: "https://feeds.bbci.co.uk/sport/rss.xml"),
        LiveFeedSource(
            id: "apple-dev", name: "Apple Dev",
            urlString: "https://developer.apple.com/news/releases/rss/releases.rss"),
    ]
}

public struct LiveFeedItem: Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var title: String
    public var sourceName: String
    public var linkURL: URL?
    public var publishedText: String?

    public init(id: String, title: String, sourceName: String, linkURL: URL?, publishedText: String? = nil) {
        self.id = id
        self.title = title
        self.sourceName = sourceName
        self.linkURL = linkURL
        self.publishedText = publishedText
    }
}

/// Pure-Foundation RSS 2.0 and Atom XML parser (zero external dependencies, HTTPS links only).
public enum RSSFeedParser {
    public static func parse(data: Data, sourceName: String, limit: Int = 12) -> [LiveFeedItem] {
        let delegate = ParserDelegate(sourceName: sourceName, limit: max(1, min(limit, 30)))
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = delegate
        parser.parse()
        return delegate.items
    }

    private final class ParserDelegate: NSObject, XMLParserDelegate {
        let sourceName: String
        let limit: Int
        var items: [LiveFeedItem] = []

        private var inEntry = false
        private var currentElement = ""
        private var titleBuffer = ""
        private var linkBuffer = ""
        private var dateBuffer = ""

        init(sourceName: String, limit: Int) {
            self.sourceName = sourceName
            self.limit = limit
        }

        func parser(
            _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
            qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]
        ) {
            let tag = elementName.lowercased()
            currentElement = tag
            if tag == "item" || tag == "entry" {
                inEntry = true
                titleBuffer = ""
                linkBuffer = ""
                dateBuffer = ""
            } else if inEntry && tag == "link", let href = attributeDict["href"], !href.isEmpty {
                let rel = attributeDict["rel"]?.lowercased()
                if linkBuffer.isEmpty || rel == nil || rel == "alternate" {
                    linkBuffer = href
                }
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            guard inEntry else { return }
            switch currentElement {
            case "title": titleBuffer += string
            case "link": linkBuffer += string
            case "pubdate", "updated", "published": dateBuffer += string
            default: break
            }
        }

        func parser(
            _ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
            qualifiedName qName: String?
        ) {
            let tag = elementName.lowercased()
            if tag == "item" || tag == "entry" {
                inEntry = false
                if items.count < limit {
                    let cleanTitle = Self.cleanText(titleBuffer)
                    let cleanLink = linkBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                    let parsedURL: URL? = URL(string: cleanLink).flatMap { url in
                        url.scheme?.lowercased() == "https" ? url : nil
                    }
                    let cleanDate = Self.shortDate(dateBuffer)
                    if !cleanTitle.isEmpty {
                        let id = "\(sourceName)-\(items.count)-\(cleanTitle.prefix(32))"
                        items.append(
                            LiveFeedItem(
                                id: id, title: cleanTitle, sourceName: sourceName,
                                linkURL: parsedURL, publishedText: cleanDate))
                    }
                }
            }
            currentElement = ""
        }

        private static func cleanText(_ raw: String) -> String {
            raw.replacingOccurrences(of: "\n", with: " ")
                .replacingOccurrences(of: "\r", with: " ")
                .replacingOccurrences(of: "\t", with: " ")
                .split(separator: " ")
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        private static func shortDate(_ raw: String) -> String? {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            return String(trimmed.prefix(16))
        }
    }
}

/// Persisted list of user-chosen HTTPS RSS/Atom feeds and latest on-demand headlines.
@MainActor @Observable public final class LiveFeedStore {
    private static let storageKey = "lunula.liveFeedSources.v1"
    private let defaults: UserDefaults

    public private(set) var sources: [LiveFeedSource]
    public var items: [LiveFeedItem] = []
    public var isLoading = false

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
            let saved = try? JSONDecoder().decode([LiveFeedSource].self, from: data),
            !saved.isEmpty
        {
            self.sources = saved
        } else {
            self.sources = [LiveFeedSource.presets[0]]
        }
    }

    @discardableResult
    public func addSource(name: String, urlString: String) -> Bool {
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = LiveFeedSource(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? (URL(string: trimmedURL)?.host ?? "Feed")
                : name.trimmingCharacters(in: .whitespacesAndNewlines),
            urlString: trimmedURL)
        guard candidate.url != nil else { return false }
        guard !sources.contains(where: { $0.urlString.caseInsensitiveCompare(trimmedURL) == .orderedSame }) else {
            return false
        }
        sources.append(candidate)
        if sources.count > 8 { sources = Array(sources.suffix(8)) }
        persist()
        return true
    }

    public func togglePreset(_ preset: LiveFeedSource) {
        if let idx = sources.firstIndex(where: {
            $0.id == preset.id || $0.urlString.caseInsensitiveCompare(preset.urlString) == .orderedSame
        }) {
            sources.remove(at: idx)
        } else {
            sources.append(preset)
        }
        persist()
    }

    public func removeSource(id: String) {
        sources.removeAll { $0.id == id }
        items.removeAll { item in !sources.contains(where: { $0.name == item.sourceName }) }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(sources) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}

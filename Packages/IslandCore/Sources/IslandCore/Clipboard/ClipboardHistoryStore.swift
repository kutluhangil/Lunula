import Foundation
import Observation

public enum ClipboardSmartKind: Equatable, Sendable, Codable {
    case plainText
    case url(URL)
    case email(String)
    case hexColor(RGBAColor)

    public static func detect(_ raw: String) -> ClipboardSmartKind {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let color = RGBAColor(hex: trimmed) {
            return .hexColor(color)
        }
        if trimmed.contains("@"), !trimmed.contains(" "),
            let mailURL = URL(string: "mailto:\(trimmed)"), mailURL.scheme == "mailto"
        {
            let parts = trimmed.split(separator: "@")
            if parts.count == 2, parts[1].contains(".") {
                return .email(trimmed)
            }
        }
        if let url = URL(string: trimmed),
            let scheme = url.scheme?.lowercased(),
            scheme == "https" || scheme == "http"
        {
            return .url(url)
        }
        return .plainText
    }
}

public enum ClipboardEntryKind: Codable, Equatable, Sendable {
    case text
    case image(fileName: String, width: Int, height: Int)

    public var imageFileName: String? {
        if case .image(let fileName, _, _) = self { return fileName }
        return nil
    }
}

public struct ClipboardEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var text: String
    public var isPinned: Bool
    public var createdAt: Date
    public var smartKind: ClipboardSmartKind
    public var kind: ClipboardEntryKind

    public init(
        id: UUID = UUID(), text: String, isPinned: Bool = false, createdAt: Date,
        kind: ClipboardEntryKind = .text
    ) {
        self.id = id
        self.text = text
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.kind = kind
        self.smartKind = kind == .text ? ClipboardSmartKind.detect(text) : .plainText
    }

    private enum CodingKeys: String, CodingKey {
        case id, text, isPinned, createdAt, smartKind, kind
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        isPinned = try c.decode(Bool.self, forKey: .isPinned)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        smartKind = (try? c.decode(ClipboardSmartKind.self, forKey: .smartKind)) ?? ClipboardSmartKind.detect(text)
        kind = (try? c.decodeIfPresent(ClipboardEntryKind.self, forKey: .kind)) ?? .text
    }
}

public struct TextSnippet: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var body: String

    public init(id: UUID = UUID(), title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

/// Manages clipboard history (with pins surviving clear and cap) and reusable text snippets.
@MainActor @Observable public final class ClipboardHistoryStore {
    static let entriesKey = "clipboard.entries.v1"
    static let snippetsKey = "clipboard.snippets.v1"
    public static let maxUnpinned = 25

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let time: IslandTime
    @ObservationIgnored public var onImageRemoved: (@MainActor (String) -> Void)?
    public private(set) var entries: [ClipboardEntry] = []
    public private(set) var snippets: [TextSnippet] = []

    public init(defaults: UserDefaults, time: IslandTime) {
        self.defaults = defaults
        self.time = time
        if let data = defaults.data(forKey: Self.entriesKey),
            let decoded = try? JSONDecoder().decode([ClipboardEntry].self, from: data)
        {
            entries = decoded
        }
        if let data = defaults.data(forKey: Self.snippetsKey),
            let decoded = try? JSONDecoder().decode([TextSnippet].self, from: data)
        {
            snippets = decoded
        }
    }

    public func record(_ rawText: String) {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let existingIdx = entries.firstIndex(where: { $0.text == trimmed }) {
            var existing = entries.remove(at: existingIdx)
            existing.createdAt = time.now
            entries.insert(existing, at: 0)
            persistEntries()
            return
        }
        entries.insert(ClipboardEntry(text: trimmed, isPinned: false, createdAt: time.now), at: 0)
        trimUnpinned()
        persistEntries()
    }

    public func recordImage(fileName: String, width: Int, height: Int, summaryText: String) {
        let cleanName = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let label = summaryText.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = ClipboardEntry(
            text: label.isEmpty ? "Image \(width)×\(height)" : label,
            isPinned: false,
            createdAt: time.now,
            kind: .image(fileName: cleanName, width: max(1, width), height: max(1, height)))
        entries.insert(entry, at: 0)
        trimUnpinned()
        persistEntries()
    }

    public func filteredEntries(query: String) -> [ClipboardEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return entries }
        let needle = trimmed.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return entries.filter { entry in
            entry.text
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                .contains(needle)
        }
    }

    public func togglePin(_ id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].isPinned.toggle()
        persistEntries()
    }

    public func remove(_ id: UUID) {
        let removed = entries.filter { $0.id == id }
        entries.removeAll { $0.id == id }
        notifyRemovedImages(removed)
        persistEntries()
    }

    /// Removes all unpinned entries while preserving pinned favorites.
    public func clearUnpinned() {
        let removed = entries.filter { !$0.isPinned }
        entries.removeAll { !$0.isPinned }
        notifyRemovedImages(removed)
        persistEntries()
    }

    public func addSnippet(title: String, body: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanBody.isEmpty else { return }
        snippets.insert(TextSnippet(title: cleanTitle, body: cleanBody), at: 0)
        persistSnippets()
    }

    public func removeSnippet(_ id: UUID) {
        snippets.removeAll { $0.id == id }
        persistSnippets()
    }

    private func trimUnpinned() {
        var unpinnedCount = 0
        var kept: [ClipboardEntry] = []
        var dropped: [ClipboardEntry] = []
        for entry in entries {
            if entry.isPinned {
                kept.append(entry)
            } else {
                unpinnedCount += 1
                if unpinnedCount <= Self.maxUnpinned {
                    kept.append(entry)
                } else {
                    dropped.append(entry)
                }
            }
        }
        entries = kept
        notifyRemovedImages(dropped)
    }

    private func notifyRemovedImages(_ removed: [ClipboardEntry]) {
        for entry in removed {
            if let fileName = entry.kind.imageFileName {
                onImageRemoved?(fileName)
            }
        }
    }

    private func persistEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: Self.entriesKey)
        }
    }

    private func persistSnippets() {
        if let data = try? JSONEncoder().encode(snippets) {
            defaults.set(data, forKey: Self.snippetsKey)
        }
    }
}

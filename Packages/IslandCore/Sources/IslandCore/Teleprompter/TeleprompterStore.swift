import Foundation
import Observation

public struct TeleprompterDocument: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var body: String
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, body: String, updatedAt: Date = Date()) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.body = body
        self.updatedAt = updatedAt
    }
}

/// Persists the user's teleprompter script library and scroll speed for eye-aligned reading beneath the webcam.
@MainActor @Observable public final class TeleprompterStore {
    static let scriptKey = "teleprompter.script.v1"
    static let speedKey = "teleprompter.speed.v1"
    static let documentsKey = "teleprompter.documents.v1"
    static let selectedIDKey = "teleprompter.selectedID.v1"

    @ObservationIgnored private let defaults: UserDefaults

    public private(set) var documents: [TeleprompterDocument]
    public private(set) var selectedDocumentID: UUID

    /// Active script text (backward-compatible with single-script callers).
    public var script: String {
        get {
            documents.first(where: { $0.id == selectedDocumentID })?.body ?? documents.first?.body ?? ""
        }
        set {
            if let idx = documents.firstIndex(where: { $0.id == selectedDocumentID }) {
                documents[idx].body = newValue
                documents[idx].updatedAt = Date()
            } else if !documents.isEmpty {
                documents[0].body = newValue
                documents[0].updatedAt = Date()
                selectedDocumentID = documents[0].id
            }
            defaults.set(newValue, forKey: Self.scriptKey)
            persistDocuments()
        }
    }

    /// Scroll speed in points per second (10...80).
    public var pointsPerSecond: Double {
        didSet {
            let clamped = min(max(pointsPerSecond, 10), 80)
            if pointsPerSecond != clamped { pointsPerSecond = clamped }
            defaults.set(pointsPerSecond, forKey: Self.speedKey)
        }
    }

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        let legacyScript = defaults.string(forKey: Self.scriptKey) ?? ""
        let savedSpeed = defaults.double(forKey: Self.speedKey)
        self.pointsPerSecond = savedSpeed > 0 ? min(max(savedSpeed, 10), 80) : 24

        if let data = defaults.data(forKey: Self.documentsKey),
            let decoded = try? JSONDecoder().decode([TeleprompterDocument].self, from: data),
            !decoded.isEmpty
        {
            self.documents = decoded
            if let rawID = defaults.string(forKey: Self.selectedIDKey),
                let uuid = UUID(uuidString: rawID),
                decoded.contains(where: { $0.id == uuid })
            {
                self.selectedDocumentID = uuid
            } else {
                self.selectedDocumentID = decoded[0].id
            }
        } else {
            let initial = TeleprompterDocument(title: "Script 1", body: legacyScript)
            self.documents = [initial]
            self.selectedDocumentID = initial.id
        }
    }

    public func selectDocument(_ id: UUID) {
        guard documents.contains(where: { $0.id == id }) else { return }
        selectedDocumentID = id
        defaults.set(id.uuidString, forKey: Self.selectedIDKey)
        defaults.set(script, forKey: Self.scriptKey)
    }

    @discardableResult
    public func addDocument(title: String, body: String = "") -> UUID {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = cleanTitle.isEmpty ? "Script \(documents.count + 1)" : cleanTitle
        let doc = TeleprompterDocument(title: resolvedTitle, body: body)
        documents.append(doc)
        selectedDocumentID = doc.id
        defaults.set(doc.id.uuidString, forKey: Self.selectedIDKey)
        defaults.set(doc.body, forKey: Self.scriptKey)
        persistDocuments()
        return doc.id
    }

    public func removeDocument(_ id: UUID) {
        guard documents.count > 1 else {
            script = ""
            return
        }
        documents.removeAll { $0.id == id }
        if !documents.contains(where: { $0.id == selectedDocumentID }), let first = documents.first {
            selectedDocumentID = first.id
            defaults.set(first.id.uuidString, forKey: Self.selectedIDKey)
            defaults.set(first.body, forKey: Self.scriptKey)
        }
        persistDocuments()
    }

    private func persistDocuments() {
        guard let data = try? JSONEncoder().encode(documents) else { return }
        defaults.set(data, forKey: Self.documentsKey)
    }
}

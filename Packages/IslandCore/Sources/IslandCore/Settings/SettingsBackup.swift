import Foundation

public enum SettingsBackupError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case malformedBackup
}

/// Versioned JSON export/import wrapper for `IslandSettings` (never includes Keychain API keys or secrets).
public struct SettingsBackup: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var exportedAt: Date
    public var settings: IslandSettings

    public init(schemaVersion: Int = currentSchemaVersion, exportedAt: Date = Date(), settings: IslandSettings) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.settings = settings
    }

    public static func encode(settings: IslandSettings, exportedAt: Date = Date()) throws -> Data {
        let payload = SettingsBackup(schemaVersion: currentSchemaVersion, exportedAt: exportedAt, settings: settings)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(payload)
    }

    public static func decode(_ data: Data) throws -> IslandSettings {
        let decoder = JSONDecoder()
        let backup: SettingsBackup
        do {
            backup = try decoder.decode(SettingsBackup.self, from: data)
        } catch {
            throw SettingsBackupError.malformedBackup
        }
        guard backup.schemaVersion == currentSchemaVersion else {
            throw SettingsBackupError.unsupportedSchemaVersion(backup.schemaVersion)
        }
        var restored = backup.settings
        restored.hasCompletedOnboarding = true
        return restored
    }
}

import Foundation
import Testing

/// Reads the source String Catalogs of the app and the packages. Lives in a package test target: the sandboxed app
/// test host cannot read the source tree.
@Suite struct LocalizationTests {
    // #filePath is …/Packages/IslandFeatures/Tests/IslandFeaturesTests/Localization/<file>; six levels up is the repo.
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static let catalogs = [
        "App/Resources/Localizable.xcstrings", "App/Resources/InfoPlist.xcstrings",
        "App/Resources/AppShortcuts.xcstrings",
        "Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings",
    ]

    /// (catalog, key, language, value or nil when missing/untranslated)
    static func entries() throws -> [(String, String, String, String?)] {
        try catalogs.flatMap { path -> [(String, String, String, String?)] in
            let data = try Data(contentsOf: root.appending(path: path))
            let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            let strings = json["strings"] as? [String: [String: Any]] ?? [:]
            return strings.flatMap { key, entry in
                ["en", "tr"].map { lang in
                    let unit =
                        ((entry["localizations"] as? [String: Any])?[lang] as? [String: Any])?["stringUnit"]
                        as? [String: Any]
                    let translated = unit?["state"] as? String == "translated"
                    return (path, key, lang, translated ? unit?["value"] as? String : nil)
                }
            }
        }
    }

    @Test func everyStringHasTurkishAndEnglish() throws {
        let missing = try Self.entries().filter { $0.3?.isEmpty ?? true }.map { "\($0.0): \($0.1) [\($0.2)]" }
        #expect(missing.isEmpty, "\(missing)")
    }

    @Test func noStringContainsExclamationMark() throws {
        let loud = try Self.entries().filter { $0.3?.contains("!") == true }.map { "\($0.1) [\($0.2)]" }
        #expect(loud.isEmpty, "\(loud)")
    }

    @Test func everyInfoPlistUsageDescriptionIsLocalized() throws {
        let plistData = try Data(contentsOf: Self.root.appending(path: "App/Info.plist"))
        let plist = try #require(
            try PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any])
        let usageKeys = plist.keys.filter { $0.hasPrefix("NS") && $0.hasSuffix("UsageDescription") }.sorted()
        #expect(!usageKeys.isEmpty)

        let infoData = try Data(contentsOf: Self.root.appending(path: "App/Resources/InfoPlist.xcstrings"))
        let infoJSON = try #require(try JSONSerialization.jsonObject(with: infoData) as? [String: Any])
        let strings = infoJSON["strings"] as? [String: [String: Any]] ?? [:]

        var missing: [String] = []
        for key in usageKeys {
            guard let entry = strings[key], let locs = entry["localizations"] as? [String: Any] else {
                missing.append("\(key) [missing entry]")
                continue
            }
            for lang in ["en", "tr"] {
                let unit = (locs[lang] as? [String: Any])?["stringUnit"] as? [String: Any]
                let value = unit?["value"] as? String ?? ""
                if unit?["state"] as? String != "translated" || value.isEmpty {
                    missing.append("\(key) [\(lang)]")
                }
            }
        }
        #expect(missing.isEmpty, "\(missing)")
    }

    @Test func everyFeatureTextLiteralKeyExistsInCatalog() throws {
        let catalogData = try Data(
            contentsOf: Self.root.appending(
                path: "Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings"))
        let catalogJSON = try #require(try JSONSerialization.jsonObject(with: catalogData) as? [String: Any])
        let knownKeys = Set((catalogJSON["strings"] as? [String: Any])?.keys.map { $0 } ?? [])

        let sourcesURL = Self.root.appending(path: "Packages/IslandFeatures/Sources/IslandFeatures")
        let enumerator = try #require(FileManager.default.enumerator(at: sourcesURL, includingPropertiesForKeys: nil))
        let pattern = try NSRegularExpression(
            pattern: #"Text\("([a-z][a-zA-Z0-9]*\.[a-zA-Z0-9_.]+)",\s*bundle:\s*\.module"#)
        var missing: [String] = []

        for case let fileURL as URL in enumerator where fileURL.pathExtension == "swift" {
            let content = try String(contentsOf: fileURL, encoding: .utf8)
            let range = NSRange(content.startIndex..., in: content)
            for match in pattern.matches(in: content, range: range) {
                guard let keyRange = Range(match.range(at: 1), in: content) else { continue }
                let key = String(content[keyRange])
                if !knownKeys.contains(key) {
                    missing.append("\(fileURL.lastPathComponent): \(key)")
                }
            }
        }
        #expect(missing.isEmpty, "\(missing)")
    }
}

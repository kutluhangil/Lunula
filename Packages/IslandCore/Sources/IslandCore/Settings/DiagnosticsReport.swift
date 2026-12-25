import Foundation

/// Secret-free diagnostic snapshot for support and hardware QA (no user paths, tokens, or personal data).
public struct DiagnosticsReport: Codable, Equatable, Sendable {
    public var appVersion: String
    public var buildNumber: String
    public var macOSVersion: String
    public var displayCount: Int
    public var hasHardwareNotch: Bool
    public var visualStyle: String
    public var surfaceMaterial: String
    public var displayMode: String
    public var enabledFeatures: [String]
    public var permissions: [String: String]

    public init(
        appVersion: String,
        buildNumber: String,
        macOSVersion: String,
        displayCount: Int,
        hasHardwareNotch: Bool,
        visualStyle: String,
        surfaceMaterial: String,
        displayMode: String,
        enabledFeatures: [String],
        permissions: [String: String]
    ) {
        self.appVersion = appVersion
        self.buildNumber = buildNumber
        self.macOSVersion = macOSVersion
        self.displayCount = displayCount
        self.hasHardwareNotch = hasHardwareNotch
        self.visualStyle = visualStyle
        self.surfaceMaterial = surfaceMaterial
        self.displayMode = displayMode
        self.enabledFeatures = enabledFeatures.sorted()
        self.permissions = permissions
    }

    public func formattedJSON() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(self),
            let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }
}

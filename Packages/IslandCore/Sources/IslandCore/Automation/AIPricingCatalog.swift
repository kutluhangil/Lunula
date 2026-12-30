import Foundation

public enum AICurrency: String, Codable, Equatable, Sendable, CaseIterable, Identifiable {
    case usd = "USD"
    case `try` = "TRY"
    case eur = "EUR"

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .usd: "$"
        case .try: "₺"
        case .eur: "€"
        }
    }

    public var code: String { rawValue }

    public func rate(using rates: AIExchangeRates) -> Double {
        switch self {
        case .usd: 1.0
        case .try: max(1.0, rates.tryPerUSD)
        case .eur: max(0.1, rates.eurPerUSD)
        }
    }

    public func format(usd: Double, rates: AIExchangeRates = .default, compact: Bool = false) -> String {
        let converted = max(0, usd) * rate(using: rates)
        if converted == 0 {
            return "\(symbol)0"
        }
        if converted < 0.01 {
            return "<\(symbol)0.01"
        }
        if compact {
            if converted >= 100 {
                return "\(symbol)\(Int(converted.rounded()))"
            }
            if converted >= 10 {
                return String(format: "%@%.1f", symbol, converted)
            }
            return String(format: "%@%.2f", symbol, converted)
        }
        if converted >= 1000 {
            return String(format: "%@%.0f", symbol, converted)
        }
        return String(format: "%@%.2f", symbol, converted)
    }
}

public struct AIExchangeRates: Codable, Equatable, Sendable {
    public var tryPerUSD: Double
    public var eurPerUSD: Double
    public var updatedAt: Date?

    public static let `default` = AIExchangeRates(tryPerUSD: 36.0, eurPerUSD: 0.92, updatedAt: nil)

    public init(tryPerUSD: Double, eurPerUSD: Double, updatedAt: Date? = nil) {
        self.tryPerUSD = max(1.0, tryPerUSD)
        self.eurPerUSD = max(0.1, eurPerUSD)
        self.updatedAt = updatedAt
    }
}

public struct AIModelPriceTier: Codable, Equatable, Sendable {
    public var contextThreshold: Int
    public var input: Double
    public var output: Double
    public var cacheRead: Double
    public var cacheWrite: Double

    public init(contextThreshold: Int, input: Double, output: Double, cacheRead: Double, cacheWrite: Double) {
        self.contextThreshold = contextThreshold
        self.input = input
        self.output = output
        self.cacheRead = cacheRead
        self.cacheWrite = cacheWrite
    }
}

/// USD list prices per 1,000,000 tokens (matching models.dev / Burnrate catalog).
public struct AIModelPrice: Codable, Equatable, Sendable {
    public var input: Double
    public var output: Double
    public var cacheRead: Double
    public var cacheWrite: Double
    public var highContextTier: AIModelPriceTier?

    public init(
        input: Double,
        output: Double,
        cacheRead: Double = 0,
        cacheWrite: Double = 0,
        highContextTier: AIModelPriceTier? = nil
    ) {
        self.input = input
        self.output = output
        self.cacheRead = cacheRead
        self.cacheWrite = cacheWrite
        self.highContextTier = highContextTier
    }
}

public struct AITokenUsage: Codable, Equatable, Sendable {
    public var input: Int
    public var output: Int
    public var cacheRead: Int
    public var cacheWrite: Int

    public init(input: Int = 0, output: Int = 0, cacheRead: Int = 0, cacheWrite: Int = 0) {
        self.input = max(0, input)
        self.output = max(0, output)
        self.cacheRead = max(0, cacheRead)
        self.cacheWrite = max(0, cacheWrite)
    }

    public var total: Int {
        input + output + cacheRead + cacheWrite
    }

    public var promptContextTokens: Int {
        input + cacheRead + cacheWrite
    }

    public static let zero = AITokenUsage()
}

/// Pure-Foundation embedded API list-price catalog (models.dev snapshot) to convert token counts to USD equivalents.
public enum AIPricingCatalog {
    public static let catalogDate = "2026-12-30"

    private static let exactPrices: [String: AIModelPrice] = [
        // Anthropic Claude
        "claude-opus-4-5": AIModelPrice(input: 5, output: 25, cacheRead: 0.5, cacheWrite: 6.25),
        "claude-opus-4-6": AIModelPrice(input: 5, output: 25, cacheRead: 0.5, cacheWrite: 6.25),
        "claude-opus-4-7": AIModelPrice(input: 5, output: 25, cacheRead: 0.5, cacheWrite: 6.25),
        "claude-opus-4-8": AIModelPrice(input: 5, output: 25, cacheRead: 0.5, cacheWrite: 6.25),
        "claude-opus-5": AIModelPrice(input: 5, output: 25, cacheRead: 0.5, cacheWrite: 6.25),
        "claude-opus-5-5": AIModelPrice(input: 4, output: 20, cacheRead: 0.2, cacheWrite: 5.0),
        "claude-sonnet-4-5": AIModelPrice(input: 3, output: 15, cacheRead: 0.3, cacheWrite: 3.75),
        "claude-sonnet-4-6": AIModelPrice(input: 3, output: 15, cacheRead: 0.3, cacheWrite: 3.75),
        "claude-sonnet-5": AIModelPrice(input: 2, output: 10, cacheRead: 0.2, cacheWrite: 2.5),
        "claude-sonnet-5-5": AIModelPrice(input: 2, output: 10, cacheRead: 0.1, cacheWrite: 2.5),
        "claude-haiku-4-5": AIModelPrice(input: 1, output: 5, cacheRead: 0.1, cacheWrite: 1.25),
        "claude-haiku-5-5": AIModelPrice(
            input: 0.1, output: 0.5, cacheRead: 0.01, cacheWrite: 0.125,
            highContextTier: AIModelPriceTier(
                contextThreshold: 100_000, input: 0.5, output: 2.5, cacheRead: 0.05, cacheWrite: 0.625)),
        "claude-fable-5": AIModelPrice(input: 10, output: 50, cacheRead: 1.0, cacheWrite: 12.5),
        "claude-fable-5-2": AIModelPrice(input: 8, output: 40, cacheRead: 0.2, cacheWrite: 10.0),

        // OpenAI / Codex
        "gpt-5": AIModelPrice(input: 1.25, output: 10, cacheRead: 0.125, cacheWrite: 0),
        "gpt-5-mini": AIModelPrice(input: 0.25, output: 2, cacheRead: 0.025, cacheWrite: 0),
        "gpt-5-nano": AIModelPrice(input: 0.05, output: 0.4, cacheRead: 0.005, cacheWrite: 0),
        "gpt-5-pro": AIModelPrice(input: 15, output: 120, cacheRead: 0, cacheWrite: 0),
        "gpt-5.1": AIModelPrice(input: 1.25, output: 10, cacheRead: 0.125, cacheWrite: 0),
        "gpt-5.1-codex": AIModelPrice(input: 1.25, output: 10, cacheRead: 0.125, cacheWrite: 0),
        "gpt-5.2": AIModelPrice(input: 1.75, output: 14, cacheRead: 0.175, cacheWrite: 0),
        "gpt-5.2-codex": AIModelPrice(input: 1.75, output: 14, cacheRead: 0.175, cacheWrite: 0),
        "gpt-5.3-codex": AIModelPrice(input: 1.75, output: 14, cacheRead: 0.175, cacheWrite: 0),
        "gpt-5.4": AIModelPrice(
            input: 2.5, output: 15, cacheRead: 0.25, cacheWrite: 0,
            highContextTier: AIModelPriceTier(
                contextThreshold: 272_000, input: 5.0, output: 22.5, cacheRead: 0.5, cacheWrite: 0)),
        "gpt-5.4-mini": AIModelPrice(input: 0.75, output: 4.5, cacheRead: 0.075, cacheWrite: 0),
        "gpt-5.4-nano": AIModelPrice(input: 0.2, output: 1.25, cacheRead: 0.02, cacheWrite: 0),
        "gpt-5.5": AIModelPrice(input: 5, output: 30, cacheRead: 0.5, cacheWrite: 0),
        "gpt-5.6": AIModelPrice(input: 5, output: 30, cacheRead: 0.5, cacheWrite: 6.25),
        "o3": AIModelPrice(input: 2, output: 8, cacheRead: 0.5, cacheWrite: 0),
        "o3-pro": AIModelPrice(input: 20, output: 80, cacheRead: 0, cacheWrite: 0),
        "o4-mini": AIModelPrice(input: 1.1, output: 4.4, cacheRead: 0.275, cacheWrite: 0),

        // Google Gemini / Antigravity
        "gemini-2.5-pro": AIModelPrice(input: 0.75, output: 3.75, cacheRead: 0.075, cacheWrite: 0),
        "gemini-2.5-flash": AIModelPrice(input: 0.3, output: 2.5, cacheRead: 0.03, cacheWrite: 0),
        "gemini-2.5-flash-lite": AIModelPrice(input: 0.1, output: 0.4, cacheRead: 0.01, cacheWrite: 0),
        "gemini-3-flash": AIModelPrice(input: 0.5, output: 3.0, cacheRead: 0.05, cacheWrite: 0),
        "gemini-3.1-pro": AIModelPrice(
            input: 2.0, output: 12.0, cacheRead: 0.2, cacheWrite: 0,
            highContextTier: AIModelPriceTier(
                contextThreshold: 200_000, input: 4.0, output: 18.0, cacheRead: 0.4, cacheWrite: 0)),
        "gemini-3.5-flash": AIModelPrice(input: 1.5, output: 9.0, cacheRead: 0.15, cacheWrite: 0),
        "gemini-4-argon": AIModelPrice(input: 4.0, output: 20.0, cacheRead: 0.2, cacheWrite: 0),
        "gemini-4-carbon": AIModelPrice(input: 4.0, output: 20.0, cacheRead: 0.2, cacheWrite: 0),
        "gemini-4-neon": AIModelPrice(input: 3.0, output: 15.0, cacheRead: 0.15, cacheWrite: 0),
        "gemini-4-helium": AIModelPrice(input: 2.0, output: 10.0, cacheRead: 0.1, cacheWrite: 0),
        "gemini-4-hydrogen": AIModelPrice(input: 1.5, output: 7.5, cacheRead: 0.075, cacheWrite: 0),

        // DeepSeek
        "deepseek-chat": AIModelPrice(input: 0.27, output: 1.1, cacheRead: 0.07, cacheWrite: 0),
        "deepseek-reasoner": AIModelPrice(input: 0.55, output: 2.19, cacheRead: 0.14, cacheWrite: 0),

        // Mistral
        "mistral-large-3": AIModelPrice(input: 2.0, output: 6.0, cacheRead: 0, cacheWrite: 0),
        "mistral-medium-3": AIModelPrice(input: 0.4, output: 2.0, cacheRead: 0, cacheWrite: 0),
        "codestral-2501": AIModelPrice(input: 0.3, output: 0.9, cacheRead: 0, cacheWrite: 0),
        "devstral-small": AIModelPrice(input: 0.1, output: 0.3, cacheRead: 0, cacheWrite: 0),

        // xAI Grok
        "grok-4": AIModelPrice(input: 3.0, output: 15.0, cacheRead: 0.75, cacheWrite: 0),
        "grok-3": AIModelPrice(input: 3.0, output: 15.0, cacheRead: 0.75, cacheWrite: 0),
        "grok-3-mini": AIModelPrice(input: 0.3, output: 0.5, cacheRead: 0.075, cacheWrite: 0),
        "grok-code-fast-1": AIModelPrice(input: 0.2, output: 1.5, cacheRead: 0.02, cacheWrite: 0),
    ]

    public static func normalizeModelID(_ raw: String) -> String {
        var name = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let slash = name.lastIndex(of: "/") {
            name = String(name[name.index(after: slash)...])
        }
        if name.hasPrefix("models/") {
            name = String(name.dropFirst("models/".count))
        }
        // Known Antigravity aliases (matching Burnrate normalization)
        if name.contains("orchestrator") {
            return "gemini-4-argon"
        }
        if name.hasSuffix("-preview") {
            name = String(name.dropLast("-preview".count))
        }
        // Strip trailing YYYYMMDD date stamps such as `-20251101`
        if name.count > 9 {
            let suffix = name.suffix(9)
            if suffix.first == "-", suffix.dropFirst().allSatisfy(\.isNumber) {
                name = String(name.dropLast(9))
            }
        }
        // Collapse tiered suffixes like `gemini-4-neon-tiered-high`
        for marker in ["-tiered-", "-high", "-medium", "-low", "-xhigh"] {
            if let range = name.range(of: marker) {
                name = String(name[..<range.lowerBound])
            }
        }
        return name
    }

    public static func price(for model: String) -> AIModelPrice? {
        let normalized = normalizeModelID(model)
        guard !normalized.isEmpty else { return nil }
        if let direct = exactPrices[normalized] {
            return direct
        }
        // Longest prefix match so patch versions resolve cleanly
        let bestPrefix = exactPrices.keys
            .filter { normalized.hasPrefix($0) || $0.hasPrefix(normalized) }
            .max(by: { $0.count < $1.count })
        if let bestPrefix, let matched = exactPrices[bestPrefix] {
            return matched
        }
        // Family fallbacks
        if normalized.contains("claude") && normalized.contains("opus") {
            return exactPrices["claude-opus-4-6"]
        }
        if normalized.contains("claude") && normalized.contains("sonnet") {
            return exactPrices["claude-sonnet-4-6"]
        }
        if normalized.contains("claude") && normalized.contains("haiku") {
            return exactPrices["claude-haiku-4-5"]
        }
        if normalized.contains("codex") {
            return exactPrices["gpt-5.3-codex"]
        }
        if normalized.contains("gemini") && normalized.contains("neon") {
            return exactPrices["gemini-4-neon"]
        }
        if normalized.contains("gemini") && normalized.contains("carbon") {
            return exactPrices["gemini-4-carbon"]
        }
        if normalized.contains("gemini") && normalized.contains("argon") {
            return exactPrices["gemini-4-argon"]
        }
        if normalized.contains("gemini") && normalized.contains("hydrogen") {
            return exactPrices["gemini-4-hydrogen"]
        }
        if normalized.contains("gemini") && normalized.contains("helium") {
            return exactPrices["gemini-4-helium"]
        }
        if normalized.contains("gemini") && normalized.contains("flash") {
            return exactPrices["gemini-2.5-flash"]
        }
        if normalized.contains("gemini") && normalized.contains("pro") {
            return exactPrices["gemini-3.1-pro"]
        }
        if normalized.contains("deepseek") {
            return exactPrices[
                normalized.contains("reasoner") || normalized.contains("r1") ? "deepseek-reasoner" : "deepseek-chat"]
        }
        if normalized.contains("mistral") || normalized.contains("codestral") || normalized.contains("devstral") {
            return exactPrices[normalized.contains("codestral") ? "codestral-2501" : "mistral-large-3"]
        }
        if normalized.contains("grok") {
            return exactPrices[normalized.contains("mini") ? "grok-3-mini" : "grok-4"]
        }
        return nil
    }

    /// Computes exact API list-price equivalent in USD, or `nil` when the model is unknown (never silently 0).
    public static func costUSD(for usage: AITokenUsage, model: String) -> Double? {
        guard let price = price(for: model) else { return nil }
        let million = 1_000_000.0
        if let tier = price.highContextTier, usage.promptContextTokens > tier.contextThreshold {
            return
                (Double(usage.input) * tier.input
                + Double(usage.output) * tier.output
                + Double(usage.cacheRead) * tier.cacheRead
                + Double(usage.cacheWrite) * tier.cacheWrite) / million
        }
        return
            (Double(usage.input) * price.input
            + Double(usage.output) * price.output
            + Double(usage.cacheRead) * price.cacheRead
            + Double(usage.cacheWrite) * price.cacheWrite) / million
    }

    /// Convenience fallback for provider rollups when an event's model is omitted; uses a conservative family default.
    public static func estimatedCostUSD(for usage: AITokenUsage, model: String, provider: AIProviderKind) -> Double {
        if let exact = costUSD(for: usage, model: model) {
            return exact
        }
        let fallbackModel: String =
            switch provider {
            case .claude: "claude-sonnet-4-6"
            case .codex: "gpt-5.3-codex"
            case .antigravity: "gemini-4-neon"
            case .gemini: "gemini-3.1-pro"
            case .cursor: "claude-sonnet-4-6"
            case .copilot: "gpt-5.2"
            case .other: "gpt-5"
            }
        return costUSD(for: usage, model: fallbackModel) ?? 0
    }
}

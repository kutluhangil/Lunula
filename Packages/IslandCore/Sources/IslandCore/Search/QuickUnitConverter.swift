import Foundation

public struct QuickConversionResult: Equatable, Sendable {
    public var inputSummary: String
    public var formattedOutput: String
    public var numericValue: Double

    public init(inputSummary: String, formattedOutput: String, numericValue: Double) {
        self.inputSummary = inputSummary
        self.formattedOutput = formattedOutput
        self.numericValue = numericValue
    }
}

/// Pure-Foundation natural unit & currency converter for `⌘K` Command Palette (`90 f to c`, `50 usd in try`, `10 km to mi`).
public enum QuickUnitConverter {
    private enum Dimension {
        case lengthMeters(Double)
        case massGrams(Double)
        case dataBytes(Double)
        case speedMPS(Double)
        case tempC
        case tempF
        case tempK
        case currencyUSD
        case currencyTRY
        case currencyEUR
    }

    public static func convert(_ raw: String, rates: AIExchangeRates = .default) -> QuickConversionResult? {
        let cleaned =
            raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .lowercased()
        guard !cleaned.isEmpty, cleaned.count <= 80 else { return nil }

        // Support leading currency symbols like "$14.20 to try" or "€50 in usd"
        var normalized = cleaned
        if normalized.hasPrefix("$") {
            normalized = String(normalized.dropFirst())
                .replacingOccurrences(of: " to ", with: " usd to ")
                .replacingOccurrences(of: " in ", with: " usd in ")
        } else if normalized.hasPrefix("€") {
            normalized = String(normalized.dropFirst())
                .replacingOccurrences(of: " to ", with: " eur to ")
                .replacingOccurrences(of: " in ", with: " eur in ")
        } else if normalized.hasPrefix("₺") {
            normalized = String(normalized.dropFirst())
                .replacingOccurrences(of: " to ", with: " try to ")
                .replacingOccurrences(of: " in ", with: " try in ")
        }

        // Pattern: <number> <fromUnit> (to|in|->|=) <toUnit>
        let pattern = #"^\s*(-?\d+(?:\.\d+)?)\s*([a-z°]+)\s+(?:to|in|->|=)\s+([a-z°]+)\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(
                in: normalized, range: NSRange(normalized.startIndex..., in: normalized)),
            match.numberOfRanges == 4,
            let valRange = Range(match.range(at: 1), in: normalized),
            let fromRange = Range(match.range(at: 2), in: normalized),
            let toRange = Range(match.range(at: 3), in: normalized),
            let value = Double(normalized[valRange])
        else { return nil }

        let fromToken = String(normalized[fromRange])
        let toToken = String(normalized[toRange])
        guard let fromUnit = parseUnit(fromToken), let toUnit = parseUnit(toToken) else { return nil }

        guard let converted = compute(value: value, from: fromUnit.dim, to: toUnit.dim, rates: rates),
            converted.isFinite
        else { return nil }

        let numText = formatNumber(converted, isCurrency: toUnit.isCurrency)
        let outText = toUnit.prefixSymbol ? "\(toUnit.display)\(numText)" : "\(numText) \(toUnit.display)"
        let inText = "\(formatNumber(value, isCurrency: false)) \(fromUnit.display)"
        return QuickConversionResult(inputSummary: inText, formattedOutput: outText, numericValue: converted)
    }

    private struct ParsedUnit {
        let dim: Dimension
        let display: String
        let isCurrency: Bool
        let prefixSymbol: Bool
    }

    private static func parseUnit(_ raw: String) -> ParsedUnit? {
        switch raw {
        // Temperature
        case "c", "°c", "celsius": return ParsedUnit(dim: .tempC, display: "°C", isCurrency: false, prefixSymbol: false)
        case "f", "°f", "fahrenheit":
            return ParsedUnit(dim: .tempF, display: "°F", isCurrency: false, prefixSymbol: false)
        case "k", "kelvin": return ParsedUnit(dim: .tempK, display: "K", isCurrency: false, prefixSymbol: false)
        // Length
        case "mm": return ParsedUnit(dim: .lengthMeters(0.001), display: "mm", isCurrency: false, prefixSymbol: false)
        case "cm": return ParsedUnit(dim: .lengthMeters(0.01), display: "cm", isCurrency: false, prefixSymbol: false)
        case "m", "meter", "meters":
            return ParsedUnit(dim: .lengthMeters(1), display: "m", isCurrency: false, prefixSymbol: false)
        case "km": return ParsedUnit(dim: .lengthMeters(1000), display: "km", isCurrency: false, prefixSymbol: false)
        case "in", "inch", "inches":
            return ParsedUnit(dim: .lengthMeters(0.0254), display: "in", isCurrency: false, prefixSymbol: false)
        case "ft", "foot", "feet":
            return ParsedUnit(dim: .lengthMeters(0.3048), display: "ft", isCurrency: false, prefixSymbol: false)
        case "yd", "yard":
            return ParsedUnit(dim: .lengthMeters(0.9144), display: "yd", isCurrency: false, prefixSymbol: false)
        case "mi", "mile", "miles":
            return ParsedUnit(dim: .lengthMeters(1609.344), display: "mi", isCurrency: false, prefixSymbol: false)
        // Mass
        case "g", "gram", "grams":
            return ParsedUnit(dim: .massGrams(1), display: "g", isCurrency: false, prefixSymbol: false)
        case "kg", "kilo":
            return ParsedUnit(dim: .massGrams(1000), display: "kg", isCurrency: false, prefixSymbol: false)
        case "oz", "ounce":
            return ParsedUnit(dim: .massGrams(28.349523125), display: "oz", isCurrency: false, prefixSymbol: false)
        case "lb", "lbs", "pound":
            return ParsedUnit(dim: .massGrams(453.59237), display: "lb", isCurrency: false, prefixSymbol: false)
        // Data
        case "b", "byte", "bytes":
            return ParsedUnit(dim: .dataBytes(1), display: "B", isCurrency: false, prefixSymbol: false)
        case "kb": return ParsedUnit(dim: .dataBytes(1024), display: "KB", isCurrency: false, prefixSymbol: false)
        case "mb":
            return ParsedUnit(dim: .dataBytes(1024 * 1024), display: "MB", isCurrency: false, prefixSymbol: false)
        case "gb":
            return ParsedUnit(
                dim: .dataBytes(1024 * 1024 * 1024), display: "GB", isCurrency: false, prefixSymbol: false)
        case "tb":
            return ParsedUnit(
                dim: .dataBytes(1024 * 1024 * 1024 * 1024), display: "TB", isCurrency: false, prefixSymbol: false)
        // Speed
        case "mps": return ParsedUnit(dim: .speedMPS(1), display: "m/s", isCurrency: false, prefixSymbol: false)
        case "kph", "kmh":
            return ParsedUnit(dim: .speedMPS(1000.0 / 3600.0), display: "km/h", isCurrency: false, prefixSymbol: false)
        case "mph":
            return ParsedUnit(dim: .speedMPS(1609.344 / 3600.0), display: "mph", isCurrency: false, prefixSymbol: false)
        // Currency
        case "usd", "dollar", "dollars":
            return ParsedUnit(dim: .currencyUSD, display: "$", isCurrency: true, prefixSymbol: true)
        case "try", "tl": return ParsedUnit(dim: .currencyTRY, display: "₺", isCurrency: true, prefixSymbol: true)
        case "eur", "euro": return ParsedUnit(dim: .currencyEUR, display: "€", isCurrency: true, prefixSymbol: true)
        default: return nil
        }
    }

    private static func compute(
        value: Double, from: Dimension, to: Dimension, rates: AIExchangeRates
    ) -> Double? {
        switch (from, to) {
        case (.lengthMeters(let a), .lengthMeters(let b)): return value * a / b
        case (.massGrams(let a), .massGrams(let b)): return value * a / b
        case (.dataBytes(let a), .dataBytes(let b)): return value * a / b
        case (.speedMPS(let a), .speedMPS(let b)): return value * a / b
        case (.tempC, .tempF): return value * 9.0 / 5.0 + 32.0
        case (.tempF, .tempC): return (value - 32.0) * 5.0 / 9.0
        case (.tempC, .tempK): return value + 273.15
        case (.tempK, .tempC): return value - 273.15
        case (.tempF, .tempK): return (value - 32.0) * 5.0 / 9.0 + 273.15
        case (.tempK, .tempF): return (value - 273.15) * 9.0 / 5.0 + 32.0
        case (.tempC, .tempC), (.tempF, .tempF), (.tempK, .tempK): return value
        case (.currencyUSD, .currencyUSD), (.currencyTRY, .currencyTRY), (.currencyEUR, .currencyEUR):
            return value
        case (.currencyUSD, .currencyTRY): return value * rates.tryPerUSD
        case (.currencyTRY, .currencyUSD): return value / rates.tryPerUSD
        case (.currencyUSD, .currencyEUR): return value * rates.eurPerUSD
        case (.currencyEUR, .currencyUSD): return value / rates.eurPerUSD
        case (.currencyEUR, .currencyTRY): return (value / rates.eurPerUSD) * rates.tryPerUSD
        case (.currencyTRY, .currencyEUR): return (value / rates.tryPerUSD) * rates.eurPerUSD
        default: return nil
        }
    }

    private static func formatNumber(_ value: Double, isCurrency: Bool) -> String {
        if isCurrency {
            return String(format: "%.2f", value)
        }
        if value.rounded() == value, abs(value) < 1e9 {
            return String(Int64(value))
        }
        return String(format: "%.2f", value)
            .replacingOccurrences(of: #"0+$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\.$"#, with: "", options: .regularExpression)
    }
}

public struct QuickEmojiItem: Identifiable, Equatable, Sendable {
    public var id: String { glyph }
    public var glyph: String
    public var keywords: String

    public init(glyph: String, keywords: String) {
        self.glyph = glyph
        self.keywords = keywords
    }
}

/// Compact offline emoji catalog for instant search inside the `⌘K` Command Palette (EN + TR keywords).
public enum QuickEmojiCatalog {
    public static let all: [QuickEmojiItem] = [
        QuickEmojiItem(glyph: "✅", keywords: "check ok onay done tamam"),
        QuickEmojiItem(glyph: "🚀", keywords: "rocket ship launch roket yayin"),
        QuickEmojiItem(glyph: "🔥", keywords: "fire hot ates lit"),
        QuickEmojiItem(glyph: "✨", keywords: "sparkle magic ai kivilcim yildiz"),
        QuickEmojiItem(glyph: "🌙", keywords: "moon lunula crescent ay gece"),
        QuickEmojiItem(glyph: "❄️", keywords: "snow winter kar kis"),
        QuickEmojiItem(glyph: "☕️", keywords: "coffee awake kahve odak"),
        QuickEmojiItem(glyph: "🎵", keywords: "music note muzik sarki"),
        QuickEmojiItem(glyph: "🐛", keywords: "bug fix hata"),
        QuickEmojiItem(glyph: "⚡️", keywords: "fast zap bolt hiz simsek"),
        QuickEmojiItem(glyph: "🔒", keywords: "lock security kilit gizlilik 2fa"),
        QuickEmojiItem(glyph: "📌", keywords: "pin note sabit not"),
        QuickEmojiItem(glyph: "🎉", keywords: "party celebrate kutlama"),
        QuickEmojiItem(glyph: "❤️", keywords: "heart love kalp"),
        QuickEmojiItem(glyph: "👀", keywords: "eyes review bak incele"),
        QuickEmojiItem(glyph: "🛠️", keywords: "tools build arac derle"),
        QuickEmojiItem(glyph: "📦", keywords: "package release paket surum"),
        QuickEmojiItem(glyph: "🧠", keywords: "brain ai think beyin"),
        QuickEmojiItem(glyph: "⏱️", keywords: "timer clock pomodoro saat"),
        QuickEmojiItem(glyph: "💡", keywords: "idea tip fikir"),
        QuickEmojiItem(glyph: "👍", keywords: "thumbs up ok tamam"),
        QuickEmojiItem(glyph: "🙌", keywords: "hands thanks tesekkur"),
        QuickEmojiItem(glyph: "⚠️", keywords: "warning alert uyari"),
        QuickEmojiItem(glyph: "🧪", keywords: "test lab deney"),
    ]

    public static func search(_ query: String) -> [QuickEmojiItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return Array(all.prefix(12)) }
        let stripped = trimmed.hasPrefix(":") ? String(trimmed.dropFirst()) : trimmed
        guard !stripped.isEmpty else { return all }
        return all.filter { $0.keywords.contains(stripped) || $0.glyph == stripped }
    }
}

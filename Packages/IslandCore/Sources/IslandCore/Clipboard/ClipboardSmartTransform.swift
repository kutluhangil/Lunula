import Foundation

public enum ClipboardSmartTransformKind: String, Equatable, Sendable {
    case prettyJSON
    case decodeBase64
    case unixTimestamp
    case hexToRGB
    case rgbToHex
}

public struct ClipboardSmartTransformResult: Identifiable, Equatable, Sendable {
    public var id: String { kind.rawValue }
    public var kind: ClipboardSmartTransformKind
    public var badge: String
    public var output: String

    public init(kind: ClipboardSmartTransformKind, badge: String, output: String) {
        self.kind = kind
        self.badge = badge
        self.output = output
    }
}

/// Pure, zero-dependency developer clipboard transforms (JSON pretty-print, Base64 decode, Unix epoch, HEX↔RGB).
public enum ClipboardSmartTransform {
    public static func availableTransforms(for text: String) -> [ClipboardSmartTransformResult] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 32_768 else { return [] }
        var results: [ClipboardSmartTransformResult] = []

        if let pretty = prettyPrintJSON(trimmed) {
            results.append(ClipboardSmartTransformResult(kind: .prettyJSON, badge: "JSON", output: pretty))
        }
        if let decoded = decodeReadableBase64(trimmed) {
            results.append(ClipboardSmartTransformResult(kind: .decodeBase64, badge: "Base64", output: decoded))
        }
        if let iso = formatUnixTimestamp(trimmed) {
            results.append(ClipboardSmartTransformResult(kind: .unixTimestamp, badge: "UTC", output: iso))
        }
        if let rgb = hexToRGB(trimmed) {
            results.append(ClipboardSmartTransformResult(kind: .hexToRGB, badge: "RGB", output: rgb))
        } else if let hex = rgbToHex(trimmed) {
            results.append(ClipboardSmartTransformResult(kind: .rgbToHex, badge: "HEX", output: hex))
        }
        return results
    }

    public static func prettyPrintJSON(_ text: String) -> String? {
        guard (text.hasPrefix("{") && text.hasSuffix("}")) || (text.hasPrefix("[") && text.hasSuffix("]")),
            let data = text.data(using: .utf8),
            let obj = try? JSONSerialization.jsonObject(with: data),
            let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]),
            let out = String(data: pretty, encoding: .utf8)
        else { return nil }
        return out
    }

    public static func decodeReadableBase64(_ text: String) -> String? {
        guard text.count >= 8, text.count % 4 == 0,
            text.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "+" || $0 == "/" || $0 == "=") }),
            !text.allSatisfy({ $0.isNumber })
        else { return nil }
        guard let data = Data(base64Encoded: text), !data.isEmpty,
            let decoded = String(data: data, encoding: .utf8)
        else { return nil }
        let printableCount = decoded.unicodeScalars.filter { scalar in
            scalar == "\n" || scalar == "\r" || scalar == "\t" || (scalar.value >= 0x20 && scalar.value != 0x7F)
        }.count
        guard printableCount == decoded.unicodeScalars.count,
            !decoded.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return nil }
        return decoded
    }

    public static func formatUnixTimestamp(_ text: String) -> String? {
        guard text.count == 10 || text.count == 13, text.allSatisfy(\.isNumber),
            let raw = Double(text)
        else { return nil }
        let seconds = text.count == 13 ? raw / 1000.0 : raw
        // Sanity bounds: 2001-09-09 through 2100-01-01.
        guard seconds >= 1_000_000_000, seconds <= 4_102_444_800 else { return nil }
        let date = Date(timeIntervalSince1970: seconds)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }

    public static func hexToRGB(_ text: String) -> String? {
        guard let color = RGBAColor(hex: text) else { return nil }
        let r = Int((color.red * 255).rounded())
        let g = Int((color.green * 255).rounded())
        let b = Int((color.blue * 255).rounded())
        return "rgb(\(r), \(g), \(b))"
    }

    public static func rgbToHex(_ text: String) -> String? {
        let lower = text.lowercased()
        guard lower.hasPrefix("rgb("), lower.hasSuffix(")") else { return nil }
        let inner = lower.dropFirst(4).dropLast(1)
        let parts = inner.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 3,
            let r = Int(parts[0]), (0...255).contains(r),
            let g = Int(parts[1]), (0...255).contains(g),
            let b = Int(parts[2]), (0...255).contains(b)
        else { return nil }
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

/// Detects 6-digit 2FA / OTP verification codes from clipboard text without reading private system databases.
public enum ClipboardOTPDetector {
    private static let keywords = [
        "code", "otp", "2fa", "verification", "verify", "passcode", "pin", "login", "auth",
        "doğrulama", "dogrulama", "kod", "kodu", "giriş", "giris", "şifre", "sifre",
    ]

    public static func extractCode(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 240 else { return nil }

        // Direct standalone 6-digit code ("482910", "482 910", "482-910").
        let compact = trimmed.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
        if compact.count == 6, compact.allSatisfy(\.isNumber),
            trimmed.allSatisfy({ $0.isNumber || $0 == " " || $0 == "-" })
        {
            return compact
        }

        // Message containing an explicit verification keyword + a 6-digit token.
        let lower = trimmed.lowercased()
        guard keywords.contains(where: { lower.contains($0) }) else { return nil }
        let tokens = trimmed.components(separatedBy: CharacterSet.alphanumerics.inverted)
        for token in tokens where token.count == 6 && token.allSatisfy(\.isNumber) {
            return token
        }
        return nil
    }

    public static func formatted(_ code: String) -> String {
        guard code.count == 6 else { return code }
        return "\(code.prefix(3)) \(code.suffix(3))"
    }
}

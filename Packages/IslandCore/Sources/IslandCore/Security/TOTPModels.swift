import Foundation

public enum TOTPAlgorithm: String, Codable, Equatable, Sendable, CaseIterable {
    case sha1 = "SHA1"
    case sha256 = "SHA256"
    case sha512 = "SHA512"
}

/// Public metadata for a locally stored TOTP authenticator entry.
/// The shared secret itself is never stored inside this struct; it lives exclusively in Keychain.
public struct TOTPAccount: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var issuer: String
    public var label: String
    public var digits: Int
    public var period: Int
    public var algorithm: TOTPAlgorithm
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        issuer: String,
        label: String,
        digits: Int = 6,
        period: Int = 30,
        algorithm: TOTPAlgorithm = .sha1,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.issuer = issuer.trimmingCharacters(in: .whitespacesAndNewlines)
        self.label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        self.digits = (digits == 8) ? 8 : 6
        self.period = min(max(period, 15), 120)
        self.algorithm = algorithm
        self.createdAt = createdAt
    }

    public var displayTitle: String {
        switch (issuer.isEmpty, label.isEmpty) {
        case (false, false): "\(issuer) · \(label)"
        case (false, true): issuer
        case (true, false): label
        case (true, true): "2FA"
        }
    }
}

public struct ParsedTOTPAccount: Equatable, Sendable {
    public var account: TOTPAccount
    public var secretBase32: String

    public init(account: TOTPAccount, secretBase32: String) {
        self.account = account
        self.secretBase32 = secretBase32
    }
}

/// Pure-Foundation RFC 4648 Base32 decoder (Linux-testable).
public enum Base32Decoder {
    public static func normalize(_ input: String) -> String {
        input
            .uppercased()
            .filter { !$0.isWhitespace && $0 != "-" && $0 != "=" }
    }

    public static func decode(_ input: String) -> Data? {
        let cleaned = normalize(input)
        guard !cleaned.isEmpty else { return nil }

        var buffer: UInt32 = 0
        var bitsLeft = 0
        var output = Data()
        output.reserveCapacity((cleaned.count * 5) / 8)

        for scalar in cleaned.unicodeScalars {
            let value: UInt32
            switch scalar.value {
            case 65...90:  // A-Z
                value = scalar.value - 65
            case 50...55:  // 2-7
                value = scalar.value - 50 + 26
            default:
                return nil
            }
            buffer = (buffer << 5) | value
            bitsLeft += 5
            if bitsLeft >= 8 {
                bitsLeft -= 8
                output.append(UInt8((buffer >> UInt32(bitsLeft)) & 0xFF))
            }
        }
        return output.isEmpty ? nil : output
    }
}

/// Pure-Foundation parser for `otpauth://totp/...` provisioning URIs.
public enum TOTPURIParser {
    public static func parse(_ rawURI: String) -> ParsedTOTPAccount? {
        let trimmed = rawURI.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed),
            components.scheme?.lowercased() == "otpauth",
            components.host?.lowercased() == "totp"
        else { return nil }

        let queryItems = components.queryItems ?? []
        var params: [String: String] = [:]
        for item in queryItems {
            if let value = item.value {
                params[item.name.lowercased()] = value
            }
        }

        guard let rawSecret = params["secret"],
            Base32Decoder.decode(rawSecret) != nil
        else { return nil }

        let rawPath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        var issuer = params["issuer"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var label = rawPath

        if let colon = rawPath.firstIndex(of: ":") {
            let pathIssuer = String(rawPath[..<colon]).trimmingCharacters(in: .whitespacesAndNewlines)
            let pathAccount = String(rawPath[rawPath.index(after: colon)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if issuer.isEmpty { issuer = pathIssuer }
            label = pathAccount
        }

        let digits = params["digits"].flatMap(Int.init) ?? 6
        let period = params["period"].flatMap(Int.init) ?? 30
        let algorithm: TOTPAlgorithm =
            switch params["algorithm"]?.uppercased() {
            case "SHA256": .sha256
            case "SHA512": .sha512
            default: .sha1
            }

        let account = TOTPAccount(
            issuer: issuer,
            label: label,
            digits: digits,
            period: period,
            algorithm: algorithm)
        return ParsedTOTPAccount(account: account, secretBase32: Base32Decoder.normalize(rawSecret))
    }
}

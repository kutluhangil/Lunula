import CryptoKit
import Foundation
import IslandCore
import LocalAuthentication
import Observation

/// Local RFC 6238 TOTP authenticator backed by `CryptoKit` HMAC and device-only Keychain secret storage.
/// Never prompts at startup; optional Touch ID / password unlock runs only when explicitly toggled and opened.
@MainActor @Observable public final class TOTPService {
    private static let accountsDefaultsKey = "lunula.totp.accounts.v1"
    private static let touchIDDefaultsKey = "lunula.totp.requireTouchID"

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let secrets: SecretStoring

    public private(set) var accounts: [TOTPAccount] = []
    public private(set) var isUnlocked = true
    public var requireTouchID: Bool {
        didSet {
            defaults.set(requireTouchID, forKey: Self.touchIDDefaultsKey)
            if !requireTouchID {
                isUnlocked = true
            }
        }
    }

    public init(
        defaults: UserDefaults = .standard,
        secrets: SecretStoring = KeychainSecretStore(service: "com.kutluhangul.lunula.totp")
    ) {
        self.defaults = defaults
        self.secrets = secrets
        let lockedByPref = defaults.bool(forKey: Self.touchIDDefaultsKey)
        self.requireTouchID = lockedByPref
        self.isUnlocked = !lockedByPref
        loadAccounts()
    }

    /// Generates an RFC 6238 TOTP code using `CryptoKit`.
    public nonisolated static func generateCode(
        secret: Data,
        date: Date = Date(),
        period: Int = 30,
        digits: Int = 6,
        algorithm: TOTPAlgorithm = .sha1
    ) -> String {
        let safePeriod = max(1, period)
        let safeDigits = (digits == 8) ? 8 : 6
        let counter = UInt64(max(0, floor(date.timeIntervalSince1970 / Double(safePeriod))))
        var bigEndianCounter = counter.bigEndian
        let counterData = Data(bytes: &bigEndianCounter, count: MemoryLayout<UInt64>.size)
        let key = SymmetricKey(data: secret)

        let digestBytes: [UInt8]
        switch algorithm {
        case .sha1:
            digestBytes = Array(HMAC<Insecure.SHA1>.authenticationCode(for: counterData, using: key))
        case .sha256:
            digestBytes = Array(HMAC<SHA256>.authenticationCode(for: counterData, using: key))
        case .sha512:
            digestBytes = Array(HMAC<SHA512>.authenticationCode(for: counterData, using: key))
        }

        guard let lastByte = digestBytes.last else { return String(repeating: "0", count: safeDigits) }
        let offset = Int(lastByte & 0x0F)
        guard offset + 3 < digestBytes.count else { return String(repeating: "0", count: safeDigits) }

        let binary =
            (UInt32(digestBytes[offset] & 0x7F) << 24)
            | (UInt32(digestBytes[offset + 1]) << 16)
            | (UInt32(digestBytes[offset + 2]) << 8)
            | UInt32(digestBytes[offset + 3])

        let modulo: UInt32 = (safeDigits == 8) ? 100_000_000 : 1_000_000
        let otp = binary % modulo
        return String(format: "%0\(safeDigits)u", otp)
    }

    public nonisolated static func remainingSeconds(at date: Date = Date(), period: Int = 30) -> Int {
        let safePeriod = max(1, period)
        let elapsed = Int(max(0, floor(date.timeIntervalSince1970))) % safePeriod
        return safePeriod - elapsed
    }

    public nonisolated static func progress(at date: Date = Date(), period: Int = 30) -> Double {
        let safePeriod = Double(max(1, period))
        let remainder = date.timeIntervalSince1970.truncatingRemainder(dividingBy: safePeriod)
        let normalized = remainder < 0 ? remainder + safePeriod : remainder
        return max(0, min(1, (safePeriod - normalized) / safePeriod))
    }

    public func code(for account: TOTPAccount, at date: Date = Date()) -> String? {
        guard isUnlocked else { return nil }
        guard let rawSecret = secrets.read(account: account.id.uuidString),
            let secretData = Base32Decoder.decode(rawSecret)
        else { return nil }
        return Self.generateCode(
            secret: secretData,
            date: date,
            period: account.period,
            digits: account.digits,
            algorithm: account.algorithm)
    }

    @discardableResult
    public func addAccount(uri: String) -> Bool {
        guard let parsed = TOTPURIParser.parse(uri) else { return false }
        return persistAccount(parsed.account, normalizedBase32: parsed.secretBase32)
    }

    @discardableResult
    public func addAccount(
        issuer: String,
        label: String,
        secretBase32: String,
        digits: Int = 6,
        period: Int = 30,
        algorithm: TOTPAlgorithm = .sha1
    ) -> Bool {
        let normalized = Base32Decoder.normalize(secretBase32)
        guard Base32Decoder.decode(normalized) != nil else { return false }
        let account = TOTPAccount(
            issuer: issuer,
            label: label,
            digits: digits,
            period: period,
            algorithm: algorithm)
        return persistAccount(account, normalizedBase32: normalized)
    }

    public func removeAccount(id: UUID) {
        secrets.delete(account: id.uuidString)
        accounts.removeAll { $0.id == id }
        saveAccounts()
    }

    public func lockIfRequired() {
        if requireTouchID {
            isUnlocked = false
        }
    }

    @discardableResult
    public func unlockWithBiometrics(reason: String) async -> Bool {
        guard requireTouchID else {
            isUnlocked = true
            return true
        }
        let context = LAContext()
        var authError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError) else {
            isUnlocked = true
            return true
        }
        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            isUnlocked = ok
            return ok
        } catch {
            return false
        }
    }

    private func persistAccount(_ account: TOTPAccount, normalizedBase32: String) -> Bool {
        guard secrets.save(normalizedBase32, account: account.id.uuidString) else { return false }
        accounts.append(account)
        saveAccounts()
        return true
    }

    private func loadAccounts() {
        guard let data = defaults.data(forKey: Self.accountsDefaultsKey),
            let decoded = try? JSONDecoder().decode([TOTPAccount].self, from: data)
        else { return }
        accounts = decoded
    }

    private func saveAccounts() {
        guard let data = try? JSONEncoder().encode(accounts) else { return }
        defaults.set(data, forKey: Self.accountsDefaultsKey)
    }
}

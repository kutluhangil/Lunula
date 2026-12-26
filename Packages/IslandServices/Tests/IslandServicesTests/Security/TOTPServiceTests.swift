import Foundation
import IslandCore
import Testing

@testable import IslandServices

@Suite @MainActor struct TOTPServiceTests {
    @Test func matchesOfficialRFC6238TestVectorsForSHA1AndSHA256() {
        // RFC 6238 Appendix B test secrets.
        let sha1Secret = Data("12345678901234567890".utf8)
        #expect(
            TOTPService.generateCode(
                secret: sha1Secret, date: Date(timeIntervalSince1970: 59), period: 30, digits: 8, algorithm: .sha1)
                == "94287082")
        #expect(
            TOTPService.generateCode(
                secret: sha1Secret, date: Date(timeIntervalSince1970: 1_111_111_109), period: 30, digits: 8,
                algorithm: .sha1)
                == "07081804")

        let sha256Secret = Data("12345678901234567890123456789012".utf8)
        #expect(
            TOTPService.generateCode(
                secret: sha256Secret, date: Date(timeIntervalSince1970: 59), period: 30, digits: 8,
                algorithm: .sha256)
                == "46119246")

        #expect(TOTPService.remainingSeconds(at: Date(timeIntervalSince1970: 59), period: 30) == 1)
        #expect(TOTPService.remainingSeconds(at: Date(timeIntervalSince1970: 60), period: 30) == 30)
    }

    @Test func storesSecretOnlyInSecretStoreAndGeneratesCodes() {
        let suite = "lunula.totp.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let secrets = InMemoryTOTPSecretStore()
        let service = TOTPService(defaults: defaults, secrets: secrets)

        let added = service.addAccount(
            uri: "otpauth://totp/Lunula:dev@example.com?secret=JBSWY3DPEHPK3PXP&issuer=Lunula")
        #expect(added == true)
        #expect(service.accounts.count == 1)
        let account = service.accounts[0]

        // Secret must not appear in UserDefaults raw JSON.
        let rawDefaults = defaults.data(forKey: "lunula.totp.accounts.v1").flatMap { String(data: $0, encoding: .utf8) }
        #expect(rawDefaults?.contains("JBSWY3DPEHPK3PXP") == false)

        let code = service.code(for: account, at: Date(timeIntervalSince1970: 59))
        #expect(code?.count == 6)

        // When locked by Touch ID preference, code returns nil until unlocked.
        service.requireTouchID = true
        service.lockIfRequired()
        #expect(service.isUnlocked == false)
        #expect(service.code(for: account, at: Date(timeIntervalSince1970: 59)) == nil)

        service.removeAccount(id: account.id)
        #expect(service.accounts.isEmpty)
        #expect(secrets.read(account: account.id.uuidString) == nil)
    }
}

private final class InMemoryTOTPSecretStore: SecretStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String] = [:]

    func read(account: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return storage[account]
    }

    func save(_ secret: String, account: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        storage[account] = secret
        return true
    }

    func delete(account: String) {
        lock.lock()
        defer { lock.unlock() }
        storage.removeValue(forKey: account)
    }
}

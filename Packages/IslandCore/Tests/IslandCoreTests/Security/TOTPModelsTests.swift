import Foundation
import Testing

@testable import IslandCore

@Suite struct TOTPModelsTests {
    @Test func base32DecoderDecodesStandardAndSpacedInputsAndRejectsInvalidAlphabet() {
        // RFC 4648: "foobar" -> "MZXW6YTBOI======"
        let decoded = Base32Decoder.decode("mzxw 6ytb-oi==")
        #expect(decoded == Data("foobar".utf8))
        #expect(Base32Decoder.decode("1890INVALID") == nil)
        #expect(Base32Decoder.decode("   ") == nil)
    }

    @Test func uriParserExtractsIssuerLabelAlgorithmAndSecret() {
        let uri =
            "otpauth://totp/GitHub:kutluhan?secret=JBSWY3DPEHPK3PXP&issuer=GitHub&algorithm=SHA256&digits=8&period=60"
        let parsed = TOTPURIParser.parse(uri)
        #expect(parsed != nil)
        #expect(parsed?.account.issuer == "GitHub")
        #expect(parsed?.account.label == "kutluhan")
        #expect(parsed?.account.algorithm == .sha256)
        #expect(parsed?.account.digits == 8)
        #expect(parsed?.account.period == 60)
        #expect(parsed?.secretBase32 == "JBSWY3DPEHPK3PXP")

        #expect(TOTPURIParser.parse("https://example.com") == nil)
        #expect(TOTPURIParser.parse("otpauth://totp/Test?secret=INVALID1890") == nil)
    }
}

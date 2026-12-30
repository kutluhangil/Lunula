import Foundation
import Testing

@testable import IslandServices

@Suite @MainActor struct DictationServiceTests {
    @Test func initialStateIsIdleAndStopIsIdempotent() {
        let service = DictationService()
        #expect(service.state == .idle)
        #expect(service.transcript.isEmpty)
        #expect(service.audioLevel == 0)
        service.stopListening()
        #expect(service.state == .idle)
        service.clearTranscript()
        #expect(service.transcript.isEmpty)
    }

    @Test func rmsNormalizationClampsToUnitRange() {
        #expect(DictationService.normalizeRMS(0) == 0)
        #expect(DictationService.normalizeRMS(-0.5) == 0)
        #expect(DictationService.normalizeRMS(0.05) > 0.2)
        #expect(DictationService.normalizeRMS(10.0) == 1.0)
        #expect(DictationService.normalizeRMS(.nan) == 0)
        #expect(DictationService.defaultLocaleIdentifier(for: Locale(identifier: "tr_TR")) == "tr-TR")
        #expect(DictationService.defaultLocaleIdentifier(for: Locale(identifier: "en_GB")) == "en-US")
    }
}

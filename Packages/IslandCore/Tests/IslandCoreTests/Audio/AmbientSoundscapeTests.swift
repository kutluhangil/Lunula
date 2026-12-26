import Foundation
import Testing

@testable import IslandCore

@Suite struct AmbientSoundscapeTests {
    @Test func synthesizerProducesBoundedFiniteNonSilentSamplesForEveryActiveMode() {
        for mode in AmbientSoundscape.allCases {
            var synth = AmbientSynthesizer(seed: 42)
            var sumSquares: Double = 0
            for _ in 0..<4096 {
                let s = synth.nextSample(mode: mode, sampleRate: 44_100)
                #expect(s.isFinite)
                #expect(s >= -1.0 && s <= 1.0)
                sumSquares += Double(s) * Double(s)
            }
            let rms = sqrt(sumSquares / 4096.0)
            if mode == .off {
                #expect(rms == 0)
            } else {
                #expect(rms > 0.005)
            }
        }
    }

    @Test func settingsRoundTripAndDecodeLegacyPayloadForAmbientSoundscape() throws {
        let legacy = try JSONDecoder().decode(IslandSettings.self, from: Data("{}".utf8))
        #expect(legacy.ambientSoundscape == .off)
        #expect(legacy.ambientFollowsPomodoro == true)

        var custom = IslandSettings.default
        custom.ambientSoundscape = .rain
        custom.ambientFollowsPomodoro = false
        let data = try JSONEncoder().encode(custom)
        let decoded = try JSONDecoder().decode(IslandSettings.self, from: data)
        #expect(decoded.ambientSoundscape == .rain)
        #expect(decoded.ambientFollowsPomodoro == false)
    }
}

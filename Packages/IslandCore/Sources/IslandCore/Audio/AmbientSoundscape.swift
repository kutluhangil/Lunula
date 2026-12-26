import Foundation

/// Procedural focus soundscape options synthesized in real time (zero bundled audio assets).
public enum AmbientSoundscape: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case brownNoise
    case pinkNoise
    case rain
    case focusHum

    public var id: String { rawValue }

    public var symbolName: String {
        switch self {
        case .off: "speaker.slash"
        case .brownNoise: "waveform"
        case .pinkNoise: "aqi.medium"
        case .rain: "cloud.rain.fill"
        case .focusHum: "tuningfork"
        }
    }
}

/// Zero-allocation, pure-Foundation procedural audio sample generator (Linux-testable).
public struct AmbientSynthesizer: Sendable {
    private var rngState: UInt64
    private var brownLast: Float = 0
    private var pinkB0: Float = 0
    private var pinkB1: Float = 0
    private var pinkB2: Float = 0
    private var pinkB3: Float = 0
    private var pinkB4: Float = 0
    private var pinkB5: Float = 0
    private var pinkB6: Float = 0
    private var rainLP: Float = 0
    private var dropletEnv: Float = 0
    private var phaseA: Double = 0
    private var phaseB: Double = 0

    public init(seed: UInt64 = 0x5EED_CAFE_1234_5678) {
        self.rngState = seed == 0 ? 0x5EED_CAFE_1234_5678 : seed
    }

    public mutating func nextSample(mode: AmbientSoundscape, sampleRate: Double = 44_100) -> Float {
        let sr = max(8_000, sampleRate)
        switch mode {
        case .off:
            return 0

        case .brownNoise:
            let white = nextWhite()
            brownLast = (brownLast + 0.02 * white) / 1.02
            return clamp(brownLast * 3.2)

        case .pinkNoise:
            return clamp(nextPink() * 0.65)

        case .rain:
            let pink = nextPink()
            rainLP += 0.14 * (pink - rainLP)
            // Occasional soft raindrop impulse (~18 drops/sec at 44.1 kHz).
            if nextUnit() < Float(18.0 / sr) {
                dropletEnv = min(1.0, dropletEnv + 0.35 + 0.35 * nextUnit())
            }
            dropletEnv *= 0.9965
            let droplet = dropletEnv * nextWhite() * 0.22
            return clamp(rainLP * 0.55 + droplet)

        case .focusHum:
            let twoPi = 2.0 * Double.pi
            phaseA += twoPi * 136.1 / sr
            if phaseA >= twoPi { phaseA -= twoPi }
            phaseB += twoPi * 140.1 / sr
            if phaseB >= twoPi { phaseB -= twoPi }
            let tone = Float(sin(phaseA) * 0.24 + sin(phaseB) * 0.18)
            let white = nextWhite()
            brownLast = (brownLast + 0.015 * white) / 1.015
            return clamp(tone + brownLast * 0.45)
        }
    }

    private mutating func nextUInt64() -> UInt64 {
        var x = rngState
        x ^= x << 13
        x ^= x >> 7
        x ^= x << 17
        rngState = x
        return x
    }

    /// Uniform in `0..<1`.
    private mutating func nextUnit() -> Float {
        Float(nextUInt64() >> 40) / Float(1 << 24)
    }

    /// Uniform in `-1...1`.
    private mutating func nextWhite() -> Float {
        nextUnit() * 2.0 - 1.0
    }

    /// Paul Kellet 7-pole pink noise filter.
    private mutating func nextPink() -> Float {
        let white = nextWhite()
        pinkB0 = 0.99886 * pinkB0 + white * 0.0555179
        pinkB1 = 0.99332 * pinkB1 + white * 0.0750759
        pinkB2 = 0.96900 * pinkB2 + white * 0.1538520
        pinkB3 = 0.86650 * pinkB3 + white * 0.3104856
        pinkB4 = 0.55000 * pinkB4 + white * 0.5329522
        pinkB5 = -0.7616 * pinkB5 - white * 0.0168980
        let out = (pinkB0 + pinkB1 + pinkB2 + pinkB3 + pinkB4 + pinkB5 + pinkB6 + white * 0.5362) * 0.11
        pinkB6 = white * 0.115926
        return out
    }

    private func clamp(_ value: Float) -> Float {
        guard value.isFinite else { return 0 }
        return min(max(value, -0.95), 0.95)
    }
}

import AVFoundation
import Foundation
import IslandCore
import Observation
import os

/// Real-time procedural focus soundscape player built on `AVAudioEngine` + `AVAudioSourceNode` (0 KB bundled audio).
/// Completely stops and detaches the audio engine when idle or `.off` so idle CPU and audio wakeups remain zero.
@MainActor @Observable public final class AmbientAudioService {
    private struct RenderState: Sendable {
        var mode: AmbientSoundscape = .off
        var targetGain: Float = 0
        var currentGain: Float = 0
        var synth = AmbientSynthesizer()
    }

    @ObservationIgnored private let state = OSAllocatedUnfairLock<RenderState>(initialState: RenderState())
    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var sourceNode: AVAudioSourceNode?

    public private(set) var activeMode: AmbientSoundscape = .off
    public private(set) var isPlaying = false

    public var volume: Float = 0.35 {
        didSet {
            let clamped = min(max(volume, 0.05), 0.85)
            if clamped != volume { volume = clamped }
            state.withLock {
                if $0.mode != .off {
                    $0.targetGain = clamped
                }
            }
        }
    }

    public init() {}

    public func setMode(_ mode: AmbientSoundscape) {
        guard mode != .off else {
            stop()
            return
        }
        activeMode = mode
        let target = volume
        state.withLock {
            $0.mode = mode
            $0.targetGain = target
        }
        if !isPlaying {
            startEngine()
        }
    }

    public func stop() {
        activeMode = .off
        isPlaying = false
        state.withLock {
            $0.mode = .off
            $0.targetGain = 0
            $0.currentGain = 0
        }
        if let engine {
            engine.stop()
            if let sourceNode {
                engine.detach(sourceNode)
            }
        }
        sourceNode = nil
        engine = nil
    }

    private func startEngine() {
        let newEngine = AVAudioEngine()
        let outputFormat = newEngine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44_100
        let channels = max(1, min(outputFormat.channelCount, 2))
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: channels) else {
            return
        }

        let sharedState = state
        let rampStep = Float(1.0 / max(1.0, sampleRate * 0.25))

        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let frames = Int(frameCount)
            sharedState.withLockUnchecked { render in
                let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
                for frame in 0..<frames {
                    if render.currentGain < render.targetGain {
                        render.currentGain = min(render.targetGain, render.currentGain + rampStep)
                    } else if render.currentGain > render.targetGain {
                        render.currentGain = max(render.targetGain, render.currentGain - rampStep)
                    }
                    let raw = render.synth.nextSample(mode: render.mode, sampleRate: sampleRate)
                    let sample = raw * render.currentGain
                    for buf in buffers {
                        guard let ptr = buf.mData?.assumingMemoryBound(to: Float.self) else { continue }
                        ptr[frame] = sample
                    }
                }
            }
            return noErr
        }

        newEngine.attach(node)
        newEngine.connect(node, to: newEngine.mainMixerNode, format: format)
        newEngine.prepare()
        do {
            try newEngine.start()
            engine = newEngine
            sourceNode = node
            isPlaying = true
        } catch {
            newEngine.stop()
            newEngine.detach(node)
            isPlaying = false
            activeMode = .off
        }
    }
}

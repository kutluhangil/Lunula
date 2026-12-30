import AVFoundation
import Foundation
import Observation
import Speech

public enum DictationState: Equatable, Sendable {
    case idle
    case requestingPermission
    case listening
    case permissionDenied
    case unavailable
    case error(String)
}

/// On-device voice dictation powered by Apple `Speech` + `AVAudioEngine`.
/// Requests microphone and speech recognition permissions strictly on demand (never at launch).
@MainActor @Observable public final class DictationService {
    @ObservationIgnored private let audioEngine = AVAudioEngine()
    @ObservationIgnored private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var recognitionTask: SFSpeechRecognitionTask?
    @ObservationIgnored private var hasInstalledTap = false
    @ObservationIgnored public var onListeningChanged: (@MainActor (Bool) -> Void)?

    public private(set) var state: DictationState = .idle
    public private(set) var transcript = ""
    public private(set) var audioLevel: Float = 0
    public var localeIdentifier: String

    public init(locale: Locale = .current) {
        self.localeIdentifier = Self.defaultLocaleIdentifier(for: locale)
    }

    public nonisolated static func defaultLocaleIdentifier(for locale: Locale = .current) -> String {
        switch locale.language.languageCode?.identifier.lowercased() {
        case "tr": "tr-TR"
        case "de": "de-DE"
        case "fr": "fr-FR"
        case "es": "es-ES"
        default: "en-US"
        }
    }

    public var isListening: Bool { state == .listening }

    public static var authorizationStatus: SFSpeechRecognizerAuthorizationStatus {
        SFSpeechRecognizer.authorizationStatus()
    }

    public static func requestSpeechAuthorizationOnly() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    public nonisolated static func normalizeRMS(_ rms: Float) -> Float {
        guard rms.isFinite, rms > 0 else { return 0 }
        let scaled = sqrt(min(rms * 8.0, 1.0))
        return min(max(scaled, 0), 1)
    }

    public func startListening() async {
        guard state != .listening, state != .requestingPermission else { return }
        state = .requestingPermission

        let speechAllowed: Bool
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            speechAllowed = true
        case .notDetermined:
            speechAllowed = await Self.requestSpeechAuthorizationOnly()
        case .denied, .restricted:
            speechAllowed = false
        @unknown default:
            speechAllowed = false
        }
        guard speechAllowed else {
            state = .permissionDenied
            return
        }

        let micAllowed: Bool
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            micAllowed = true
        case .notDetermined:
            micAllowed = await AVCaptureDevice.requestAccess(for: .audio)
        case .denied, .restricted:
            micAllowed = false
        @unknown default:
            micAllowed = false
        }
        guard micAllowed else {
            state = .permissionDenied
            return
        }

        let recognizer =
            SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier))
            ?? SFSpeechRecognizer(locale: .current)
        guard let recognizer, recognizer.isAvailable else {
            state = .unavailable
            return
        }

        stopListening()

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self, weak request] buffer, _ in
            request?.append(buffer)
            let level = Self.bufferLevel(buffer)
            Task { @MainActor [weak self] in
                guard let self, self.state == .listening else { return }
                self.audioLevel = level
            }
        }
        hasInstalledTap = true

        do {
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            stopListening()
            state = .error(error.localizedDescription)
            return
        }

        state = .listening
        onListeningChanged?(true)

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let errorText = error?.localizedDescription
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let text {
                    self.transcript = text
                }
                if isFinal || errorText != nil {
                    if let errorText, self.state == .listening {
                        self.stopListening()
                        self.state = .error(errorText)
                    } else if isFinal {
                        self.stopListening()
                    }
                }
            }
        }
    }

    public func stopListening() {
        let wasListening = (state == .listening)
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if hasInstalledTap {
            audioEngine.inputNode.removeTap(onBus: 0)
            hasInstalledTap = false
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        audioLevel = 0
        if state == .listening || state == .requestingPermission {
            state = .idle
        }
        if wasListening {
            onListeningChanged?(false)
        }
    }

    public func clearTranscript() {
        transcript = ""
    }

    private nonisolated static func bufferLevel(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<frameCount {
            let sample = channelData[i]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(frameCount))
        return normalizeRMS(rms)
    }
}

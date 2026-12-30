import Foundation
import IslandCore
import Observation

#if canImport(FoundationModels)
    import FoundationModels
#endif

public enum OnDeviceModelAvailability: Equatable, Sendable {
    case available
    case unavailable(String)
}

public protocol OnDeviceLanguageModelProviding: Sendable {
    func availability() -> OnDeviceModelAvailability
    func streamReply(
        prompt: String,
        systemInstruction: String,
        onPartial: @escaping @Sendable (String) async -> Void
    ) async throws -> String
}

public struct SystemOnDeviceLanguageModel: OnDeviceLanguageModelProviding {
    public init() {}

    public func availability() -> OnDeviceModelAvailability {
        #if canImport(FoundationModels)
            guard #available(macOS 26.0, *) else {
                return .unavailable("Apple Intelligence requires macOS 26")
            }
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return .unavailable("This Mac does not support Apple Intelligence")
                case .appleIntelligenceNotEnabled:
                    return .unavailable("Enable Apple Intelligence in System Settings")
                case .modelNotReady:
                    return .unavailable("Apple Intelligence model is still downloading")
                @unknown default:
                    return .unavailable("Apple Intelligence is currently unavailable")
                }
            }
        #else
            return .unavailable("Apple Intelligence requires macOS 26")
        #endif
    }

    public func streamReply(
        prompt: String,
        systemInstruction: String,
        onPartial: @escaping @Sendable (String) async -> Void
    ) async throws -> String {
        #if canImport(FoundationModels)
            guard #available(macOS 26.0, *) else {
                throw QuickAIStreamError(message: "Apple Intelligence requires macOS 26")
            }
            if case .unavailable(let reason) = availability() {
                throw QuickAIStreamError(message: reason)
            }
            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: Instructions(systemInstruction))
            let stream = session.streamResponse(to: Prompt(prompt))
            var latest = ""
            for try await snapshot in stream {
                try Task.checkCancellation()
                latest = snapshot.content
                await onPartial(latest)
            }
            return latest
        #else
            throw QuickAIStreamError(message: "Apple Intelligence requires macOS 26")
        #endif
    }
}

public enum QuickAIStatusKind: Equatable, Sendable {
    case ollamaConnected(Int)
    case providerConnected(QuickAIProvider)
    case missingAPIKey(QuickAIProvider)
    case appleIntelligenceUnavailable(String)
    case invalidResponse
    case emptyResponse(QuickAIProvider)
    case httpError(Int, QuickAIProvider)
    case serverMessage(String)
}

/// Lightweight in-notch Quick Ask client supporting local Ollama (zero key) and BYOK cloud providers via Keychain.
@MainActor @Observable public final class QuickAIService {
    private static let systemInstruction =
        "Answer concisely in plain text (max 3 short sentences) in the user's language."

    @ObservationIgnored private let session: URLSession
    @ObservationIgnored private let secrets: SecretStoring
    @ObservationIgnored private let onDeviceModel: OnDeviceLanguageModelProviding
    @ObservationIgnored private var activeAskTask: Task<Void, Never>?
    @ObservationIgnored private var activeGenerationID: UUID?

    public private(set) var messages: [QuickAIMessage] = []
    public private(set) var isGenerating = false
    public private(set) var lastError: String?
    public private(set) var lastErrorKind: QuickAIStatusKind?
    public private(set) var availableOllamaModels: [String] = []
    public private(set) var isTestingConnection = false
    public private(set) var connectionStatusMessage: String?
    public private(set) var connectionStatusKind: QuickAIStatusKind?
    public private(set) var connectionSucceeded: Bool?

    public init(
        session: URLSession = .shared,
        secrets: SecretStoring = KeychainSecretStore(),
        onDeviceModel: OnDeviceLanguageModelProviding = SystemOnDeviceLanguageModel()
    ) {
        self.session = session
        self.secrets = secrets
        self.onDeviceModel = onDeviceModel
    }

    public func hasAPIKey(for provider: QuickAIProvider) -> Bool {
        guard provider.requiresAPIKey else { return true }
        guard let stored = secrets.read(account: provider.rawValue) else { return false }
        return !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func saveAPIKey(_ key: String, for provider: QuickAIProvider) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            secrets.delete(account: provider.rawValue)
        } else {
            _ = secrets.save(trimmed, account: provider.rawValue)
        }
        lastError = nil
        lastErrorKind = nil
    }

    public func clearAPIKey(for provider: QuickAIProvider) {
        secrets.delete(account: provider.rawValue)
    }

    public func clearConversation() {
        messages.removeAll()
        lastError = nil
        lastErrorKind = nil
    }

    public func startAsk(_ prompt: String, config: QuickAIConfig) {
        guard !isGenerating else { return }
        activeAskTask?.cancel()
        activeAskTask = Task { [weak self] in
            guard let self else { return }
            await self.ask(prompt, config: config)
        }
    }

    public func cancelGeneration() {
        activeAskTask?.cancel()
        activeAskTask = nil
        activeGenerationID = nil
        isGenerating = false
        if let last = messages.last,
            last.role == "assistant",
            last.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            messages.removeLast()
        }
    }

    @discardableResult
    public func fetchOllamaModels(endpoint: String) async -> [String] {
        do {
            let request = try Self.buildOllamaTagsRequest(endpoint: endpoint)
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return []
            }
            let models = try Self.parseOllamaModels(data: data)
            availableOllamaModels = models
            return models
        } catch {
            return []
        }
    }

    @discardableResult
    public func testConnection(config: QuickAIConfig) async -> Bool {
        isTestingConnection = true
        defer { isTestingConnection = false }

        if config.provider == .appleIntelligence {
            switch onDeviceModel.availability() {
            case .available:
                connectionSucceeded = true
                connectionStatusMessage = "Apple Intelligence ready"
                connectionStatusKind = .providerConnected(.appleIntelligence)
                return true
            case .unavailable(let reason):
                connectionSucceeded = false
                connectionStatusMessage = reason
                connectionStatusKind = .appleIntelligenceUnavailable(reason)
                return false
            }
        }

        if config.provider == .ollama {
            do {
                let request = try Self.buildOllamaTagsRequest(endpoint: config.ollamaEndpoint)
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    connectionSucceeded = false
                    connectionStatusMessage = "Invalid server response."
                    connectionStatusKind = .invalidResponse
                    return false
                }
                guard (200..<300).contains(http.statusCode) else {
                    connectionSucceeded = false
                    if let serverMsg = Self.parseServerError(data: data) {
                        connectionStatusMessage = serverMsg
                        connectionStatusKind = .serverMessage(serverMsg)
                    } else {
                        connectionStatusMessage =
                            "HTTP \(http.statusCode) from \(config.provider.displayName)."
                        connectionStatusKind = .httpError(http.statusCode, config.provider)
                    }
                    return false
                }
                let models = try Self.parseOllamaModels(data: data)
                availableOllamaModels = models
                connectionSucceeded = true
                connectionStatusMessage = "Ollama connected (\(availableOllamaModels.count) models)"
                connectionStatusKind = .ollamaConnected(availableOllamaModels.count)
                return true
            } catch {
                connectionSucceeded = false
                connectionStatusMessage = error.localizedDescription
                connectionStatusKind = .serverMessage(error.localizedDescription)
                return false
            }
        }

        guard
            let key = secrets.read(account: config.provider.rawValue)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
            !key.isEmpty
        else {
            connectionSucceeded = false
            connectionStatusMessage = "Missing API key"
            connectionStatusKind = .missingAPIKey(config.provider)
            return false
        }

        do {
            let request = try Self.buildRequest(
                history: [QuickAIMessage(role: "user", text: "Ping")],
                config: config,
                apiKey: key,
                stream: false
            )
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                connectionSucceeded = false
                connectionStatusMessage = "Invalid server response."
                connectionStatusKind = .invalidResponse
                return false
            }
            guard (200..<300).contains(http.statusCode) else {
                connectionSucceeded = false
                if let serverMsg = Self.parseServerError(data: data) {
                    connectionStatusMessage = serverMsg
                    connectionStatusKind = .serverMessage(serverMsg)
                } else {
                    connectionStatusMessage =
                        "HTTP \(http.statusCode) from \(config.provider.displayName)."
                    connectionStatusKind = .httpError(http.statusCode, config.provider)
                }
                return false
            }
            let reply = try Self.parseReply(data: data, provider: config.provider)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !reply.isEmpty else {
                connectionSucceeded = false
                connectionStatusMessage = "Empty response from \(config.provider.displayName)."
                connectionStatusKind = .emptyResponse(config.provider)
                return false
            }
            connectionSucceeded = true
            connectionStatusMessage = "\(config.provider.displayName) connected"
            connectionStatusKind = .providerConnected(config.provider)
            return true
        } catch {
            connectionSucceeded = false
            connectionStatusMessage = error.localizedDescription
            connectionStatusKind = .serverMessage(error.localizedDescription)
            return false
        }
    }

    public func ask(_ prompt: String, config: QuickAIConfig) async {
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPrompt.isEmpty, !isGenerating, !Task.isCancelled else { return }

        if config.provider == .appleIntelligence {
            await askOnDevice(trimmedPrompt)
            return
        }

        let apiKey: String?
        if config.provider.requiresAPIKey {
            guard
                let stored = secrets.read(account: config.provider.rawValue)?
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                !stored.isEmpty
            else {
                lastError = "Missing API key for \(config.provider.displayName)."
                lastErrorKind = .missingAPIKey(config.provider)
                return
            }
            apiKey = stored
        } else {
            apiKey = nil
        }

        lastError = nil
        lastErrorKind = nil
        messages.append(QuickAIMessage(role: "user", text: trimmedPrompt))
        let history = Array(messages.suffix(6))

        let generationID = UUID()
        activeGenerationID = generationID
        isGenerating = true
        defer {
            if activeGenerationID == generationID {
                isGenerating = false
                activeGenerationID = nil
            }
        }

        let assistantID = UUID()
        var didAppendPlaceholder = false
        var accumulatedText = ""

        do {
            let request = try Self.buildRequest(
                history: history, config: config, apiKey: apiKey, stream: true)
            let (bytes, response) = try await session.bytes(for: request)
            guard let http = response as? HTTPURLResponse else {
                lastError = "Invalid server response."
                lastErrorKind = .invalidResponse
                return
            }
            guard (200..<300).contains(http.statusCode) else {
                var errorData = Data()
                let maxErrorBytes = 65_536
                for try await byte in bytes {
                    try Task.checkCancellation()
                    errorData.append(byte)
                    if errorData.count >= maxErrorBytes { break }
                }
                if let serverMsg = Self.parseServerError(data: errorData) {
                    lastError = serverMsg
                    lastErrorKind = .serverMessage(serverMsg)
                } else {
                    lastError = "HTTP \(http.statusCode) from \(config.provider.displayName)."
                    lastErrorKind = .httpError(http.statusCode, config.provider)
                }
                return
            }

            var handledAsStream = false
            var fallbackLines: [String] = []

            for try await rawLine in bytes.lines {
                try Task.checkCancellation()
                let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    continue
                }

                if trimmed.hasPrefix("event:")
                    || trimmed.hasPrefix("id:")
                    || trimmed.hasPrefix("retry:")
                    || trimmed.hasPrefix(":")
                {
                    continue
                }

                if trimmed.hasPrefix("data:") {
                    handledAsStream = true
                    let payload = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                    if payload.isEmpty || payload == "[DONE]" {
                        continue
                    }
                    if let delta = try Self.parseSSEDelta(payload: payload, provider: config.provider),
                        !delta.isEmpty
                    {
                        appendDelta(
                            delta,
                            assistantID: assistantID,
                            didAppendPlaceholder: &didAppendPlaceholder,
                            accumulatedText: &accumulatedText
                        )
                    }
                    continue
                }

                if config.provider == .ollama,
                    let outcome = try Self.parseOllamaLine(trimmed)
                {
                    handledAsStream = true
                    if let delta = outcome.delta, !delta.isEmpty {
                        appendDelta(
                            delta,
                            assistantID: assistantID,
                            didAppendPlaceholder: &didAppendPlaceholder,
                            accumulatedText: &accumulatedText
                        )
                    }
                    continue
                }

                fallbackLines.append(rawLine)
            }

            if Task.isCancelled {
                removeEmptyPlaceholderIfNeeded(
                    assistantID: assistantID,
                    didAppendPlaceholder: didAppendPlaceholder,
                    accumulatedText: accumulatedText
                )
                return
            }

            if !handledAsStream, !fallbackLines.isEmpty {
                let fallbackBuffer = fallbackLines.joined(separator: "\n")
                accumulatedText = try Self.parseReply(
                    data: Data(fallbackBuffer.utf8), provider: config.provider)
            }

            let finalReply = accumulatedText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !finalReply.isEmpty else {
                if didAppendPlaceholder {
                    messages.removeAll { $0.id == assistantID }
                }
                lastError = "Empty response from \(config.provider.displayName)."
                lastErrorKind = .emptyResponse(config.provider)
                return
            }

            if didAppendPlaceholder {
                if let index = messages.lastIndex(where: { $0.id == assistantID }) {
                    messages[index].text = finalReply
                }
            } else {
                messages.append(QuickAIMessage(id: assistantID, role: "assistant", text: finalReply))
            }
        } catch is CancellationError {
            removeEmptyPlaceholderIfNeeded(
                assistantID: assistantID,
                didAppendPlaceholder: didAppendPlaceholder,
                accumulatedText: accumulatedText
            )
        } catch let urlError as URLError where urlError.code == .cancelled {
            removeEmptyPlaceholderIfNeeded(
                assistantID: assistantID,
                didAppendPlaceholder: didAppendPlaceholder,
                accumulatedText: accumulatedText
            )
        } catch {
            removeEmptyPlaceholderIfNeeded(
                assistantID: assistantID,
                didAppendPlaceholder: didAppendPlaceholder,
                accumulatedText: accumulatedText
            )
            if Task.isCancelled {
                return
            }
            lastError = error.localizedDescription
            lastErrorKind = .serverMessage(error.localizedDescription)
        }
    }

    private func askOnDevice(_ trimmedPrompt: String) async {
        if case .unavailable(let reason) = onDeviceModel.availability() {
            lastError = reason
            lastErrorKind = .appleIntelligenceUnavailable(reason)
            return
        }

        lastError = nil
        lastErrorKind = nil
        messages.append(QuickAIMessage(role: "user", text: trimmedPrompt))
        let history = Array(messages.suffix(6))
        let composedPrompt: String
        if history.count <= 1 {
            composedPrompt = trimmedPrompt
        } else {
            composedPrompt = history.map { entry in
                let speaker = entry.role == "assistant" ? "Assistant" : "User"
                return "\(speaker): \(entry.text)"
            }.joined(separator: "\n")
        }

        let generationID = UUID()
        activeGenerationID = generationID
        isGenerating = true
        defer {
            if activeGenerationID == generationID {
                isGenerating = false
                activeGenerationID = nil
            }
        }

        let assistantID = UUID()
        var didAppendPlaceholder = false
        var latestText = ""

        do {
            let result = try await onDeviceModel.streamReply(
                prompt: composedPrompt,
                systemInstruction: Self.systemInstruction
            ) { @MainActor [weak self] partial in
                guard let self, self.activeGenerationID == generationID else { return }
                let cleaned = partial
                guard !cleaned.isEmpty else { return }
                if !self.messages.contains(where: { $0.id == assistantID }) {
                    self.messages.append(QuickAIMessage(id: assistantID, role: "assistant", text: cleaned))
                } else if let idx = self.messages.lastIndex(where: { $0.id == assistantID }) {
                    self.messages[idx].text = cleaned
                }
            }
            didAppendPlaceholder = messages.contains(where: { $0.id == assistantID })
            latestText = result

            if Task.isCancelled {
                removeEmptyPlaceholderIfNeeded(
                    assistantID: assistantID,
                    didAppendPlaceholder: didAppendPlaceholder,
                    accumulatedText: latestText)
                return
            }

            let finalReply = latestText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !finalReply.isEmpty else {
                messages.removeAll { $0.id == assistantID }
                lastError = "Empty response from Apple Intelligence."
                lastErrorKind = .emptyResponse(.appleIntelligence)
                return
            }

            if let idx = messages.lastIndex(where: { $0.id == assistantID }) {
                messages[idx].text = finalReply
            } else {
                messages.append(QuickAIMessage(id: assistantID, role: "assistant", text: finalReply))
            }
        } catch is CancellationError {
            didAppendPlaceholder = messages.contains(where: { $0.id == assistantID })
            removeEmptyPlaceholderIfNeeded(
                assistantID: assistantID,
                didAppendPlaceholder: didAppendPlaceholder,
                accumulatedText: latestText)
        } catch {
            didAppendPlaceholder = messages.contains(where: { $0.id == assistantID })
            removeEmptyPlaceholderIfNeeded(
                assistantID: assistantID,
                didAppendPlaceholder: didAppendPlaceholder,
                accumulatedText: latestText)
            if Task.isCancelled { return }
            lastError = error.localizedDescription
            lastErrorKind = .serverMessage(error.localizedDescription)
        }
    }

    private func removeEmptyPlaceholderIfNeeded(
        assistantID: UUID,
        didAppendPlaceholder: Bool,
        accumulatedText: String
    ) {
        if didAppendPlaceholder,
            accumulatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            messages.removeAll { $0.id == assistantID }
        }
    }

    private func appendDelta(
        _ delta: String,
        assistantID: UUID,
        didAppendPlaceholder: inout Bool,
        accumulatedText: inout String
    ) {
        if !didAppendPlaceholder {
            messages.append(QuickAIMessage(id: assistantID, role: "assistant", text: ""))
            didAppendPlaceholder = true
        }
        accumulatedText += delta
        if let index = messages.lastIndex(where: { $0.id == assistantID }) {
            messages[index].text = accumulatedText
        }
    }

    private static func normalizedOllamaBase(_ endpoint: String) -> String {
        let rawBase =
            endpoint
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return rawBase.isEmpty ? "http://127.0.0.1:11434" : rawBase
    }

    /// Allows plaintext HTTP only for loopback hosts (`127.0.0.1`, `localhost`, `::1`); remote hosts must use HTTPS.
    public static func validateOllamaBaseURL(_ endpoint: String) throws -> URL {
        let base = normalizedOllamaBase(endpoint)
        guard let url = URL(string: base),
            let scheme = url.scheme?.lowercased(),
            let host = url.host?.lowercased(),
            !host.isEmpty
        else {
            throw URLError(.badURL)
        }
        if scheme == "https" {
            return url
        }
        if scheme == "http", host == "127.0.0.1" || host == "localhost" || host == "::1" || host == "[::1]" {
            return url
        }
        throw QuickAIStreamError(message: "Remote Ollama endpoints must use HTTPS.")
    }

    private static func buildOllamaTagsRequest(endpoint: String) throws -> URLRequest {
        let baseURL = try validateOllamaBaseURL(endpoint)
        let url = baseURL.appendingPathComponent("api/tags")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 6
        return request
    }

    private static func parseOllamaModels(data: Data) throws -> [String] {
        let decoded = try JSONDecoder().decode(OllamaTagsResponse.self, from: data)
        var seen = Set<String>()
        var names: [String] = []
        for entry in decoded.models ?? [] {
            guard
                let name = entry.name?.trimmingCharacters(in: .whitespacesAndNewlines),
                !name.isEmpty
            else {
                continue
            }
            if seen.insert(name).inserted {
                names.append(name)
            }
        }
        return names
    }

    private static func buildRequest(
        history: [QuickAIMessage], config: QuickAIConfig, apiKey: String?, stream: Bool
    ) throws -> URLRequest {
        let model = config.resolvedModel
        let encoder = JSONEncoder()

        switch config.provider {
        case .appleIntelligence:
            throw QuickAIStreamError(message: "Apple Intelligence runs on-device without HTTP.")

        case .ollama:
            let baseURL = try validateOllamaBaseURL(config.ollamaEndpoint)
            let url = baseURL.appendingPathComponent("api/generate")
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let prompt: String
            if history.count <= 1 {
                prompt = history.first?.text ?? ""
            } else {
                var turns: [String] = []
                for entry in history {
                    let speaker = entry.role == "assistant" ? "Assistant" : "User"
                    turns.append("\(speaker): \(entry.text)")
                }
                prompt = turns.joined(separator: "\n")
            }
            request.httpBody = try encoder.encode(
                OllamaRequest(
                    model: model, prompt: prompt, system: systemInstruction, stream: stream))
            return request

        case .openAI:
            guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
                throw URLError(.badURL)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if let apiKey {
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }
            let payloadMessages =
                [OpenAIRequest.Message(role: "system", content: systemInstruction)]
                + history.map { OpenAIRequest.Message(role: $0.role, content: $0.text) }
            request.httpBody = try encoder.encode(
                OpenAIRequest(
                    model: model,
                    stream: stream,
                    messages: payloadMessages))
            return request

        case .anthropic:
            guard let url = URL(string: "https://api.anthropic.com/v1/messages") else {
                throw URLError(.badURL)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if let apiKey {
                request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            }
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            let payloadMessages = history.map {
                AnthropicRequest.Message(role: $0.role, content: $0.text)
            }
            request.httpBody = try encoder.encode(
                AnthropicRequest(
                    model: model,
                    system: systemInstruction,
                    maxTokens: 300,
                    stream: stream,
                    messages: payloadMessages))
            return request

        case .gemini:
            let encodedModel =
                model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
            let endpointAction = stream ? "streamGenerateContent?alt=sse" : "generateContent"
            guard
                let url = URL(
                    string:
                        "https://generativelanguage.googleapis.com/v1beta/models/\(encodedModel):\(endpointAction)"
                )
            else {
                throw URLError(.badURL)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if let apiKey {
                request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
            }
            let contents = history.map { entry in
                GeminiRequest.Content(
                    role: entry.role == "assistant" ? "model" : "user",
                    parts: [.init(text: entry.text)]
                )
            }
            request.httpBody = try encoder.encode(
                GeminiRequest(
                    systemInstruction: .init(role: nil, parts: [.init(text: systemInstruction)]),
                    contents: contents))
            return request
        }
    }

    private static func parseOllamaLine(_ line: String) throws -> (delta: String?, done: Bool)? {
        let data = Data(line.utf8)
        guard let decoded = try? JSONDecoder().decode(OllamaStreamChunk.self, from: data) else {
            return nil
        }
        if let errorMessage = decoded.error, !errorMessage.isEmpty {
            throw QuickAIStreamError(message: errorMessage)
        }
        guard decoded.response != nil || decoded.done != nil else {
            return nil
        }
        return (decoded.response, decoded.done ?? false)
    }

    private static func parseSSEDelta(
        payload: String, provider: QuickAIProvider
    ) throws -> String? {
        let data = Data(payload.utf8)
        let decoder = JSONDecoder()

        switch provider {
        case .appleIntelligence:
            return nil

        case .ollama:
            let decoded = try decoder.decode(OllamaStreamChunk.self, from: data)
            if let errorMessage = decoded.error, !errorMessage.isEmpty {
                throw QuickAIStreamError(message: errorMessage)
            }
            return decoded.response

        case .openAI:
            let decoded = try decoder.decode(OpenAIStreamChunk.self, from: data)
            guard let choice = decoded.choices?.first else {
                if let errorMessage = parseServerError(data: data) {
                    throw QuickAIStreamError(message: errorMessage)
                }
                return nil
            }
            return choice.delta?.content ?? choice.message?.content

        case .anthropic:
            let decoded = try decoder.decode(AnthropicStreamChunk.self, from: data)
            if decoded.type == "error", let errorMessage = parseServerError(data: data) {
                throw QuickAIStreamError(message: errorMessage)
            }
            if decoded.type == "content_block_delta" {
                return decoded.delta?.text
            }
            if decoded.type == nil || decoded.type == "message" {
                return decoded.content?.first?.text
            }
            return nil

        case .gemini:
            let decoded = try decoder.decode(GeminiResponse.self, from: data)
            if decoded.candidates == nil, let errorMessage = parseServerError(data: data) {
                throw QuickAIStreamError(message: errorMessage)
            }
            return extractGeminiText(from: decoded)
        }
    }

    private static func parseReply(data: Data, provider: QuickAIProvider) throws -> String {
        let decoder = JSONDecoder()
        switch provider {
        case .appleIntelligence:
            return ""
        case .ollama:
            let decoded = try decoder.decode(OllamaResponse.self, from: data)
            return decoded.response ?? ""
        case .openAI:
            let decoded = try decoder.decode(OpenAIResponse.self, from: data)
            return decoded.choices?.first?.message.content ?? ""
        case .anthropic:
            let decoded = try decoder.decode(AnthropicResponse.self, from: data)
            return decoded.content?.first?.text ?? ""
        case .gemini:
            if let decoded = try? decoder.decode(GeminiResponse.self, from: data) {
                return extractGeminiText(from: decoded)
            }
            let arrayDecoded = try decoder.decode([GeminiResponse].self, from: data)
            var combined = ""
            for item in arrayDecoded {
                combined += extractGeminiText(from: item)
            }
            return combined
        }
    }

    private static func extractGeminiText(from response: GeminiResponse) -> String {
        guard let parts = response.candidates?.first?.content?.parts else { return "" }
        var output = ""
        for part in parts {
            if let text = part.text {
                output += text
            }
        }
        return output
    }

    private static func parseServerError(data: Data) -> String? {
        if let envelope = try? JSONDecoder().decode(ErrorEnvelope.self, from: data),
            let msg = envelope.error?.message, !msg.isEmpty
        {
            return msg
        }
        if let flat = try? JSONDecoder().decode(FlatErrorEnvelope.self, from: data),
            let msg = flat.error, !msg.isEmpty
        {
            return msg
        }
        return nil
    }
}

private struct QuickAIStreamError: LocalizedError, Sendable {
    let message: String

    var errorDescription: String? {
        message
    }
}

private struct OllamaTagsResponse: Decodable {
    struct ModelEntry: Decodable {
        var name: String?
    }
    var models: [ModelEntry]?
}

private struct OllamaRequest: Encodable {
    var model: String
    var prompt: String
    var system: String
    var stream: Bool
}

private struct OllamaResponse: Decodable {
    var response: String?
}

private struct OllamaStreamChunk: Decodable {
    var response: String?
    var done: Bool?
    var error: String?
}

private struct OpenAIRequest: Encodable {
    struct Message: Encodable {
        var role: String
        var content: String
    }
    var model: String
    var stream: Bool
    var messages: [Message]
}

private struct OpenAIResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            var content: String?
        }
        var message: Message
    }
    var choices: [Choice]?
}

private struct OpenAIStreamChunk: Decodable {
    struct Choice: Decodable {
        struct ContentPayload: Decodable {
            var content: String?
        }
        var delta: ContentPayload?
        var message: ContentPayload?
    }
    var choices: [Choice]?
}

private struct AnthropicRequest: Encodable {
    struct Message: Encodable {
        var role: String
        var content: String
    }
    var model: String
    var system: String
    var maxTokens: Int
    var stream: Bool
    var messages: [Message]

    enum CodingKeys: String, CodingKey {
        case model
        case system
        case maxTokens = "max_tokens"
        case stream
        case messages
    }
}

private struct AnthropicResponse: Decodable {
    struct ContentBlock: Decodable {
        var text: String?
    }
    var content: [ContentBlock]?
}

private struct AnthropicStreamChunk: Decodable {
    struct Delta: Decodable {
        var type: String?
        var text: String?
    }
    struct ContentBlock: Decodable {
        var text: String?
    }
    var type: String?
    var delta: Delta?
    var content: [ContentBlock]?
}

private struct GeminiRequest: Encodable {
    struct Part: Encodable {
        var text: String
    }
    struct Content: Encodable {
        var role: String?
        var parts: [Part]
    }
    var systemInstruction: Content
    var contents: [Content]

    enum CodingKeys: String, CodingKey {
        case systemInstruction = "system_instruction"
        case contents
    }
}

private struct GeminiResponse: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                var text: String?
            }
            var parts: [Part]?
        }
        var content: Content?
    }
    var candidates: [Candidate]?
}

private struct ErrorEnvelope: Decodable {
    struct Detail: Decodable {
        var message: String?
    }
    var error: Detail?
}

private struct FlatErrorEnvelope: Decodable {
    var error: String?
}

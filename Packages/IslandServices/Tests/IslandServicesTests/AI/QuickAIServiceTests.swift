import Foundation
import IslandCore
import Testing

@testable import IslandServices

@Suite(.serialized) struct QuickAIServiceTests {
    @Test @MainActor func ollamaRequestAndResponseWithoutAPIKey() async throws {
        let secrets = InMemorySecretStore()
        let (session, sessionID) = StubURLProtocol.makeSession { request in
            #expect(request.url?.absoluteString == "http://127.0.0.1:11434/api/generate")
            #expect(request.httpMethod == "POST")
            if let body = StubURLProtocol.readBody(from: request),
                let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            {
                #expect(json["model"] as? String == "llama3.2")
                #expect(json["prompt"] as? String == "What is Swift?")
                #expect(json["stream"] as? Bool == true)
            } else {
                Issue.record("Expected JSON body for Ollama request")
            }
            let payload = Data(#"{"response":"Swift is a compiled language by Apple."}"#.utf8)
            return (200, payload)
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        #expect(service.hasAPIKey(for: .ollama) == true)

        await service.ask("What is Swift?", config: QuickAIConfig(provider: .ollama))

        #expect(service.lastError == nil)
        #expect(service.isGenerating == false)
        #expect(service.messages.count == 2)
        #expect(service.messages[0].role == "user")
        #expect(service.messages[0].text == "What is Swift?")
        #expect(service.messages[1].role == "assistant")
        #expect(service.messages[1].text == "Swift is a compiled language by Apple.")
    }

    @Test @MainActor func openAIAndGeminiHeadersAndResponsesWithSecretStore() async throws {
        let secrets = InMemorySecretStore()
        let (session, sessionID) = StubURLProtocol.makeSession { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString == "https://api.openai.com/v1/chat/completions" {
                #expect(
                    request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test-openai")
                let payload = Data(
                    #"{"choices":[{"message":{"content":"Actors isolate mutable state."}}]}"#.utf8)
                return (200, payload)
            }
            if urlString
                == "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse"
            {
                #expect(request.value(forHTTPHeaderField: "x-goog-api-key") == "AIza-test-gemini")
                #expect(urlString.contains("AIza") == false)
                let payload = Data(
                    #"{"candidates":[{"content":{"parts":[{"text":"Gemini reply text."}]}}]}"#.utf8)
                return (200, payload)
            }
            return (404, Data())
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        service.saveAPIKey("sk-test-openai", for: .openAI)
        service.saveAPIKey("AIza-test-gemini", for: .gemini)
        #expect(service.hasAPIKey(for: .openAI) == true)
        #expect(service.hasAPIKey(for: .gemini) == true)

        await service.ask("Explain actors", config: QuickAIConfig(provider: .openAI))
        #expect(service.lastError == nil)
        #expect(service.messages.last?.text == "Actors isolate mutable state.")

        await service.ask("Hi Gemini", config: QuickAIConfig(provider: .gemini))
        #expect(service.lastError == nil)
        #expect(service.messages.last?.text == "Gemini reply text.")

        service.clearAPIKey(for: .openAI)
        #expect(service.hasAPIKey(for: .openAI) == false)
    }

    @Test @MainActor func missingAPIKeyForOpenAISetsErrorWithoutNetworkCall() async {
        let secrets = InMemorySecretStore()
        let counter = CallCounter()
        let (session, sessionID) = StubURLProtocol.makeSession { _ in
            counter.increment()
            return (200, Data())
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        #expect(service.hasAPIKey(for: .openAI) == false)

        await service.ask("Hello", config: QuickAIConfig(provider: .openAI))

        #expect(counter.count == 0)
        #expect(service.lastError != nil)
        #expect(service.messages.isEmpty)
        #expect(service.isGenerating == false)
    }

    @Test @MainActor func fetchOllamaModelsParsesAndDeduplicatesTagsEndpoint() async {
        let secrets = InMemorySecretStore()
        let (session, sessionID) = StubURLProtocol.makeSession { request in
            #expect(request.url?.absoluteString == "http://127.0.0.1:11434/api/tags")
            #expect(request.httpMethod == "GET")
            let payload = Data(
                #"{"models":[{"name":"llama3.2:latest"},{"name":"qwen2.5:7b"},{"name":"llama3.2:latest"},{"name":"   "}]}"#
                    .utf8)
            return (200, payload)
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        let models = await service.fetchOllamaModels(endpoint: "  http://127.0.0.1:11434/// ")

        #expect(models == ["llama3.2:latest", "qwen2.5:7b"])
        #expect(service.availableOllamaModels == ["llama3.2:latest", "qwen2.5:7b"])
    }

    @Test @MainActor func streamingNDJSONForOllamaAndSSEForOpenAIAssembleAssistantReply() async {
        let secrets = InMemorySecretStore()
        let (session, sessionID) = StubURLProtocol.makeChunkedSession { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString == "http://127.0.0.1:11434/api/generate" {
                let chunks: [Data] = [
                    Data(#"{"model":"llama3.2","response":"Swift ","done":false}"#.utf8 + [0x0A]),
                    Data(#"{"model":"llama3.2","response":"streams ","done":false}"#.utf8 + [0x0A]),
                    Data(
                        #"{"model":"llama3.2","response":"tokens.","done":false}"#.utf8 + [0x0A]
                            + #"{"model":"llama3.2","response":"","done":true}"#.utf8 + [0x0A]),
                ]
                return (200, chunks)
            }
            if urlString == "https://api.openai.com/v1/chat/completions" {
                if let body = StubURLProtocol.readBody(from: request),
                    let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
                {
                    #expect(json["stream"] as? Bool == true)
                } else {
                    Issue.record("Expected JSON body for OpenAI streaming request")
                }
                let chunks: [Data] = [
                    Data(
                        "data: {\"choices\":[{\"delta\":{\"role\":\"assistant\",\"content\":\"\"}}]}\n\n"
                            .utf8),
                    Data("data: {\"choices\":[{\"delta\":{\"content\":\"SSE \"}}]}\n\n".utf8),
                    Data(
                        "data: {\"choices\":[{\"delta\":{\"content\":\"assembled.\"}}]}\n\ndata: [DONE]\n\n"
                            .utf8),
                ]
                return (200, chunks)
            }
            return (404, [])
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        service.saveAPIKey("sk-stream-openai", for: .openAI)

        await service.ask("Stream Ollama", config: QuickAIConfig(provider: .ollama))
        #expect(service.lastError == nil)
        #expect(service.isGenerating == false)
        #expect(service.messages.count == 2)
        #expect(service.messages[1].role == "assistant")
        #expect(service.messages[1].text == "Swift streams tokens.")

        await service.ask("Stream OpenAI", config: QuickAIConfig(provider: .openAI))
        #expect(service.lastError == nil)
        #expect(service.isGenerating == false)
        #expect(service.messages.count == 4)
        #expect(service.messages[3].role == "assistant")
        #expect(service.messages[3].text == "SSE assembled.")
    }

    @Test @MainActor func testConnectionReportsSuccessAndFailureStates() async {
        let secrets = InMemorySecretStore()
        let ollamaShouldSucceed = AtomicFlag(initial: true)
        let openAIShouldSucceed = AtomicFlag(initial: true)

        let (session, sessionID) = StubURLProtocol.makeSession { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString == "http://127.0.0.1:11434/api/tags" {
                if ollamaShouldSucceed.get() {
                    let payload = Data(
                        #"{"models":[{"name":"llama3.2:latest"},{"name":"mistral:7b"}]}"#.utf8)
                    return (200, payload)
                }
                let errorPayload = Data(#"{"error":"Ollama daemon offline"}"#.utf8)
                return (503, errorPayload)
            }
            if urlString == "https://api.openai.com/v1/chat/completions" {
                if let body = StubURLProtocol.readBody(from: request),
                    let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
                {
                    #expect(json["stream"] as? Bool == false)
                }
                if openAIShouldSucceed.get() {
                    let payload = Data(
                        #"{"choices":[{"message":{"content":"Pong"}}]}"#.utf8)
                    return (200, payload)
                }
                let errorPayload = Data(
                    #"{"error":{"message":"Incorrect API key provided"}}"#.utf8)
                return (401, errorPayload)
            }
            return (404, Data())
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)

        let ollamaOK = await service.testConnection(config: QuickAIConfig(provider: .ollama))
        #expect(ollamaOK == true)
        #expect(service.isTestingConnection == false)
        #expect(service.connectionSucceeded == true)
        #expect(service.connectionStatusMessage == "Ollama connected (2 models)")
        #expect(service.connectionStatusKind == .ollamaConnected(2))
        #expect(service.availableOllamaModels == ["llama3.2:latest", "mistral:7b"])

        ollamaShouldSucceed.set(false)
        let ollamaFail = await service.testConnection(config: QuickAIConfig(provider: .ollama))
        #expect(ollamaFail == false)
        #expect(service.connectionSucceeded == false)
        #expect(service.connectionStatusMessage == "Ollama daemon offline")
        #expect(service.connectionStatusKind == .serverMessage("Ollama daemon offline"))

        let missingKeyOK = await service.testConnection(config: QuickAIConfig(provider: .openAI))
        #expect(missingKeyOK == false)
        #expect(service.connectionSucceeded == false)
        #expect(service.connectionStatusMessage == "Missing API key")
        #expect(service.connectionStatusKind == .missingAPIKey(.openAI))

        service.saveAPIKey("sk-valid", for: .openAI)
        let openAIOK = await service.testConnection(config: QuickAIConfig(provider: .openAI))
        #expect(openAIOK == true)
        #expect(service.connectionSucceeded == true)
        #expect(service.connectionStatusMessage == "OpenAI connected")
        #expect(service.connectionStatusKind == .providerConnected(.openAI))

        openAIShouldSucceed.set(false)
        let openAIFail = await service.testConnection(config: QuickAIConfig(provider: .openAI))
        #expect(openAIFail == false)
        #expect(service.connectionSucceeded == false)
        #expect(service.connectionStatusMessage == "Incorrect API key provided")
        #expect(service.connectionStatusKind == .serverMessage("Incorrect API key provided"))
    }

    @Test @MainActor func multiTurnHistoryIncludesPriorTurnsForOpenAIAndOllama() async {
        let secrets = InMemorySecretStore()
        let openAICallCount = CallCounter()
        let ollamaCallCount = CallCounter()
        let capturedOpenAIMessages = CapturedMessagesBox()
        let capturedOllamaPrompt = CapturedStringBox()

        let (session, sessionID) = StubURLProtocol.makeSession { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString == "https://api.openai.com/v1/chat/completions" {
                openAICallCount.increment()
                if let body = StubURLProtocol.readBody(from: request),
                    let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
                    let rawMessages = json["messages"] as? [[String: Any]]
                {
                    var pairs: [(String, String)] = []
                    for item in rawMessages {
                        if let role = item["role"] as? String,
                            let content = item["content"] as? String
                        {
                            pairs.append((role, content))
                        }
                    }
                    capturedOpenAIMessages.set(pairs)
                }
                let reply = openAICallCount.count == 1 ? "Swift uses actors." : "Yes, Sendable checks them."
                let payload = Data(
                    #"{"choices":[{"message":{"content":"\#(reply)"}}]}"#.utf8)
                return (200, payload)
            }
            if urlString == "http://127.0.0.1:11434/api/generate" {
                ollamaCallCount.increment()
                if let body = StubURLProtocol.readBody(from: request),
                    let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
                    let prompt = json["prompt"] as? String
                {
                    capturedOllamaPrompt.set(prompt)
                }
                let reply = ollamaCallCount.count == 1 ? "Local model reply." : "Follow-up local reply."
                let payload = Data(#"{"response":"\#(reply)"}"#.utf8)
                return (200, payload)
            }
            return (404, Data())
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let openAIService = QuickAIService(session: session, secrets: secrets)
        openAIService.saveAPIKey("sk-multi-turn", for: .openAI)
        await openAIService.ask("How does Swift isolate state?", config: QuickAIConfig(provider: .openAI))
        await openAIService.ask("What about Sendable?", config: QuickAIConfig(provider: .openAI))

        let openAITurns = capturedOpenAIMessages.get()
        #expect(openAITurns.count == 4)
        #expect(openAITurns[0].0 == "system")
        #expect(openAITurns[1].0 == "user")
        #expect(openAITurns[1].1 == "How does Swift isolate state?")
        #expect(openAITurns[2].0 == "assistant")
        #expect(openAITurns[2].1 == "Swift uses actors.")
        #expect(openAITurns[3].0 == "user")
        #expect(openAITurns[3].1 == "What about Sendable?")

        let ollamaService = QuickAIService(session: session, secrets: secrets)
        await ollamaService.ask("First local question", config: QuickAIConfig(provider: .ollama))
        #expect(capturedOllamaPrompt.get() == "First local question")

        await ollamaService.ask("Second local question", config: QuickAIConfig(provider: .ollama))
        #expect(
            capturedOllamaPrompt.get()
                == "User: First local question\nAssistant: Local model reply.\nUser: Second local question"
        )
    }

    @Test @MainActor func cancelGenerationStopsInFlightRequestCleanly() async throws {
        let secrets = InMemorySecretStore()
        let requestStarted = AtomicFlag(initial: false)
        let (session, sessionID) = StubURLProtocol.makeHangingSession { _ in
            requestStarted.set(true)
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let service = QuickAIService(session: session, secrets: secrets)
        service.startAsk("Long running question", config: QuickAIConfig(provider: .ollama))

        var waited = 0
        while (!requestStarted.get() || !service.isGenerating) && waited < 200 {
            try await Task.sleep(for: .milliseconds(5))
            waited += 1
        }
        #expect(requestStarted.get() == true)
        #expect(service.isGenerating == true)

        service.cancelGeneration()
        #expect(service.isGenerating == false)

        try await Task.sleep(for: .milliseconds(30))
        #expect(service.isGenerating == false)
        #expect(service.lastError == nil)
        #expect(service.lastErrorKind == nil)
        #expect(service.messages.count == 1)
        #expect(service.messages[0].role == "user")
    }

    @Test @MainActor func remotePlaintextOllamaEndpointIsRejectedWithoutNetworkCall() async {
        let secrets = InMemorySecretStore()
        let counter = CallCounter()
        let (session, sessionID) = StubURLProtocol.makeSession { _ in
            counter.increment()
            return (200, Data(#"{"response":"should not send"}"#.utf8))
        }
        defer { StubURLProtocol.unregister(sessionID) }

        #expect(throws: Error.self) {
            _ = try QuickAIService.validateOllamaBaseURL("http://remote-host.example:11434")
        }
        #expect((try? QuickAIService.validateOllamaBaseURL("http://127.0.0.1:11434")) != nil)
        #expect((try? QuickAIService.validateOllamaBaseURL("http://localhost:11434")) != nil)
        #expect((try? QuickAIService.validateOllamaBaseURL("https://ollama.example.com")) != nil)

        let service = QuickAIService(session: session, secrets: secrets)
        var config = QuickAIConfig(provider: .ollama)
        config.ollamaEndpoint = "http://remote-host.example:11434"
        await service.ask("Secret clipboard snippet", config: config)

        #expect(counter.count == 0)
        #expect(service.lastError != nil)
    }

    @Test @MainActor func appleIntelligenceStreamsOnDeviceWithoutAPIKeyOrNetwork() async {
        let secrets = InMemorySecretStore()
        let counter = CallCounter()
        let (session, sessionID) = StubURLProtocol.makeSession { _ in
            counter.increment()
            return (200, Data())
        }
        defer { StubURLProtocol.unregister(sessionID) }

        let fakeModel = FakeOnDeviceModel(
            state: .available,
            partials: ["On-device ", "On-device Apple Intelligence reply."])
        let service = QuickAIService(session: session, secrets: secrets, onDeviceModel: fakeModel)
        #expect(service.hasAPIKey(for: .appleIntelligence) == true)

        let ok = await service.testConnection(config: QuickAIConfig(provider: .appleIntelligence))
        #expect(ok == true)
        #expect(service.connectionStatusKind == .providerConnected(.appleIntelligence))

        await service.ask("Summarize this note", config: QuickAIConfig(provider: .appleIntelligence))
        #expect(counter.count == 0)
        #expect(service.lastError == nil)
        #expect(service.messages.count == 2)
        #expect(service.messages[1].text == "On-device Apple Intelligence reply.")

        let unavailableService = QuickAIService(
            session: session,
            secrets: secrets,
            onDeviceModel: FakeOnDeviceModel(state: .unavailable("Apple Intelligence disabled"), partials: []))
        let failOK = await unavailableService.testConnection(config: QuickAIConfig(provider: .appleIntelligence))
        #expect(failOK == false)
        #expect(unavailableService.connectionStatusKind == .appleIntelligenceUnavailable("Apple Intelligence disabled"))
        await unavailableService.ask("Hi", config: QuickAIConfig(provider: .appleIntelligence))
        #expect(unavailableService.lastErrorKind == .appleIntelligenceUnavailable("Apple Intelligence disabled"))
    }
}

private struct FakeOnDeviceModel: OnDeviceLanguageModelProviding {
    let state: OnDeviceModelAvailability
    let partials: [String]

    func availability() -> OnDeviceModelAvailability { state }

    func streamReply(
        prompt: String,
        systemInstruction: String,
        onPartial: @escaping @Sendable (String) async -> Void
    ) async throws -> String {
        for chunk in partials {
            await onPartial(chunk)
        }
        return partials.last ?? ""
    }
}

private final class CapturedMessagesBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value: [(String, String)] = []

    func get() -> [(String, String)] {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ newValue: [(String, String)]) {
        lock.lock()
        defer { lock.unlock() }
        value = newValue
    }
}

private final class CapturedStringBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value = ""

    func get() -> String {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ newValue: String) {
        lock.lock()
        defer { lock.unlock() }
        value = newValue
    }
}

private final class InMemorySecretStore: SecretStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: String] = [:]

    func read(account: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return values[account]
    }

    func save(_ secret: String, account: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        values[account] = secret
        return true
    }

    func delete(account: String) {
        lock.lock()
        defer { lock.unlock() }
        values.removeValue(forKey: account)
    }
}

private final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func increment() {
        lock.lock()
        defer { lock.unlock() }
        value += 1
    }
}

private final class AtomicFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Bool

    init(initial: Bool) {
        self.value = initial
    }

    func get() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ newValue: Bool) {
        lock.lock()
        defer { lock.unlock() }
        value = newValue
    }
}

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = @Sendable (URLRequest) -> (Int, Data)
    typealias ChunkedHandler = @Sendable (URLRequest) -> (Int, [Data])
    typealias HangingHandler = @Sendable (URLRequest) -> Void

    enum Mode: Sendable {
        case chunked(ChunkedHandler)
        case hanging(HangingHandler)
    }

    private static let headerName = "X-Lunula-Test-Session"
    private static let registry = HandlerRegistry()

    static func makeSession(handler: @escaping Handler) -> (URLSession, String) {
        makeChunkedSession { request in
            let (status, data) = handler(request)
            return (status, [data])
        }
    }

    static func makeChunkedSession(handler: @escaping ChunkedHandler) -> (URLSession, String) {
        let id = UUID().uuidString
        registry.set(.chunked(handler), for: id)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        config.httpAdditionalHeaders = [headerName: id]
        return (URLSession(configuration: config), id)
    }

    static func makeHangingSession(onStart: @escaping HangingHandler) -> (URLSession, String) {
        let id = UUID().uuidString
        registry.set(.hanging(onStart), for: id)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        config.httpAdditionalHeaders = [headerName: id]
        return (URLSession(configuration: config), id)
    }

    static func unregister(_ id: String) {
        registry.remove(id)
    }

    static func readBody(from request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var output = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read > 0 {
                output.append(buffer, count: read)
            } else {
                break
            }
        }
        return output
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard
            let sessionID = request.value(forHTTPHeaderField: Self.headerName),
            let mode = Self.registry.get(sessionID),
            let url = request.url
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        switch mode {
        case .chunked(let handler):
            let (status, chunks) = handler(request)
            guard
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            for chunk in chunks where !chunk.isEmpty {
                client?.urlProtocol(self, didLoad: chunk)
            }
            client?.urlProtocolDidFinishLoading(self)

        case .hanging(let onStart):
            onStart(request)
            if let response = HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)
            {
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            }
        }
    }

    override func stopLoading() {}
}

private final class HandlerRegistry: @unchecked Sendable {
    private let lock = NSLock()
    private var handlers: [String: StubURLProtocol.Mode] = [:]

    func set(_ mode: StubURLProtocol.Mode, for id: String) {
        lock.lock()
        defer { lock.unlock() }
        handlers[id] = mode
    }

    func get(_ id: String) -> StubURLProtocol.Mode? {
        lock.lock()
        defer { lock.unlock() }
        return handlers[id]
    }

    func remove(_ id: String) {
        lock.lock()
        defer { lock.unlock() }
        handlers.removeValue(forKey: id)
    }
}

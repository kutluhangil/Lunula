import Foundation
import IslandCore
import Network
import Observation
import Security
import os

public enum AgentBridgeError: Error, Sendable {
    case failedToBind
    case listenerFailed
}

/// Loopback-only (`127.0.0.1`) HTTP bridge allowing CLI AI agent hooks (Claude Code, Codex, Cursor)
/// to request interactive Allow/Deny decisions from the Lunula notch inside App Sandbox.
@MainActor @Observable public final class AgentBridgeService {
    private final class SingleShotDecision: @unchecked Sendable {
        private let lock = OSAllocatedUnfairLock<CheckedContinuation<AgentBridgeDecision, Never>?>(initialState: nil)

        func install(_ continuation: CheckedContinuation<AgentBridgeDecision, Never>) {
            lock.withLock { $0 = continuation }
        }

        func resolve(_ decision: AgentBridgeDecision) {
            let continuation = lock.withLock { current -> CheckedContinuation<AgentBridgeDecision, Never>? in
                let saved = current
                current = nil
                return saved
            }
            continuation?.resume(returning: decision)
        }
    }

    private final class SingleShotQuestion: @unchecked Sendable {
        private let lock = OSAllocatedUnfairLock<CheckedContinuation<AgentQuestionResponse, Never>?>(initialState: nil)

        func install(_ continuation: CheckedContinuation<AgentQuestionResponse, Never>) {
            lock.withLock { $0 = continuation }
        }

        func resolve(_ response: AgentQuestionResponse) {
            let continuation = lock.withLock { current -> CheckedContinuation<AgentQuestionResponse, Never>? in
                let saved = current
                current = nil
                return saved
            }
            continuation?.resume(returning: response)
        }
    }

    private final class StartWaiter: @unchecked Sendable {
        private let lock = OSAllocatedUnfairLock<CheckedContinuation<UInt16, Error>?>(initialState: nil)

        func install(_ continuation: CheckedContinuation<UInt16, Error>) {
            lock.withLock { $0 = continuation }
        }

        func finish(_ result: Result<UInt16, Error>) {
            let continuation = lock.withLock { current -> CheckedContinuation<UInt16, Error>? in
                let saved = current
                current = nil
                return saved
            }
            continuation?.resume(with: result)
        }
    }

    private final class ReadTimer: @unchecked Sendable {
        private let lock = OSAllocatedUnfairLock<Task<Void, Never>?>(initialState: nil)

        func schedule(after seconds: Double, action: @escaping @Sendable () -> Void) {
            let task = Task.detached {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { return }
                action()
            }
            lock.withLock { $0 = task }
        }

        func cancel() {
            let task = lock.withLock { current -> Task<Void, Never>? in
                let saved = current
                current = nil
                return saved
            }
            task?.cancel()
        }
    }

    private nonisolated static let maxConcurrentConnections = 16
    private nonisolated static let readTimeoutSeconds: Double = 10

    @ObservationIgnored public let descriptorURL: URL
    @ObservationIgnored private let queue = DispatchQueue(label: "com.kutluhangul.lunula.agent-bridge")
    @ObservationIgnored private let activeConnections = OSAllocatedUnfairLock<Int>(initialState: 0)
    @ObservationIgnored private var listener: NWListener?
    @ObservationIgnored private var sessionToken = ""
    @ObservationIgnored private var waiters: [String: SingleShotDecision] = [:]
    @ObservationIgnored private var questionWaiters: [String: SingleShotQuestion] = [:]
    @ObservationIgnored private var planWaiters: [String: SingleShotDecision] = [:]
    @ObservationIgnored private var pendingMediaCommands: [(command: BrowserMediaCommandPayload, enqueuedAt: Date)] = []
    @ObservationIgnored private var rateLimiter = RateLimiter(limit: 30, window: 10)

    @ObservationIgnored public var onApprovalRequested: (@MainActor (AgentApprovalRequest) -> Void)?
    @ObservationIgnored public var onApprovalCancelled: (@MainActor (String) -> Void)?
    @ObservationIgnored public var onQuestionRequested: (@MainActor (AgentQuestionRequest) -> Void)?
    @ObservationIgnored public var onQuestionCancelled: (@MainActor (String) -> Void)?
    @ObservationIgnored public var onPlanRequested: (@MainActor (AgentPlanReviewRequest) -> Void)?
    @ObservationIgnored public var onPlanCancelled: (@MainActor (String) -> Void)?
    @ObservationIgnored public var onActivityCommand: (@MainActor (CustomActivityRequest) -> Void)?
    @ObservationIgnored public var onActivityEnd: (@MainActor (String) -> Void)?
    @ObservationIgnored public var onUsageUpdate: (@MainActor (String, Int, Double, Int, String?) -> Void)?
    @ObservationIgnored public var onRichUsageUpdate: (@MainActor (AgentUsagePayload) -> Void)?
    @ObservationIgnored public var onAgentStateUpdate: (@MainActor (AgentStatePayload) -> Void)?
    @ObservationIgnored public var onBrowserMediaUpdate: (@MainActor (BrowserMediaUpdate?) -> Void)?
    @ObservationIgnored public var onStartTimer: (@MainActor (Double, String?) -> Void)?
    @ObservationIgnored public var onStageFile: (@MainActor (URL) -> Bool)?
    @ObservationIgnored public var onGetClipboardContext: (@MainActor (Int) -> [String])?

    public private(set) var isRunning = false
    public private(set) var boundPort: UInt16?

    public init(descriptorURL: URL? = nil) {
        self.descriptorURL =
            descriptorURL
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Lunula/agent-bridge.json")
    }

    @discardableResult
    public func start() async throws -> AgentBridgeDescriptor {
        if isRunning, let port = boundPort, !sessionToken.isEmpty {
            return AgentBridgeDescriptor(
                port: port, token: sessionToken, pid: ProcessInfo.processInfo.processIdentifier)
        }

        let params = NWParameters.tcp
        params.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        let nwListener = try NWListener(using: params)
        let token = Self.generateToken()
        let startWaiter = StartWaiter()

        nwListener.stateUpdateHandler = { [weak self, weak nwListener] state in
            switch state {
            case .ready:
                if let rawPort = nwListener?.port?.rawValue, rawPort > 0 {
                    startWaiter.finish(.success(rawPort))
                } else {
                    startWaiter.finish(.failure(AgentBridgeError.failedToBind))
                }
            case .failed:
                startWaiter.finish(.failure(AgentBridgeError.listenerFailed))
                Task { @MainActor [weak self] in self?.stop() }
            case .cancelled:
                startWaiter.finish(.failure(AgentBridgeError.listenerFailed))
            default:
                break
            }
        }

        nwListener.newConnectionHandler = { [weak self] connection in
            self?.acceptConnection(connection)
        }

        listener = nwListener
        sessionToken = token

        let port: UInt16 = try await withCheckedThrowingContinuation { continuation in
            startWaiter.install(continuation)
            nwListener.start(queue: queue)
        }

        boundPort = port
        isRunning = true

        let descriptor = AgentBridgeDescriptor(
            port: port, token: token, pid: ProcessInfo.processInfo.processIdentifier)
        writeDescriptor(descriptor)
        return descriptor
    }

    public func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
        boundPort = nil
        sessionToken = ""

        let pending = Array(waiters.values)
        waiters.removeAll()
        for waiter in pending {
            waiter.resolve(.timeout)
        }
        let pendingQ = Array(questionWaiters.values)
        questionWaiters.removeAll()
        for waiter in pendingQ {
            waiter.resolve(AgentQuestionResponse(choice: nil, cancelled: true))
        }
        let pendingP = Array(planWaiters.values)
        planWaiters.removeAll()
        for waiter in pendingP {
            waiter.resolve(.timeout)
        }
        try? FileManager.default.removeItem(at: descriptorURL)
    }

    /// Resolves an active long-poll approval request with `.allow` or `.deny`.
    public func resolve(id: String, approved: Bool) {
        guard let waiter = waiters.removeValue(forKey: id) else { return }
        waiter.resolve(approved ? .allow : .deny)
    }

    /// Resolves an active long-poll multiple-choice question request with the selected option (or nil if cancelled).
    public func resolveQuestion(id: String, choice: String?) {
        guard let waiter = questionWaiters.removeValue(forKey: id) else { return }
        waiter.resolve(AgentQuestionResponse(choice: choice, cancelled: choice == nil))
    }

    /// Resolves an active long-poll Markdown plan review request with Approve or Revise.
    public func resolvePlan(id: String, approved: Bool) {
        guard let waiter = planWaiters.removeValue(forKey: id) else { return }
        waiter.resolve(approved ? .allow : .deny)
    }

    /// Queues a playback control command (`playPause`, `next`, `previous`, `seek`) for the browser media extension.
    public func enqueueBrowserMediaCommand(_ command: BrowserMediaCommandPayload) {
        let now = Date()
        pendingMediaCommands.removeAll { now.timeIntervalSince($0.enqueuedAt) > 15 }
        pendingMediaCommands.append((command, now))
        if pendingMediaCommands.count > 8 {
            pendingMediaCommands.removeFirst(pendingMediaCommands.count - 8)
        }
    }

    private func popBrowserMediaCommand() -> BrowserMediaCommandPayload? {
        let now = Date()
        pendingMediaCommands.removeAll { now.timeIntervalSince($0.enqueuedAt) > 15 }
        guard !pendingMediaCommands.isEmpty else { return nil }
        return pendingMediaCommands.removeFirst().command
    }

    private nonisolated func acceptConnection(_ connection: NWConnection) {
        let accepted = activeConnections.withLock { count -> Bool in
            guard count < Self.maxConcurrentConnections else { return false }
            count += 1
            return true
        }
        guard accepted else {
            connection.cancel()
            return
        }

        let released = OSAllocatedUnfairLock<Bool>(initialState: false)
        let releaseSlot: @Sendable () -> Void = { [activeConnections] in
            let shouldDecrement = released.withLock { done -> Bool in
                guard !done else { return false }
                done = true
                return true
            }
            if shouldDecrement {
                activeConnections.withLock { $0 = max(0, $0 - 1) }
            }
        }

        let readTimeout = ReadTimer()
        connection.stateUpdateHandler = { state in
            switch state {
            case .cancelled, .failed:
                readTimeout.cancel()
                releaseSlot()
            default:
                break
            }
        }
        connection.start(queue: queue)
        readTimeout.schedule(after: Self.readTimeoutSeconds) { [weak connection] in
            connection?.cancel()
            releaseSlot()
        }
        receiveLoop(connection: connection, buffer: Data(), readTimeout: readTimeout, releaseSlot: releaseSlot)
    }

    private nonisolated func receiveLoop(
        connection: NWConnection,
        buffer: Data,
        readTimeout: ReadTimer,
        releaseSlot: @escaping @Sendable () -> Void
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
            [weak self] data, _, isComplete, error in
            guard let self else {
                readTimeout.cancel()
                connection.cancel()
                releaseSlot()
                return
            }
            var accumulated = buffer
            if let data { accumulated.append(data) }

            if accumulated.count > 262_144 {
                readTimeout.cancel()
                self.sendAndClose(
                    connection: connection,
                    status: 413,
                    reason: "Payload Too Large",
                    body: Data(#"{"error":"payload_too_large"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }

            if let request = AgentBridgeHTTPParser.parseRequest(accumulated) {
                readTimeout.cancel()
                Task { @MainActor [weak self] in
                    await self?.handle(request: request, on: connection, releaseSlot: releaseSlot)
                }
                return
            }

            if isComplete || error != nil {
                readTimeout.cancel()
                connection.cancel()
                releaseSlot()
                return
            }
            self.receiveLoop(
                connection: connection, buffer: accumulated, readTimeout: readTimeout, releaseSlot: releaseSlot)
        }
    }

    private func handle(
        request: AgentBridgeHTTPRequest,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async {
        guard AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(request) else {
            sendAndClose(
                connection: connection,
                status: 403,
                reason: "Forbidden",
                body: Data(#"{"error":"forbidden_origin_or_host"}"#.utf8),
                releaseSlot: releaseSlot)
            return
        }

        guard AgentBridgeHTTPParser.isAuthorized(request, expectedToken: sessionToken) else {
            sendAndClose(
                connection: connection,
                status: 401,
                reason: "Unauthorized",
                body: Data(#"{"error":"unauthorized"}"#.utf8),
                releaseSlot: releaseSlot)
            return
        }

        if request.path != "/v1/health", !rateLimiter.allow(at: Date()) {
            sendAndClose(
                connection: connection,
                status: 429,
                reason: "Too Many Requests",
                body: Data(#"{"error":"rate_limited"}"#.utf8),
                releaseSlot: releaseSlot)
            return
        }

        switch (request.method, request.path) {
        case ("GET", "/v1/health"):
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/approval"):
            guard let payload = try? JSONDecoder().decode(AgentApprovalPayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_payload"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            let decision = await awaitApprovalDecision(
                payload: payload, on: connection, releaseSlot: releaseSlot)
            let responseBody =
                (try? JSONEncoder().encode(AgentBridgeDecisionResponse(decision: decision)))
                ?? Data(#"{"decision":"timeout"}"#.utf8)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: responseBody, releaseSlot: releaseSlot)

        case ("POST", "/v1/question"):
            guard let payload = try? JSONDecoder().decode(AgentQuestionPayload.self, from: request.body),
                !payload.options.isEmpty
            else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_question"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            let answer = await awaitQuestionAnswer(payload: payload, on: connection, releaseSlot: releaseSlot)
            let responseBody =
                (try? JSONEncoder().encode(answer))
                ?? Data(#"{"choice":null,"cancelled":true}"#.utf8)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: responseBody, releaseSlot: releaseSlot)

        case ("POST", "/v1/plan"):
            guard let payload = try? JSONDecoder().decode(AgentPlanPayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_plan"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            let decision = await awaitPlanDecision(payload: payload, on: connection, releaseSlot: releaseSlot)
            let responseBody =
                (try? JSONEncoder().encode(
                    AgentPlanDecisionResponse(approved: decision == .allow, decision: decision)))
                ?? Data(#"{"approved":false,"decision":"timeout"}"#.utf8)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: responseBody, releaseSlot: releaseSlot)

        case ("POST", "/mcp"):
            await handleMCP(request: request, on: connection, releaseSlot: releaseSlot)

        case ("POST", "/v1/activity"):
            guard let payload = try? JSONDecoder().decode(AgentActivityPayload.self, from: request.body),
                case .success(let activity) = CustomActivityRequest.make(
                    id: payload.id, title: payload.title, subtitle: payload.subtitle, symbol: payload.symbol,
                    accentHex: payload.accentHex, progress: payload.progress, duration: payload.duration,
                    badge: payload.badge, sparkline: payload.sparkline)
            else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_activity"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            onActivityCommand?(activity)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/activity/end"):
            struct EndPayload: Decodable { let id: String }
            guard let payload = try? JSONDecoder().decode(EndPayload.self, from: request.body),
                !payload.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_activity_id"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            onActivityEnd?(String(payload.id.prefix(CustomActivityLimits.maxIDLength)))
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/agent/state"):
            guard let payload = try? JSONDecoder().decode(AgentStatePayload.self, from: request.body),
                !payload.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_agent_state"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            onAgentStateUpdate?(payload)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/usage"):
            guard let payload = try? JSONDecoder().decode(AgentUsagePayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_usage"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            onUsageUpdate?(
                payload.provider,
                payload.tokensUsed,
                payload.costUSD,
                payload.windowLimitPercent,
                payload.resetLabel.map { String($0.prefix(32)) })
            onRichUsageUpdate?(payload)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/media/update"):
            guard let payload = try? JSONDecoder().decode(BrowserMediaUpdatePayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_media"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            let title = payload.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"empty_title"}"#.utf8),
                    releaseSlot: releaseSlot)
                return
            }
            let artworkURL: URL? = payload.artworkURL.flatMap { raw in
                guard let url = URL(string: raw), url.scheme?.lowercased() == "https",
                    let host = url.host, !host.isEmpty
                else { return nil }
                return url
            }
            let update = BrowserMediaUpdate(
                title: String(title.prefix(120)),
                artist: String((payload.artist ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)),
                album: payload.album.map { String($0.prefix(80)) },
                isPlaying: payload.isPlaying,
                duration: payload.duration.flatMap { $0 > 0 && $0.isFinite ? $0 : nil },
                position: payload.position.flatMap { $0 >= 0 && $0.isFinite ? $0 : nil } ?? 0,
                artworkURL: artworkURL)
            onBrowserMediaUpdate?(update)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("POST", "/v1/media/clear"):
            onBrowserMediaUpdate?(nil)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8),
                releaseSlot: releaseSlot)

        case ("GET", "/v1/media/command"):
            let nextCommand = popBrowserMediaCommand()
            let responseBody =
                (try? JSONEncoder().encode(BrowserMediaCommandResponse(command: nextCommand)))
                ?? Data(#"{"command":null}"#.utf8)
            sendAndClose(
                connection: connection, status: 200, reason: "OK", body: responseBody, releaseSlot: releaseSlot)

        default:
            sendAndClose(
                connection: connection, status: 404, reason: "Not Found",
                body: Data(#"{"error":"not_found"}"#.utf8),
                releaseSlot: releaseSlot)
        }
    }

    private func awaitApprovalDecision(
        payload: AgentApprovalPayload,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async -> AgentBridgeDecision {
        let summary =
            payload.tool.map { "\($0): \(payload.command)" } ?? payload.command
        let approvalReq = AgentApprovalRequest(
            id: payload.id,
            agentName: payload.agent,
            commandSummary: String(summary.prefix(120)),
            requestedAt: Date())

        let waiter = SingleShotDecision()
        waiters[payload.id]?.resolve(.timeout)
        waiters[payload.id] = waiter

        let approvalID = payload.id
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .cancelled, .failed:
                releaseSlot()
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let active = self.waiters.removeValue(forKey: approvalID) {
                        active.resolve(.timeout)
                        self.onApprovalCancelled?(approvalID)
                    }
                }
            default:
                break
            }
        }
        // Start a passive read so EOF / client Ctrl+C surfaces promptly via receive completion.
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { [weak self] _, _, isComplete, error in
            guard isComplete || error != nil else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let active = self.waiters.removeValue(forKey: approvalID) {
                    active.resolve(.timeout)
                    self.onApprovalCancelled?(approvalID)
                }
            }
        }

        let timeoutSeconds = payload.effectiveTimeoutSeconds
        let timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(timeoutSeconds))
            guard !Task.isCancelled else { return }
            if let active = self?.waiters.removeValue(forKey: approvalID) {
                active.resolve(.timeout)
                self?.onApprovalCancelled?(approvalID)
            }
        }

        let decision: AgentBridgeDecision = await withCheckedContinuation { continuation in
            waiter.install(continuation)
            onApprovalRequested?(approvalReq)
        }
        timeoutTask.cancel()
        return decision
    }

    private func awaitQuestionAnswer(
        payload: AgentQuestionPayload,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async -> AgentQuestionResponse {
        let req = AgentQuestionRequest(
            id: payload.id,
            agentName: payload.agent,
            question: String(payload.question.prefix(160)),
            options: Array(payload.options.prefix(4).map { String($0.prefix(48)) }),
            requestedAt: Date())

        let waiter = SingleShotQuestion()
        questionWaiters[payload.id]?.resolve(AgentQuestionResponse(choice: nil, cancelled: true))
        questionWaiters[payload.id] = waiter

        let qid = payload.id
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .cancelled, .failed:
                releaseSlot()
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let active = self.questionWaiters.removeValue(forKey: qid) {
                        active.resolve(AgentQuestionResponse(choice: nil, cancelled: true))
                        self.onQuestionCancelled?(qid)
                    }
                }
            default:
                break
            }
        }
        let timeoutSeconds = payload.effectiveTimeoutSeconds
        let timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(timeoutSeconds))
            guard !Task.isCancelled else { return }
            if let active = self?.questionWaiters.removeValue(forKey: qid) {
                active.resolve(AgentQuestionResponse(choice: nil, cancelled: true))
                self?.onQuestionCancelled?(qid)
            }
        }

        let answer: AgentQuestionResponse = await withCheckedContinuation { continuation in
            waiter.install(continuation)
            onQuestionRequested?(req)
        }
        timeoutTask.cancel()
        return answer
    }

    private func awaitPlanDecision(
        payload: AgentPlanPayload,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async -> AgentBridgeDecision {
        let req = AgentPlanReviewRequest(
            id: payload.id,
            agentName: payload.agent,
            title: String(payload.title.prefix(80)),
            markdownSummary: String(payload.markdownSummary.prefix(800)),
            fileCount: payload.fileCount,
            requestedAt: Date())

        let waiter = SingleShotDecision()
        planWaiters[payload.id]?.resolve(.timeout)
        planWaiters[payload.id] = waiter

        let pid = payload.id
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .cancelled, .failed:
                releaseSlot()
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let active = self.planWaiters.removeValue(forKey: pid) {
                        active.resolve(.timeout)
                        self.onPlanCancelled?(pid)
                    }
                }
            default:
                break
            }
        }
        let timeoutSeconds = payload.effectiveTimeoutSeconds
        let timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(timeoutSeconds))
            guard !Task.isCancelled else { return }
            if let active = self?.planWaiters.removeValue(forKey: pid) {
                active.resolve(.timeout)
                self?.onPlanCancelled?(pid)
            }
        }

        let decision: AgentBridgeDecision = await withCheckedContinuation { continuation in
            waiter.install(continuation)
            onPlanRequested?(req)
        }
        timeoutTask.cancel()
        return decision
    }

    private func handleMCP(
        request: AgentBridgeHTTPRequest,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async {
        guard let mcp = MCPProtocol.parseRequest(request.body) else {
            let body = MCPProtocol.errorResponse(id: nil, code: -32700, message: "Invalid JSON-RPC 2.0 request")
            sendAndClose(
                connection: connection, status: 400, reason: "Bad Request", body: body, releaseSlot: releaseSlot)
            return
        }

        let responseBody: Data
        switch mcp.method {
        case "initialize":
            responseBody = MCPProtocol.resultResponse(id: mcp.id, result: MCPProtocol.initializeResult())
        case "notifications/initialized", "ping":
            responseBody = MCPProtocol.resultResponse(id: mcp.id, result: .object([:]))
        case "tools/list":
            responseBody = MCPProtocol.resultResponse(id: mcp.id, result: MCPProtocol.toolsListResult())
        case "tools/call":
            guard let toolName = mcp.params["name"]?.stringValue, !toolName.isEmpty else {
                responseBody = MCPProtocol.errorResponse(id: mcp.id, code: -32602, message: "Missing tool name")
                break
            }
            let args = mcp.params["arguments"]?.objectValue ?? [:]
            responseBody = await executeMCPTool(
                name: toolName, args: args, id: mcp.id, on: connection, releaseSlot: releaseSlot)
        default:
            responseBody = MCPProtocol.errorResponse(
                id: mcp.id, code: -32601, message: "Method not found: \(mcp.method)")
        }

        sendAndClose(
            connection: connection, status: 200, reason: "OK", body: responseBody, releaseSlot: releaseSlot)
    }

    private func executeMCPTool(
        name: String,
        args: [String: MCPJSONValue],
        id: MCPJSONValue?,
        on connection: NWConnection,
        releaseSlot: @escaping @Sendable () -> Void
    ) async -> Data {
        switch name {
        case "lunula_show_status":
            let activityID = args["id"]?.stringValue ?? ""
            let title = args["title"]?.stringValue ?? ""
            let sparkline = args["sparkline"]?.arrayValue?.compactMap(\.doubleValue)
            switch CustomActivityRequest.make(
                id: activityID,
                title: title,
                subtitle: args["subtitle"]?.stringValue,
                symbol: args["symbol"]?.stringValue,
                accentHex: args["accentHex"]?.stringValue,
                progress: args["progress"]?.doubleValue,
                duration: args["duration"]?.doubleValue,
                badge: args["badge"]?.stringValue,
                sparkline: sparkline)
            {
            case .success(let activity):
                onActivityCommand?(activity)
                return MCPProtocol.resultResponse(
                    id: id, result: MCPProtocol.toolTextResult("Displayed status '\(activity.id)' in Lunula."))
            case .failure(let err):
                return MCPProtocol.resultResponse(
                    id: id,
                    result: MCPProtocol.toolTextResult("Invalid status arguments: \(err)", isError: true))
            }

        case "lunula_end_status":
            guard let activityID = args["id"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                !activityID.isEmpty
            else {
                return MCPProtocol.resultResponse(
                    id: id, result: MCPProtocol.toolTextResult("Missing required parameter: id", isError: true))
            }
            onActivityEnd?(activityID)
            return MCPProtocol.resultResponse(
                id: id, result: MCPProtocol.toolTextResult("Ended status '\(activityID)'."))

        case "lunula_request_approval":
            guard let agent = args["agent"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                !agent.isEmpty,
                let command = args["command"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                !command.isEmpty
            else {
                return MCPProtocol.resultResponse(
                    id: id,
                    result: MCPProtocol.toolTextResult(
                        "Missing required parameters: agent and command", isError: true))
            }
            let reqID = args["id"]?.stringValue.flatMap { $0.isEmpty ? nil : $0 } ?? "mcp-\(UUID().uuidString)"
            let payload = AgentApprovalPayload(
                id: reqID,
                agent: agent,
                tool: args["tool"]?.stringValue,
                command: command,
                timeoutSeconds: args["timeoutSeconds"]?.intValue)
            let decision = await awaitApprovalDecision(
                payload: payload, on: connection, releaseSlot: releaseSlot)
            return MCPProtocol.resultResponse(
                id: id, result: MCPProtocol.toolTextResult(decision.rawValue))

        case "lunula_start_timer":
            guard let minutes = args["minutes"]?.doubleValue,
                CustomActivityLimits.timerMinutes.contains(minutes)
            else {
                return MCPProtocol.resultResponse(
                    id: id,
                    result: MCPProtocol.toolTextResult("minutes must be between 1 and 600", isError: true))
            }
            let label = args["label"]?.stringValue.flatMap { $0.isEmpty ? nil : String($0.prefix(60)) }
            onStartTimer?(minutes, label)
            return MCPProtocol.resultResponse(
                id: id, result: MCPProtocol.toolTextResult("Started \(Int(minutes))m timer in Lunula."))

        case "lunula_stage_file":
            guard let rawPath = args["path"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                rawPath.hasPrefix("/"),
                FileManager.default.fileExists(atPath: rawPath)
            else {
                return MCPProtocol.resultResponse(
                    id: id,
                    result: MCPProtocol.toolTextResult(
                        "File does not exist or path is not absolute", isError: true))
            }
            let url = URL(fileURLWithPath: rawPath)
            let staged = onStageFile?(url) ?? false
            if staged {
                return MCPProtocol.resultResponse(
                    id: id, result: MCPProtocol.toolTextResult("Staged \(url.lastPathComponent) to Lunula Shelf."))
            }
            return MCPProtocol.resultResponse(
                id: id, result: MCPProtocol.toolTextResult("Could not stage file to Shelf.", isError: true))

        case "lunula_get_clipboard_context":
            let requested = args["limit"]?.intValue ?? 5
            let limit = min(max(requested, 1), 10)
            let entries = onGetClipboardContext?(limit) ?? []
            let encoded =
                (try? String(data: JSONEncoder().encode(entries), encoding: .utf8)) ?? "[]"
            return MCPProtocol.resultResponse(
                id: id, result: MCPProtocol.toolTextResult(encoded))

        default:
            return MCPProtocol.errorResponse(id: id, code: -32602, message: "Unknown tool: \(name)")
        }
    }

    private nonisolated func sendAndClose(
        connection: NWConnection,
        status: Int,
        reason: String,
        body: Data,
        releaseSlot: @escaping @Sendable () -> Void
    ) {
        let raw = AgentBridgeHTTPParser.httpResponse(status: status, reason: reason, jsonBody: body)
        connection.send(
            content: raw,
            completion: .contentProcessed { _ in
                connection.cancel()
                releaseSlot()
            })
    }

    private func writeDescriptor(_ descriptor: AgentBridgeDescriptor) {
        let dir = descriptorURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(
            at: dir,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path())
        guard let data = try? JSONEncoder().encode(descriptor) else { return }
        let tempURL = dir.appendingPathComponent(".agent-bridge-\(UUID().uuidString).tmp")
        guard
            FileManager.default.createFile(
                atPath: tempURL.path(),
                contents: data,
                attributes: [.posixPermissions: 0o600])
        else { return }
        do {
            _ = try FileManager.default.replaceItemAt(descriptorURL, withItemAt: tempURL)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: descriptorURL.path())
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
        }
    }

    private static func generateToken() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }
}

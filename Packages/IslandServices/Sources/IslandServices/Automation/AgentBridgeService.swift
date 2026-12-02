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

    @ObservationIgnored public let descriptorURL: URL
    @ObservationIgnored private let queue = DispatchQueue(label: "com.kutluhangul.lunula.agent-bridge")
    @ObservationIgnored private var listener: NWListener?
    @ObservationIgnored private var sessionToken = ""
    @ObservationIgnored private var waiters: [String: SingleShotDecision] = [:]

    @ObservationIgnored public var onApprovalRequested: (@MainActor (AgentApprovalRequest) -> Void)?
    @ObservationIgnored public var onActivityCommand: (@MainActor (CustomActivityRequest) -> Void)?
    @ObservationIgnored public var onUsageUpdate: (@MainActor (String, Int, Double, Int) -> Void)?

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
        try? FileManager.default.removeItem(at: descriptorURL)
    }

    /// Resolves an active long-poll approval request with `.allow` or `.deny`.
    public func resolve(id: String, approved: Bool) {
        guard let waiter = waiters.removeValue(forKey: id) else { return }
        waiter.resolve(approved ? .allow : .deny)
    }

    private nonisolated func acceptConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        receiveLoop(connection: connection, buffer: Data())
    }

    private nonisolated func receiveLoop(connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
            [weak self] data, _, isComplete, error in
            guard let self else {
                connection.cancel()
                return
            }
            var accumulated = buffer
            if let data { accumulated.append(data) }

            if accumulated.count > 262_144 {
                self.sendAndClose(
                    connection: connection,
                    status: 413,
                    reason: "Payload Too Large",
                    body: Data(#"{"error":"payload_too_large"}"#.utf8))
                return
            }

            if let request = AgentBridgeHTTPParser.parseRequest(accumulated) {
                Task { @MainActor [weak self] in
                    await self?.handle(request: request, on: connection)
                }
                return
            }

            if isComplete || error != nil {
                connection.cancel()
                return
            }
            self.receiveLoop(connection: connection, buffer: accumulated)
        }
    }

    private func handle(request: AgentBridgeHTTPRequest, on connection: NWConnection) async {
        guard AgentBridgeHTTPParser.isAuthorized(request, expectedToken: sessionToken) else {
            sendAndClose(
                connection: connection,
                status: 401,
                reason: "Unauthorized",
                body: Data(#"{"error":"unauthorized"}"#.utf8))
            return
        }

        switch (request.method, request.path) {
        case ("GET", "/v1/health"):
            sendAndClose(connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8))

        case ("POST", "/v1/approval"):
            guard let payload = try? JSONDecoder().decode(AgentApprovalPayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_payload"}"#.utf8))
                return
            }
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

            let timeoutSeconds = payload.effectiveTimeoutSeconds
            let timeoutTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(timeoutSeconds))
                guard !Task.isCancelled else { return }
                if let active = self?.waiters.removeValue(forKey: payload.id) {
                    active.resolve(.timeout)
                }
            }

            let decision: AgentBridgeDecision = await withCheckedContinuation { continuation in
                waiter.install(continuation)
                onApprovalRequested?(approvalReq)
            }
            timeoutTask.cancel()

            let responseBody =
                (try? JSONEncoder().encode(AgentBridgeDecisionResponse(decision: decision)))
                ?? Data(#"{"decision":"timeout"}"#.utf8)
            sendAndClose(connection: connection, status: 200, reason: "OK", body: responseBody)

        case ("POST", "/v1/activity"):
            guard let payload = try? JSONDecoder().decode(AgentActivityPayload.self, from: request.body),
                case .success(let activity) = CustomActivityRequest.make(
                    id: payload.id, title: payload.title, subtitle: payload.subtitle, symbol: payload.symbol,
                    accentHex: payload.accentHex, progress: payload.progress, duration: payload.duration,
                    badge: payload.badge, sparkline: payload.sparkline)
            else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_activity"}"#.utf8))
                return
            }
            onActivityCommand?(activity)
            sendAndClose(connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8))

        case ("POST", "/v1/usage"):
            guard let payload = try? JSONDecoder().decode(AgentUsagePayload.self, from: request.body) else {
                sendAndClose(
                    connection: connection, status: 400, reason: "Bad Request",
                    body: Data(#"{"error":"invalid_usage"}"#.utf8))
                return
            }
            onUsageUpdate?(payload.provider, payload.tokensUsed, payload.costUSD, payload.windowLimitPercent)
            sendAndClose(connection: connection, status: 200, reason: "OK", body: Data(#"{"ok":true}"#.utf8))

        default:
            sendAndClose(
                connection: connection, status: 404, reason: "Not Found",
                body: Data(#"{"error":"not_found"}"#.utf8))
        }
    }

    private nonisolated func sendAndClose(connection: NWConnection, status: Int, reason: String, body: Data) {
        let raw = AgentBridgeHTTPParser.httpResponse(status: status, reason: reason, jsonBody: body)
        connection.send(
            content: raw,
            completion: .contentProcessed { _ in
                connection.cancel()
            })
    }

    private func writeDescriptor(_ descriptor: AgentBridgeDescriptor) {
        let dir = descriptorURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(descriptor) else { return }
        try? data.write(to: descriptorURL, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: descriptorURL.path())
    }

    private static func generateToken() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }
}

import Foundation
import Testing

@testable import LunulaKit

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler, let url = request.url else {
            client?.urlProtocolDidFinishLoading(self)
            return
        }
        do {
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@Suite("LunulaKit Swift SDK")
struct LunulaClientTests {
    @Test func discoversDescriptorAndCallsEndpointsWithBearerAuth() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("lunulakit-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let fileURL = dir.appendingPathComponent("agent-bridge.json")
        let desc = LunulaBridgeDescriptor(port: 54321, token: "swift-sdk-secret", pid: 42)
        try JSONEncoder().encode(desc).write(to: fileURL)

        let discovered = LunulaClient.discoverBridge(explicitURL: fileURL)
        #expect(discovered == desc)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: config)

        let lock = NSLock()
        nonisolated(unsafe) var paths: [String] = []
        StubURLProtocol.handler = { req in
            #expect(req.value(forHTTPHeaderField: "Authorization") == "Bearer swift-sdk-secret")
            let path = req.url?.path ?? ""
            lock.lock()
            paths.append("\(req.httpMethod ?? "") \(path)")
            lock.unlock()
            switch path {
            case "/v1/health":
                return (200, Data(#"{"ok":true}"#.utf8))
            case "/v1/approval":
                return (200, Data(#"{"decision":"allow"}"#.utf8))
            case "/v1/question":
                return (200, Data(#"{"choice":"Ship","cancelled":false}"#.utf8))
            case "/v1/plan":
                return (200, Data(#"{"approved":true,"decision":"allow"}"#.utf8))
            default:
                return (200, Data(#"{"ok":true}"#.utf8))
            }
        }

        let client = LunulaClient(bridgeFileURL: fileURL, session: session)
        #expect(try await client.health() == true)
        try await client.showStatus(LunulaStatusPayload(id: "s1", title: "Compiling", progress: 0.5))
        try await client.endStatus(id: "s1")
        let approval = try await client.requestApproval(
            LunulaApprovalPayload(id: "a1", agent: "Xcode", command: "Archive"))
        #expect(approval.isAllowed)
        let q = try await client.askQuestion(
            LunulaQuestionPayload(id: "q1", agent: "CLI", question: "Ready?", options: ["Ship", "Hold"]))
        #expect(q.choice == "Ship")
        let plan = try await client.reviewPlan(
            LunulaPlanPayload(id: "p1", agent: "CLI", title: "Release", markdownSummary: "- Bump version"))
        #expect(plan.approved)
        try await client.reportUsage(
            LunulaUsagePayload(provider: "claude", tokensUsed: 1500, costUSD: 0.12, windowLimitPercent: 20))
        try await client.reportAgentState(
            LunulaAgentStatePayload(id: "st1", provider: "claude", phase: "done"))

        #expect(
            paths == [
                "GET /v1/health",
                "POST /v1/activity",
                "POST /v1/activity/end",
                "POST /v1/approval",
                "POST /v1/question",
                "POST /v1/plan",
                "POST /v1/usage",
                "POST /v1/agent/state",
            ])
    }
}

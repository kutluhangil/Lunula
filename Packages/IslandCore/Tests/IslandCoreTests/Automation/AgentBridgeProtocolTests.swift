import Foundation
import Testing

@testable import IslandCore

@Suite struct AgentBridgeProtocolTests {
    @Test func parsesCompleteHTTPRequestAndValidatesBearerToken() {
        let body = #"{"id":"req-1","agent":"Claude Code","tool":"Bash","command":"ls -la","timeoutSeconds":30}"#
        let raw =
            "POST /v1/approval HTTP/1.1\r\n"
            + "Host: 127.0.0.1\r\n"
            + "Authorization: Bearer secret-token-123\r\n"
            + "Content-Length: \(body.utf8.count)\r\n\r\n"
            + body

        let parsed = AgentBridgeHTTPParser.parseRequest(Data(raw.utf8))
        #expect(parsed != nil)
        #expect(parsed?.method == "POST")
        #expect(parsed?.path == "/v1/approval")
        #expect(AgentBridgeHTTPParser.isAuthorized(parsed!, expectedToken: "secret-token-123"))
        #expect(!AgentBridgeHTTPParser.isAuthorized(parsed!, expectedToken: "wrong-token"))
        #expect(!AgentBridgeHTTPParser.isAuthorized(parsed!, expectedToken: ""))
    }

    @Test func incompleteBodyReturnsNilUntilContentLengthArrives() {
        let raw = "POST /v1/approval HTTP/1.1\r\nContent-Length: 50\r\n\r\n{\"id\":\"x\"}"
        #expect(AgentBridgeHTTPParser.parseRequest(Data(raw.utf8)) == nil)
    }

    @Test func approvalPayloadClampsTimeoutAndRoundTripsDecision() throws {
        let json = #"{"id":"a1","agent":"Codex","command":"git status","timeoutSeconds":999}"#
        let payload = try JSONDecoder().decode(AgentApprovalPayload.self, from: Data(json.utf8))
        #expect(payload.id == "a1")
        #expect(payload.effectiveTimeoutSeconds == 180)

        let resp = AgentBridgeDecisionResponse(decision: .allow)
        let data = try JSONEncoder().encode(resp)
        let decoded = try JSONDecoder().decode(AgentBridgeDecisionResponse.self, from: data)
        #expect(decoded.decision == .allow)
    }

    @Test func rejectsCrossOriginAndNonLoopbackHostHeaders() {
        let validLoopback = AgentBridgeHTTPRequest(
            method: "POST", path: "/v1/approval", headers: ["host": "127.0.0.1:54321"], body: Data())
        #expect(AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(validLoopback))

        let validLocalhost = AgentBridgeHTTPRequest(
            method: "GET", path: "/v1/health", headers: ["host": "localhost:8080"], body: Data())
        #expect(AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(validLocalhost))

        let validIPv6 = AgentBridgeHTTPRequest(
            method: "GET", path: "/v1/health", headers: ["host": "[::1]:8080"], body: Data())
        #expect(AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(validIPv6))

        let withOrigin = AgentBridgeHTTPRequest(
            method: "POST", path: "/v1/approval",
            headers: ["host": "127.0.0.1:54321", "origin": "https://evil.example"], body: Data())
        #expect(!AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(withOrigin))

        let evilHost = AgentBridgeHTTPRequest(
            method: "POST", path: "/v1/approval",
            headers: ["host": "rebind.evil.example:54321"], body: Data())
        #expect(!AgentBridgeHTTPParser.isLoopbackHostAndNoOrigin(evilHost))
    }
}

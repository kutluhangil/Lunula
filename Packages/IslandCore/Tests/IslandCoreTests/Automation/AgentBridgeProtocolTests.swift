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

    @Test func parsesMCPJSONRPCRequestAndExposesSixTools() throws {
        let body =
            #"{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"lunula_start_timer","arguments":{"minutes":25,"label":"Deep Work"}}}"#
        let req = MCPProtocol.parseRequest(Data(body.utf8))
        #expect(req != nil)
        #expect(req?.id == .int(7))
        #expect(req?.method == "tools/call")
        #expect(req?.params["name"]?.stringValue == "lunula_start_timer")
        #expect(req?.params["arguments"]?.objectValue?["minutes"]?.doubleValue == 25)

        #expect(MCPProtocol.tools.count == 6)
        let names = Set(MCPProtocol.tools.map(\.name))
        #expect(names.contains("lunula_show_status"))
        #expect(names.contains("lunula_end_status"))
        #expect(names.contains("lunula_request_approval"))
        #expect(names.contains("lunula_start_timer"))
        #expect(names.contains("lunula_stage_file"))
        #expect(names.contains("lunula_get_clipboard_context"))

        let encoded = MCPProtocol.resultResponse(id: .int(7), result: MCPProtocol.initializeResult())
        let decoded = try JSONDecoder().decode(MCPJSONValue.self, from: encoded)
        #expect(decoded.objectValue?["jsonrpc"]?.stringValue == "2.0")
        #expect(decoded.objectValue?["id"]?.intValue == 7)
        #expect(
            decoded.objectValue?["result"]?.objectValue?["serverInfo"]?.objectValue?["name"]?.stringValue == "lunula")
    }
}

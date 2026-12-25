import Foundation
import IslandCore
import Testing

@testable import IslandServices

@Suite @MainActor struct AgentBridgeServiceTests {
    private func makeTempDescriptorURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("lunula-bridge-\(UUID().uuidString)")
            .appendingPathComponent("agent-bridge.json")
    }

    @Test func unauthorizedRequestGets401AndValidApprovalResolvesToAllow() async throws {
        let descURL = makeTempDescriptorURL()
        defer { try? FileManager.default.removeItem(at: descURL.deletingLastPathComponent()) }

        let service = AgentBridgeService(descriptorURL: descURL)
        var receivedRequest: AgentApprovalRequest?
        service.onApprovalRequested = { req in
            receivedRequest = req
            Task { @MainActor in
                service.resolve(id: req.id, approved: true)
            }
        }

        let descriptor = try await service.start()
        defer { service.stop() }
        #expect(descriptor.port > 0)
        #expect(descriptor.token.count >= 32)
        #expect(FileManager.default.fileExists(atPath: descURL.path()))

        // 1. Unauthorized call -> 401
        var unauthReq = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/approval")!)
        unauthReq.httpMethod = "POST"
        unauthReq.httpBody = Data(#"{"id":"x","agent":"Claude","command":"ls"}"#.utf8)
        let (_, unauthResp) = try await URLSession.shared.data(for: unauthReq)
        #expect((unauthResp as? HTTPURLResponse)?.statusCode == 401)

        // 2. Authorized approval call -> resolves to "allow"
        var authReq = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/approval")!)
        authReq.httpMethod = "POST"
        authReq.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        authReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        authReq.httpBody = Data(
            #"{"id":"req-42","agent":"Claude Code","tool":"Bash","command":"swift test","timeoutSeconds":15}"#.utf8)

        let (data, resp) = try await URLSession.shared.data(for: authReq)
        #expect((resp as? HTTPURLResponse)?.statusCode == 200)
        let decoded = try JSONDecoder().decode(AgentBridgeDecisionResponse.self, from: data)
        #expect(decoded.decision == .allow)
        #expect(receivedRequest?.id == "req-42")
        #expect(receivedRequest?.agentName == "Claude Code")
    }

    @Test func stopResolvesPendingApprovalWithTimeoutAndRemovesDescriptor() async throws {
        let descURL = makeTempDescriptorURL()
        defer { try? FileManager.default.removeItem(at: descURL.deletingLastPathComponent()) }

        let service = AgentBridgeService(descriptorURL: descURL)
        service.onApprovalRequested = { _ in
            // Simulate app shutdown / bridge stop while approval is still waiting.
            Task { @MainActor in
                service.stop()
            }
        }

        let descriptor = try await service.start()
        var req = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/approval")!)
        req.httpMethod = "POST"
        req.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        req.httpBody = Data(#"{"id":"req-stop","agent":"Codex","command":"rm -rf tmp","timeoutSeconds":30}"#.utf8)

        let (data, resp) = try await URLSession.shared.data(for: req)
        #expect((resp as? HTTPURLResponse)?.statusCode == 200)
        let decoded = try JSONDecoder().decode(AgentBridgeDecisionResponse.self, from: data)
        #expect(decoded.decision == .timeout)
        #expect(!FileManager.default.fileExists(atPath: descURL.path()))
    }

    @Test func descriptorPermissionsAre0600AndCrossOriginRequestGets403() async throws {
        let descURL = makeTempDescriptorURL()
        defer { try? FileManager.default.removeItem(at: descURL.deletingLastPathComponent()) }

        let service = AgentBridgeService(descriptorURL: descURL)
        let descriptor = try await service.start()
        defer { service.stop() }

        let fileAttrs = try FileManager.default.attributesOfItem(atPath: descURL.path())
        let fileMode = (fileAttrs[.posixPermissions] as? NSNumber)?.intValue
        #expect(fileMode == 0o600)

        let dirAttrs = try FileManager.default.attributesOfItem(atPath: descURL.deletingLastPathComponent().path())
        let dirMode = (dirAttrs[.posixPermissions] as? NSNumber)?.intValue
        #expect(dirMode == 0o700)

        var req = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/health")!)
        req.httpMethod = "GET"
        req.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        req.setValue("https://evil.example", forHTTPHeaderField: "Origin")
        let (_, resp) = try await URLSession.shared.data(for: req)
        #expect((resp as? HTTPURLResponse)?.statusCode == 403)
    }

    @Test func bidirectionalBrowserMediaEndpointsAllowExtensionOriginAndQueueCommands() async throws {
        let descURL = makeTempDescriptorURL()
        defer { try? FileManager.default.removeItem(at: descURL.deletingLastPathComponent()) }

        let service = AgentBridgeService(descriptorURL: descURL)
        var updates: [BrowserMediaUpdate?] = []
        service.onBrowserMediaUpdate = { updates.append($0) }

        let descriptor = try await service.start()
        defer { service.stop() }

        var updateReq = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/media/update")!)
        updateReq.httpMethod = "POST"
        updateReq.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        updateReq.setValue("chrome-extension://abcdefghijklmnop", forHTTPHeaderField: "Origin")
        updateReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        updateReq.httpBody = Data(
            #"{"title":"Lo-Fi Beats","artist":"YouTube","isPlaying":true,"duration":240,"position":12}"#.utf8)
        let (_, updateResp) = try await URLSession.shared.data(for: updateReq)
        #expect((updateResp as? HTTPURLResponse)?.statusCode == 200)
        #expect(updates.first??.title == "Lo-Fi Beats")

        service.enqueueBrowserMediaCommand(BrowserMediaCommandPayload(action: "seek", seconds: 42))

        var cmdReq = URLRequest(url: URL(string: "http://127.0.0.1:\(descriptor.port)/v1/media/command")!)
        cmdReq.httpMethod = "GET"
        cmdReq.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        cmdReq.setValue("chrome-extension://abcdefghijklmnop", forHTTPHeaderField: "Origin")
        let (cmdData, cmdResp) = try await URLSession.shared.data(for: cmdReq)
        #expect((cmdResp as? HTTPURLResponse)?.statusCode == 200)
        let decoded = try JSONDecoder().decode(BrowserMediaCommandResponse.self, from: cmdData)
        #expect(decoded.command == BrowserMediaCommandPayload(action: "seek", seconds: 42))

        // Queue is drained after pop.
        let (emptyData, _) = try await URLSession.shared.data(for: cmdReq)
        let emptyDecoded = try JSONDecoder().decode(BrowserMediaCommandResponse.self, from: emptyData)
        #expect(emptyDecoded.command == nil)
    }
}

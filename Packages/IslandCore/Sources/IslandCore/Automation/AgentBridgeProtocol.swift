import Foundation

public enum AgentBridgeDecision: String, Codable, Equatable, Sendable {
    case allow
    case deny
    case timeout
}

public struct AgentBridgeDecisionResponse: Codable, Equatable, Sendable {
    public var decision: AgentBridgeDecision

    public init(decision: AgentBridgeDecision) {
        self.decision = decision
    }
}

public struct AgentApprovalPayload: Codable, Equatable, Sendable {
    public var id: String
    public var agent: String
    public var tool: String?
    public var command: String
    public var timeoutSeconds: Int?

    public init(id: String, agent: String, tool: String? = nil, command: String, timeoutSeconds: Int? = nil) {
        self.id = id
        self.agent = agent
        self.tool = tool
        self.command = command
        self.timeoutSeconds = timeoutSeconds
    }

    /// Clamped between 5 and 180 seconds so external CLI hooks never hang indefinitely.
    public var effectiveTimeoutSeconds: Int {
        min(max(timeoutSeconds ?? 90, 5), 180)
    }
}

public struct AgentActivityPayload: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var subtitle: String?
    public var symbol: String?
    public var accentHex: String?
    public var progress: Double?
    public var duration: Double?
    public var badge: String?
    public var sparkline: [Double]?
}

public struct AgentUsagePayload: Codable, Equatable, Sendable {
    public var provider: String
    public var tokensUsed: Int
    public var costUSD: Double
    public var windowLimitPercent: Int
}

public struct BrowserMediaCommandPayload: Codable, Equatable, Sendable {
    public var action: String
    public var seconds: Double?

    public init(action: String, seconds: Double? = nil) {
        self.action = action
        self.seconds = seconds
    }
}

public struct BrowserMediaCommandResponse: Codable, Equatable, Sendable {
    public var command: BrowserMediaCommandPayload?

    public init(command: BrowserMediaCommandPayload?) {
        self.command = command
    }
}

public struct BrowserMediaUpdatePayload: Codable, Equatable, Sendable {
    public var title: String
    public var artist: String?
    public var album: String?
    public var isPlaying: Bool
    public var duration: Double?
    public var position: Double?
    public var artworkURL: String?

    public init(
        title: String, artist: String? = nil, album: String? = nil, isPlaying: Bool,
        duration: Double? = nil, position: Double? = nil, artworkURL: String? = nil
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.isPlaying = isPlaying
        self.duration = duration
        self.position = position
        self.artworkURL = artworkURL
    }
}

public struct AgentBridgeDescriptor: Codable, Equatable, Sendable {
    public var port: UInt16
    public var token: String
    public var pid: Int32

    public init(port: UInt16, token: String, pid: Int32) {
        self.port = port
        self.token = token
        self.pid = pid
    }
}

public struct AgentBridgeHTTPRequest: Equatable, Sendable {
    public var method: String
    public var path: String
    public var headers: [String: String]
    public var body: Data

    public init(method: String, path: String, headers: [String: String], body: Data) {
        self.method = method
        self.path = path
        self.headers = headers
        self.body = body
    }
}

/// Pure-Foundation HTTP/1.x parser and response builder for the loopback agent bridge (Linux-testable).
public enum AgentBridgeHTTPParser {
    private static let headerDelimiter = Data([0x0D, 0x0A, 0x0D, 0x0A])  // \r\n\r\n

    public static func parseRequest(_ data: Data) -> AgentBridgeHTTPRequest? {
        guard let range = data.range(of: headerDelimiter) else { return nil }
        let headerData = data.subdata(in: data.startIndex..<range.lowerBound)
        guard let headerString = String(data: headerData, encoding: .utf8) else { return nil }
        let lines = headerString.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else { return nil }
        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else { return nil }
        let method = String(parts[0]).uppercased()
        let rawPath = String(parts[1])
        let path = rawPath.split(separator: "?", maxSplits: 1).first.map(String.init) ?? rawPath

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            let val = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            headers[key] = val
        }

        let bodyStart = range.upperBound
        let availableBody = data.subdata(in: bodyStart..<data.endIndex)
        let expectedLength = headers["content-length"].flatMap(Int.init) ?? 0
        guard expectedLength >= 0, availableBody.count >= expectedLength else {
            return nil
        }
        let body = expectedLength > 0 ? availableBody.prefix(expectedLength) : Data()
        return AgentBridgeHTTPRequest(method: method, path: path, headers: headers, body: Data(body))
    }

    /// Rejects web cross-origin requests and non-loopback Host headers (DNS rebinding & CSRF defense-in-depth).
    /// Allows missing Origin (CLI hooks) and installed browser extension origins (`chrome-extension://`,
    /// `safari-web-extension://`), which still require the per-session 256-bit Bearer token.
    public static func isLoopbackHostAndNoOrigin(_ request: AgentBridgeHTTPRequest) -> Bool {
        if let rawOrigin = request.headers["origin"]?.trimmingCharacters(in: .whitespaces), !rawOrigin.isEmpty {
            let lower = rawOrigin.lowercased()
            let isExtensionOrigin =
                lower.hasPrefix("chrome-extension://") || lower.hasPrefix("safari-web-extension://")
            if !isExtensionOrigin {
                return false
            }
        }
        guard let rawHost = request.headers["host"]?.trimmingCharacters(in: .whitespaces).lowercased(),
            !rawHost.isEmpty
        else {
            return true
        }
        let hostWithoutPort: String
        if rawHost.hasPrefix("[") {
            if let closing = rawHost.firstIndex(of: "]") {
                hostWithoutPort = String(rawHost[rawHost.index(after: rawHost.startIndex)..<closing])
            } else {
                return false
            }
        } else if let colon = rawHost.firstIndex(of: ":") {
            hostWithoutPort = String(rawHost[..<colon])
        } else {
            hostWithoutPort = rawHost
        }
        return hostWithoutPort == "127.0.0.1" || hostWithoutPort == "localhost" || hostWithoutPort == "::1"
    }

    public static func isAuthorized(_ request: AgentBridgeHTTPRequest, expectedToken: String) -> Bool {
        guard !expectedToken.isEmpty, let auth = request.headers["authorization"] else { return false }
        let prefix = "Bearer "
        guard auth.hasPrefix(prefix) else { return false }
        let supplied = Array(auth.dropFirst(prefix.count).utf8)
        let expected = Array(expectedToken.utf8)
        guard supplied.count == expected.count else { return false }
        var diff: UInt8 = 0
        for idx in 0..<expected.count {
            diff |= supplied[idx] ^ expected[idx]
        }
        return diff == 0
    }

    public static func httpResponse(status: Int, reason: String, jsonBody: Data) -> Data {
        let header =
            "HTTP/1.1 \(status) \(reason)\r\n"
            + "Content-Type: application/json; charset=utf-8\r\n"
            + "Content-Length: \(jsonBody.count)\r\n"
            + "Connection: close\r\n\r\n"
        var out = Data(header.utf8)
        out.append(jsonBody)
        return out
    }
}

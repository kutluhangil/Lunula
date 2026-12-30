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

public struct AgentQuestionPayload: Codable, Equatable, Sendable {
    public var id: String
    public var agent: String
    public var question: String
    public var options: [String]
    public var timeoutSeconds: Int?

    public init(id: String, agent: String, question: String, options: [String], timeoutSeconds: Int? = nil) {
        self.id = id
        self.agent = agent
        self.question = question
        self.options = options
        self.timeoutSeconds = timeoutSeconds
    }

    public var effectiveTimeoutSeconds: Int {
        min(max(timeoutSeconds ?? 120, 5), 300)
    }
}

public struct AgentQuestionResponse: Codable, Equatable, Sendable {
    public var choice: String?
    public var cancelled: Bool

    public init(choice: String?, cancelled: Bool) {
        self.choice = choice
        self.cancelled = cancelled
    }
}

public struct AgentPlanPayload: Codable, Equatable, Sendable {
    public var id: String
    public var agent: String
    public var title: String
    public var markdownSummary: String
    public var fileCount: Int?
    public var timeoutSeconds: Int?

    public init(
        id: String,
        agent: String,
        title: String,
        markdownSummary: String,
        fileCount: Int? = nil,
        timeoutSeconds: Int? = nil
    ) {
        self.id = id
        self.agent = agent
        self.title = title
        self.markdownSummary = markdownSummary
        self.fileCount = fileCount
        self.timeoutSeconds = timeoutSeconds
    }

    public var effectiveTimeoutSeconds: Int {
        min(max(timeoutSeconds ?? 180, 5), 300)
    }
}

public struct AgentPlanDecisionResponse: Codable, Equatable, Sendable {
    public var approved: Bool
    public var decision: AgentBridgeDecision

    public init(approved: Bool, decision: AgentBridgeDecision) {
        self.approved = approved
        self.decision = decision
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
    public var resetLabel: String?
    public var model: String?
    public var inputTokens: Int?
    public var outputTokens: Int?
    public var cacheReadTokens: Int?
    public var cacheWriteTokens: Int?
    public var fiveHourPercent: Int?
    public var sevenDayPercent: Int?
    public var fiveHourResetLabel: String?
    public var sevenDayResetLabel: String?
    public var projectName: String?
    public var eventID: String?

    public init(
        provider: String,
        tokensUsed: Int,
        costUSD: Double,
        windowLimitPercent: Int,
        resetLabel: String? = nil,
        model: String? = nil,
        inputTokens: Int? = nil,
        outputTokens: Int? = nil,
        cacheReadTokens: Int? = nil,
        cacheWriteTokens: Int? = nil,
        fiveHourPercent: Int? = nil,
        sevenDayPercent: Int? = nil,
        fiveHourResetLabel: String? = nil,
        sevenDayResetLabel: String? = nil,
        projectName: String? = nil,
        eventID: String? = nil
    ) {
        self.provider = provider
        self.tokensUsed = tokensUsed
        self.costUSD = costUSD
        self.windowLimitPercent = windowLimitPercent
        self.resetLabel = resetLabel
        self.model = model
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.fiveHourPercent = fiveHourPercent
        self.sevenDayPercent = sevenDayPercent
        self.fiveHourResetLabel = fiveHourResetLabel
        self.sevenDayResetLabel = sevenDayResetLabel
        self.projectName = projectName
        self.eventID = eventID
    }
}

public struct AgentStatePayload: Codable, Equatable, Sendable {
    public var id: String
    public var provider: String
    public var agent: String?
    public var phase: String
    public var project: String?
    public var tool: String?
    public var command: String?
    public var sourceAppBundleID: String?
    public var tokens: Int?
    public var costUSD: Double?
    public var duration: Double?

    public init(
        id: String,
        provider: String,
        agent: String? = nil,
        phase: String,
        project: String? = nil,
        tool: String? = nil,
        command: String? = nil,
        sourceAppBundleID: String? = nil,
        tokens: Int? = nil,
        costUSD: Double? = nil,
        duration: Double? = nil
    ) {
        self.id = id
        self.provider = provider
        self.agent = agent
        self.phase = phase
        self.project = project
        self.tool = tool
        self.command = command
        self.sourceAppBundleID = sourceAppBundleID
        self.tokens = tokens
        self.costUSD = costUSD
        self.duration = duration
    }
}

public struct BrowserMediaCommandPayload: Codable, Equatable, Sendable {
    public var action: String
    public var seconds: Double?
    public var rate: Double?

    public init(action: String, seconds: Double? = nil, rate: Double? = nil) {
        self.action = action
        self.seconds = seconds
        self.rate = rate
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

/// Pure-Foundation Sendable JSON value used by the built-in Lunula MCP JSON-RPC 2.0 endpoint (Linux-testable).
public enum MCPJSONValue: Equatable, Sendable, Codable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([MCPJSONValue])
    case object([String: MCPJSONValue])
    case null

    public var stringValue: String? {
        if case .string(let s) = self { return s }
        return nil
    }

    public var intValue: Int? {
        switch self {
        case .int(let i): i
        case .double(let d) where d.isFinite: Int(d)
        default: nil
        }
    }

    public var doubleValue: Double? {
        switch self {
        case .double(let d): d
        case .int(let i): Double(i)
        default: nil
        }
    }

    public var arrayValue: [MCPJSONValue]? {
        if case .array(let a) = self { return a }
        return nil
    }

    public var objectValue: [String: MCPJSONValue]? {
        if case .object(let o) = self { return o }
        return nil
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let i = try? container.decode(Int.self) {
            self = .int(i)
        } else if let d = try? container.decode(Double.self) {
            self = .double(d)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let a = try? container.decode([MCPJSONValue].self) {
            self = .array(a)
        } else if let o = try? container.decode([String: MCPJSONValue].self) {
            self = .object(o)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .int(let i): try container.encode(i)
        case .double(let d): try container.encode(d)
        case .bool(let b): try container.encode(b)
        case .array(let a): try container.encode(a)
        case .object(let o): try container.encode(o)
        case .null: try container.encodeNil()
        }
    }
}

public struct MCPRequest: Equatable, Sendable {
    public var jsonrpc: String
    public var id: MCPJSONValue?
    public var method: String
    public var params: [String: MCPJSONValue]

    public init(jsonrpc: String = "2.0", id: MCPJSONValue? = nil, method: String, params: [String: MCPJSONValue] = [:])
    {
        self.jsonrpc = jsonrpc
        self.id = id
        self.method = method
        self.params = params
    }
}

public struct MCPToolDefinition: Equatable, Sendable {
    public var name: String
    public var description: String
    public var inputSchema: MCPJSONValue

    public init(name: String, description: String, inputSchema: MCPJSONValue) {
        self.name = name
        self.description = description
        self.inputSchema = inputSchema
    }

    public var jsonValue: MCPJSONValue {
        .object([
            "name": .string(name),
            "description": .string(description),
            "inputSchema": inputSchema,
        ])
    }
}

/// Pure-Foundation Model Context Protocol (JSON-RPC 2.0) parser and response builder for `POST /mcp`.
public enum MCPProtocol {
    public static let protocolVersion = "2024-11-05"
    public static let serverName = "lunula"
    public static let serverVersion = "4.4.0"

    public static let tools: [MCPToolDefinition] = [
        MCPToolDefinition(
            name: "lunula_show_status",
            description: "Show or update a live status activity pill inside the Lunula notch island.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "id": .object(["type": .string("string"), "description": .string("Stable activity identifier")]),
                    "title": .object(["type": .string("string"), "description": .string("Primary status title")]),
                    "subtitle": .object(["type": .string("string")]),
                    "symbol": .object(["type": .string("string"), "description": .string("SF Symbol name")]),
                    "accentHex": .object(["type": .string("string"), "description": .string("6-digit hex color")]),
                    "progress": .object(["type": .string("number"), "description": .string("0.0 to 1.0")]),
                    "duration": .object(["type": .string("number"), "description": .string("Auto-dismiss seconds")]),
                    "badge": .object(["type": .string("string"), "description": .string("Short metric badge")]),
                    "sparkline": .object([
                        "type": .string("array"),
                        "items": .object(["type": .string("number")]),
                    ]),
                ]),
                "required": .array([.string("id"), .string("title")]),
            ])
        ),
        MCPToolDefinition(
            name: "lunula_end_status",
            description: "Dismiss an active status activity from the Lunula notch island.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "id": .object(["type": .string("string"), "description": .string("Activity identifier to end")])
                ]),
                "required": .array([.string("id")]),
            ])
        ),
        MCPToolDefinition(
            name: "lunula_request_approval",
            description:
                "Ask the user for interactive Allow/Deny approval directly in the macOS notch island and wait for the decision.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "id": .object(["type": .string("string")]),
                    "agent": .object(["type": .string("string"), "description": .string("Caller agent name")]),
                    "tool": .object(["type": .string("string"), "description": .string("Tool name")]),
                    "command": .object(["type": .string("string"), "description": .string("Action summary to approve")]
                    ),
                    "timeoutSeconds": .object(["type": .string("integer"), "description": .string("5 to 180 seconds")]),
                ]),
                "required": .array([.string("agent"), .string("command")]),
            ])
        ),
        MCPToolDefinition(
            name: "lunula_start_timer",
            description: "Start a countdown timer in the Lunula notch island.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "minutes": .object(["type": .string("number"), "description": .string("1 to 600 minutes")]),
                    "label": .object(["type": .string("string")]),
                ]),
                "required": .array([.string("minutes")]),
            ])
        ),
        MCPToolDefinition(
            name: "lunula_stage_file",
            description: "Add an existing local file path to the Lunula Shelf for quick drag-and-drop or sharing.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "path": .object(["type": .string("string"), "description": .string("Absolute local file path")])
                ]),
                "required": .array([.string("path")]),
            ])
        ),
        MCPToolDefinition(
            name: "lunula_get_clipboard_context",
            description:
                "Read recent privacy-filtered text entries from Lunula's local clipboard history (password managers excluded).",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "limit": .object(["type": .string("integer"), "description": .string("1 to 10 entries, default 5")])
                ]),
            ])
        ),
    ]

    public static func parseRequest(_ data: Data) -> MCPRequest? {
        guard let root = try? JSONDecoder().decode(MCPJSONValue.self, from: data),
            let obj = root.objectValue,
            let method = obj["method"]?.stringValue,
            !method.isEmpty
        else { return nil }
        let jsonrpc = obj["jsonrpc"]?.stringValue ?? "2.0"
        guard jsonrpc == "2.0" else { return nil }
        let params = obj["params"]?.objectValue ?? [:]
        return MCPRequest(jsonrpc: jsonrpc, id: obj["id"], method: method, params: params)
    }

    public static func initializeResult() -> MCPJSONValue {
        .object([
            "protocolVersion": .string(protocolVersion),
            "capabilities": .object([
                "tools": .object(["listChanged": .bool(false)])
            ]),
            "serverInfo": .object([
                "name": .string(serverName),
                "version": .string(serverVersion),
            ]),
        ])
    }

    public static func toolsListResult() -> MCPJSONValue {
        .object([
            "tools": .array(tools.map(\.jsonValue))
        ])
    }

    public static func toolTextResult(_ text: String, isError: Bool = false) -> MCPJSONValue {
        .object([
            "content": .array([
                .object([
                    "type": .string("text"),
                    "text": .string(text),
                ])
            ]),
            "isError": .bool(isError),
        ])
    }

    public static func resultResponse(id: MCPJSONValue?, result: MCPJSONValue) -> Data {
        var payload: [String: MCPJSONValue] = [
            "jsonrpc": .string("2.0"),
            "result": result,
        ]
        if let id { payload["id"] = id }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(MCPJSONValue.object(payload))) ?? Data(#"{"jsonrpc":"2.0","result":{}}"#.utf8)
    }

    public static func errorResponse(id: MCPJSONValue?, code: Int, message: String) -> Data {
        var payload: [String: MCPJSONValue] = [
            "jsonrpc": .string("2.0"),
            "error": .object([
                "code": .int(code),
                "message": .string(message),
            ]),
        ]
        if let id { payload["id"] = id }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(MCPJSONValue.object(payload)))
            ?? Data(#"{"jsonrpc":"2.0","error":{"code":-32603,"message":"Internal error"}}"#.utf8)
    }
}

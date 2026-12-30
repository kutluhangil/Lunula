import Foundation

public struct LunulaBridgeDescriptor: Codable, Equatable, Sendable {
    public var port: UInt16
    public var token: String
    public var pid: Int32

    public init(port: UInt16, token: String, pid: Int32 = 0) {
        self.port = port
        self.token = token
        self.pid = pid
    }
}

public enum LunulaClientError: Error, Equatable, Sendable {
    case bridgeNotFound
    case invalidURL
    case httpError(statusCode: Int, message: String)
}

public struct LunulaStatusPayload: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var subtitle: String?
    public var symbol: String?
    public var accentHex: String?
    public var progress: Double?
    public var duration: Double?
    public var badge: String?
    public var sparkline: [Double]?

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        symbol: String? = nil,
        accentHex: String? = nil,
        progress: Double? = nil,
        duration: Double? = nil,
        badge: String? = nil,
        sparkline: [Double]? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.accentHex = accentHex
        self.progress = progress
        self.duration = duration
        self.badge = badge
        self.sparkline = sparkline
    }
}

public struct LunulaApprovalPayload: Codable, Equatable, Sendable {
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
}

public struct LunulaApprovalResponse: Codable, Equatable, Sendable {
    public var decision: String

    public var isAllowed: Bool { decision == "allow" }
}

public struct LunulaQuestionPayload: Codable, Equatable, Sendable {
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
}

public struct LunulaQuestionResponse: Codable, Equatable, Sendable {
    public var choice: String?
    public var cancelled: Bool
}

public struct LunulaPlanPayload: Codable, Equatable, Sendable {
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
}

public struct LunulaPlanDecisionResponse: Codable, Equatable, Sendable {
    public var approved: Bool
    public var decision: String
}

public struct LunulaUsagePayload: Codable, Equatable, Sendable {
    public var provider: String
    public var tokensUsed: Int
    public var costUSD: Double
    public var windowLimitPercent: Int
    public var resetLabel: String?
    public var model: String?
    public var fiveHourPercent: Int?
    public var sevenDayPercent: Int?
    public var projectName: String?

    public init(
        provider: String,
        tokensUsed: Int,
        costUSD: Double,
        windowLimitPercent: Int,
        resetLabel: String? = nil,
        model: String? = nil,
        fiveHourPercent: Int? = nil,
        sevenDayPercent: Int? = nil,
        projectName: String? = nil
    ) {
        self.provider = provider
        self.tokensUsed = tokensUsed
        self.costUSD = costUSD
        self.windowLimitPercent = windowLimitPercent
        self.resetLabel = resetLabel
        self.model = model
        self.fiveHourPercent = fiveHourPercent
        self.sevenDayPercent = sevenDayPercent
        self.projectName = projectName
    }
}

public struct LunulaAgentStatePayload: Codable, Equatable, Sendable {
    public var id: String
    public var provider: String
    public var agent: String?
    public var phase: String
    public var project: String?
    public var tool: String?
    public var command: String?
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
        self.tokens = tokens
        self.costUSD = costUSD
        self.duration = duration
    }
}

/// Zero-dependency Swift 6 client for Lunula's loopback HTTP bridge (`127.0.0.1`).
public struct LunulaClient: Sendable {
    public let host: String
    public let bridgeFileURL: URL?
    private let explicitDescriptor: LunulaBridgeDescriptor?
    private let session: URLSession

    public init(
        host: String = "127.0.0.1",
        bridgeFileURL: URL? = nil,
        descriptor: LunulaBridgeDescriptor? = nil,
        session: URLSession = .shared
    ) {
        self.host = host
        self.bridgeFileURL = bridgeFileURL
        self.explicitDescriptor = descriptor
        self.session = session
    }

    public static func defaultBridgeURLs(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> [URL] {
        var urls: [URL] = []
        if let envPath = environment["LUNULA_BRIDGE_FILE"], !envPath.isEmpty {
            urls.append(URL(fileURLWithPath: envPath))
        }
        urls.append(homeDirectory.appendingPathComponent(".config/lunula/agent-bridge.json"))
        urls.append(
            homeDirectory.appendingPathComponent(
                "Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"
            ))
        urls.append(homeDirectory.appendingPathComponent("Library/Application Support/Lunula/agent-bridge.json"))
        return urls
    }

    public static func discoverBridge(explicitURL: URL? = nil) -> LunulaBridgeDescriptor? {
        let candidates = explicitURL.map { [$0] } ?? defaultBridgeURLs()
        for url in candidates {
            guard let data = try? Data(contentsOf: url),
                let desc = try? JSONDecoder().decode(LunulaBridgeDescriptor.self, from: data),
                desc.port > 0, !desc.token.isEmpty
            else { continue }
            return desc
        }
        return nil
    }

    public func health() async throws -> Bool {
        struct HealthResponse: Decodable { let ok: Bool }
        let res: HealthResponse = try await send(method: "GET", path: "/v1/health", body: Optional<Int>.none)
        return res.ok
    }

    public func showStatus(_ payload: LunulaStatusPayload) async throws {
        struct OKResponse: Decodable { let ok: Bool }
        let _: OKResponse = try await send(method: "POST", path: "/v1/activity", body: payload)
    }

    public func endStatus(id: String) async throws {
        struct EndPayload: Encodable { let id: String }
        struct OKResponse: Decodable { let ok: Bool }
        let _: OKResponse = try await send(method: "POST", path: "/v1/activity/end", body: EndPayload(id: id))
    }

    public func requestApproval(_ payload: LunulaApprovalPayload) async throws -> LunulaApprovalResponse {
        try await send(method: "POST", path: "/v1/approval", body: payload)
    }

    public func askQuestion(_ payload: LunulaQuestionPayload) async throws -> LunulaQuestionResponse {
        try await send(method: "POST", path: "/v1/question", body: payload)
    }

    public func reviewPlan(_ payload: LunulaPlanPayload) async throws -> LunulaPlanDecisionResponse {
        try await send(method: "POST", path: "/v1/plan", body: payload)
    }

    public func reportUsage(_ payload: LunulaUsagePayload) async throws {
        struct OKResponse: Decodable { let ok: Bool }
        let _: OKResponse = try await send(method: "POST", path: "/v1/usage", body: payload)
    }

    public func reportAgentState(_ payload: LunulaAgentStatePayload) async throws {
        struct OKResponse: Decodable { let ok: Bool }
        let _: OKResponse = try await send(method: "POST", path: "/v1/agent/state", body: payload)
    }

    private func resolveDescriptor() throws -> LunulaBridgeDescriptor {
        if let explicitDescriptor { return explicitDescriptor }
        if let found = Self.discoverBridge(explicitURL: bridgeFileURL) { return found }
        throw LunulaClientError.bridgeNotFound
    }

    private func send<Body: Encodable, Response: Decodable>(
        method: String,
        path: String,
        body: Body?
    ) async throws -> Response {
        let descriptor = try resolveDescriptor()
        guard let url = URL(string: "http://\(host):\(descriptor.port)\(path)") else {
            throw LunulaClientError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(descriptor.token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw LunulaClientError.httpError(statusCode: 0, message: "Non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? ""
            throw LunulaClientError.httpError(statusCode: http.statusCode, message: msg)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

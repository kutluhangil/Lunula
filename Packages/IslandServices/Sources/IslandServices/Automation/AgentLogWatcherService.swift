import Foundation
import IslandCore
import Observation

public enum AgentLogSourceKind: String, Codable, Equatable, Hashable, Sendable, CaseIterable, Identifiable {
    case claudeFolder
    case claudeStateFile
    case codexFolder
    case antigravityFolder
    case copilotFolder

    public var id: String { rawValue }

    public var provider: AIProviderKind {
        switch self {
        case .claudeFolder, .claudeStateFile: .claude
        case .codexFolder: .codex
        case .antigravityFolder: .antigravity
        case .copilotFolder: .copilot
        }
    }

    public var defaultRelativePath: String {
        switch self {
        case .claudeFolder: ".claude"
        case .claudeStateFile: ".claude.json"
        case .codexFolder: ".codex"
        case .antigravityFolder: ".gemini"
        case .copilotFolder: ".copilot"
        }
    }

    public var expectsDirectory: Bool {
        self != .claudeStateFile
    }
}

/// Pure-Foundation privacy-first parser that reads ONLY numeric token counts, model IDs, timestamps,
/// project folder names, and rate-limit percentages from local agent log files. Never reads prompt/response text.
public enum AgentLogParser {
    private nonisolated static let isoStyleFractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private nonisolated static let isoStyleBasic = Date.ISO8601FormatStyle(includingFractionalSeconds: false)

    public nonisolated static func parseJSONLLine(
        _ line: String,
        provider: AIProviderKind,
        fileIdentifier: String,
        lineOffset: Int,
        projectHint: String? = nil,
        fallbackTimestamp: Date = Date()
    ) -> AIUsageEvent? {
        guard line.count >= 20, line.count <= 262_144,
            line.contains("token") || line.contains("usage") || line.contains("Usage")
        else { return nil }
        guard let data = line.data(using: .utf8),
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }

        let timestamp = parseTimestamp(root["timestamp"] ?? root["created_at"] ?? root["time"]) ?? fallbackTimestamp
        let cwdProject = extractProjectName(from: root["cwd"] as? String) ?? projectHint

        switch provider {
        case .claude:
            return parseClaudeRecord(
                root, fileIdentifier: fileIdentifier, lineOffset: lineOffset, project: cwdProject, timestamp: timestamp)
        case .codex:
            return parseCodexRecord(
                root, fileIdentifier: fileIdentifier, lineOffset: lineOffset, project: cwdProject, timestamp: timestamp)
        default:
            return parseGenericUsageRecord(
                root, provider: provider, fileIdentifier: fileIdentifier, lineOffset: lineOffset, project: cwdProject,
                timestamp: timestamp)
        }
    }

    public nonisolated static func parseClaudeQuotaJSON(_ data: Data, now: Date = Date()) -> MeasuredProviderQuota? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        var fiveHourPct: Int?
        var sevenDayPct: Int?
        var fiveHourReset: String?
        var sevenDayReset: String?

        func inspect(_ dict: [String: Any]) {
            for (rawKey, value) in dict {
                let key = rawKey.lowercased()
                if let sub = value as? [String: Any] {
                    if key.contains("five_hour") || key.contains("5h") || key.contains("session") {
                        if let pct = extractPercent(sub) { fiveHourPct = pct }
                        if let reset = extractResetLabel(sub) { fiveHourReset = reset }
                    } else if key.contains("seven_day") || key.contains("7d") || key.contains("weekly") {
                        if let pct = extractPercent(sub) { sevenDayPct = pct }
                        if let reset = extractResetLabel(sub) { sevenDayReset = reset }
                    } else {
                        inspect(sub)
                    }
                }
            }
        }
        inspect(root)

        guard fiveHourPct != nil || sevenDayPct != nil else { return nil }
        return MeasuredProviderQuota(
            provider: .claude,
            fiveHourPercent: fiveHourPct,
            fiveHourResetLabel: fiveHourReset,
            sevenDayPercent: sevenDayPct,
            sevenDayResetLabel: sevenDayReset,
            updatedAt: now)
    }

    private nonisolated static func parseClaudeRecord(
        _ root: [String: Any],
        fileIdentifier: String,
        lineOffset: Int,
        project: String?,
        timestamp: Date
    ) -> AIUsageEvent? {
        let message = root["message"] as? [String: Any]
        guard let usageDict = (message?["usage"] as? [String: Any]) ?? (root["usage"] as? [String: Any]) else {
            return nil
        }
        let input = intValue(usageDict["input_tokens"])
        let output = intValue(usageDict["output_tokens"])
        let cacheRead = intValue(usageDict["cache_read_input_tokens"])
        let cacheWrite = intValue(usageDict["cache_creation_input_tokens"])
        let usage = AITokenUsage(input: input, output: output, cacheRead: cacheRead, cacheWrite: cacheWrite)
        guard usage.total > 0 else { return nil }

        let model = (message?["model"] as? String) ?? (root["model"] as? String) ?? "claude-sonnet-4-6"
        let explicitID = (message?["id"] as? String) ?? (root["uuid"] as? String)
        let eventID = explicitID.map { "claude:\($0)" } ?? "claude:\(fileIdentifier):\(lineOffset)"
        let cost = AIPricingCatalog.estimatedCostUSD(for: usage, model: model, provider: .claude)

        return AIUsageEvent(
            id: eventID,
            provider: .claude,
            model: model,
            usage: usage,
            costUSD: cost,
            projectName: project,
            timestamp: timestamp)
    }

    private nonisolated static func parseCodexRecord(
        _ root: [String: Any],
        fileIdentifier: String,
        lineOffset: Int,
        project: String?,
        timestamp: Date
    ) -> AIUsageEvent? {
        let payload = root["payload"] as? [String: Any]
        let info = payload?["info"] as? [String: Any]
        let usageDict =
            (info?["last_token_usage"] as? [String: Any])
            ?? (payload?["usage"] as? [String: Any])
            ?? (root["usage"] as? [String: Any])
        guard let usageDict else { return nil }

        let rawInput = intValue(usageDict["input_tokens"] ?? usageDict["prompt_tokens"])
        let cached = intValue(usageDict["cached_input_tokens"] ?? usageDict["cache_read_input_tokens"])
        let input = max(0, rawInput - cached)
        let output = intValue(usageDict["output_tokens"] ?? usageDict["completion_tokens"])
        let usage = AITokenUsage(input: input, output: output, cacheRead: cached, cacheWrite: 0)
        guard usage.total > 0 else { return nil }

        let model =
            (info?["model"] as? String) ?? (payload?["model"] as? String) ?? (root["model"] as? String)
            ?? "gpt-5.3-codex"
        let cost = AIPricingCatalog.estimatedCostUSD(for: usage, model: model, provider: .codex)
        return AIUsageEvent(
            id: "codex:\(fileIdentifier):\(lineOffset)",
            provider: .codex,
            model: model,
            usage: usage,
            costUSD: cost,
            projectName: project,
            timestamp: timestamp)
    }

    private nonisolated static func parseGenericUsageRecord(
        _ root: [String: Any],
        provider: AIProviderKind,
        fileIdentifier: String,
        lineOffset: Int,
        project: String?,
        timestamp: Date
    ) -> AIUsageEvent? {
        let usageDict =
            (root["usageMetadata"] as? [String: Any])
            ?? (root["usage"] as? [String: Any])
            ?? (root["tokens"] as? [String: Any])
        guard let usageDict else { return nil }

        let input = intValue(
            usageDict["input_tokens"] ?? usageDict["promptTokenCount"] ?? usageDict["prompt_tokens"]
                ?? usageDict["input"])
        let output = intValue(
            usageDict["output_tokens"] ?? usageDict["candidatesTokenCount"] ?? usageDict["completion_tokens"]
                ?? usageDict["output"])
        let cacheRead = intValue(
            usageDict["cache_read_input_tokens"] ?? usageDict["cachedContentTokenCount"] ?? usageDict["cache_read"])
        let cacheWrite = intValue(usageDict["cache_creation_input_tokens"] ?? usageDict["cache_write"])
        let usage = AITokenUsage(input: input, output: output, cacheRead: cacheRead, cacheWrite: cacheWrite)
        guard usage.total > 0 else { return nil }

        let model =
            (root["model"] as? String) ?? (root["modelVersion"] as? String)
            ?? (provider == .antigravity ? "gemini-4-neon" : "gpt-5.2")
        let cost = AIPricingCatalog.estimatedCostUSD(for: usage, model: model, provider: provider)
        return AIUsageEvent(
            id: "\(provider.rawValue):\(fileIdentifier):\(lineOffset)",
            provider: provider,
            model: model,
            usage: usage,
            costUSD: cost,
            projectName: project,
            timestamp: timestamp)
    }

    private nonisolated static func intValue(_ raw: Any?) -> Int {
        if let n = raw as? Int { return max(0, n) }
        if let n = raw as? NSNumber { return max(0, n.intValue) }
        return 0
    }

    private nonisolated static func extractPercent(_ dict: [String: Any]) -> Int? {
        for key in ["utilization", "used_percent", "usedPercent", "percent"] {
            if let num = dict[key] as? NSNumber {
                let d = num.doubleValue
                if d >= 0 && d <= 1.0 && dict[key] is Double && d > 0 && d < 1 {
                    return Int((d * 100.0).rounded())
                }
                return min(max(Int(d.rounded()), 0), 100)
            }
        }
        return nil
    }

    private nonisolated static func extractResetLabel(_ dict: [String: Any]) -> String? {
        for key in ["resets_at", "resetsAt", "reset_label", "resetLabel"] {
            if let str = dict[key] as? String, !str.isEmpty {
                if let date = parseTimestamp(str) {
                    let secs = max(0, Int(date.timeIntervalSinceNow))
                    let hours = secs / 3600
                    let mins = (secs % 3600) / 60
                    return hours > 0 ? "\(hours)h \(mins)m" : "\(mins)m"
                }
                return String(str.prefix(24))
            }
        }
        return nil
    }

    private nonisolated static func parseTimestamp(_ raw: Any?) -> Date? {
        if let str = raw as? String {
            return (try? isoStyleFractional.parse(str)) ?? (try? isoStyleBasic.parse(str))
        }
        if let num = raw as? NSNumber {
            let val = num.doubleValue
            if val > 1_000_000_000_000 { return Date(timeIntervalSince1970: val / 1000.0) }
            if val > 1_000_000_000 { return Date(timeIntervalSince1970: val) }
        }
        return nil
    }

    private nonisolated static func extractProjectName(from path: String?) -> String? {
        guard let path, !path.isEmpty else { return nil }
        let base = URL(fileURLWithPath: path).lastPathComponent
        return base.isEmpty || base == "/" ? nil : String(base.prefix(40))
    }
}

/// Sandbox-safe, zero-polling local AI log watcher using security-scoped bookmarks and kqueue (`DispatchSource`).
/// Starts only for directories/files the user explicitly authorized via `NSOpenPanel`; zero launch TCC prompts.
@MainActor @Observable public final class AgentLogWatcherService {
    private static let bookmarksKey = "ai.logBookmarks.v1"

    @ObservationIgnored private let bookmarks: BookmarkCoding
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var activeScopedURLs: [AgentLogSourceKind: URL] = [:]
    @ObservationIgnored private var sources: [AgentLogSourceKind: DispatchSourceFileSystemObject] = [:]
    @ObservationIgnored private var pendingScans: [AgentLogSourceKind: Task<Void, Never>] = [:]
    @ObservationIgnored private var fileOffsets: [String: UInt64] = [:]

    @ObservationIgnored public var onEvents: (@MainActor ([AIUsageEvent]) -> Void)?
    @ObservationIgnored public var onQuota: (@MainActor (MeasuredProviderQuota) -> Void)?

    public private(set) var connectedSources: Set<AgentLogSourceKind> = []
    public private(set) var lastScanAt: Date?

    public init(bookmarks: BookmarkCoding, defaults: UserDefaults) {
        self.bookmarks = bookmarks
        self.defaults = defaults
        loadConnectedKeys()
    }

    public func grantAccess(kind: AgentLogSourceKind, url: URL) throws {
        let data = try bookmarks.bookmark(for: url)
        var map = storedBookmarks()
        map[kind.rawValue] = data
        defaults.set(map, forKey: Self.bookmarksKey)
        connectedSources.insert(kind)
        stopSource(kind)
        startSource(kind, bookmarkData: data)
    }

    public func revokeAccess(kind: AgentLogSourceKind) {
        stopSource(kind)
        var map = storedBookmarks()
        map.removeValue(forKey: kind.rawValue)
        defaults.set(map, forKey: Self.bookmarksKey)
        connectedSources.remove(kind)
    }

    public func start() {
        let map = storedBookmarks()
        for kind in AgentLogSourceKind.allCases {
            guard let data = map[kind.rawValue], sources[kind] == nil else { continue }
            startSource(kind, bookmarkData: data)
        }
    }

    public func stop() {
        for kind in AgentLogSourceKind.allCases {
            stopSource(kind)
        }
    }

    public func scanAllNow() {
        for (kind, url) in activeScopedURLs {
            scheduleScan(kind: kind, url: url, delay: .zero)
        }
    }

    /// Opt-in daily currency refresh via frankfurter.dev (never runs in the background while idle).
    public func refreshExchangeRates() async -> AIExchangeRates? {
        guard let url = URL(string: "https://api.frankfurter.dev/v1/latest?base=USD&symbols=TRY,EUR") else {
            return nil
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 10
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                let rates = root["rates"] as? [String: Any],
                let tryRate = (rates["TRY"] as? NSNumber)?.doubleValue,
                let eurRate = (rates["EUR"] as? NSNumber)?.doubleValue,
                tryRate > 1.0, eurRate > 0.1
            else { return nil }
            return AIExchangeRates(tryPerUSD: tryRate, eurPerUSD: eurRate, updatedAt: Date())
        } catch {
            return nil
        }
    }

    private func loadConnectedKeys() {
        let map = storedBookmarks()
        connectedSources = Set(map.keys.compactMap(AgentLogSourceKind.init(rawValue:)))
    }

    private func storedBookmarks() -> [String: Data] {
        (defaults.dictionary(forKey: Self.bookmarksKey) as? [String: Data]) ?? [:]
    }

    private func startSource(_ kind: AgentLogSourceKind, bookmarkData: Data) {
        guard let resolved = try? bookmarks.resolve(bookmarkData) else { return }
        let url = resolved.url
        _ = url.startAccessingSecurityScopedResource()
        activeScopedURLs[kind] = url

        let fd = open(url.path(), O_EVTONLY)
        if fd >= 0 {
            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd, eventMask: [.write, .extend, .rename], queue: .main)
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.scheduleScan(kind: kind, url: url, delay: .milliseconds(700))
                }
            }
            source.setCancelHandler { close(fd) }
            source.resume()
            sources[kind] = source
        }
        scheduleScan(kind: kind, url: url, delay: .milliseconds(150))
    }

    private func stopSource(_ kind: AgentLogSourceKind) {
        pendingScans.removeValue(forKey: kind)?.cancel()
        sources.removeValue(forKey: kind)?.cancel()
        if let url = activeScopedURLs.removeValue(forKey: kind) {
            url.stopAccessingSecurityScopedResource()
        }
    }

    private func scheduleScan(kind: AgentLogSourceKind, url: URL, delay: Duration) {
        pendingScans[kind]?.cancel()
        let offsetsSnapshot = fileOffsets
        pendingScans[kind] = Task { [weak self] in
            if delay > .zero {
                try? await Task.sleep(for: delay)
            }
            guard !Task.isCancelled else { return }
            let result = await Task.detached(priority: .utility) {
                Self.scan(kind: kind, url: url, existingOffsets: offsetsSnapshot)
            }.value
            guard !Task.isCancelled, let self else { return }
            for (path, offset) in result.updatedOffsets {
                self.fileOffsets[path] = offset
            }
            if !result.events.isEmpty {
                self.onEvents?(result.events)
            }
            if let quota = result.quota {
                self.onQuota?(quota)
            }
            self.lastScanAt = Date()
        }
    }

    private struct ScanResult: Sendable {
        var events: [AIUsageEvent] = []
        var quota: MeasuredProviderQuota?
        var updatedOffsets: [String: UInt64] = [:]
    }

    private nonisolated static func scan(
        kind: AgentLogSourceKind,
        url: URL,
        existingOffsets: [String: UInt64]
    ) -> ScanResult {
        var out = ScanResult()
        if kind == .claudeStateFile {
            if let data = try? Data(contentsOf: url), data.count <= 4_000_000 {
                out.quota = AgentLogParser.parseClaudeQuotaJSON(data)
            }
            return out
        }

        let cutoff = Date().addingTimeInterval(-14 * 86_400)
        guard
            let enumerator = FileManager.default.enumerator(
                at: url,
                includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey, .fileSizeKey],
                options: [.skipsPackageDescendants])
        else { return out }

        var candidateFiles: [(url: URL, modified: Date, size: UInt64)] = []
        while let next = enumerator.nextObject() as? URL {
            guard next.pathExtension.lowercased() == "jsonl" else { continue }
            guard
                let values = try? next.resourceValues(forKeys: [
                    .isRegularFileKey, .contentModificationDateKey, .fileSizeKey,
                ]),
                values.isRegularFile == true
            else { continue }
            let modified = values.contentModificationDate ?? .distantPast
            guard modified >= cutoff else { continue }
            let size = UInt64(max(0, values.fileSize ?? 0))
            if size > 0 {
                candidateFiles.append((next, modified, size))
            }
        }

        // Process newest 40 files to keep memory and latency strictly bounded.
        candidateFiles.sort { $0.modified > $1.modified }
        for file in candidateFiles.prefix(40) {
            let key = file.url.path
            let startOffset = (existingOffsets[key] ?? 0) <= file.size ? (existingOffsets[key] ?? 0) : 0
            guard file.size > startOffset else { continue }
            guard let handle = try? FileHandle(forReadingFrom: file.url) else { continue }
            defer { try? handle.close() }
            try? handle.seek(toOffset: startOffset)
            let bytesToRead = Int(min(file.size - startOffset, 4_194_304))
            guard let chunk = try? handle.read(upToCount: bytesToRead), !chunk.isEmpty else { continue }
            let consumedEnd = startOffset + UInt64(chunk.count)
            out.updatedOffsets[key] = consumedEnd

            guard let text = String(data: chunk, encoding: .utf8) else { continue }
            let fileID = file.url.lastPathComponent
            let projectHint = file.url.deletingLastPathComponent().lastPathComponent
            var lineOffset = Int(startOffset)
            for rawLine in text.split(separator: "\n", omittingEmptySubsequences: true) {
                let line = String(rawLine)
                if let event = AgentLogParser.parseJSONLLine(
                    line,
                    provider: kind.provider,
                    fileIdentifier: fileID,
                    lineOffset: lineOffset,
                    projectHint: projectHint,
                    fallbackTimestamp: file.modified)
                {
                    out.events.append(event)
                }
                lineOffset += rawLine.utf8.count + 1
            }
        }
        return out
    }
}

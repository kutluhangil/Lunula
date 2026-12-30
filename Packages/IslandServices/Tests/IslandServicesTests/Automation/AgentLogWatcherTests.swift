import Foundation
import IslandCore
import IslandServices
import Testing

@Suite struct AgentLogWatcherTests {
    @Test func parsesClaudeCodexAndAntigravityJSONLLinesWithoutReadingPrompts() {
        let claudeLine =
            #"{"type":"assistant","uuid":"msg-1","timestamp":"2026-12-30T08:10:00Z","cwd":"/Volumes/ProjectClaude/Lunula","message":{"id":"m-100","model":"claude-opus-4-6","usage":{"input_tokens":50000,"output_tokens":10000,"cache_read_input_tokens":100000,"cache_creation_input_tokens":5000}}}"#
        let claudeEvent = AgentLogParser.parseJSONLLine(
            claudeLine, provider: .claude, fileIdentifier: "s1.jsonl", lineOffset: 0)
        #expect(claudeEvent != nil)
        #expect(claudeEvent?.provider == .claude)
        #expect(claudeEvent?.projectName == "Lunula")
        #expect(claudeEvent?.usage.total == 165_000)
        #expect((claudeEvent?.costUSD ?? 0) > 0.5)

        let codexLine =
            #"{"timestamp":"2026-12-30T08:12:00Z","cwd":"/Volumes/ProjectClaude/Burnrate","payload":{"info":{"model":"gpt-5.3-codex","last_token_usage":{"input_tokens":80000,"cached_input_tokens":20000,"output_tokens":12000}}}}"#
        let codexEvent = AgentLogParser.parseJSONLLine(
            codexLine, provider: .codex, fileIdentifier: "c1.jsonl", lineOffset: 0)
        #expect(codexEvent != nil)
        #expect(codexEvent?.provider == .codex)
        #expect(codexEvent?.projectName == "Burnrate")
        #expect(codexEvent?.usage.input == 60_000)
        #expect(codexEvent?.usage.cacheRead == 20_000)
        #expect((codexEvent?.costUSD ?? 0) > 0.2)

        let agyLine =
            #"{"timestamp":"2026-12-30T08:15:00Z","model":"gemini-4-neon","usageMetadata":{"promptTokenCount":40000,"candidatesTokenCount":8000,"cachedContentTokenCount":10000}}"#
        let agyEvent = AgentLogParser.parseJSONLLine(
            agyLine, provider: .antigravity, fileIdentifier: "a1.jsonl", lineOffset: 10, projectHint: "Lunula")
        #expect(agyEvent != nil)
        #expect(agyEvent?.provider == .antigravity)
        #expect(agyEvent?.projectName == "Lunula")
        #expect(agyEvent?.usage.total == 58_000)
    }

    @Test func parsesClaudeQuotaJSONPayload() {
        let json = Data(
            #"{"rateLimits":{"five_hour":{"utilization":64,"reset_label":"1h 45m"},"seven_day":{"utilization":38,"reset_label":"Thu"}}}"#
                .utf8)
        let quota = AgentLogParser.parseClaudeQuotaJSON(json)
        #expect(quota?.provider == .claude)
        #expect(quota?.fiveHourPercent == 64)
        #expect(quota?.fiveHourResetLabel == "1h 45m")
        #expect(quota?.sevenDayPercent == 38)
        #expect(quota?.sevenDayResetLabel == "Thu")
    }

    @MainActor
    @Test func watcherIngestsJSONLFilesIncrementallyFromAuthorizedDirectory() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(
            "lunula-logtest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let logFile = tempDir.appendingPathComponent("session.jsonl")
        let line =
            #"{"type":"assistant","uuid":"u1","timestamp":"2026-12-30T08:20:00Z","cwd":"/tmp/DemoApp","message":{"id":"m1","model":"claude-sonnet-4-6","usage":{"input_tokens":10000,"output_tokens":2000}}}"#
            + "\n"
        try line.write(to: logFile, atomically: true, encoding: .utf8)

        let suite = "AgentLogWatcherTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let watcher = AgentLogWatcherService(bookmarks: PlainBookmarkCoding(), defaults: defaults)
        var captured: [AIUsageEvent] = []
        watcher.onEvents = { captured.append(contentsOf: $0) }

        try watcher.grantAccess(kind: .claudeFolder, url: tempDir)
        let deadline = Date().addingTimeInterval(2.0)
        while captured.isEmpty && Date() < deadline {
            try await Task.sleep(for: .milliseconds(40))
        }
        watcher.stop()

        #expect(captured.count == 1)
        #expect(captured.first?.projectName == "DemoApp")
        #expect(watcher.connectedSources.contains(.claudeFolder))
    }
}

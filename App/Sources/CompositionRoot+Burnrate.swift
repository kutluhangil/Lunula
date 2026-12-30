import AppKit
import Foundation
import IslandCore
import IslandServices

extension CompositionRoot {
    func handleRichAgentUsage(_ payload: AgentUsagePayload) {
        let provider = AIProviderKind.canonical(from: payload.provider)
        if payload.fiveHourPercent != nil || payload.sevenDayPercent != nil {
            aiUsageStore.updateQuota(
                provider: provider,
                fiveHourPercent: payload.fiveHourPercent,
                fiveHourResetLabel: payload.fiveHourResetLabel.map { String($0.prefix(32)) },
                sevenDayPercent: payload.sevenDayPercent,
                sevenDayResetLabel: payload.sevenDayResetLabel.map { String($0.prefix(32)) })
            emitQuotaThresholdAlerts(
                provider: provider,
                fiveHourPercent: payload.fiveHourPercent,
                sevenDayPercent: payload.sevenDayPercent)
        }
        let usage = AITokenUsage(
            input: payload.inputTokens ?? 0,
            output: payload.outputTokens ?? 0,
            cacheRead: payload.cacheReadTokens ?? 0,
            cacheWrite: payload.cacheWriteTokens ?? 0)
        if usage.total > 0 {
            let model = payload.model ?? provider.displayName
            let cost =
                payload.costUSD > 0
                ? payload.costUSD
                : AIPricingCatalog.estimatedCostUSD(for: usage, model: model, provider: provider)
            let eventID = payload.eventID ?? "\(provider.rawValue)-hook-\(Int(time.now.timeIntervalSince1970 * 1000))"
            aiUsageStore.recordUsageEvent(
                AIUsageEvent(
                    id: eventID,
                    provider: provider,
                    model: model,
                    usage: usage,
                    costUSD: cost,
                    projectName: payload.projectName,
                    timestamp: time.now))
        }
    }

    func handleAgentStateUpdate(_ payload: AgentStatePayload) {
        let provider = AIProviderKind.canonical(from: payload.provider)
        let phase = AgentPhase.parse(payload.phase)
        let sessionID = String(payload.id.prefix(CustomActivityLimits.maxIDLength))
        let previousPhase = aiUsageStore.activeSessions.first(where: { $0.id == sessionID })?.phase

        if !phase.isActive {
            aiUsageStore.endSession(id: sessionID)
            if phase == .done || phase == .error {
                if previousPhase?.isActive == true {
                    playAgentFeedback(phase == .error ? .error : .done)
                }
                if phase == .done,
                    case .success(let doneReq) = CustomActivityRequest.make(
                        id: sessionID,
                        title: payload.agent ?? provider.displayName,
                        subtitle: payload.project ?? String(localized: "alert.agent.completed"),
                        symbol: "checkmark.circle.fill",
                        accentHex: provider.accentHex,
                        progress: 1.0,
                        duration: 4.0,
                        badge: formattedCompactAgentBadge(for: provider),
                        agentProvider: provider,
                        agentPhase: .done)
                {
                    custom.show(doneReq)
                } else {
                    custom.end(id: sessionID)
                }
            } else {
                custom.end(id: sessionID)
            }
            return
        }

        let session = AgentSessionState(
            id: sessionID,
            provider: provider,
            agentName: payload.agent ?? provider.displayName,
            phase: phase,
            projectName: payload.project?.trimmingCharacters(in: .whitespacesAndNewlines),
            activeTool: payload.tool?.trimmingCharacters(in: .whitespacesAndNewlines),
            commandPreview: payload.command?.trimmingCharacters(in: .whitespacesAndNewlines),
            sourceAppBundleID: payload.sourceAppBundleID,
            sessionTokens: payload.tokens ?? 0,
            sessionCostUSD: payload.costUSD ?? 0,
            startedAt: time.now,
            updatedAt: time.now)
        aiUsageStore.upsertSession(session)

        if phase == .awaitingApproval && previousPhase != .awaitingApproval {
            playAgentFeedback(.approval)
        }

        let subtitleParts = [session.projectName, session.activeTool, session.commandPreview]
            .compactMap { $0?.isEmpty == false ? $0 : nil }
        let subtitle = subtitleParts.isEmpty ? nil : subtitleParts.joined(separator: " · ")

        if case .success(let req) = CustomActivityRequest.make(
            id: sessionID,
            title: session.agentName,
            subtitle: subtitle,
            symbol: "sparkles",
            accentHex: provider.accentHex,
            progress: nil,
            duration: min(max(payload.duration ?? 240, 15), 3600),
            badge: formattedCompactAgentBadge(for: provider),
            agentProvider: provider,
            agentPhase: phase)
        {
            custom.show(req)
        }
    }

    enum AgentFeedbackEvent {
        case approval, done, error
    }

    func playAgentFeedback(_ event: AgentFeedbackEvent) {
        let pack = settings.settings.agentSoundCuesEnabled ? settings.settings.agentSoundPack : .off
        guard pack != .off else { return }
        feedback.play(event == .approval ? .alignment : .generic)
        switch (pack, event) {
        case (.subtle, .approval): feedback.play(.agentApproval)
        case (.subtle, .done): feedback.play(.agentDone)
        case (.subtle, .error): feedback.play(.agentError)
        case (.retro8Bit, .approval): feedback.play(.agentRetroApproval)
        case (.retro8Bit, .done): feedback.play(.agentRetroDone)
        case (.retro8Bit, .error): feedback.play(.agentRetroError)
        case (.off, _): break
        }
    }

    func emitQuotaThresholdAlerts(provider: AIProviderKind, fiveHourPercent: Int?, sevenDayPercent: Int?) {
        let events = aiUsageStore.evaluateQuotaAlerts(
            for: provider, fiveHourPercent: fiveHourPercent, sevenDayPercent: sevenDayPercent)
        for event in events {
            let title: String
            let tint: SignalTint
            let symbol: String
            switch event.level {
            case .warning80:
                title = "\(provider.shortName) \(event.windowLabel) · \(event.usedPercent)%"
                tint = .orange
                symbol = "gauge.with.dots.needle.67percent"
            case .critical95:
                title = "\(provider.shortName) \(event.windowLabel) · \(event.usedPercent)%"
                tint = .red
                symbol = "exclamationmark.triangle.fill"
            case .reset:
                title = "\(provider.shortName) \(event.windowLabel) Reset"
                tint = .green
                symbol = "checkmark.circle.fill"
            }
            broadcast(
                .alertRaised(
                    TransientAlert(
                        id: UUID(),
                        kind: .custom,
                        detail: .text(title: title, subtitle: provider.displayName, symbol: symbol),
                        tint: tint,
                        duration: 3.2,
                        priority: event.level == .critical95 ? .high : .normal)))
        }
    }

    func formattedCompactAgentBadge(for provider: AIProviderKind) -> String? {
        let current = settings.settings
        let activeCount = aiUsageStore.activeSessions.count
        let summary = aiUsageStore.burnSummary(provider: provider, period: .today, plan: current.aiPlanPreset)

        let base: String? =
            switch current.agentCompactMetric {
            case .apiCost:
                summary.costUSD > 0
                    ? current.aiCurrency.format(usd: summary.costUSD, rates: current.aiExchangeRates, compact: true)
                    : nil
            case .quotaPercent:
                summary.fiveHourWindow.map { "5h \($0.usedPercent)%" }
            case .elapsed:
                nil
            }

        if activeCount > 1 {
            return base.map { "\($0) ×\(activeCount)" } ?? "×\(activeCount)"
        }
        return base
    }

    func activateSourceApp(bundleID: String?) {
        guard let bundleID, !bundleID.isEmpty else { return }
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            app.activate(options: [.activateAllWindows])
        }
    }

    func pickAgentLogSource(_ kind: AgentLogSourceKind) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !kind.expectsDirectory
        panel.canChooseDirectories = kind.expectsDirectory
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        let home = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        let suggested = URL(fileURLWithPath: home).appending(path: kind.defaultRelativePath)
        panel.directoryURL = kind.expectsDirectory ? suggested : suggested.deletingLastPathComponent()
        panel.prompt = String(localized: "settings.burnrate.grantPrompt")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try agentLogWatcher.grantAccess(kind: kind, url: url)
            feedback.play(.alignment)
        } catch {
            logger.error("agent log bookmark failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

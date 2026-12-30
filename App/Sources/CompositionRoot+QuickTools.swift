import AppKit
import IslandCore
import IslandFeatures
import IslandServices
import OSLog
import SwiftUI
import UniformTypeIdentifiers

extension CompositionRoot {
    var quickToolsActions: QuickToolsActions {
        makeQuickToolsActions(for: nil)
    }

    func makeQuickToolsActions(for island: ScreenIsland?) -> QuickToolsActions {
        QuickToolsActions(
            isKeepAwakeActive: { [unowned self] in keepAwake.isActive },
            toggleKeepAwake: { [unowned self] in
                keepAwake.toggle()
                feedback.play(.alignment)
            },
            activateKeepAwake: { [unowned self] duration in
                keepAwake.activate(duration: duration)
                feedback.play(.alignment)
            },
            isMicMuted: { [unowned self] in audioDevices.isInputMuted },
            toggleMicMute: { [unowned self] in
                let muted = audioDevices.toggleInputMute()
                feedback.play(.alignment)
                broadcast(
                    .alertRaised(
                        TransientAlert(
                            id: UUID(), kind: .custom,
                            detail: .text(
                                title: String(localized: muted ? "alert.micMuted" : "alert.micUnmuted"),
                                subtitle: nil,
                                symbol: muted ? "mic.slash.fill" : "mic.fill"),
                            tint: muted ? .red : .green, duration: 1.8, priority: .normal)))
            },
            outputDevices: { [unowned self] in
                audioDevices.outputDevices.map {
                    AudioOutputDeviceItem(id: $0.id, name: $0.name, isCurrent: $0.isCurrent)
                }
            },
            selectOutputDevice: { [unowned self] id in
                audioDevices.selectOutputDevice(id)
                feedback.play(.alignment)
            },
            pickColor: { [unowned self] in
                sampleScreenColor()
            },
            notes: { [unowned self] in quickNotes.notes },
            addNote: { [unowned self] text in quickNotes.add(text) },
            updateNote: { [unowned self] id, text in quickNotes.update(id, text: text) },
            toggleNotePin: { [unowned self] id in quickNotes.togglePin(id) },
            removeNote: { [unowned self] id in quickNotes.remove(id) },
            clipboardEntries: { [unowned self] in
                pasteboardMonitor.checkNow()
                return clipboardStore.entries
            },
            toggleClipboardPin: { [unowned self] id in clipboardStore.togglePin(id) },
            removeClipboardEntry: { [unowned self] id in clipboardStore.remove(id) },
            clearUnpinnedClipboard: { [unowned self] in clipboardStore.clearUnpinned() },
            snippets: { [unowned self] in clipboardStore.snippets },
            addSnippet: { [unowned self] title, body in clipboardStore.addSnippet(title: title, body: body) },
            removeSnippet: { [unowned self] id in clipboardStore.removeSnippet(id) },
            teleprompterScript: { [unowned self] in teleprompter.script },
            setTeleprompterScript: { [unowned self] script in teleprompter.script = script },
            teleprompterSpeed: { [unowned self] in teleprompter.pointsPerSecond },
            setTeleprompterSpeed: { [unowned self] speed in teleprompter.pointsPerSecond = speed },
            systemStats: { [unowned self] in
                let s = systemStats.refresh()
                externalDrives.refreshDrives()
                return SystemStatsItem(
                    cpuPercent: s.cpuPercent,
                    memoryPercent: s.memoryPercent,
                    memoryUsedGB: s.memoryUsedGB,
                    memoryTotalGB: s.memoryTotalGB,
                    wirelessBatteries: s.wirelessBatteries.map {
                        WirelessBatteryItem(id: $0.id, name: $0.name, level: $0.level, detailText: $0.splitSummary)
                    },
                    mountedDrives: externalDrives.drives.map {
                        MountedDriveItem(name: $0.name, url: $0.url)
                    },
                    downloadRateText: SystemStatsService.formatRate(s.downloadBytesPerSec),
                    uploadRateText: SystemStatsService.formatRate(s.uploadBytesPerSec),
                    diskFreeGB: s.diskFreeGB,
                    diskTotalGB: s.diskTotalGB,
                    diskUsedPercent: s.diskUsedPercent,
                    batteryCycleCount: s.batteryHealth?.cycleCount,
                    batteryHealthPercent: s.batteryHealth?.maxCapacityPercent,
                    wifiSummaryText: s.wifiSignal?.summaryText,
                    todayDataTotalText: s.todayDataTotalText)
            },
            ejectDrive: { [unowned self] url in
                externalDrives.eject(url, safeDisconnectMessage: String(localized: "alert.safeToDisconnect"))
            },
            openURL: { url in NSWorkspace.shared.open(url) },
            pinnedApps: { [unowned self] in appLauncher.apps },
            launchApp: { path in
                NSWorkspace.shared.openApplication(
                    at: URL(fileURLWithPath: path), configuration: NSWorkspace.OpenConfiguration())
            },
            pickAndPinApp: { [unowned self] in pickAppToPin() },
            removePinnedApp: { [unowned self] path in appLauncher.removeApp(path: path) },
            pinnedShortcuts: { [unowned self] in appLauncher.shortcuts },
            addShortcut: { [unowned self] name in appLauncher.addShortcut(name: name) },
            removeShortcut: { [unowned self] id in appLauncher.removeShortcut(id) },
            reminders: { [unowned self] in remindersStore.items },
            addReminder: { [unowned self] title in remindersStore.add(title) },
            toggleReminder: { [unowned self] id in remindersStore.toggle(id) },
            removeReminder: { [unowned self] id in remindersStore.remove(id) },
            appleRemindersState: { [unowned self] in
                switch appleReminders.authorization {
                case .fullAccess: .connected
                case .notDetermined: .notConnected
                case .denied, .restricted, .writeOnly: .denied
                }
            },
            appleReminders: { [unowned self] in
                appleReminders.items.map {
                    AppleReminderItem(
                        id: $0.id, title: $0.title, isCompleted: $0.isCompleted, dueDate: $0.dueDate,
                        listTitle: $0.listTitle)
                }
            },
            connectAppleReminders: { [unowned self] in Task { await appleReminders.requestAccess() } },
            addAppleReminder: { [unowned self] title in appleReminders.add(title) },
            toggleAppleReminder: { [unowned self] id in appleReminders.toggle(id) },
            removeAppleReminder: { [unowned self] id in appleReminders.remove(id) },
            stockQuotes: { [unowned self] in stocksStore.quotes },
            refreshStocks: { [unowned self] in stocksService.refreshAll() },
            addStockSymbol: { [unowned self] sym in stocksStore.addSymbol(sym) },
            removeStockSymbol: { [unowned self] sym in stocksStore.removeSymbol(sym) },
            aiProviders: { [unowned self] in aiUsageStore.providers },
            pendingApprovals: { [unowned self] in aiUsageStore.pendingApprovals },
            resolveApproval: { [unowned self] id, approved in
                let agentName = aiUsageStore.pendingApprovals.first(where: { $0.id == id })?.agentName
                aiUsageStore.resolveApproval(id: id, approved: approved)
                agentBridge.resolve(id: id, approved: approved)
                feedback.play(.alignment)
                broadcast(
                    .alertRaised(
                        TransientAlert(
                            id: UUID(), kind: .custom,
                            detail: .text(
                                title: String(localized: approved ? "alert.agent.allowed" : "alert.agent.denied"),
                                subtitle: agentName,
                                symbol: approved ? "checkmark.shield.fill" : "xmark.shield.fill"),
                            tint: approved ? .green : .red, duration: 1.8, priority: .normal)))
                DistributedNotificationCenter.default().postNotificationName(
                    NSNotification.Name("com.kutluhangul.lunula.agentDecision"),
                    object: id,
                    userInfo: ["id": id, "approved": approved],
                    deliverImmediately: true)
            },
            focusStreakDays: { [unowned self] in focusHistory.streakDays(at: time.now) },
            focusLast7Days: { [unowned self] in focusHistory.last7Days(at: time.now) },
            timerMascot: { [unowned self] in settings.settings.timerMascot },
            pillVerticalOffset: { [unowned self] in settings.settings.pillVerticalOffset },
            hideNotchBar: { [unowned self] in settings.settings.hideNotchBar },
            useGlassCards: { [unowned self] in settings.settings.useGlassCards },
            expandedWidth: { [unowned self] in settings.settings.expandedWidth },
            toggleDetachedPopover: { [unowned self] in
                let view = AnyView(
                    DetachedMenuBarHubView()
                        .environment(\.quickTools, quickToolsActions))
                statusItem.togglePopover(rootView: view)
            },
            startKeyboardCleaningLock: { [unowned self] in
                keyboardLock.lock()
            },
            activeLyricLine: { [unowned self] snapshot in
                SyncedLyricsParser.activeLine(in: lyrics.lines, at: snapshot.position(at: time.now))
            },
            activeLyricLines: { [unowned self] snapshot in
                SyncedLyricsParser.activeAndNextLines(in: lyrics.lines, at: snapshot.position(at: time.now))
            },
            enabledQuickTools: { [unowned self] in
                settings.settings.orderedEnabledQuickTools
            },
            visualStyle: { [unowned self] in settings.settings.visualStyle },
            surfaceMaterial: { [unowned self] in settings.settings.surfaceMaterial },
            waterDropletEffect: { [unowned self] in settings.settings.waterDropletEffect },
            dropletTension: { [weak island] in island?.dropletTension ?? .zero },
            compactWingLyrics: { [unowned self] in settings.settings.compactWingLyrics },
            audioSpectrumBands: { [unowned self] in audioSpectrum.bands },
            liveAudioSpectrumEnabled: { [unowned self] in settings.settings.liveAudioSpectrumEnabled },
            quickAIMessages: { [unowned self] in quickAI.messages },
            isQuickAIGenerating: { [unowned self] in quickAI.isGenerating },
            quickAIError: { [unowned self] in
                localizedAIStatus(quickAI.lastErrorKind) ?? quickAI.lastError
            },
            askQuickAI: { [unowned self] prompt in
                quickAI.startAsk(prompt, config: settings.settings.quickAIConfig)
            },
            clearQuickAI: { [unowned self] in quickAI.clearConversation() },
            isMirrorAuthorized: { [unowned self] in
                cameraMirror.refreshAuthState()
                return cameraMirror.authState == .authorized
            },
            isMirrorDenied: { [unowned self] in cameraMirror.authState == .denied },
            startMirrorPreview: { [unowned self] in await cameraMirror.startAndMakePreviewView() },
            stopMirrorPreview: { [unowned self] in cameraMirror.stop() },
            isScreenRecording: { [unowned self] in screenRecorder.isRecording },
            startScreenRecording: { [unowned self] asGIF in
                startScreenCapture(asGIF: asGIF, selectRegion: false)
            },
            stopScreenRecording: { [unowned self] in stopScreenCapture() },
            dropletSensitivity: { [unowned self] in settings.settings.dropletSensitivity },
            recordingStartedAt: { [unowned self] in screenRecorder.startedAt },
            startScreenRecordingCrop: { [unowned self] asGIF, selectRegion in
                startScreenCapture(asGIF: asGIF, selectRegion: selectRegion)
            },
            latestClipboardText: { [unowned self] in
                pasteboardMonitor.checkNow()
                return clipboardStore.entries.first(where: { $0.kind == .text })?.text
            },
            cancelQuickAI: { [unowned self] in quickAI.cancelGeneration() },
            filteredClipboardEntries: { [unowned self] query in
                pasteboardMonitor.checkNow()
                return clipboardStore.filteredEntries(query: query)
            },
            clipboardImage: { [unowned self] fileName in
                pasteboardMonitor.loadImage(fileName: fileName)
            },
            copyClipboardImage: { [unowned self] fileName in
                if pasteboardMonitor.copyImageToPasteboard(fileName: fileName) {
                    feedback.play(.alignment)
                }
            },
            ocrClipboardImage: { [unowned self] fileName in
                guard let text = try? await pasteboardMonitor.extractTextFromImage(fileName: fileName) else {
                    return nil
                }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                feedback.play(.alignment)
                return text
            },
            excludedClipboardCount: { [unowned self] in
                settings.settings.excludedClipboardBundleIDs.count
            },
            generateQRCode: { text in
                QRCodeGenerator.makeImage(from: text, dimension: 160)
            },
            isDictating: { [unowned self] in dictation.isListening },
            isDictationDenied: { [unowned self] in dictation.state == .permissionDenied },
            dictationTranscript: { [unowned self] in dictation.transcript },
            dictationAudioLevel: { [unowned self] in dictation.audioLevel },
            dictationLocale: { [unowned self] in dictation.localeIdentifier },
            setDictationLocale: { [unowned self] id in dictation.localeIdentifier = id },
            startDictation: { [unowned self] in
                dictation.onListeningChanged = { [weak self] active in
                    guard let self else { return }
                    if active {
                        if case .success(let req) = CustomActivityRequest.make(
                            id: "lunula-dictation",
                            title: String(localized: "tools.dictate.liveTitle"),
                            subtitle: dictation.localeIdentifier,
                            symbol: "waveform.circle.fill",
                            accentHex: "FF453A",
                            progress: nil,
                            duration: 1800)
                        {
                            custom.show(req)
                        }
                    } else {
                        custom.end(id: "lunula-dictation")
                    }
                }
                Task { @MainActor [weak self] in
                    await self?.dictation.startListening()
                    self?.permissionSignal.revision &+= 1
                }
            },
            stopDictation: { [unowned self] in dictation.stopListening() },
            clearDictation: { [unowned self] in dictation.clearTranscript() },
            activeCallApp: { [unowned self] in activeCallAppName },
            systemOutputVolume: { [unowned self] in audioDevices.systemOutputVolume },
            setSystemOutputVolume: { [unowned self] vol in audioDevices.setSystemOutputVolume(vol) },
            applyWorkspaceProfile: { [unowned self] profile in
                settings.update { profile.apply(to: &$0) }
                feedback.play(.alignment)
            },
            ambientSoundscape: { [unowned self] in settings.settings.ambientSoundscape },
            isAmbientPlaying: { [unowned self] in ambientAudio.isPlaying },
            setAmbientSoundscape: { [unowned self] mode in
                settings.update { $0.ambientSoundscape = mode }
                syncAmbientAudio()
            },
            totpAccounts: { [unowned self] in totp.accounts },
            totpCode: { [unowned self] account, date in totp.code(for: account, at: date) },
            isTOTPUnlocked: { [unowned self] in totp.isUnlocked },
            totpRequiresTouchID: { [unowned self] in totp.requireTouchID },
            setTOTPRequireTouchID: { [unowned self] enabled in
                totp.requireTouchID = enabled
                if enabled { totp.lockIfRequired() }
            },
            unlockTOTP: { [unowned self] in
                Task { @MainActor [weak self] in
                    _ = await self?.totp.unlockWithBiometrics(
                        reason: String(localized: "totp.touchID.reason"))
                }
            },
            addTOTPAccountURI: { [unowned self] uri in
                let ok = totp.addAccount(uri: uri)
                if ok { feedback.play(.alignment) }
                return ok
            },
            addTOTPAccountManual: { [unowned self] issuer, label, secret in
                let ok = totp.addAccount(issuer: issuer, label: label, secretBase32: secret)
                if ok { feedback.play(.alignment) }
                return ok
            },
            removeTOTPAccount: { [unowned self] id in
                totp.removeAccount(id: id)
            },
            compactIconTabs: { [unowned self] in settings.settings.compactIconTabs },
            teleprompterDocuments: { [unowned self] in teleprompter.documents },
            selectedTeleprompterID: { [unowned self] in teleprompter.selectedDocumentID },
            selectTeleprompterDocument: { [unowned self] id in teleprompter.selectDocument(id) },
            addTeleprompterDocument: { [unowned self] title in _ = teleprompter.addDocument(title: title) },
            removeTeleprompterDocument: { [unowned self] id in teleprompter.removeDocument(id) },
            agentPrivacyMode: { [unowned self] in settings.settings.agentPrivacyMode },
            setAgentPrivacyMode: { [unowned self] enabled in settings.update { $0.agentPrivacyMode = enabled } },
            completedAgentDecisions: { [unowned self] in aiUsageStore.completedDecisions },
            clearCompletedAgentDecisions: { [unowned self] in aiUsageStore.clearCompletedDecisions() },
            agentAnimationStyle: { [unowned self] in settings.settings.agentAnimationStyle },
            activeAgentSessions: { [unowned self] in aiUsageStore.activeSessions },
            aiBurnSummary: { [unowned self] provider, period in
                aiUsageStore.burnSummary(
                    provider: provider, period: period, plan: settings.settings.aiPlanPreset)
            },
            aiCurrency: { [unowned self] in settings.settings.aiCurrency },
            setAICurrency: { [unowned self] currency in
                settings.update { $0.aiCurrency = currency }
            },
            aiExchangeRates: { [unowned self] in settings.settings.aiExchangeRates },
            refreshAIExchangeRates: { [unowned self] in
                if let rates = await agentLogWatcher.refreshExchangeRates() {
                    settings.update { $0.aiExchangeRates = rates }
                }
            },
            aiPlanPreset: { [unowned self] in settings.settings.aiPlanPreset },
            setAIPlanPreset: { [unowned self] plan in
                settings.update { $0.aiPlanPreset = plan }
            },
            activateSourceApp: { [unowned self] bundleID in
                activateSourceApp(bundleID: bundleID)
            },
            scanAgentLogsNow: { [unowned self] in
                agentLogWatcher.scanAllNow()
            },
            connectedAgentLogCount: { [unowned self] in
                agentLogWatcher.connectedSources.count
            },
            meetingTeleprompterNudgeEnabled: { [unowned self] in
                settings.settings.meetingTeleprompterNudgeEnabled
            },
            scanQRClipboardImage: { [unowned self] fileName in
                do {
                    guard let payload = try await pasteboardMonitor.scanQRCodeFromImage(fileName: fileName) else {
                        return nil
                    }
                    pasteboardMonitor.copyPlainText(payload)
                    feedback.play(.alignment)
                    return payload
                } catch {
                    return nil
                }
            },
            copyPlainText: { [unowned self] text in
                pasteboardMonitor.copyPlainText(text)
                feedback.play(.alignment)
            },
            autoCleanTrackingLinks: { [unowned self] in
                settings.settings.autoCleanTrackingLinks
            },
            setAutoCleanTrackingLinks: { [unowned self] enabled in
                settings.update { $0.autoCleanTrackingLinks = enabled }
                feedback.play(.alignment)
            },
            podcastSkipMode: { [unowned self] in
                settings.settings.podcastSkipMode
            },
            setPodcastSkipMode: { [unowned self] enabled in
                settings.update { $0.podcastSkipMode = enabled }
                feedback.play(.alignment)
            },
            worldClocks: { [unowned self] in
                worldClock.readings(at: time.now)
            },
            worldClockPresets: { WorldClockCity.presets },
            toggleWorldClock: { [unowned self] city in
                worldClock.toggle(city)
                feedback.play(.alignment)
            },
            pendingQuestions: { [unowned self] in aiUsageStore.pendingQuestions },
            answerQuestion: { [unowned self] id, choice in
                aiUsageStore.resolveQuestion(id: id)
                agentBridge.resolveQuestion(id: id, choice: choice)
                feedback.play(.alignment)
            },
            pendingPlans: { [unowned self] in aiUsageStore.pendingPlans },
            resolvePlanReview: { [unowned self] id, approved in
                aiUsageStore.resolvePlanReview(id: id)
                agentBridge.resolvePlan(id: id, approved: approved)
                feedback.play(.alignment)
            },
            quickAIPrivacyBadge: { [unowned self] in
                switch settings.settings.quickAIConfig.provider {
                case .appleIntelligence:
                    return (true, "Apple Intelligence")
                case .ollama:
                    return (true, "Ollama Local")
                case .openAI:
                    return (false, "OpenAI API")
                case .anthropic:
                    return (false, "Claude API")
                case .gemini:
                    return (false, "Gemini API")
                }
            },
            externalIdleStyle: { [unowned self] in settings.settings.externalIdleStyle },
            liveFeedSources: { [unowned self] in liveFeedStore.sources },
            liveFeedItems: { [unowned self] in liveFeedStore.items },
            isLiveFeedLoading: { [unowned self] in liveFeedStore.isLoading },
            refreshLiveFeed: { [unowned self] in liveFeedService.refreshAll() },
            toggleLiveFeedPreset: { [unowned self] preset in liveFeedStore.togglePreset(preset) },
            addLiveFeedSource: { [unowned self] rawURL in
                if liveFeedStore.addSource(name: "", urlString: rawURL) {
                    feedback.play(.alignment)
                }
            },
            removeLiveFeedSource: { [unowned self] id in liveFeedStore.removeSource(id: id) })
    }

    func syncAudioSpectrum() {
        let wantsSpectrum =
            settings.settings.enabledFeatures.contains(.nowPlaying)
            && (settings.settings.liveAudioSpectrumEnabled || settings.settings.visualStyle == .boring)
        let isPlaying = nowPlaying.snapshot?.isPlaying == true
        let anyVisible = islands.values.contains {
            switch $0.store.state.phase {
            case .compact, .peek, .expanded: true
            case .hidden, .idle, .transient: false
            }
        }
        if wantsSpectrum && isPlaying && anyVisible {
            if audioSpectrum.isActive {
                audioSpectrum.updatePlayback(isPlaying: true)
            } else {
                audioSpectrum.start(liveTapAllowed: settings.settings.liveAudioSpectrumEnabled, isPlaying: true)
            }
        } else if audioSpectrum.isActive {
            audioSpectrum.stop()
        }
    }

    func startScreenCapture(asGIF: Bool, selectRegion: Bool) {
        Task { @MainActor in
            var cropRect: CGRect?
            var displayID: CGDirectDisplayID?
            var scaleFactor: CGFloat = 2.0

            if selectRegion {
                broadcast(.escapePressed)
                regionSelector.instructionText = String(localized: "record.region.instruction")
                guard let selected = await regionSelector.selectRegion() else { return }
                cropRect = selected.cropRect
                displayID = selected.displayID
                scaleFactor = selected.backingScaleFactor
            } else {
                let mouse = NSEvent.mouseLocation
                let activeScreen =
                    NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.screens.first
                displayID = activeScreen?.lunulaDisplayID
                scaleFactor = activeScreen?.backingScaleFactor ?? 2.0
            }

            let started = await screenRecorder.startRecording(
                format: asGIF ? .gif : .mp4,
                cropRect: cropRect,
                displayID: displayID,
                scaleFactor: scaleFactor
            )
            guard started else { return }
            feedback.play(.alignment)
            if case .success(let req) = CustomActivityRequest.make(
                id: "screen-recording",
                title: String(localized: "alert.recording.title"),
                subtitle: asGIF ? "GIF" : "MP4",
                symbol: "record.circle.fill",
                accentHex: "FF453A",
                progress: nil,
                duration: nil)
            {
                custom.show(req)
            }
        }
    }

    func stopScreenCapture() {
        Task { @MainActor in
            custom.end(id: "screen-recording")
            guard let url = await screenRecorder.stopRecording() else { return }
            do {
                try shelf.add([url])
                feedback.play(.levelChange)
                broadcast(
                    .alertRaised(
                        TransientAlert(
                            id: UUID(), kind: .custom,
                            detail: .text(
                                title: url.lastPathComponent,
                                subtitle: String(localized: "alert.recording.savedToShelf"),
                                symbol: "checkmark.circle.fill"),
                            tint: .green, duration: 2.6, priority: .normal)))
                activeIsland()?.store.send(.pageSelected(.shelf))
            } catch {
                logger.error("recording shelf save failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func observePrivacyCallActivity() {
        withObservationTracking {
            _ = deviceUsage.privacy
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let cameraNow = deviceUsage.privacy.cameraInUse
                if cameraNow && !wasCameraInUse && settings.settings.meetingTeleprompterNudgeEnabled {
                    broadcast(
                        .alertRaised(
                            TransientAlert(
                                id: UUID(), kind: .custom,
                                detail: .text(
                                    title: String(localized: "alert.meetingTeleprompter.title"),
                                    subtitle: String(localized: "alert.meetingTeleprompter.subtitle"),
                                    symbol: "text.alignleft"),
                                tint: .orange, duration: 3.0, priority: .normal)))
                }
                wasCameraInUse = cameraNow
                let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
                if let appName = CallActivityDetector.activeCallApp(
                    privacy: deviceUsage.privacy, runningBundleIDs: running)
                {
                    activeCallAppName = appName
                    if case .success(let req) = CustomActivityRequest.make(
                        id: "active-call",
                        title: appName,
                        subtitle: String(localized: "alert.callActive"),
                        symbol: "phone.wave.2.fill",
                        accentHex: "32D74B",
                        progress: nil,
                        duration: nil)
                    {
                        custom.show(req)
                    }
                } else {
                    activeCallAppName = nil
                    custom.end(id: "active-call")
                }
                observePrivacyCallActivity()
            }
        }
    }

    private func pickAppToPin() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let name = FileManager.default.displayName(atPath: url.path()).replacingOccurrences(of: ".app", with: "")
        appLauncher.addApp(name: name, path: url.path())
    }

    private func sampleScreenColor() {
        NSColorSampler().show { [weak self] picked in
            Task { @MainActor [weak self] in
                guard let self, let srgb = picked?.usingColorSpace(.sRGB) else { return }
                let rgba = RGBAColor(
                    red: Double(srgb.redComponent), green: Double(srgb.greenComponent),
                    blue: Double(srgb.blueComponent))
                let hex = rgba.hexString
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(hex, forType: .string)
                feedback.play(.alignment)
                broadcast(
                    .alertRaised(
                        TransientAlert(
                            id: UUID(), kind: .custom,
                            detail: .text(
                                title: hex, subtitle: String(localized: "alert.colorCopied"),
                                symbol: "eyedropper.halffull"),
                            tint: .accent(rgba), duration: 2.4, priority: .normal)))
            }
        }
    }
}

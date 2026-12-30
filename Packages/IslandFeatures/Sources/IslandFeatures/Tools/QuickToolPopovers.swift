import AppKit
import IslandCore
import IslandDesign
import SwiftUI

struct ClipboardAndSnippetsPopover: View {
    @Environment(\.quickTools) private var quickTools
    @State private var searchQuery = ""
    @State private var selectedCategory: ClipboardCategory = .all
    @State private var showingSnippets = false
    @State private var newSnippetTitle = ""
    @State private var newSnippetBody = ""
    @State private var ocrBusyID: UUID?
    @State private var ocrStatusText: String?
    @State private var qrText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button {
                    showingSnippets = false
                } label: {
                    Text("tools.clipboard", bundle: .module)
                        .font(TypeToken.caption.font)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(!showingSnippets ? Palette.inkPressed : .clear, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    showingSnippets = true
                } label: {
                    Text("tools.snippets", bundle: .module)
                        .font(TypeToken.caption.font)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(showingSnippets ? Palette.inkPressed : .clear, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()
                if !showingSnippets {
                    let cleanOn = quickTools.autoCleanTrackingLinks()
                    Button {
                        quickTools.setAutoCleanTrackingLinks(!cleanOn)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "link.badge.plus")
                                .font(.system(size: 10))
                            Text("tools.clipboard.cleanLinks", bundle: .module)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(cleanOn ? Palette.signalGreen : .secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(cleanOn ? Palette.signalGreen.opacity(0.14) : Palette.inkPressed, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    let excludedCount = quickTools.excludedClipboardCount()
                    if excludedCount > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 10))
                            Text("\(excludedCount)")
                                .font(TypeToken.caption.font)
                                .monospacedDigit()
                        }
                        .foregroundStyle(Palette.signalGreen)
                        .help(String(localized: "tools.clipboard.privacyShield", bundle: .module))
                    }
                    Button(action: quickTools.clearUnpinnedClipboard) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("tools.clipboard.clear", bundle: .module))
                }
            }

            if showingSnippets {
                snippetsView
            } else {
                clipboardView
            }
        }
        .padding(10)
        .frame(width: 296)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private var clipboardView: some View {
        let filtered: [ClipboardEntry] = {
            let indexed = quickTools.filteredClipboardEntries(searchQuery)
            let base: [ClipboardEntry]
            if !indexed.isEmpty || searchQuery.isEmpty {
                base = indexed
            } else {
                let all = quickTools.clipboardEntries()
                base = all.filter { $0.text.localizedCaseInsensitiveContains(searchQuery) }
            }
            return selectedCategory == .all ? base : base.filter { $0.matches(category: selectedCategory) }
        }()
        return VStack(alignment: .leading, spacing: 6) {
            TextField(String(localized: "tools.clipboard.search", bundle: .module), text: $searchQuery)
                .textFieldStyle(.roundedBorder)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(ClipboardCategory.allCases) { category in
                        let active = selectedCategory == category
                        Button {
                            selectedCategory = category
                        } label: {
                            Text(categoryTitleKey(category), bundle: .module)
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? Palette.amberGold : Palette.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    active ? Palette.amberGold.opacity(0.18) : Palette.inkPressed,
                                    in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if let ocrStatusText {
                Text(ocrStatusText)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.signalGreen)
                    .lineLimit(1)
            }
            if let qrText, let qrImage = quickTools.generateQRCode(qrText) {
                VStack(spacing: 6) {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 140, height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text(qrText)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Button {
                        self.qrText = nil
                    } label: {
                        Text("tools.clipboard.qrClose", bundle: .module)
                            .font(TypeToken.caption.font)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Palette.inkPressed, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
            if filtered.isEmpty {
                Text("tools.clipboard.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(filtered) { entry in
                            clipboardRow(for: entry)
                        }
                    }
                }
                .frame(maxHeight: 176)
            }
        }
    }

    @ViewBuilder private func clipboardRow(for entry: ClipboardEntry) -> some View {
        let otpCode = entry.kind == .text ? ClipboardOTPDetector.extractCode(from: entry.text) : nil
        let transforms = entry.kind == .text ? ClipboardSmartTransform.availableTransforms(for: entry.text) : []

        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                switch entry.kind {
                case .text:
                    smartBadge(for: entry.smartKind)
                    Text(entry.text)
                        .font(TypeToken.caption.font)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        qrText = qrText == entry.text ? nil : entry.text
                    } label: {
                        Image(systemName: "qrcode")
                            .font(.system(size: 11))
                            .foregroundStyle(qrText == entry.text ? Palette.signalGreen : .secondary)
                    }
                    .buttonStyle(.plain)
                    .help(String(localized: "tools.clipboard.qrHelp", bundle: .module))
                    Button {
                        quickTools.askQuickAI("Proofread and improve clarity concisely:\n\n\(entry.text)")
                        ocrStatusText = String(localized: "tools.clipboard.aiSent", bundle: .module)
                    } label: {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.amberGold)
                    }
                    .buttonStyle(.plain)
                    .help(String(localized: "tools.clipboard.aiHelp", bundle: .module))
                    Button {
                        quickTools.copyPlainText(entry.text)
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .help(String(localized: "tools.clipboard.plainHelp", bundle: .module))
                case .image(let fileName, let width, let height):
                    if let thumb = quickTools.clipboardImage(fileName) {
                        Image(nsImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 40, height: 28)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    } else {
                        Image(systemName: "photo")
                            .font(.system(size: 13))
                            .frame(width: 40, height: 28)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("tools.clipboard.imageLabel", bundle: .module)
                            .font(TypeToken.caption.font)
                            .lineLimit(1)
                        Text("\(width)×\(height)")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        guard ocrBusyID == nil else { return }
                        ocrBusyID = entry.id
                        ocrStatusText = nil
                        Task { @MainActor in
                            let extracted = await quickTools.ocrClipboardImage(fileName)
                            ocrBusyID = nil
                            ocrStatusText =
                                extracted != nil
                                ? String(localized: "tools.clipboard.ocrCopied", bundle: .module)
                                : String(localized: "tools.clipboard.ocrEmpty", bundle: .module)
                        }
                    } label: {
                        if ocrBusyID == entry.id {
                            ProgressView().controlSize(.mini)
                        } else {
                            Image(systemName: "text.viewfinder")
                                .font(.system(size: 11))
                        }
                    }
                    .buttonStyle(.plain)
                    .help(String(localized: "tools.clipboard.ocrHelp", bundle: .module))

                    Button {
                        guard ocrBusyID == nil else { return }
                        ocrBusyID = entry.id
                        ocrStatusText = nil
                        Task { @MainActor in
                            let payload = await quickTools.scanQRClipboardImage(fileName)
                            ocrBusyID = nil
                            ocrStatusText =
                                payload != nil
                                ? String(localized: "tools.clipboard.qrScanned", bundle: .module)
                                : String(localized: "tools.clipboard.qrEmpty", bundle: .module)
                        }
                    } label: {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .help(String(localized: "tools.clipboard.qrScanHelp", bundle: .module))

                    Button {
                        quickTools.copyClipboardImage(fileName)
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    quickTools.toggleClipboardPin(entry.id)
                } label: {
                    Image(systemName: entry.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11))
                        .foregroundStyle(entry.isPinned ? Palette.signalOrange : .secondary)
                }
                .buttonStyle(.plain)
                Button {
                    quickTools.removeClipboardEntry(entry.id)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if otpCode != nil || !transforms.isEmpty {
                HStack(spacing: 4) {
                    if let otpCode {
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(otpCode, forType: .string)
                            ocrStatusText = String(localized: "tools.clipboard.otpCopied", bundle: .module)
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                Text(verbatim: "2FA \(ClipboardOTPDetector.formatted(otpCode))")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            }
                            .foregroundStyle(Palette.signalGreen)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Palette.signalGreen.opacity(0.16), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(transforms) { item in
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(item.output, forType: .string)
                            ocrStatusText = String(localized: "tools.clipboard.transformedCopied", bundle: .module)
                        } label: {
                            Text(verbatim: item.badge)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(Palette.textPrimary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Palette.inkPressed, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private func smartBadge(for kind: ClipboardSmartKind) -> some View {
        switch kind {
        case .plainText:
            EmptyView()
        case .url(let url):
            Button {
                quickTools.openURL(url)
            } label: {
                Image(systemName: "safari")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.signalGreen)
            }
            .buttonStyle(.plain)
        case .email(let email):
            Button {
                if let url = URL(string: "mailto:\(email)") {
                    quickTools.openURL(url)
                }
            } label: {
                Image(systemName: "envelope.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.signalOrange)
            }
            .buttonStyle(.plain)
        case .hexColor(let color):
            Circle()
                .fill(Palette.color(color))
                .frame(width: 10, height: 10)
        }
    }

    private func categoryTitleKey(_ category: ClipboardCategory) -> LocalizedStringKey {
        switch category {
        case .all: "tools.clipboard.cat.all"
        case .text: "tools.clipboard.cat.text"
        case .links: "tools.clipboard.cat.links"
        case .images: "tools.clipboard.cat.images"
        case .colors: "tools.clipboard.cat.colors"
        case .code: "tools.clipboard.cat.code"
        }
    }

    private var snippetsView: some View {
        let list = quickTools.snippets()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                TextField(String(localized: "tools.snippets.title", bundle: .module), text: $newSnippetTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                TextField(String(localized: "tools.snippets.body", bundle: .module), text: $newSnippetBody)
                    .textFieldStyle(.roundedBorder)
                Button {
                    quickTools.addSnippet(newSnippetTitle, newSnippetBody)
                    newSnippetTitle = ""
                    newSnippetBody = ""
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.plain)
            }
            if list.isEmpty {
                Text("tools.snippets.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(list) { snippet in
                            HStack(spacing: 6) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(snippet.title)
                                        .font(TypeToken.caption.font)
                                        .fontWeight(.semibold)
                                    Text(snippet.body)
                                        .font(TypeToken.caption.font)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Button {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(snippet.body, forType: .string)
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                        .font(.system(size: 11))
                                }
                                .buttonStyle(.plain)
                                Button {
                                    quickTools.removeSnippet(snippet.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxHeight: 150)
            }
        }
    }
}

struct SearchAndPalettePopover: View {
    let send: @MainActor (IslandEvent) -> Void
    let openSettings: @MainActor () -> Void
    @Environment(\.quickTools) private var quickTools
    @Environment(\.timerActions) private var timerActions
    @State private var query = ""
    @State private var engine: SearchEngine = .google

    var body: some View {
        let evaluated = QuickExpressionEvaluator.evaluate(query)
        let converted = QuickUnitConverter.convert(query, rates: quickTools.aiExchangeRates())
        let emojis = QuickEmojiCatalog.search(query)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                TextField(String(localized: "tools.search.placeholder", bundle: .module), text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        if let url = engine.searchURL(for: query) {
                            quickTools.openURL(url)
                        }
                    }
                Picker("", selection: $engine) {
                    ForEach(SearchEngine.allCases, id: \.self) { item in
                        Text(item.displayName).tag(item)
                    }
                }
                .labelsHidden()
                .frame(width: 96)
            }

            if let converted {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(converted.formattedOutput)
                            .font(TypeToken.title.font)
                            .monospacedDigit()
                        Text(converted.inputSummary)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        quickTools.copyPlainText(converted.formattedOutput)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.plain)
                }
                .padding(6)
                .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else if let evaluated {
                let formatted = QuickExpressionEvaluator.format(evaluated)
                HStack {
                    Text("= \(formatted)")
                        .font(TypeToken.title.font)
                        .monospacedDigit()
                    Spacer()
                    Button {
                        quickTools.copyPlainText(formatted)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.plain)
                }
                .padding(6)
                .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if !emojis.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(emojis.prefix(12)) { item in
                            Button {
                                quickTools.copyPlainText(item.glyph)
                            } label: {
                                Text(item.glyph)
                                    .font(.system(size: 15))
                                    .frame(width: 24, height: 24)
                                    .background(
                                        Palette.inkPressed, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Divider()
            Text("tools.palette.commands", bundle: .module)
                .font(TypeToken.caption.font)
                .foregroundStyle(.secondary)

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    paletteButton("house", "island.tab.home") { send(.pageSelected(.home)) }
                    paletteButton("tray", "island.tab.shelf") { send(.pageSelected(.shelf)) }
                    paletteButton("wrench.and.screwdriver", "island.tab.tools") { send(.pageSelected(.tools)) }
                    paletteButton("cup.and.saucer.fill", "tools.keepAwake", quickTools.toggleKeepAwake)
                    paletteButton("mic.slash.fill", "tools.micMute", quickTools.toggleMicMute)
                    paletteButton("timer", "timer.pomodoro", timerActions.startPomodoro)
                    paletteButton("stopwatch", "timer.stopwatch", timerActions.startStopwatch)
                    paletteButton("eyedropper", "tools.eyedropper", quickTools.pickColor)
                    paletteButton("keyboard.badge.ellipsis", "tools.keyboardLock", quickTools.startKeyboardCleaningLock)
                    paletteButton("pip.exit", "tools.detachMenuBar", quickTools.toggleDetachedPopover)
                    paletteButton("gearshape", "a11y.openSettings", openSettings)
                }
            }
            .frame(maxHeight: 140)
        }
        .padding(10)
        .frame(width: 300)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private func paletteButton(
        _ symbol: String, _ titleKey: LocalizedStringKey, _ action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .medium))
                    .frame(width: 16)
                Text(titleKey, bundle: .module)
                    .font(TypeToken.caption.font)
                Spacer()
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TeleprompterPopover: View {
    @Environment(\.quickTools) private var quickTools
    @State private var scriptText = ""
    @State private var isScrolling = false
    @State private var isVoiceMode = false
    @State private var activeWordIndex = 0
    @State private var scrollStartDate: Date?
    @State private var speed = 24.0
    @State private var showingNewScriptField = false
    @State private var newScriptTitle = ""

    var body: some View {
        let documents = quickTools.teleprompterDocuments()
        let selectedID = quickTools.selectedTeleprompterID()
        let activeTitle =
            documents.first(where: { $0.id == selectedID })?.title
            ?? String(localized: "tools.teleprompter", bundle: .module)
        let tokens = VoiceTeleprompterMatcher.tokenize(scriptText)
        let transcript = quickTools.dictationTranscript()

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Menu {
                    ForEach(documents) { doc in
                        Button {
                            stopActiveReading()
                            quickTools.selectTeleprompterDocument(doc.id)
                            scriptText = quickTools.teleprompterScript()
                        } label: {
                            HStack {
                                Text(doc.title)
                                if doc.id == selectedID {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                    Divider()
                    Button {
                        showingNewScriptField = true
                    } label: {
                        Label {
                            Text("tools.teleprompter.newScript", bundle: .module)
                        } icon: {
                            Image(systemName: "plus")
                        }
                    }
                    if documents.count > 1, let selectedID {
                        Button(role: .destructive) {
                            stopActiveReading()
                            quickTools.removeTeleprompterDocument(selectedID)
                            scriptText = quickTools.teleprompterScript()
                        } label: {
                            Label {
                                Text("tools.teleprompter.deleteScript", bundle: .module)
                            } icon: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "text.aligncenter")
                            .font(.system(size: 11, weight: .medium))
                        Text(activeTitle)
                            .font(TypeToken.caption.font.weight(.semibold))
                            .lineLimit(1)
                    }
                }
                .menuStyle(.borderlessButton)

                Spacer()

                Button {
                    stopActiveReading()
                    isVoiceMode.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: isVoiceMode ? "waveform" : "hare")
                            .font(.system(size: 10, weight: .semibold))
                        Text(
                            isVoiceMode ? "tools.teleprompter.mode.voice" : "tools.teleprompter.mode.auto",
                            bundle: .module
                        )
                        .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(isVoiceMode ? Palette.amberGold : Palette.textSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        isVoiceMode ? Palette.amberGold.opacity(0.18) : Palette.inkPressed,
                        in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    if isScrolling {
                        stopActiveReading()
                    } else {
                        startReading()
                    }
                } label: {
                    Image(systemName: isScrolling ? "pause.fill" : "play.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isScrolling ? Palette.amberGold : Palette.textPrimary)
                }
                .buttonStyle(.plain)
            }

            if showingNewScriptField {
                HStack(spacing: 4) {
                    TextField(
                        String(localized: "tools.teleprompter.scriptTitle", bundle: .module),
                        text: $newScriptTitle
                    )
                    .textFieldStyle(.roundedBorder)
                    .font(TypeToken.caption.font)
                    .onSubmit(createNewScript)

                    Button(action: createNewScript) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Palette.signalGreen)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showingNewScriptField = false
                        newScriptTitle = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            if isScrolling {
                if isVoiceMode {
                    voiceTrackedReader(tokens: tokens, transcript: transcript)
                } else if let start = scrollStartDate {
                    TimelineView(.animation) { context in
                        let elapsed = max(0, context.date.timeIntervalSince(start))
                        let offset = CGFloat(elapsed * speed)
                        ScrollView {
                            Text(scriptText.isEmpty ? "…" : scriptText)
                                .font(TypeToken.title.font)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .offset(y: -offset)
                        }
                        .frame(height: 118)
                    }
                }
            } else {
                TextEditor(text: $scriptText)
                    .font(TypeToken.body.font)
                    .frame(height: 118)
                    .onChange(of: scriptText) { _, newValue in
                        quickTools.setTeleprompterScript(newValue)
                    }
            }

            if isVoiceMode {
                let pct = Int(
                    (VoiceTeleprompterMatcher.progress(wordIndex: activeWordIndex, totalCount: tokens.count) * 100)
                        .rounded())
                HStack(spacing: 6) {
                    Circle()
                        .fill(quickTools.isDictating() ? Palette.signalRed : Palette.textTertiary)
                        .frame(width: 6, height: 6)
                    Text(
                        quickTools.isDictating()
                            ? "tools.teleprompter.voiceListening"
                            : "tools.teleprompter.voiceHint",
                        bundle: .module
                    )
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                    Spacer()
                    if !tokens.isEmpty && isScrolling {
                        Text("\(pct)%")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Palette.amberGold)
                    }
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "tortoise")
                        .font(.system(size: 11))
                    Slider(value: $speed, in: 10...80)
                        .onChange(of: speed) { _, newValue in
                            quickTools.setTeleprompterSpeed(newValue)
                        }
                    Image(systemName: "hare")
                        .font(.system(size: 11))
                }
            }
        }
        .padding(10)
        .frame(width: 296)
        .islandPopoverChrome(quickTools.surfaceMaterial())
        .onAppear {
            scriptText = quickTools.teleprompterScript()
            speed = quickTools.teleprompterSpeed()
        }
        .onDisappear {
            if isScrolling && isVoiceMode {
                quickTools.stopDictation()
            }
        }
    }

    private func voiceTrackedReader(tokens: [TeleprompterToken], transcript: String) -> some View {
        let lineGroups = stride(from: 0, to: tokens.count, by: 5).map { start in
            Array(tokens[start..<min(start + 5, tokens.count)])
        }
        let activeLineID = activeWordIndex / 5

        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 6) {
                    if lineGroups.isEmpty {
                        Text("…")
                            .font(TypeToken.title.font)
                            .foregroundStyle(Palette.textSecondary)
                    } else {
                        ForEach(Array(lineGroups.enumerated()), id: \.offset) { lineIdx, words in
                            voiceLineText(words: words)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .id(lineIdx)
                        }
                    }
                }
                .padding(.vertical, 16)
            }
            .frame(height: 118)
            .onChange(of: transcript) { _, latest in
                let updated = VoiceTeleprompterMatcher.matchWordIndex(
                    tokens: tokens,
                    transcript: latest,
                    currentIndex: activeWordIndex)
                if updated != activeWordIndex {
                    activeWordIndex = updated
                    withAnimation(.smooth(duration: 0.22)) {
                        proxy.scrollTo(updated / 5, anchor: .center)
                    }
                }
            }
            .onAppear {
                proxy.scrollTo(activeLineID, anchor: .center)
            }
        }
    }

    private func voiceLineText(words: [TeleprompterToken]) -> Text {
        var composed = Text("")
        for (offset, token) in words.enumerated() {
            let prefix = offset == 0 ? "" : " "
            let segment: Text
            if token.id < activeWordIndex {
                segment = Text(verbatim: prefix + token.raw)
                    .foregroundColor(Palette.textSecondary)
            } else if token.id == activeWordIndex {
                segment = Text(verbatim: prefix + token.raw)
                    .foregroundColor(Palette.amberGold)
                    .bold()
            } else {
                segment = Text(verbatim: prefix + token.raw)
                    .foregroundColor(Palette.textPrimary)
            }
            composed = Text("\(composed)\(segment)")
        }
        return composed.font(TypeToken.title.font)
    }

    private func startReading() {
        activeWordIndex = 0
        if isVoiceMode {
            quickTools.clearDictation()
            quickTools.startDictation()
            isScrolling = true
        } else {
            scrollStartDate = Date()
            isScrolling = true
        }
    }

    private func stopActiveReading() {
        if isScrolling && isVoiceMode {
            quickTools.stopDictation()
        }
        isScrolling = false
        scrollStartDate = nil
    }

    private func createNewScript() {
        let title = newScriptTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        quickTools.addTeleprompterDocument(title)
        scriptText = quickTools.teleprompterScript()
        newScriptTitle = ""
        showingNewScriptField = false
    }
}

struct SystemStatsPopover: View {
    @Environment(\.quickTools) private var quickTools

    var body: some View {
        let stats = quickTools.systemStats()
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CPU")
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Text("\(stats.cpuPercent)%")
                        .font(TypeToken.title.font)
                        .monospacedDigit()
                }
                Divider().frame(height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("RAM")
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Text(
                        String(
                            format: "%.1f / %.0f GB (%d%%)",
                            stats.memoryUsedGB, stats.memoryTotalGB, stats.memoryPercent)
                    )
                    .font(TypeToken.title.font)
                    .monospacedDigit()
                }
                Spacer(minLength: 4)
                Button(action: quickTools.refreshSystemStats) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .onAppear(perform: quickTools.refreshSystemStats)

            Divider()
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Text("tools.stats.network", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: "↓ \(stats.downloadRateText) · ↑ \(stats.uploadRateText)")
                    .font(TypeToken.caption.font.monospacedDigit())
                    .foregroundStyle(Palette.textPrimary)
            }

            HStack(spacing: 6) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                Text("tools.stats.todayData", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: stats.todayDataTotalText)
                    .font(TypeToken.caption.font.monospacedDigit())
                    .foregroundStyle(Palette.textPrimary)
            }

            if let wifi = stats.wifiSummaryText {
                HStack(spacing: 6) {
                    Image(systemName: "wifi")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.signalGreen)
                    Text("tools.stats.wifi", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(verbatim: wifi)
                        .font(TypeToken.caption.font.monospacedDigit())
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                }
            }

            if let pct = stats.batteryHealthPercent, let cycles = stats.batteryCycleCount {
                HStack(spacing: 6) {
                    Image(systemName: "battery.100percent.bolt")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(pct >= 85 ? Palette.signalGreen : Palette.amberGold)
                    Text("tools.stats.batteryHealth", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("tools.stats.batteryHealthValue \(pct) \(cycles)", bundle: .module)
                        .font(TypeToken.caption.font.monospacedDigit())
                        .foregroundStyle(Palette.textPrimary)
                }
            }

            let clocks = quickTools.worldClocks()
            if !clocks.isEmpty {
                Divider()
                HStack {
                    Text("tools.worldClock.title", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Menu {
                        ForEach(quickTools.worldClockPresets()) { city in
                            let pinned = clocks.contains(where: { $0.city.timeZoneID == city.timeZoneID })
                            Button {
                                quickTools.toggleWorldClock(city)
                            } label: {
                                Label(city.name, systemImage: pinned ? "checkmark" : "plus")
                            }
                        }
                    } label: {
                        Image(systemName: "globe")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                ForEach(clocks) { clock in
                    HStack(spacing: 6) {
                        Image(systemName: clock.isDaytime ? "sun.max.fill" : "moon.stars.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(clock.isDaytime ? Palette.amberGold : Palette.textSecondary)
                        Text(clock.city.name)
                            .font(TypeToken.caption.font)
                            .lineLimit(1)
                        Spacer()
                        Text(verbatim: "\(clock.timeText) · \(clock.offsetText)")
                            .font(TypeToken.caption.font.monospacedDigit())
                            .foregroundStyle(Palette.textPrimary)
                    }
                }
            }

            if stats.diskTotalGB > 0 {
                let diskUsedGB = max(0, stats.diskTotalGB - stats.diskFreeGB)
                HStack(spacing: 6) {
                    Image(systemName: "internaldrive")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Text("tools.stats.disk", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(
                        String(
                            format: "%.0f / %.0f GB (%d%%)",
                            diskUsedGB, stats.diskTotalGB, stats.diskUsedPercent)
                    )
                    .font(TypeToken.caption.font.monospacedDigit())
                    .foregroundStyle(Palette.textPrimary)
                }
            }

            if let sysVol = quickTools.systemOutputVolume() {
                Divider()
                HStack(spacing: 6) {
                    Image(systemName: sysVol <= 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Slider(
                        value: Binding(
                            get: { Double(sysVol) },
                            set: { quickTools.setSystemOutputVolume(Float($0)) }
                        ),
                        in: 0...1
                    )
                    .controlSize(.mini)
                    Text("\(Int((sysVol * 100).rounded()))%")
                        .font(TypeToken.caption.font.monospacedDigit())
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 32, alignment: .trailing)
                }
            }

            if !stats.wirelessBatteries.isEmpty {
                Divider()
                Text("tools.stats.devices", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
                ForEach(stats.wirelessBatteries) { dev in
                    HStack {
                        Image(systemName: dev.detailText != nil ? "airpodspro" : "wave.3.right")
                            .font(.system(size: 11))
                        Text(dev.name)
                            .font(TypeToken.caption.font)
                            .lineLimit(1)
                        Spacer()
                        Text(dev.detailText ?? "\(dev.level)%")
                            .font(TypeToken.caption.font)
                            .monospacedDigit()
                    }
                }
            }

            if !stats.mountedDrives.isEmpty {
                Divider()
                Text("tools.stats.drives", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
                ForEach(stats.mountedDrives) { drive in
                    HStack {
                        Image(systemName: "externaldrive.fill")
                            .font(.system(size: 11))
                        Text(drive.name)
                            .font(TypeToken.caption.font)
                            .lineLimit(1)
                        Spacer()
                        Button {
                            quickTools.ejectDrive(drive.url)
                        } label: {
                            Image(systemName: "eject.fill")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("tools.stats.eject", bundle: .module))
                    }
                }
            }

            let streak = quickTools.focusStreakDays()
            let focusDays = quickTools.focusLast7Days()
            if streak > 0 || focusDays.contains(where: { $0.minutes > 0 }) {
                Divider()
                HStack {
                    Text("tools.focus.streak \(streak)", bundle: .module)
                        .font(TypeToken.caption.font)
                    Spacer()
                }
                HStack(alignment: .bottom, spacing: 6) {
                    let maxMins = max(focusDays.map(\.minutes).max() ?? 1, 25)
                    ForEach(focusDays, id: \.dayKey) { day in
                        VStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(day.minutes > 0 ? Palette.signalOrange : Palette.inkPressed)
                                .frame(width: 14, height: max(4, CGFloat(day.minutes) / CGFloat(maxMins) * 32))
                        }
                    }
                }
                .frame(height: 36)
            }

            let approvals = quickTools.pendingApprovals()
            let completed = quickTools.completedAgentDecisions()
            let privacyMode = quickTools.agentPrivacyMode()
            if !approvals.isEmpty {
                Divider()
                HStack {
                    Text("tools.agent.approvals", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.signalOrange)
                    Spacer()
                    agentPrivacyToggleButton(privacyMode: privacyMode)
                }
                ForEach(approvals) { req in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Text(req.agentName)
                                .font(TypeToken.caption.font)
                                .fontWeight(.semibold)
                            Spacer()
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(req.commandSummary, forType: .string)
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Palette.textSecondary)
                                    .frame(width: 20, height: 20)
                                    .background(Palette.inkRaised, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .help(String(localized: "tools.agent.copyCommand", bundle: .module))

                            Button {
                                quickTools.resolveApproval(req.id, true)
                            } label: {
                                Text("tools.agent.approve", bundle: .module)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Palette.signalGreen, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            Button {
                                quickTools.resolveApproval(req.id, false)
                            } label: {
                                Text("tools.agent.deny", bundle: .module)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Palette.signalRed, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        Text(
                            privacyMode
                                ? AIUsageStore.redactedCommand(req.commandSummary) : req.commandSummary
                        )
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    }
                    .padding(6)
                    .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }

            Divider()
            BurnrateDashboardSection()

            let aiList = quickTools.aiProviders()
            if !aiList.isEmpty && approvals.isEmpty {
                HStack {
                    Spacer()
                    agentPrivacyToggleButton(privacyMode: privacyMode)
                }
            }

            if !completed.isEmpty {
                Divider()
                HStack {
                    Text("tools.agent.completed", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(action: quickTools.clearCompletedAgentDecisions) {
                        Text("tools.agent.clearHistory", bundle: .module)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                ForEach(completed.prefix(4)) { item in
                    HStack(spacing: 6) {
                        Image(systemName: item.approved ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(item.approved ? Palette.signalGreen : Palette.signalRed)
                        Text(item.agentName)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                        Text(
                            privacyMode
                                ? AIUsageStore.redactedCommand(item.commandSummary) : item.commandSummary
                        )
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    }
                }
            }
        }
        .padding(10)
        .frame(width: 264)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private func agentPrivacyToggleButton(privacyMode: Bool) -> some View {
        Button {
            quickTools.setAgentPrivacyMode(!privacyMode)
        } label: {
            Image(systemName: privacyMode ? "eye.slash.fill" : "eye")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(privacyMode ? Palette.amberGold : Palette.textSecondary)
        }
        .buttonStyle(.plain)
        .help(String(localized: "tools.agent.privacyMode", bundle: .module))
        .accessibilityLabel(Text("tools.agent.privacyMode", bundle: .module))
    }
}

/// Standalone menu-bar popover hub ("Menu Bar Detach"): exposes Clipboard, Teleprompter, System/AI, and Launcher
/// outside the notch with a one-click Keep Awake toggle in its header.
public struct DetachedMenuBarHubView: View {
    @Environment(\.quickTools) private var quickTools
    @State private var selectedSection = 0

    public init() {}

    public var body: some View {
        let keepAwake = quickTools.isKeepAwakeActive()
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Lunula")
                    .font(TypeToken.title.font)
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                Button(action: quickTools.toggleKeepAwake) {
                    HStack(spacing: 4) {
                        Image(systemName: keepAwake ? "cup.and.saucer.fill" : "cup.and.saucer")
                            .font(.system(size: 11, weight: .medium))
                        Text("tools.keepAwake", bundle: .module)
                            .font(TypeToken.caption.font)
                    }
                    .foregroundStyle(keepAwake ? Palette.signalOrange : Palette.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Palette.inkPressed, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)

            Picker("", selection: $selectedSection) {
                Image(systemName: "doc.on.clipboard").tag(0)
                Image(systemName: "text.aligncenter").tag(1)
                Image(systemName: "cpu").tag(2)
                Image(systemName: "square.grid.2x2").tag(3)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 10)

            Group {
                switch selectedSection {
                case 0:
                    ClipboardAndSnippetsPopover()
                case 1:
                    TeleprompterPopover()
                case 2:
                    SystemStatsPopover()
                default:
                    LauncherAndHubPopover()
                }
            }
        }
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }
}

struct LauncherAndHubPopover: View {
    @Environment(\.quickTools) private var quickTools
    @State private var tab = 0
    @State private var newShortcut = ""
    @State private var newReminder = ""
    @State private var newSymbol = ""
    @State private var newFeedURL = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("", selection: $tab) {
                Text("tools.hub.apps", bundle: .module).tag(0)
                Text("tools.hub.reminders", bundle: .module).tag(1)
                Text("tools.hub.stocks", bundle: .module).tag(2)
                Text("tools.hub.feed", bundle: .module).tag(3)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            switch tab {
            case 0:
                launcherSection
            case 1:
                remindersSection
            case 2:
                stocksSection
            default:
                liveFeedSection
            }
        }
        .padding(10)
        .frame(width: 296)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private var launcherSection: some View {
        let apps = quickTools.pinnedApps()
        let shortcuts = quickTools.pinnedShortcuts()
        return VStack(alignment: .leading, spacing: 6) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 6)], spacing: 6) {
                ForEach(apps) { app in
                    Button {
                        quickTools.launchApp(app.path)
                    } label: {
                        Text(app.name)
                            .font(TypeToken.caption.font)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            quickTools.removePinnedApp(app.path)
                        } label: {
                            Text("tools.hub.removeApp", bundle: .module)
                        }
                    }
                }
                Button(action: quickTools.pickAndPinApp) {
                    Label {
                        Text("tools.hub.addApp", bundle: .module)
                    } icon: {
                        Image(systemName: "plus")
                    }
                    .font(TypeToken.caption.font)
                    .lineLimit(1)
                    .foregroundStyle(Palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(Palette.inkRaised, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            Divider()
            HStack(spacing: 4) {
                TextField(String(localized: "tools.shortcuts.placeholder", bundle: .module), text: $newShortcut)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(submitShortcut)
                Button(action: submitShortcut) {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.plain)
            }
            if !shortcuts.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(shortcuts) { sc in
                            HStack(spacing: 4) {
                                Button {
                                    if let url = sc.runURL { quickTools.openURL(url) }
                                } label: {
                                    Label(sc.name, systemImage: "bolt.fill")
                                        .font(TypeToken.caption.font)
                                }
                                .buttonStyle(.plain)
                                Button {
                                    quickTools.removeShortcut(sc.id)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 11))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Palette.inkPressed, in: Capsule())
                        }
                    }
                }
            }
        }
    }

    private func submitShortcut() {
        let trimmed = newShortcut.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        quickTools.addShortcut(trimmed)
        newShortcut = ""
    }

    private var remindersSection: some View {
        let syncState = quickTools.appleRemindersState()
        let appleItems = quickTools.appleReminders()
        let localItems = quickTools.reminders()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if syncState == .connected {
                    Label {
                        Text("tools.reminders.appleSync", bundle: .module)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Palette.signalGreen)
                    }
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.textSecondary)
                } else if syncState == .notConnected {
                    Button(action: quickTools.connectAppleReminders) {
                        Label {
                            Text("tools.reminders.connectApple", bundle: .module)
                        } icon: {
                            Image(systemName: "checklist")
                        }
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Palette.inkPressed, in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("tools.reminders.denied", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
            }

            HStack(spacing: 4) {
                TextField(String(localized: "tools.reminders.placeholder", bundle: .module), text: $newReminder)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { submitReminder(synced: syncState == .connected) }
                Button {
                    submitReminder(synced: syncState == .connected)
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.plain)
            }

            if syncState == .connected {
                if appleItems.isEmpty {
                    Text("tools.reminders.empty", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(appleItems) { item in
                                HStack(spacing: 6) {
                                    Button {
                                        quickTools.toggleAppleReminder(item.id)
                                    } label: {
                                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(item.isCompleted ? Palette.signalGreen : .secondary)
                                    }
                                    .buttonStyle(.plain)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.title)
                                            .font(TypeToken.caption.font)
                                            .strikethrough(item.isCompleted)
                                            .lineLimit(1)
                                        if let listTitle = item.listTitle, !listTitle.isEmpty {
                                            Text(listTitle)
                                                .font(TypeToken.caption.font)
                                                .foregroundStyle(Palette.textSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    Button {
                                        quickTools.removeAppleReminder(item.id)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 11))
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 140)
                }
            } else if localItems.isEmpty {
                Text("tools.reminders.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(localItems) { item in
                            HStack(spacing: 6) {
                                Button {
                                    quickTools.toggleReminder(item.id)
                                } label: {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.isCompleted ? Palette.signalGreen : .secondary)
                                }
                                .buttonStyle(.plain)
                                Text(item.title)
                                    .font(TypeToken.caption.font)
                                    .strikethrough(item.isCompleted)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Button {
                                    quickTools.removeReminder(item.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxHeight: 140)
            }
        }
    }

    private func submitReminder(synced: Bool) {
        let trimmed = newReminder.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if synced {
            quickTools.addAppleReminder(trimmed)
        } else {
            quickTools.addReminder(trimmed)
        }
        newReminder = ""
    }

    private var stocksSection: some View {
        let quotes = quickTools.stockQuotes()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                TextField("AAPL, NVDA…", text: $newSymbol)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(submitSymbol)
                Button(action: submitSymbol) {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.plain)
                Button(action: quickTools.refreshStocks) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
            }
            if quotes.isEmpty {
                Text("tools.stocks.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(quotes) { q in
                            HStack {
                                Text(q.symbol)
                                    .font(TypeToken.caption.font)
                                    .fontWeight(.semibold)
                                Text(q.session.rawValue.uppercased())
                                    .font(TypeToken.caption.font)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(String(format: "%.2f", q.price))
                                    .font(TypeToken.caption.font)
                                    .monospacedDigit()
                                Text(String(format: "%+.2f%%", q.changePercent))
                                    .font(TypeToken.caption.font)
                                    .monospacedDigit()
                                    .foregroundStyle(q.changePercent >= 0 ? Palette.signalGreen : Palette.signalRed)
                                Button {
                                    quickTools.removeStockSymbol(q.symbol)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxHeight: 140)
            }
        }
        .onAppear(perform: quickTools.refreshStocks)
    }

    private func submitSymbol() {
        let trimmed = newSymbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        quickTools.addStockSymbol(trimmed)
        newSymbol = ""
        quickTools.refreshStocks()
    }

    private var liveFeedSection: some View {
        let sources = quickTools.liveFeedSources()
        let items = quickTools.liveFeedItems()
        let isLoading = quickTools.isLiveFeedLoading()
        return VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(LiveFeedSource.presets) { preset in
                        let active = sources.contains(where: { $0.id == preset.id })
                        Button {
                            quickTools.toggleLiveFeedPreset(preset)
                            quickTools.refreshLiveFeed()
                        } label: {
                            Text(preset.name)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(active ? Color.black : Palette.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(active ? Palette.amberGold : Palette.inkPressed, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 4) {
                TextField(String(localized: "tools.feed.placeholder", bundle: .module), text: $newFeedURL)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(submitFeedURL)
                Button(action: submitFeedURL) {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.plain)
                Button(action: quickTools.refreshLiveFeed) {
                    if isLoading {
                        ProgressView().controlSize(.mini).frame(width: 12, height: 12)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11))
                    }
                }
                .buttonStyle(.plain)
            }

            if items.isEmpty {
                Text("tools.feed.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(items) { item in
                            Button {
                                if let url = item.linkURL { quickTools.openURL(url) }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Palette.textPrimary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text(verbatim: item.sourceName)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(Palette.amberGold)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 150)
            }
        }
        .onAppear(perform: quickTools.refreshLiveFeed)
    }

    private func submitFeedURL() {
        let trimmed = newFeedURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        quickTools.addLiveFeedSource(trimmed)
        newFeedURL = ""
        quickTools.refreshLiveFeed()
    }
}

struct QuickAIPopover: View {
    @Environment(\.quickTools) private var quickTools
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var prompt = ""

    var body: some View {
        let messages = quickTools.quickAIMessages()
        let isGenerating = quickTools.isQuickAIGenerating()
        let errorText = quickTools.quickAIError()
        let clip = quickTools.latestClipboardText() ?? quickTools.clipboardEntries().first?.text

        VStack(alignment: .leading, spacing: 8) {
            let privacyBadge = quickTools.quickAIPrivacyBadge()
            HStack(spacing: 6) {
                Label {
                    Text("tools.ai", bundle: .module)
                } icon: {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Palette.amberGold)
                }
                .font(TypeToken.caption.font)
                .foregroundStyle(Palette.textPrimary)

                HStack(spacing: 3) {
                    Image(systemName: privacyBadge.isLocal ? "lock.fill" : "cloud.fill")
                        .font(.system(size: 9, weight: .semibold))
                    Text(verbatim: privacyBadge.label)
                        .font(.system(size: 9.5, weight: .semibold))
                }
                .foregroundStyle(privacyBadge.isLocal ? Palette.signalGreen : Palette.amberGold)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    (privacyBadge.isLocal ? Palette.signalGreen : Palette.amberGold).opacity(0.14),
                    in: Capsule())

                if isGenerating {
                    ProgressView()
                        .controlSize(.small)
                }

                Spacer()

                Button(action: quickTools.clearQuickAI) {
                    Text("tools.ai.clear", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Palette.inkPressed, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(messages.isEmpty && (errorText == nil || errorText?.isEmpty == true))
            }

            if !isGenerating,
                let clip,
                !clip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        aiContextChip(
                            labelKey: "tools.ai.chip.summarize",
                            promptKey: "tools.ai.prompt.summarize",
                            clip: clip
                        )
                        aiContextChip(
                            labelKey: "tools.ai.chip.translate",
                            promptKey: "tools.ai.prompt.translate",
                            clip: clip
                        )
                        aiContextChip(
                            labelKey: "tools.ai.chip.explain",
                            promptKey: "tools.ai.prompt.explain",
                            clip: clip
                        )
                    }
                }
            }

            if messages.isEmpty && !isGenerating && (errorText == nil || errorText?.isEmpty == true) {
                Text("tools.ai.empty", bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.vertical, 6)
            } else if !messages.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(messages) { message in
                                let isUser = message.role == "user"
                                HStack {
                                    if isUser { Spacer(minLength: 24) }
                                    Text(message.text)
                                        .font(TypeToken.caption.font)
                                        .foregroundStyle(Palette.textPrimary)
                                        .textSelection(.enabled)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            isUser ? Palette.inkPressed : Palette.inkRaised,
                                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        )
                                    if !isUser { Spacer(minLength: 24) }
                                }
                                .id(message.id)
                            }
                            Color.clear
                                .frame(height: 1)
                                .id("quickAI-bottom")
                        }
                    }
                    .frame(maxHeight: 170)
                    .onChange(of: messages.count) { _, _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: messages.last?.text) { _, _ in
                        scrollToBottom(proxy)
                    }
                }
            }

            if let errorText, !errorText.isEmpty {
                Text(errorText)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.signalRed)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                TextField(String(localized: "tools.ai.placeholder", bundle: .module), text: $prompt)
                    .textFieldStyle(.roundedBorder)
                    .font(TypeToken.caption.font)
                    .onSubmit(submitPrompt)
                if isGenerating {
                    Button(action: quickTools.cancelQuickAI) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Palette.signalRed)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("tools.ai.stop", bundle: .module))
                } else {
                    Button(action: submitPrompt) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(canSend ? Palette.textPrimary : Palette.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSend)
                    .accessibilityLabel(Text("tools.ai.send", bundle: .module))
                }
            }
        }
        .padding(10)
        .frame(width: 300)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private func aiContextChip(
        labelKey: LocalizedStringKey,
        promptKey: String.LocalizationValue,
        clip: String
    ) -> some View {
        Button {
            let chipInstruction = String(localized: promptKey, bundle: .module)
            quickTools.askQuickAI("\(chipInstruction)\n\n\(String(clip.prefix(1800)))")
        } label: {
            Text(labelKey, bundle: .module)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Palette.inkPressed, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo("quickAI-bottom", anchor: .bottom)
        } else {
            withAnimation(MotionToken.animation(.content, reduceMotion: false)) {
                proxy.scrollTo("quickAI-bottom", anchor: .bottom)
            }
        }
    }

    private var canSend: Bool {
        !quickTools.isQuickAIGenerating()
            && !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submitPrompt() {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !quickTools.isQuickAIGenerating() else { return }
        quickTools.askQuickAI(trimmed)
        prompt = ""
    }
}

struct ToolsGridPageView: View {
    let openPopover: @MainActor (ActiveToolPopover) -> Void
    @Environment(\.quickTools) private var quickTools
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        let keepAwake = quickTools.isKeepAwakeActive()
        let micMuted = quickTools.isMicMuted()
        let isRecording = quickTools.isScreenRecording()
        let notesCount = quickTools.notes().count
        let clipCount = quickTools.clipboardEntries().count
        let stats = quickTools.systemStats()

        VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(WorkspaceProfile.allCases) { profile in
                    Button {
                        quickTools.applyWorkspaceProfile(profile)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: profile.symbolName)
                                .font(.system(size: 11, weight: .medium))
                            Text(Self.profileTitleKey(profile), bundle: .module)
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .frame(maxWidth: .infinity)
                        .background(Palette.inkPressed.opacity(0.75), in: Capsule())
                        .foregroundStyle(Palette.textPrimary)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: 6) {
                    gridButton(
                        symbol: keepAwake ? "cup.and.saucer.fill" : "cup.and.saucer",
                        titleKey: "tools.keepAwake",
                        tint: keepAwake ? Palette.signalOrange : Palette.textPrimary,
                        activeDot: keepAwake ? Palette.signalOrange : nil,
                        action: quickTools.toggleKeepAwake
                    )
                    gridButton(
                        symbol: micMuted ? "mic.slash.fill" : "mic.fill",
                        titleKey: "tools.grid.micMute",
                        tint: micMuted ? Palette.signalRed : Palette.textPrimary,
                        activeDot: micMuted ? Palette.signalRed : nil,
                        action: quickTools.toggleMicMute
                    )
                    gridButton(
                        symbol: "eyedropper",
                        titleKey: "tools.grid.eyedropper",
                        action: quickTools.pickColor
                    )
                    gridButton(
                        symbol: "sparkles",
                        titleKey: "tools.ai",
                        tint: Palette.amberGold
                    ) {
                        openPopover(.ai)
                    }
                    gridButton(
                        symbol: "web.camera",
                        titleKey: "tools.mirror"
                    ) {
                        openPopover(.mirror)
                    }
                    recorderGridCell(isRecording: isRecording)
                    gridButton(
                        symbol: "note.text",
                        titleKey: "tools.quickNotes",
                        badge: notesCount > 0 ? "\(notesCount)" : nil
                    ) {
                        openPopover(.notes)
                    }
                    gridButton(
                        symbol: "doc.on.clipboard",
                        titleKey: "tools.clipboard",
                        badge: clipCount > 0 ? "\(clipCount)" : nil
                    ) {
                        openPopover(.clipboard)
                    }
                    gridButton(
                        symbol: "text.aligncenter",
                        titleKey: "tools.teleprompter"
                    ) {
                        openPopover(.teleprompter)
                    }
                    gridButton(
                        symbol: "cpu",
                        titleKey: "tools.grid.stats",
                        badge: "\(stats.cpuPercent)%"
                    ) {
                        openPopover(.stats)
                    }
                    gridButton(
                        symbol: "square.grid.2x2",
                        titleKey: "tools.grid.hub"
                    ) {
                        openPopover(.hub)
                    }
                    gridButton(
                        symbol: quickTools.isDictating() ? "waveform.circle.fill" : "mic.badge.plus",
                        titleKey: "tools.dictate",
                        tint: quickTools.isDictating() ? Palette.signalRed : Palette.textPrimary,
                        activeDot: quickTools.isDictating() ? Palette.signalRed : nil
                    ) {
                        openPopover(.dictate)
                    }
                    gridButton(
                        symbol: "translate",
                        titleKey: "tools.translate"
                    ) {
                        openPopover(.translate)
                    }
                    gridButton(
                        symbol: "key.fill",
                        titleKey: "tools.totp",
                        tint: Palette.amberGold
                    ) {
                        openPopover(.totp)
                    }
                    gridButton(
                        symbol: "keyboard",
                        titleKey: "tools.grid.keyboardLock",
                        action: quickTools.startKeyboardCleaningLock
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private static func profileTitleKey(_ profile: WorkspaceProfile) -> LocalizedStringKey {
        switch profile {
        case .balanced: "tools.profile.balanced"
        case .coding: "tools.profile.coding"
        case .presenting: "tools.profile.presenting"
        case .focus: "tools.profile.focus"
        }
    }

    private func gridButton(
        symbol: String,
        titleKey: LocalizedStringKey,
        tint: Color = Palette.textPrimary,
        badge: String? = nil,
        activeDot: Color? = nil,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)
                    .frame(width: 16, height: 16)
                Text(titleKey, bundle: .module)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let badge {
                    Text(verbatim: badge)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(Palette.textSecondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Palette.inkPressed, in: Capsule())
                        .lineLimit(1)
                } else if let activeDot {
                    Circle()
                        .fill(activeDot)
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .islandCard()
            .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func recorderGridCell(isRecording: Bool) -> some View {
        if isRecording {
            Button(action: quickTools.stopScreenRecording) {
                HStack(spacing: 7) {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                        .foregroundStyle(Palette.signalRed)
                        .frame(width: 16, height: 16)
                    Text("tools.record.stop", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.signalRed)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if let startedAt = quickTools.recordingStartedAt() {
                        Text(timerInterval: min(startedAt, .now)...Date.distantFuture, countsDown: false)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Palette.signalRed)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .islandCard()
                .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            }
            .buttonStyle(.plain)
        } else {
            Menu {
                Button {
                    quickTools.startScreenRecordingCrop(false, false)
                } label: {
                    Text("tools.record.mp4", bundle: .module)
                }
                Button {
                    quickTools.startScreenRecordingCrop(false, true)
                } label: {
                    Text("tools.record.areaMP4", bundle: .module)
                }
                Button {
                    quickTools.startScreenRecordingCrop(true, false)
                } label: {
                    Text("tools.record.gif", bundle: .module)
                }
                Button {
                    quickTools.startScreenRecordingCrop(true, true)
                } label: {
                    Text("tools.record.areaGIF", bundle: .module)
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "record.circle")
                        .font(.system(size: 12, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Palette.textPrimary)
                        .frame(width: 16, height: 16)
                    Text("tools.record", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .islandCard()
                .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
        }
    }
}

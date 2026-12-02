import AppKit
import IslandCore
import IslandDesign
import SwiftUI

#if canImport(Translation)
    import Translation
#endif

/// Offline instant translation popover powered by Apple's on-device `Translation` framework (zero API keys).
struct TranslationPopoverView: View {
    @Environment(\.quickTools) private var quickTools
    @State private var sourceText = ""
    @State private var translatedText = ""
    @State private var sourceLang = "en"
    @State private var targetLang = "tr"
    @State private var statusNote: String?
    @State private var isTranslating = false
    @State private var copied = false
    #if canImport(Translation)
        @State private var sessionConfig: TranslationSession.Configuration?
    #endif

    private static let languages: [(code: String, label: String)] = [
        ("tr", "TR"),
        ("en", "EN"),
        ("de", "DE"),
        ("fr", "FR"),
        ("es", "ES"),
        ("ja", "JA"),
    ]

    var body: some View {
        let base = VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "translate")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                Text("tools.translate", bundle: .module)
                    .font(TypeToken.title.font)
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                Button {
                    if let clip = quickTools.latestClipboardText(), !clip.isEmpty {
                        sourceText = String(clip.prefix(600))
                        triggerTranslate()
                    }
                } label: {
                    Text("tools.translate.paste", bundle: .module)
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Palette.inkPressed, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                languageMenu(selection: $sourceLang)
                Button {
                    let oldSource = sourceLang
                    sourceLang = targetLang
                    targetLang = oldSource
                    if !translatedText.isEmpty {
                        sourceText = translatedText
                        translatedText = ""
                    }
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                .buttonStyle(.plain)
                languageMenu(selection: $targetLang)
                Spacer()
                Button(action: triggerTranslate) {
                    if isTranslating {
                        ProgressView().controlSize(.mini)
                    } else {
                        Text("tools.translate.run", bundle: .module)
                            .font(.system(size: 11, weight: .semibold))
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Palette.textPrimary, in: Capsule())
                .foregroundStyle(Palette.obsidian)
                .disabled(sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTranslating)
            }

            TextField(
                String(localized: "tools.translate.placeholder", bundle: .module),
                text: $sourceText,
                axis: .vertical
            )
            .textFieldStyle(.roundedBorder)
            .lineLimit(2...4)
            .onSubmit(triggerTranslate)

            if let statusNote {
                Text(statusNote)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.amberGold)
                    .lineLimit(2)
            }

            if !translatedText.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ScrollView {
                        Text(translatedText)
                            .font(TypeToken.caption.font)
                            .foregroundStyle(Palette.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .frame(maxHeight: 72)

                    HStack {
                        Spacer()
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(translatedText, forType: .string)
                            copied = true
                        } label: {
                            Text(copied ? "tools.translate.copied" : "tools.translate.copy", bundle: .module)
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Palette.inkPressed, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(Palette.obsidian.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(10)
        .frame(width: 296)
        .islandPopoverChrome(quickTools.surfaceMaterial())

        #if canImport(Translation)
            base.translationTask(sessionConfig) { @Sendable session in
                let text = await MainActor.run {
                    sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                guard !text.isEmpty else {
                    await MainActor.run { isTranslating = false }
                    return
                }
                do {
                    let response = try await session.translate(text)
                    let target = response.targetText
                    await MainActor.run {
                        translatedText = target
                        statusNote = nil
                        copied = false
                        isTranslating = false
                    }
                } catch {
                    await MainActor.run {
                        statusNote = String(localized: "tools.translate.unavailable", bundle: .module)
                        isTranslating = false
                    }
                }
            }
        #else
            base
        #endif
    }

    private func languageMenu(selection: Binding<String>) -> some View {
        Menu {
            ForEach(Self.languages, id: \.code) { lang in
                Button(lang.label) {
                    selection.wrappedValue = lang.code
                }
            }
        } label: {
            Text(selection.wrappedValue.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Palette.inkPressed, in: Capsule())
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private func triggerTranslate() {
        let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        #if canImport(Translation)
            isTranslating = true
            statusNote = nil
            let src = Locale.Language(identifier: sourceLang)
            let dst = Locale.Language(identifier: targetLang)
            if sessionConfig?.source == src, sessionConfig?.target == dst {
                sessionConfig?.invalidate()
            } else {
                sessionConfig = TranslationSession.Configuration(source: src, target: dst)
            }
        #else
            statusNote = String(localized: "tools.translate.unavailable", bundle: .module)
        #endif
    }
}

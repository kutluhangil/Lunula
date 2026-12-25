import AppKit
import IslandCore
import IslandDesign
import SwiftUI

/// On-device voice dictation popover with live audio waveform bars, TR/EN toggle, and one-click handoff to Clipboard/Notes/AI.
struct DictationPopoverView: View {
    var onOpenAI: (@MainActor () -> Void)? = nil
    @Environment(\.quickTools) private var quickTools
    @State private var copied = false

    private static let locales: [(id: String, label: String)] = [
        ("tr-TR", "TR"),
        ("en-US", "EN"),
    ]

    var body: some View {
        let listening = quickTools.isDictating()
        let denied = quickTools.isDictationDenied()
        let transcript = quickTools.dictationTranscript()
        let level = Double(quickTools.dictationAudioLevel())
        let activeLocale = quickTools.dictationLocale()

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: listening ? "waveform.circle.fill" : "mic.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(listening ? Palette.signalRed : Palette.textPrimary)
                Text("tools.dictate", bundle: .module)
                    .font(TypeToken.title.font)
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(Self.locales, id: \.id) { item in
                        Button {
                            quickTools.setDictationLocale(item.id)
                        } label: {
                            Text(item.label)
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    activeLocale == item.id ? Palette.inkPressed : Color.clear,
                                    in: Capsule()
                                )
                                .foregroundStyle(activeLocale == item.id ? Palette.textPrimary : Palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if denied {
                VStack(alignment: .leading, spacing: 6) {
                    Text("tools.dictate.denied", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.signalRed)
                    Button {
                        if let url = URL(
                            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition"
                        ) {
                            quickTools.openURL(url)
                        }
                    } label: {
                        Text("tools.dictate.openSettings", bundle: .module)
                            .font(TypeToken.caption.font)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Palette.inkPressed, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 8) {
                    Button {
                        if listening {
                            quickTools.stopDictation()
                        } else {
                            quickTools.startDictation()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: listening ? "stop.fill" : "mic.fill")
                                .font(.system(size: 11, weight: .semibold))
                            Text(listening ? "tools.dictate.stop" : "tools.dictate.start", bundle: .module)
                                .font(TypeToken.caption.font)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(listening ? Palette.signalRed : Palette.signalGreen, in: Capsule())
                        .foregroundStyle(listening ? Palette.textPrimary : Color.black)
                    }
                    .buttonStyle(.plain)

                    // Live waveform meter while listening.
                    HStack(spacing: 3) {
                        ForEach(0..<8, id: \.self) { idx in
                            let weight = [0.45, 0.75, 1.0, 0.85, 0.95, 0.7, 0.8, 0.5][idx]
                            let height = listening ? max(4, 18 * min(1, level * weight + 0.12)) : 4
                            Capsule()
                                .fill(listening ? Palette.signalRed : Palette.textTertiary)
                                .frame(width: 3, height: height)
                        }
                    }
                    .frame(height: 18)

                    Spacer()

                    if !transcript.isEmpty {
                        Button(action: quickTools.clearDictation) {
                            Image(systemName: "trash")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                ScrollView {
                    Text(
                        transcript.isEmpty
                            ? String(localized: "tools.dictate.placeholder", bundle: .module)
                            : transcript
                    )
                    .font(TypeToken.caption.font)
                    .foregroundStyle(transcript.isEmpty ? Palette.textSecondary : Palette.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                }
                .padding(8)
                .frame(height: 74)
                .background(Palette.obsidian.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                if !transcript.isEmpty {
                    HStack(spacing: 6) {
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(transcript, forType: .string)
                            copied = true
                        } label: {
                            Text(copied ? "tools.dictate.copied" : "tools.dictate.copy", bundle: .module)
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Palette.inkPressed, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            quickTools.addNote(transcript)
                        } label: {
                            Text("tools.dictate.saveNote", bundle: .module)
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Palette.inkPressed, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            quickTools.askQuickAI(transcript)
                            onOpenAI?()
                        } label: {
                            Text("tools.dictate.askAI", bundle: .module)
                                .font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Palette.amberGold.opacity(0.24), in: Capsule())
                                .foregroundStyle(Palette.amberGold)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(10)
        .frame(width: 292)
        .islandPopoverChrome(quickTools.surfaceMaterial())
        .onDisappear {
            quickTools.stopDictation()
        }
    }
}

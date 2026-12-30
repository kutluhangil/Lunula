import AppKit
import IslandCore
import IslandDesign
import SwiftUI

/// Single-screen first-launch setup: style, surface material, launch-at-login (off by default),
/// quick gesture/hook tips, and Start button. Zero TCC permission prompts (spec §7).
struct OnboardingView: View {
    @State private var launchAtLogin = false
    @State private var selectedStyle: IslandVisualStyle
    @State private var selectedMaterial: IslandSurfaceMaterial
    @State private var copiedHooks = false
    let onStart: @MainActor (Bool, IslandVisualStyle, IslandSurfaceMaterial) -> Void

    init(
        initialStyle: IslandVisualStyle = .lunula,
        initialMaterial: IslandSurfaceMaterial = .obsidian,
        onStart: @escaping @MainActor (Bool, IslandVisualStyle, IslandSurfaceMaterial) -> Void
    ) {
        _selectedStyle = State(initialValue: initialStyle)
        _selectedMaterial = State(initialValue: initialMaterial)
        self.onStart = onStart
    }

    var body: some View {
        VStack(spacing: 0) {
            OnboardingLightAnimation(
                visualStyle: selectedStyle,
                surfaceMaterial: selectedMaterial
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 8) {
                    Text("onboarding.title")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                    Spacer(minLength: 4)
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(ActivitiesSettingsView.hookInstallerCommand, forType: .string)
                        copiedHooks = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: copiedHooks ? "checkmark" : "terminal")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(copiedHooks ? "settings.customActivities.copied" : "onboarding.tips.copyHooks")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(copiedHooks ? Palette.signalGreen : Palette.amberGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Palette.inkRaised, in: Capsule())
                        .overlay(Capsule().stroke(Palette.hairline, lineWidth: 0.5))
                    }
                    .buttonStyle(.plain)
                }

                Text("onboarding.subtitle")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                    .padding(.top, 2)

                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text("settings.appearance.visualStyle")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        LunulaSegmentPicker(
                            selection: $selectedStyle,
                            items: [
                                (value: IslandVisualStyle.lunula, label: "Lunula"),
                                (value: IslandVisualStyle.alcove, label: "Alcove"),
                                (value: IslandVisualStyle.boring, label: "Boring"),
                            ]
                        )
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 32)

                    Divider().background(Palette.hairline)

                    HStack(spacing: 8) {
                        Text("settings.appearance.surfaceMaterial")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        LunulaSegmentPicker(
                            selection: $selectedMaterial,
                            items: [
                                (
                                    value: IslandSurfaceMaterial.obsidian,
                                    label: String(localized: "settings.appearance.material.obsidian")
                                ),
                                (
                                    value: IslandSurfaceMaterial.liquidGlass,
                                    label: String(localized: "settings.appearance.material.liquidGlass")
                                ),
                            ]
                        )
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 32)

                    Divider().background(Palette.hairline)

                    HStack(spacing: 8) {
                        Text("settings.general.launchAtLogin")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Toggle("", isOn: $launchAtLogin)
                            .toggleStyle(.lunulaSwitch)
                            .labelsHidden()
                            .fixedSize()
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                }
                .background(Palette.inkRaised)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Palette.hairline, lineWidth: 0.5)
                )
                .padding(.top, 8)

                Text("onboarding.tips.body")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Palette.textTertiary)
                    .lineLimit(1)
                    .padding(.top, 6)

                Spacer(minLength: 6)

                Button {
                    onStart(launchAtLogin, selectedStyle, selectedMaterial)
                } label: {
                    Text("onboarding.start")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(Palette.textPrimary)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 420, height: 320)
        .background(Palette.basalt)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 0.5)
        )
        .environment(\.colorScheme, .dark)
    }
}

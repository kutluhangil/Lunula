import AppKit
import IslandCore
import IslandDesign
import SwiftUI

/// Local Touch ID-protected 2FA (TOTP) authenticator popover inside the notch island.
/// Uses a 1-second `TimelineView` only while this popover is visible (0% CPU when closed).
struct TOTPPopoverView: View {
    @Environment(\.quickTools) private var quickTools
    @State private var showingAddForm = false
    @State private var uriOrSecretInput = ""
    @State private var issuerInput = ""
    @State private var labelInput = ""
    @State private var addError = false
    @State private var copiedAccountID: UUID?

    var body: some View {
        let unlocked = quickTools.isTOTPUnlocked()
        let requireTouchID = quickTools.totpRequiresTouchID()
        let accounts = quickTools.totpAccounts()

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label {
                    Text("tools.totp", bundle: .module)
                        .font(TypeToken.title.font)
                } icon: {
                    Image(systemName: "key.fill")
                        .foregroundStyle(Palette.amberGold)
                }
                .foregroundStyle(Palette.textPrimary)

                Spacer()

                Button {
                    quickTools.setTOTPRequireTouchID(!requireTouchID)
                } label: {
                    Image(systemName: requireTouchID ? "touchid" : "lock.open")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(requireTouchID ? Palette.amberGold : Palette.textSecondary)
                        .frame(width: 24, height: 24)
                        .background(Palette.inkRaised, in: Circle())
                }
                .buttonStyle(.plain)
                .help(String(localized: "tools.totp.touchID", bundle: .module))
                .accessibilityLabel(Text("tools.totp.touchID", bundle: .module))

                Button {
                    showingAddForm.toggle()
                    addError = false
                } label: {
                    Image(systemName: showingAddForm ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                        .frame(width: 24, height: 24)
                        .background(Palette.inkRaised, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("tools.totp.add", bundle: .module))
            }

            if !unlocked {
                VStack(spacing: 8) {
                    Image(systemName: "touchid")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Palette.amberGold)
                    Text("tools.totp.locked", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textSecondary)
                    Button {
                        quickTools.unlockTOTP()
                    } label: {
                        Text("tools.totp.unlock", bundle: .module)
                            .font(TypeToken.caption.font.weight(.semibold))
                            .foregroundStyle(Palette.obsidian)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Palette.amberGold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            } else {
                if showingAddForm {
                    addAccountForm
                }

                if accounts.isEmpty {
                    Text("tools.totp.empty", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 14)
                } else {
                    TimelineView(.periodic(from: .now, by: 1.0)) { context in
                        ScrollView {
                            VStack(spacing: 6) {
                                ForEach(accounts) { account in
                                    accountRow(account, at: context.date)
                                }
                            }
                        }
                        .frame(maxHeight: 196)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 310)
        .islandPopoverChrome(quickTools.surfaceMaterial())
    }

    private var addAccountForm: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField(
                String(localized: "tools.totp.uriPlaceholder", bundle: .module),
                text: $uriOrSecretInput
            )
            .textFieldStyle(.plain)
            .font(TypeToken.caption.font)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Palette.inkRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            if !uriOrSecretInput.lowercased().hasPrefix("otpauth://") {
                HStack(spacing: 6) {
                    TextField(
                        String(localized: "tools.totp.issuerPlaceholder", bundle: .module),
                        text: $issuerInput
                    )
                    .textFieldStyle(.plain)
                    .font(TypeToken.caption.font)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Palette.inkRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                    TextField(
                        String(localized: "tools.totp.labelPlaceholder", bundle: .module),
                        text: $labelInput
                    )
                    .textFieldStyle(.plain)
                    .font(TypeToken.caption.font)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Palette.inkRaised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }

            HStack {
                if addError {
                    Text("tools.totp.invalidSecret", bundle: .module)
                        .font(TypeToken.caption.font)
                        .foregroundStyle(Palette.signalRed)
                }
                Spacer()
                Button {
                    saveAccount()
                } label: {
                    Text("tools.totp.save", bundle: .module)
                        .font(TypeToken.caption.font.weight(.semibold))
                        .foregroundStyle(Palette.obsidian)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Palette.amberGold, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(uriOrSecretInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(8)
        .background(Palette.inkPressed.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func accountRow(_ account: TOTPAccount, at date: Date) -> some View {
        let code = quickTools.totpCode(account, date) ?? "------"
        let period = max(1, account.period)
        let elapsed = Int(max(0, floor(date.timeIntervalSince1970))) % period
        let remaining = period - elapsed
        let progress = Double(remaining) / Double(period)
        let isUrgent = remaining <= 5
        let formattedCode = code.count == 6 ? "\(code.prefix(3)) \(code.suffix(3))" : code

        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(account.displayTitle)
                    .font(TypeToken.caption.font)
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
                Text(formattedCode)
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isUrgent ? Palette.signalOrange : Palette.textPrimary)
            }
            Spacer(minLength: 4)

            ZStack {
                Circle()
                    .stroke(Palette.inkPressed, lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        isUrgent ? Palette.signalOrange : Palette.amberGold,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Text("\(remaining)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(Palette.textSecondary)
            }
            .frame(width: 28, height: 28)

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code, forType: .string)
                copiedAccountID = account.id
            } label: {
                Image(systemName: copiedAccountID == account.id ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(copiedAccountID == account.id ? Palette.signalGreen : Palette.textPrimary)
                    .frame(width: 24, height: 24)
                    .background(Palette.inkPressed, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("tools.totp.copy", bundle: .module))

            Button {
                quickTools.removeTOTPAccount(account.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(width: 20, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("tools.totp.delete", bundle: .module))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Palette.inkRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func saveAccount() {
        let trimmed = uriOrSecretInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ok: Bool
        if trimmed.lowercased().hasPrefix("otpauth://") {
            ok = quickTools.addTOTPAccountURI(trimmed)
        } else {
            ok = quickTools.addTOTPAccountManual(issuerInput, labelInput, trimmed)
        }
        if ok {
            uriOrSecretInput = ""
            issuerInput = ""
            labelInput = ""
            addError = false
            showingAddForm = false
        } else {
            addError = true
        }
    }
}

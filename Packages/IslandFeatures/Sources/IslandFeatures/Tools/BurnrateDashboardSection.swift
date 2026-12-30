import IslandCore
import IslandDesign
import SwiftUI

/// Burnrate-inspired AI usage, API-equivalent cost (USD/TRY/EUR), 5h/7d quota bars,
/// 14-day burn chart, and project breakdown rendered inside the Lunula Stats/AI popover.
struct BurnrateDashboardSection: View {
    @Environment(\.quickTools) private var quickTools
    @State private var selectedProvider: AIProviderKind?
    @State private var selectedPeriod: BurnratePeriod = .today
    @State private var isRefreshingFX = false

    private static let providerTabs: [AIProviderKind?] = [nil, .claude, .antigravity, .codex, .cursor]

    var body: some View {
        let currency = quickTools.aiCurrency()
        let rates = quickTools.aiExchangeRates()
        let summary = quickTools.aiBurnSummary(selectedProvider, selectedPeriod)
        let accent = selectedProvider.map { Palette.color($0.accentColor) } ?? Palette.amberGold

        VStack(alignment: .leading, spacing: 8) {
            // Header + currency switcher + refresh
            HStack(spacing: 6) {
                Text("tools.burnrate.title", bundle: .module)
                    .font(TypeToken.caption.font)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                HStack(spacing: 2) {
                    ForEach(AICurrency.allCases) { curr in
                        Button {
                            quickTools.setAICurrency(curr)
                        } label: {
                            Text(curr.symbol)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(currency == curr ? Color.black : Palette.textSecondary)
                                .frame(width: 20, height: 18)
                                .background(
                                    currency == curr ? Palette.amberGold : Palette.inkPressed,
                                    in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button {
                    guard !isRefreshingFX else { return }
                    isRefreshingFX = true
                    quickTools.scanAgentLogsNow()
                    Task { @MainActor in
                        await quickTools.refreshAIExchangeRates()
                        isRefreshingFX = false
                    }
                } label: {
                    Image(systemName: isRefreshingFX ? "hourglass" : "arrow.clockwise")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 20, height: 18)
                        .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                .buttonStyle(.plain)
                .help(String(localized: "tools.burnrate.refresh", bundle: .module))
            }

            // Provider tabs (All / Claude / Antigravity / Codex / Cursor)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(Self.providerTabs.enumerated()), id: \.offset) { _, tab in
                        let isSelected = selectedProvider == tab
                        Button {
                            selectedProvider = tab
                        } label: {
                            HStack(spacing: 4) {
                                if let tab {
                                    Circle()
                                        .fill(Palette.color(tab.accentColor))
                                        .frame(width: 6, height: 6)
                                    Text(tab.shortName)
                                } else {
                                    Text("tools.burnrate.all", bundle: .module)
                                }
                            }
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(isSelected ? Color.black : Palette.textSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                isSelected ? Palette.textPrimary : Palette.inkPressed,
                                in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Hero API-Equivalent Cost & Period selector
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("tools.burnrate.apiEquivalent", bundle: .module)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Palette.textTertiary)
                        Text(currency.format(usd: summary.costUSD, rates: rates))
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundStyle(accent)
                            .monospacedDigit()
                    }
                    Spacer()
                    HStack(spacing: 3) {
                        ForEach(BurnratePeriod.allCases) { period in
                            Button {
                                selectedPeriod = period
                            } label: {
                                Text(periodLabel(period))
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(
                                        selectedPeriod == period ? Palette.textPrimary : Palette.textTertiary
                                    )
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        selectedPeriod == period ? Palette.inkRaised : Color.clear,
                                        in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 8) {
                    Text(formatTokens(summary.tokens))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Palette.textPrimary)
                    if summary.inputTokens > 0 || summary.outputTokens > 0 {
                        Text("In \(formatTokens(summary.inputTokens)) · Out \(formatTokens(summary.outputTokens))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    if summary.cacheTokens > 0 {
                        Text("Cache \(formatTokens(summary.cacheTokens))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
            }
            .padding(8)
            .background(Palette.inkPressed, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            // 5h & 7d Dual Quota Bars
            if summary.fiveHourWindow != nil || summary.sevenDayWindow != nil {
                VStack(spacing: 6) {
                    if let fiveHour = summary.fiveHourWindow {
                        quotaRow(window: fiveHour, currency: currency, rates: rates)
                    }
                    if let sevenDay = summary.sevenDayWindow {
                        quotaRow(window: sevenDay, currency: currency, rates: rates)
                    }
                }
            }

            // 14-day Burn Bar Chart
            if !summary.dailySeries.isEmpty {
                let maxCost = max(summary.dailySeries.map(\.costUSD).max() ?? 0, 0.01)
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("tools.burnrate.daily14", bundle: .module)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Palette.textTertiary)
                        Spacer()
                        let logCount = quickTools.connectedAgentLogCount()
                        if logCount > 0 {
                            Text("tools.burnrate.sourcesConnected \(logCount)", bundle: .module)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.signalGreen)
                        }
                    }
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(summary.dailySeries) { point in
                            let ratio = point.costUSD > 0 ? CGFloat(point.costUSD / maxCost) : 0
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(point.costUSD > 0 ? accent : Palette.inkPressed)
                                .frame(maxWidth: .infinity)
                                .frame(height: max(3, ratio * 24))
                        }
                    }
                    .frame(height: 26)
                }
            }

            // Top Projects
            if !summary.topProjects.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("tools.burnrate.projects", bundle: .module)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Palette.textTertiary)
                    ForEach(summary.topProjects.prefix(3)) { proj in
                        HStack {
                            Text(proj.projectName)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text(
                                "\(formatTokens(proj.tokens)) · \(currency.format(usd: proj.costUSD, rates: rates, compact: true))"
                            )
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                            .monospacedDigit()
                        }
                    }
                }
            }
        }
    }

    private func quotaRow(window: AIQuotaWindow, currency: AICurrency, rates: AIExchangeRates) -> some View {
        let barColor: Color =
            window.usedPercent >= 85
            ? Palette.signalRed
            : (window.usedPercent >= 60 ? Palette.signalOrange : Palette.signalGreen)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Text(window.label)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.textPrimary)
                Text(
                    window.isMeasured
                        ? String(localized: "tools.burnrate.measured", bundle: .module)
                        : String(localized: "tools.burnrate.estimated", bundle: .module)
                )
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(Palette.inkPressed, in: Capsule())

                Spacer()

                if window.burnRateUSDPerHour >= 0.05 {
                    Text("\(currency.format(usd: window.burnRateUSDPerHour, rates: rates, compact: true))/h")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Palette.textTertiary)
                }
                if let reset = window.resetLabel, !reset.isEmpty {
                    Text(reset)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                Text("\(window.usedPercent)%")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(barColor)
                    .monospacedDigit()
            }
            GeometryReader { geo in
                let fraction = CGFloat(window.usedPercent) / 100.0
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.inkPressed)
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(2, geo.size.width * fraction))
                }
            }
            .frame(height: 5)
        }
    }

    private func periodLabel(_ period: BurnratePeriod) -> LocalizedStringKey {
        switch period {
        case .today: "tools.burnrate.today"
        case .sevenDays: "tools.burnrate.7d"
        case .thirtyDays: "tools.burnrate.30d"
        }
    }

    private func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM tok", Double(count) / 1_000_000.0)
        }
        if count >= 1_000 {
            return String(format: "%.1fK tok", Double(count) / 1_000.0)
        }
        return "\(count) tok"
    }
}

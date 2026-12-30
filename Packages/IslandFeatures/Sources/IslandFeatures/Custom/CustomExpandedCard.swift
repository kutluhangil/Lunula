import IslandCore
import IslandDesign
import SwiftUI

struct CustomExpandedCard: View {
    let snapshot: CustomActivitySnapshot
    let accent: RGBAColor?
    @Environment(\.quickTools) private var quickTools

    var body: some View {
        let tint = accent.map(Palette.color) ?? Palette.textPrimary

        HStack(spacing: 12) {
            if let provider = snapshot.agentProvider {
                AgentNotchAvatarView(
                    provider: provider,
                    phase: snapshot.agentPhase ?? .thinking,
                    style: quickTools.agentAnimationStyle(),
                    size: 28
                )
                .frame(width: 32)
            } else {
                Image(systemName: CustomSymbol.resolve(snapshot.symbol))
                    .font(TypeToken.title.font)
                    .foregroundStyle(tint)
                    .frame(width: 32)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(snapshot.title)
                        .font(TypeToken.title.font)
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    if let badge = snapshot.badge, !badge.isEmpty {
                        Text(badge)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(tint)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(tint.opacity(0.18), in: Capsule())
                            .lineLimit(1)
                    }
                }
                if let subtitle = snapshot.subtitle {
                    Text(subtitle)
                        .font(TypeToken.body.font)
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                if let progress = snapshot.progress {
                    ProgressView(value: progress)
                        .tint(tint)
                }
            }
            Spacer(minLength: 4)
            if let points = snapshot.sparkline, points.count >= 2 {
                SparklineGraph(points: points, tint: tint)
                    .frame(width: 84, height: 28)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .islandCard()
    }
}

private struct SparklineGraph: View {
    let points: [Double]
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let h = max(1, geo.size.height)
            let step = w / CGFloat(max(1, points.count - 1))

            Path { path in
                for (index, raw) in points.enumerated() {
                    let clamped = min(max(raw, 0), 1)
                    let x = CGFloat(index) * step
                    let y = h - CGFloat(clamped) * (h - 4) - 2
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(tint, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
        }
    }
}

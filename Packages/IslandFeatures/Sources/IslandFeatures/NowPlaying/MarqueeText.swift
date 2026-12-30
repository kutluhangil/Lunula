import SwiftUI

/// Single-line ticker that never expands its parent layout width:
/// - Centers (or left-aligns) statically with 0% CPU when the text fits.
/// - Glides smoothly and continuously at 60 fps with soft edge fades and a natural reading pause when it overflows.
struct MarqueeText: View {
    let text: String
    let font: Font
    var centered: Bool = false
    var speed: Double = 32
    var gap: CGFloat = 44
    var pauseDuration: Double = 1.2

    @State private var textWidth: CGFloat = 0
    @State private var boxWidth: CGFloat = 0
    @State private var startDate = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var overflows: Bool {
        boxWidth > 8 && textWidth > boxWidth + 1
    }

    var body: some View {
        // Hidden height anchor with minWidth 0 guarantees this view NEVER pushes sibling controls off-screen.
        Text("Ag")
            .font(font)
            .lineLimit(1)
            .hidden()
            .frame(minWidth: 0, maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { newWidth in
                if abs(boxWidth - newWidth) > 0.5 { boxWidth = newWidth }
            }
            .background {
                Text(text)
                    .font(font)
                    .lineLimit(1)
                    .fixedSize()
                    .hidden()
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { newWidth in
                        if abs(textWidth - newWidth) > 0.5 { textWidth = newWidth }
                    }
            }
            .overlay(alignment: .center) {
                if overflows && !reduceMotion {
                    scrollingTrack
                } else {
                    Text(text)
                        .font(font)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
                }
            }
            .clipped()
            .onChange(of: text) { _, _ in
                startDate = Date()
            }
            .accessibilityLabel(text)
    }

    private var scrollingTrack: some View {
        let cycleDistance = Double(textWidth + gap)
        let moveDuration = max(cycleDistance / max(speed, 1), 0.1)
        let totalCycle = pauseDuration + moveDuration

        return TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { context in
            let elapsed = max(0, context.date.timeIntervalSince(startDate))
            let phaseTime = elapsed.truncatingRemainder(dividingBy: totalCycle)
            let scrollOffset: CGFloat =
                phaseTime < pauseDuration ? 0 : -CGFloat((phaseTime - pauseDuration) * speed)

            HStack(spacing: gap) {
                Text(text)
                    .font(font)
                    .lineLimit(1)
                    .fixedSize()
                Text(text)
                    .font(font)
                    .lineLimit(1)
                    .fixedSize()
            }
            .offset(x: scrollOffset)
            .frame(width: boxWidth, alignment: .leading)
        }
        .mask {
            let fade = min(14, boxWidth * 0.12)
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                    .frame(width: fade)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: fade)
            }
        }
    }
}

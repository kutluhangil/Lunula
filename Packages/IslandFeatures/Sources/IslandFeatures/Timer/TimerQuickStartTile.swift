import AppKit
import IslandCore
import IslandDesign
import SwiftUI

/// Home tile: 5 / 15 / 25 minute presets, Pomodoro, Stopwatch, and a haptic scroll-wheel custom duration dial.
struct TimerQuickStartTile: View {
    static let presetMinutes: [Double] = [5, 15, 25]
    @Environment(\.timerActions) private var actions
    @State private var customMinutes = 10.0
    @State private var showsCustom = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("timer.title", bundle: .module)
            } icon: {
                Image(systemName: "timer")
            }
            .font(TypeToken.caption.font)
            .foregroundStyle(Palette.textSecondary)
            HStack(spacing: 6) {
                ForEach(Self.presetMinutes, id: \.self) { minutes in
                    chip(Text("timer.minutes \(Int(minutes))", bundle: .module)) { actions.start(minutes) }
                }
            }
            HStack(spacing: 6) {
                chip(Text("timer.pomodoro", bundle: .module)) { actions.startPomodoro() }
                chip(Text("timer.stopwatch", bundle: .module)) { actions.startStopwatch() }
                chip(Text("timer.custom", bundle: .module)) { showsCustom.toggle() }
                    .popover(isPresented: $showsCustom) {
                        VStack(spacing: 10) {
                            HapticMinuteWheelView(minutes: $customMinutes) {
                                actions.haptic(.levelChange)
                            }
                            Stepper(
                                value: Binding(
                                    get: { customMinutes },
                                    set: { next in
                                        if Int(next) != Int(customMinutes) {
                                            actions.haptic(.levelChange)
                                        }
                                        customMinutes = next
                                    }
                                ),
                                in: 1...180,
                                step: 1
                            ) {
                                Text("timer.minutes \(Int(customMinutes))", bundle: .module)
                                    .font(TypeToken.title.font)
                                    .monospacedDigit()
                            }
                            Button {
                                showsCustom = false
                                actions.start(customMinutes)
                            } label: {
                                Text("timer.start", bundle: .module)
                            }
                            .keyboardShortcut(.defaultAction)
                        }
                        .padding(12)
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .islandCard()
    }

    private func chip(_ title: Text, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            title.font(TypeToken.caption.font).monospacedDigit().lineLimit(1).fixedSize()
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Palette.inkPressed, in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.textPrimary)
    }
}

private struct HapticMinuteWheelView: View {
    @Binding var minutes: Double
    let onTick: @MainActor () -> Void
    @State private var dragBase: Double?
    @State private var boundarySquash: CGFloat = 0

    var body: some View {
        let current = Int(minutes)
        HStack(spacing: 8) {
            ForEach([-2, -1, 0, 1, 2], id: \.self) { delta in
                let candidate = current + delta
                if (1...180).contains(candidate) {
                    Text("\(candidate)")
                        .font(
                            .system(
                                size: delta == 0 ? 15 : 11,
                                weight: delta == 0 ? .bold : .medium,
                                design: .monospaced)
                        )
                        .monospacedDigit()
                        .foregroundStyle(delta == 0 ? Palette.amberGold : Palette.textSecondary)
                        .frame(width: 28, height: 26)
                        .background(
                            delta == 0 ? Palette.amberGold.opacity(0.18) : Palette.inkPressed.opacity(0.5),
                            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                        )
                        .onTapGesture {
                            if candidate != current {
                                minutes = Double(candidate)
                                onTick()
                            }
                        }
                }
            }
        }
        .scaleEffect(x: 1 + abs(boundarySquash) * 0.06, y: 1 - abs(boundarySquash) * 0.08)
        .offset(x: boundarySquash * 4)
        .animation(.spring(response: 0.24, dampingFraction: 0.55), value: boundarySquash)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    let base = dragBase ?? minutes
                    if dragBase == nil { dragBase = minutes }
                    let rawTarget = Int(base) + Int((-value.translation.width / 16.0).rounded())
                    let clamped = min(max(rawTarget, 1), 180)
                    if rawTarget < 1 {
                        boundarySquash = max(-1, CGFloat(rawTarget - 1) * 0.18)
                    } else if rawTarget > 180 {
                        boundarySquash = min(1, CGFloat(rawTarget - 180) * 0.18)
                    } else {
                        boundarySquash = 0
                    }
                    if clamped != Int(minutes) {
                        minutes = Double(clamped)
                        onTick()
                    }
                }
                .onEnded { _ in
                    dragBase = nil
                    boundarySquash = 0
                }
        )
    }
}

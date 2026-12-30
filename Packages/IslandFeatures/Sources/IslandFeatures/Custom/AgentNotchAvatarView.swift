import IslandCore
import IslandDesign
import SwiftUI

/// Animated AI coding agent signature rendered inside compact notch wings, detached metaball bubbles,
/// and expanded mission cards. Runs at 24 fps ONLY while an agent phase is active and Reduce Motion is off.
public struct AgentNotchAvatarView: View {
    public let provider: AIProviderKind
    public let phase: AgentPhase
    public let style: AgentAnimationStyle
    public var size: CGFloat = 16

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        provider: AIProviderKind,
        phase: AgentPhase,
        style: AgentAnimationStyle = .brandVector,
        size: CGFloat = 16
    ) {
        self.provider = provider
        self.phase = phase
        self.style = style
        self.size = size
    }

    private var shouldAnimate: Bool {
        phase.isActive && !reduceMotion && style != .off
    }

    private var primaryColor: Color {
        switch phase {
        case .awaitingApproval: Palette.amberGold
        case .error: Palette.signalRed
        case .done: Palette.signalGreen
        case .thinking, .toolUse, .compacting: Palette.color(provider.accentColor)
        }
    }

    public var body: some View {
        Group {
            if style == .off {
                staticSymbol
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !shouldAnimate)) { context in
                    let t = shouldAnimate ? context.date.timeIntervalSinceReferenceDate : 0
                    switch style {
                    case .brandVector:
                        brandVectorCanvas(time: t)
                    case .pixelMascot:
                        pixelMascotCanvas(time: t)
                    case .off:
                        staticSymbol
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var staticSymbol: some View {
        let name: String =
            switch phase {
            case .awaitingApproval: "exclamationmark.shield.fill"
            case .done: "checkmark.circle.fill"
            case .error: "xmark.octagon.fill"
            default:
                switch provider {
                case .claude: "sparkle"
                case .antigravity: "atom"
                case .codex: "hexagon.fill"
                case .gemini: "sparkles"
                case .cursor: "cursorarrow.rays"
                case .copilot: "terminal.fill"
                case .other: "cpu.fill"
                }
            }
        return Image(systemName: name)
            .font(.system(size: max(10, size * 0.72), weight: .semibold))
            .foregroundStyle(primaryColor)
    }

    // MARK: - Brand Vector (Default)

    private func brandVectorCanvas(time t: Double) -> some View {
        Canvas { ctx, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let center = CGPoint(x: w / 2, y: h / 2)
            let radius = min(w, h) * 0.44
            let speed: Double =
                switch phase {
                case .toolUse: 2.4
                case .compacting: 3.4
                case .awaitingApproval: 4.0
                case .thinking: 1.15
                case .done, .error: 0
                }
            let pulse = shouldAnimate ? (0.86 + 0.14 * sin(t * speed * 2.2)) : 1.0
            let tint = primaryColor

            if phase == .awaitingApproval {
                // Amber beacon ring around the brand emblem
                let ringScale = shouldAnimate ? (0.90 + 0.12 * abs(sin(t * 4.5))) : 1.0
                let ringRect = CGRect(
                    x: center.x - radius * ringScale,
                    y: center.y - radius * ringScale,
                    width: radius * 2 * ringScale,
                    height: radius * 2 * ringScale)
                ctx.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(Palette.amberGold.opacity(0.85)),
                    lineWidth: max(1.1, size * 0.08))
            }

            switch provider {
            case .claude:
                drawClaudeStarburst(
                    ctx: &ctx, center: center, radius: radius * pulse, time: t, speed: speed, tint: tint)
            case .antigravity:
                drawAntigravityPrism(
                    ctx: &ctx, center: center, radius: radius, time: t, speed: speed, tint: tint)
            case .codex:
                drawCodexKnot(ctx: &ctx, center: center, radius: radius * pulse, time: t, speed: speed, tint: tint)
            case .gemini:
                drawGeminiSparkle(ctx: &ctx, center: center, radius: radius * pulse, time: t, speed: speed, tint: tint)
            case .cursor:
                drawCursorPrism(ctx: &ctx, center: center, radius: radius, time: t, speed: speed, tint: tint)
            case .copilot:
                drawCopilotVisor(ctx: &ctx, center: center, radius: radius, time: t, speed: speed, tint: tint)
            case .other:
                drawNeuralRing(ctx: &ctx, center: center, radius: radius * pulse, time: t, speed: speed, tint: tint)
            }
        }
    }

    /// Anthropic Claude inspired 8-ray kinetic starburst.
    private func drawClaudeStarburst(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let baseAngle = shouldAnimate ? t * speed * 0.85 : 0
        let rayCount = 8
        let strokeWidth = max(1.35, size * 0.115)
        let inner = radius * (phase == .compacting ? 0.12 : 0.24)

        for i in 0..<rayCount {
            let angle = baseAngle + (Double(i) * (.pi * 2.0 / Double(rayCount)))
            let rayWave = shouldAnimate && phase == .toolUse ? (0.82 + 0.24 * sin(t * 7.0 + Double(i) * 0.9)) : 1.0
            let outer = radius * rayWave
            var ray = Path()
            ray.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
            ray.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
            ctx.stroke(ray, with: .color(tint), style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
        }
        let core = radius * 0.22
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - core, y: center.y - core, width: core * 2, height: core * 2)),
            with: .color(tint))
    }

    /// Antigravity levitating diamond core with twin precessing lunar orbits.
    private func drawAntigravityPrism(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let bob = shouldAnimate ? CGFloat(sin(t * max(1.6, speed * 1.4)) * Double(radius) * 0.14) : 0
        let orbitAngle = shouldAnimate ? t * max(1.2, speed) : 0.45

        // Two tilted orbital rings
        for (idx, tilt) in [0.55, -0.55].enumerated() {
            var orbitCtx = ctx
            orbitCtx.translateBy(x: center.x, y: center.y)
            orbitCtx.rotate(by: .radians(tilt + (idx == 0 ? orbitAngle * 0.35 : -orbitAngle * 0.28)))
            let rx = radius * 1.02
            let ry = radius * 0.44
            let ellipse = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
            let ringTint = idx == 0 ? tint.opacity(0.85) : Color(red: 0.54, green: 0.71, blue: 1.0).opacity(0.75)
            orbitCtx.stroke(ellipse, with: .color(ringTint), lineWidth: max(1.0, size * 0.075))

            if shouldAnimate {
                let satTheta = orbitAngle * (idx == 0 ? 1.8 : -1.5)
                let sx = cos(satTheta) * rx
                let sy = sin(satTheta) * ry
                let dotR = max(1.2, size * 0.085)
                orbitCtx.fill(
                    Path(ellipseIn: CGRect(x: sx - dotR, y: sy - dotR, width: dotR * 2, height: dotR * 2)),
                    with: .color(.white.opacity(0.95)))
            }
        }

        // Levitating central diamond prism
        let coreR = radius * 0.42
        let cy = center.y + bob
        var diamond = Path()
        diamond.move(to: CGPoint(x: center.x, y: cy - coreR))
        diamond.addLine(to: CGPoint(x: center.x + coreR * 0.78, y: cy))
        diamond.addLine(to: CGPoint(x: center.x, y: cy + coreR))
        diamond.addLine(to: CGPoint(x: center.x - coreR * 0.78, y: cy))
        diamond.closeSubpath()
        ctx.fill(diamond, with: .color(tint))
    }

    /// OpenAI Codex emerald interlocking 6-arc geometric knot.
    private func drawCodexKnot(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let spin = shouldAnimate ? t * speed * 0.75 : 0
        let strokeW = max(1.2, size * 0.095)
        let petalR = radius * 0.44
        let orbitR = radius * 0.42

        for i in 0..<6 {
            let theta = spin + Double(i) * (.pi / 3.0)
            let px = center.x + cos(theta) * orbitR
            let py = center.y + sin(theta) * orbitR
            let arc = Path { p in
                p.addArc(
                    center: CGPoint(x: px, y: py),
                    radius: petalR,
                    startAngle: .radians(theta - 0.6),
                    endAngle: .radians(theta + 1.85),
                    clockwise: false)
            }
            ctx.stroke(arc, with: .color(tint), style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
        }
        let dotR = radius * 0.16
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2)),
            with: .color(tint.opacity(0.9)))
    }

    /// Gemini four-point star with companion pulsing satellite star.
    private func drawGeminiSparkle(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let rot = shouldAnimate ? sin(t * speed * 1.4) * 0.25 : 0
        var starCtx = ctx
        starCtx.translateBy(x: center.x - radius * 0.08, y: center.y + radius * 0.06)
        starCtx.rotate(by: .radians(rot))
        starCtx.fill(fourPointStar(radius: radius * 0.85), with: .color(tint))

        let miniPulse = shouldAnimate ? (0.65 + 0.35 * abs(cos(t * speed * 2.1))) : 0.85
        var miniCtx = ctx
        miniCtx.translateBy(x: center.x + radius * 0.52, y: center.y - radius * 0.48)
        miniCtx.fill(fourPointStar(radius: radius * 0.36 * miniPulse), with: .color(tint.opacity(0.85)))
    }

    private func fourPointStar(radius r: CGFloat) -> Path {
        let q = r * 0.24
        var p = Path()
        p.move(to: CGPoint(x: 0, y: -r))
        p.addQuadCurve(to: CGPoint(x: r, y: 0), control: CGPoint(x: q, y: -q))
        p.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: q, y: q))
        p.addQuadCurve(to: CGPoint(x: -r, y: 0), control: CGPoint(x: -q, y: q))
        p.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: -q, y: -q))
        p.closeSubpath()
        return p
    }

    /// Cursor isometric cube + kinetic scan beam.
    private func drawCursorPrism(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let angle = shouldAnimate ? sin(t * speed * 1.2) * 0.22 : 0
        var c = ctx
        c.translateBy(x: center.x, y: center.y)
        c.rotate(by: .radians(angle))
        var hex = Path()
        for i in 0..<6 {
            let a = Double(i) * (.pi / 3.0) - .pi / 2.0
            let pt = CGPoint(x: cos(a) * radius * 0.92, y: sin(a) * radius * 0.92)
            if i == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
        }
        hex.closeSubpath()
        c.stroke(hex, with: .color(tint), lineWidth: max(1.2, size * 0.09))

        var arrow = Path()
        arrow.move(to: CGPoint(x: -radius * 0.28, y: -radius * 0.34))
        arrow.addLine(to: CGPoint(x: radius * 0.44, y: 0))
        arrow.addLine(to: CGPoint(x: -radius * 0.28, y: radius * 0.34))
        arrow.addLine(to: CGPoint(x: -radius * 0.08, y: 0))
        arrow.closeSubpath()
        c.fill(arrow, with: .color(tint))
    }

    /// Copilot rounded dual-lens visor with scanning eyes.
    private func drawCopilotVisor(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let visorRect = CGRect(
            x: center.x - radius,
            y: center.y - radius * 0.62,
            width: radius * 2,
            height: radius * 1.24)
        let visor = Path(roundedRect: visorRect, cornerRadius: radius * 0.55)
        ctx.stroke(visor, with: .color(tint), lineWidth: max(1.2, size * 0.095))

        let shift = shouldAnimate ? CGFloat(sin(t * speed * 1.9)) * radius * 0.16 : 0
        let eyeW = radius * 0.28
        let eyeH = radius * (phase == .toolUse ? 0.54 : 0.42)
        for sign in [-1.0, 1.0] {
            let ex = center.x + CGFloat(sign) * radius * 0.36 + shift - eyeW / 2
            let ey = center.y - eyeH / 2
            ctx.fill(
                Path(roundedRect: CGRect(x: ex, y: ey, width: eyeW, height: eyeH), cornerRadius: eyeW * 0.4),
                with: .color(tint))
        }
    }

    private func drawNeuralRing(
        ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, time t: Double, speed: Double, tint: Color
    ) {
        let spin = shouldAnimate ? t * speed * 1.4 : 0
        let arc = Path { p in
            p.addArc(
                center: center, radius: radius * 0.84,
                startAngle: .radians(spin), endAngle: .radians(spin + .pi * 1.45), clockwise: false)
        }
        ctx.stroke(arc, with: .color(tint), style: StrokeStyle(lineWidth: max(1.3, size * 0.1), lineCap: .round))
        let dotR = radius * 0.22
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2)),
            with: .color(tint))
    }

    // MARK: - Optional Pixel Mascot Style (Burnrate "Bit" / "Clawd" inspired)

    private func pixelMascotCanvas(time t: Double) -> some View {
        Canvas { ctx, canvasSize in
            let grid = 8
            let cell = min(canvasSize.width, canvasSize.height) / CGFloat(grid)
            let frame = shouldAnimate ? Int(t * (phase == .toolUse ? 6.0 : 3.2)) % 2 : 0
            let bobY: CGFloat = shouldAnimate && frame == 1 ? -cell * 0.35 : 0
            let tint = primaryColor

            // 8x8 pixel silhouette (1 = body, 2 = eye/accent)
            let rows: [[Int]] =
                frame == 0
                ? [
                    [0, 0, 1, 0, 0, 1, 0, 0],
                    [0, 1, 1, 1, 1, 1, 1, 0],
                    [1, 1, 2, 1, 1, 2, 1, 1],
                    [1, 1, 1, 1, 1, 1, 1, 1],
                    [0, 1, 1, 1, 1, 1, 1, 0],
                    [0, 1, 0, 1, 1, 0, 1, 0],
                    [0, 1, 0, 0, 0, 0, 1, 0],
                    [0, 0, 0, 0, 0, 0, 0, 0],
                ]
                : [
                    [0, 1, 0, 0, 0, 0, 1, 0],
                    [0, 1, 1, 1, 1, 1, 1, 0],
                    [1, 1, 2, 1, 1, 2, 1, 1],
                    [1, 1, 1, 1, 1, 1, 1, 1],
                    [0, 1, 1, 1, 1, 1, 1, 0],
                    [0, 0, 1, 0, 0, 1, 0, 0],
                    [0, 0, 1, 0, 0, 1, 0, 0],
                    [0, 0, 0, 0, 0, 0, 0, 0],
                ]

            for r in 0..<grid {
                for c in 0..<grid {
                    let val = rows[r][c]
                    guard val != 0 else { continue }
                    let rect = CGRect(
                        x: CGFloat(c) * cell,
                        y: CGFloat(r) * cell + bobY,
                        width: cell * 0.96,
                        height: cell * 0.96)
                    let pixelColor: Color = val == 2 ? Color.black.opacity(0.88) : tint
                    ctx.fill(Path(rect), with: .color(pixelColor))
                }
            }
        }
    }
}

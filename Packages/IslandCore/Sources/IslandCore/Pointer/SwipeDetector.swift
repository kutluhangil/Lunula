import Foundation

#if canImport(CoreGraphics)
    import CoreGraphics
#endif

public enum ScrollPhase: Sendable { case began, changed, ended, none }
public enum SwipeDirection: Equatable, Sendable { case up, down, left, right }

/// Two-finger swipe recognizer (vertical & horizontal): at most one swipe per gesture, momentum ignored.
public struct SwipeDetector: Sendable {
    private let threshold: CGFloat
    private var accumulatedX: CGFloat = 0
    private var accumulatedY: CGFloat = 0
    private var fired = false

    public init(threshold: CGFloat = 24) {
        self.threshold = threshold
    }

    /// Vertical-only convenience wrapper preserving existing call sites.
    public mutating func feed(deltaY: CGFloat, phase: ScrollPhase, isMomentum: Bool, inverted: Bool) -> SwipeDirection?
    {
        feed(deltaX: 0, deltaY: deltaY, phase: phase, isMomentum: isMomentum, inverted: inverted)
    }

    /// "Fingers down" is `.down`, "fingers left" is `.left`; `inverted` (natural scrolling) flips raw delta signs.
    public mutating func feed(
        deltaX: CGFloat,
        deltaY: CGFloat,
        phase: ScrollPhase,
        isMomentum: Bool,
        inverted: Bool
    ) -> SwipeDirection? {
        guard !isMomentum else { return nil }
        switch phase {
        case .ended:
            accumulatedX = 0
            accumulatedY = 0
            fired = false
            return nil
        case .began:
            accumulatedX = 0
            accumulatedY = 0
            fired = false
        case .changed, .none:
            break
        }
        guard !fired else { return nil }
        // With natural scrolling (`inverted == true`), fingers moving left produce `scrollingDeltaX < 0`
        // and fingers moving down produce `scrollingDeltaY > 0`.
        accumulatedX += inverted ? deltaX : -deltaX
        accumulatedY += inverted ? deltaY : -deltaY

        if abs(accumulatedX) > abs(accumulatedY) {
            if accumulatedX >= threshold {
                fired = true
                return .right
            }
            if accumulatedX <= -threshold {
                fired = true
                return .left
            }
        } else {
            if accumulatedY >= threshold {
                fired = true
                return .down
            }
            if accumulatedY <= -threshold {
                fired = true
                return .up
            }
        }
        return nil
    }
}

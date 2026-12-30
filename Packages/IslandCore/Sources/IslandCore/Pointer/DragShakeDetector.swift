import Foundation

/// Controls when the floating edge drop basket ("Pocket") appears during a file drag.
public enum FloatingBasketTrigger: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case always
    case shake
    case off

    public var id: String { rawValue }
}

/// Pure-Foundation shake-while-dragging detector (Linux-testable, zero polling).
/// Detects rapid pointer direction reversals during an active file drag and latches open until mouse-up.
public struct DragShakeDetector: Sendable {
    public let minSegmentDistance: Double
    public let windowSeconds: TimeInterval
    public let requiredReversals: Int

    private var anchorX: Double?
    private var lastX: Double?
    private var lastDirection: Int = 0
    private var reversalTimes: [TimeInterval] = []
    public private(set) var isTriggered = false

    public init(
        minSegmentDistance: Double = 22,
        windowSeconds: TimeInterval = 0.55,
        requiredReversals: Int = 3
    ) {
        self.minSegmentDistance = max(4, minSegmentDistance)
        self.windowSeconds = max(0.15, windowSeconds)
        self.requiredReversals = max(2, requiredReversals)
    }

    public mutating func reset() {
        anchorX = nil
        lastX = nil
        lastDirection = 0
        reversalTimes.removeAll(keepingCapacity: true)
        isTriggered = false
    }

    /// Feeds a drag sample and returns `true` once the shake gesture has triggered in this drag session.
    @discardableResult
    public mutating func feed(x: Double, y: Double, timestamp: TimeInterval) -> Bool {
        _ = y
        if isTriggered { return true }
        guard x.isFinite, timestamp.isFinite else { return false }

        guard let prevX = lastX, let currentAnchor = anchorX else {
            anchorX = x
            lastX = x
            return false
        }

        let step = x - prevX
        lastX = x
        if abs(step) < 0.5 { return false }

        let instantDir = step > 0 ? 1 : -1
        if lastDirection == 0 {
            if abs(x - currentAnchor) >= minSegmentDistance {
                lastDirection = (x - currentAnchor) > 0 ? 1 : -1
                anchorX = x
            }
            return false
        }

        if instantDir == lastDirection {
            // Extend the extremum in the current direction.
            if (lastDirection > 0 && x > currentAnchor) || (lastDirection < 0 && x < currentAnchor) {
                anchorX = x
            }
            return false
        }

        // Moving opposite to `lastDirection`: count a reversal once travel from extremum reaches threshold.
        if abs(x - currentAnchor) >= minSegmentDistance {
            lastDirection = instantDir
            anchorX = x
            reversalTimes.append(timestamp)
            let cutoff = timestamp - windowSeconds
            reversalTimes.removeAll { $0 < cutoff }
            if reversalTimes.count >= requiredReversals {
                isTriggered = true
                return true
            }
        }
        return false
    }
}

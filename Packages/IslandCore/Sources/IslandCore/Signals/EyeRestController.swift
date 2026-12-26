import Foundation
import Observation

/// Zero-polling 20-20-20 eye-rest scheduler built on `IslandTime`.
/// Every 20 minutes of active use it emits a gentle 20-second look-away cue, then schedules the next cycle.
@MainActor @Observable public final class EyeRestController {
    public static let defaultIntervalSeconds: TimeInterval = 20 * 60
    public static let defaultBreakDurationSeconds: TimeInterval = 20

    @ObservationIgnored private let time: IslandTime
    @ObservationIgnored private var scheduledToken: ScheduledToken?
    @ObservationIgnored public var onCue: (@MainActor () -> Void)?

    public var intervalSeconds: TimeInterval
    public private(set) var isRunning = false
    public private(set) var cuesTriggered = 0
    public private(set) var nextCueAt: Date?

    public init(time: IslandTime, intervalSeconds: TimeInterval = EyeRestController.defaultIntervalSeconds) {
        self.time = time
        self.intervalSeconds = max(1, intervalSeconds)
    }

    public func start() {
        guard !isRunning else { return }
        isRunning = true
        scheduleNext(after: intervalSeconds)
    }

    public func stop() {
        scheduledToken?.cancel()
        scheduledToken = nil
        isRunning = false
        nextCueAt = nil
    }

    /// Postpones the next cue by `minutes` without stopping the cycle.
    public func snooze(minutes: Double = 5) {
        guard isRunning else { return }
        scheduleNext(after: max(1, minutes * 60))
    }

    private func scheduleNext(after delay: TimeInterval) {
        scheduledToken?.cancel()
        let clamped = max(1, delay)
        nextCueAt = time.now.addingTimeInterval(clamped)
        scheduledToken = time.schedule(after: clamped) { [weak self] in
            guard let self, self.isRunning else { return }
            self.cuesTriggered += 1
            self.onCue?()
            if self.isRunning {
                self.scheduleNext(after: self.intervalSeconds)
            }
        }
    }
}

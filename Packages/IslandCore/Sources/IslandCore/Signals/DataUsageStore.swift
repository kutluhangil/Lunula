import Foundation
import Observation

public struct DailyDataUsage: Identifiable, Codable, Equatable, Sendable {
    public var id: String { dayKey }
    public var dayKey: String
    public var rxBytes: UInt64
    public var txBytes: UInt64

    public init(dayKey: String, rxBytes: UInt64 = 0, txBytes: UInt64 = 0) {
        self.dayKey = dayKey
        self.rxBytes = rxBytes
        self.txBytes = txBytes
    }

    public var totalBytes: UInt64 {
        rxBytes &+ txBytes
    }
}

/// Persists daily cumulative Rx/Tx network byte totals across interface samples (zero background polling).
@MainActor @Observable public final class DataUsageStore {
    private static let storageKey = "lunula.network.dailyUsage.v1"
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var lastRawSample: (rx: UInt64, tx: UInt64)?

    public private(set) var days: [DailyDataUsage]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
            let decoded = try? JSONDecoder().decode([DailyDataUsage].self, from: data)
        {
            days = decoded
        } else {
            days = []
        }
    }

    @discardableResult
    public func recordSample(rxBytes: UInt64, txBytes: UInt64, at now: Date) -> DailyDataUsage {
        let key = Self.dayKey(for: now)
        let deltaRx: UInt64
        let deltaTx: UInt64
        if let prev = lastRawSample {
            deltaRx = rxBytes >= prev.rx ? rxBytes - prev.rx : 0
            deltaTx = txBytes >= prev.tx ? txBytes - prev.tx : 0
        } else {
            deltaRx = 0
            deltaTx = 0
        }
        lastRawSample = (rxBytes, txBytes)

        if let idx = days.firstIndex(where: { $0.dayKey == key }) {
            days[idx].rxBytes &+= deltaRx
            days[idx].txBytes &+= deltaTx
            persist()
            return days[idx]
        } else {
            let entry = DailyDataUsage(dayKey: key, rxBytes: deltaRx, txBytes: deltaTx)
            days.append(entry)
            if days.count > 30 {
                days.removeFirst(days.count - 30)
            }
            persist()
            return entry
        }
    }

    public func today(at now: Date) -> DailyDataUsage {
        let key = Self.dayKey(for: now)
        return days.first(where: { $0.dayKey == key }) ?? DailyDataUsage(dayKey: key)
    }

    public nonisolated static func formatBytes(_ bytes: UInt64) -> String {
        let mb = Double(bytes) / 1_048_576.0
        if mb < 1.0 {
            let kb = Double(bytes) / 1024.0
            return String(format: "%.0f KB", kb)
        }
        if mb < 1024.0 {
            return String(format: "%.1f MB", mb)
        }
        return String(format: "%.2f GB", mb / 1024.0)
    }

    public nonisolated static func dayKey(for date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(days) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}

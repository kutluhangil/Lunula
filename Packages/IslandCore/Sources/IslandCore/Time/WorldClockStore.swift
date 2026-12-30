import Foundation
import Observation

public struct WorldClockCity: Identifiable, Codable, Equatable, Sendable {
    public var id: String { timeZoneID }
    public var name: String
    public var timeZoneID: String

    public init(name: String, timeZoneID: String) {
        self.name = name
        self.timeZoneID = timeZoneID
    }

    public static let presets: [WorldClockCity] = [
        WorldClockCity(name: "İstanbul", timeZoneID: "Europe/Istanbul"),
        WorldClockCity(name: "San Francisco", timeZoneID: "America/Los_Angeles"),
        WorldClockCity(name: "New York", timeZoneID: "America/New_York"),
        WorldClockCity(name: "London", timeZoneID: "Europe/London"),
        WorldClockCity(name: "Berlin", timeZoneID: "Europe/Berlin"),
        WorldClockCity(name: "Tokyo", timeZoneID: "Asia/Tokyo"),
        WorldClockCity(name: "Singapore", timeZoneID: "Asia/Singapore"),
        WorldClockCity(name: "Sydney", timeZoneID: "Australia/Sydney"),
    ]

    public static let defaultPinned: [WorldClockCity] = [
        WorldClockCity(name: "San Francisco", timeZoneID: "America/Los_Angeles"),
        WorldClockCity(name: "London", timeZoneID: "Europe/London"),
        WorldClockCity(name: "Tokyo", timeZoneID: "Asia/Tokyo"),
    ]
}

public struct WorldClockReading: Identifiable, Equatable, Sendable {
    public var id: String { city.id }
    public var city: WorldClockCity
    public var timeText: String
    public var offsetText: String
    public var isDaytime: Bool

    public init(city: WorldClockCity, timeText: String, offsetText: String, isDaytime: Bool) {
        self.city = city
        self.timeText = timeText
        self.offsetText = offsetText
        self.isDaytime = isDaytime
    }
}

/// Pure-Foundation pinned team World Clock store persisted in UserDefaults (zero background polling).
@MainActor @Observable public final class WorldClockStore {
    private static let storageKey = "lunula.worldClock.cities.v1"
    @ObservationIgnored private let defaults: UserDefaults

    public private(set) var cities: [WorldClockCity]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
            let decoded = try? JSONDecoder().decode([WorldClockCity].self, from: data),
            !decoded.isEmpty
        {
            cities = decoded
        } else {
            cities = WorldClockCity.defaultPinned
        }
    }

    public func toggle(_ city: WorldClockCity) {
        if let idx = cities.firstIndex(where: { $0.timeZoneID == city.timeZoneID }) {
            guard cities.count > 1 else { return }
            cities.remove(at: idx)
        } else {
            cities.append(city)
        }
        persist()
    }

    public func readings(at now: Date, localTimeZone: TimeZone = .current) -> [WorldClockReading] {
        cities.compactMap { city in
            Self.reading(for: city, at: now, localTimeZone: localTimeZone)
        }
    }

    public nonisolated static func reading(
        for city: WorldClockCity, at now: Date, localTimeZone: TimeZone = .current
    ) -> WorldClockReading? {
        guard let tz = TimeZone(identifier: city.timeZoneID) else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let comps = cal.dateComponents([.hour, .minute], from: now)
        let hour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let timeText = String(format: "%02d:%02d", hour, minute)
        let isDaytime = hour >= 7 && hour < 19

        let deltaSeconds = tz.secondsFromGMT(for: now) - localTimeZone.secondsFromGMT(for: now)
        let deltaHours = Double(deltaSeconds) / 3600.0
        let offsetText: String
        if deltaSeconds == 0 {
            offsetText = "±0h"
        } else if deltaHours.rounded() == deltaHours {
            let h = Int(deltaHours)
            offsetText = h > 0 ? "+\(h)h" : "\(h)h"
        } else {
            offsetText = String(format: "%+.1fh", deltaHours)
        }
        return WorldClockReading(city: city, timeText: timeText, offsetText: offsetText, isDaytime: isDaytime)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(cities) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}

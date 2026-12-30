import CoreWLAN
import Darwin
import Foundation
import IOKit
import IOKit.ps
import IslandCore
import Observation

public struct BatteryHealthSnapshot: Equatable, Sendable {
    public var cycleCount: Int
    public var maxCapacityPercent: Int
    public var isCharging: Bool

    public init(cycleCount: Int, maxCapacityPercent: Int, isCharging: Bool) {
        self.cycleCount = max(0, cycleCount)
        self.maxCapacityPercent = min(max(maxCapacityPercent, 0), 100)
        self.isCharging = isCharging
    }
}

public struct WiFiSignalSnapshot: Equatable, Sendable {
    public var rssiDBm: Int
    public var transmitRateMbps: Double
    public var bandLabel: String

    public init(rssiDBm: Int, transmitRateMbps: Double, bandLabel: String) {
        self.rssiDBm = rssiDBm
        self.transmitRateMbps = max(0, transmitRateMbps)
        self.bandLabel = bandLabel
    }

    public var summaryText: String {
        let rate = Int(transmitRateMbps.rounded())
        if rate > 0 {
            return "\(rssiDBm) dBm · \(bandLabel) · \(rate) Mbps"
        }
        return "\(rssiDBm) dBm · \(bandLabel)"
    }
}

public struct WirelessDeviceBattery: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var level: Int
    public var leftLevel: Int?
    public var rightLevel: Int?
    public var caseLevel: Int?

    public init(
        id: String,
        name: String,
        level: Int,
        leftLevel: Int? = nil,
        rightLevel: Int? = nil,
        caseLevel: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.level = level
        self.leftLevel = leftLevel
        self.rightLevel = rightLevel
        self.caseLevel = caseLevel
    }

    public var splitSummary: String? {
        AudioDeviceAlertRules.formatSplitBattery(left: leftLevel, right: rightLevel, caseLevel: caseLevel)
    }
}

public struct SystemStatsSnapshot: Equatable, Sendable {
    public var cpuPercent: Int
    public var memoryPercent: Int
    public var memoryUsedGB: Double
    public var memoryTotalGB: Double
    public var wirelessBatteries: [WirelessDeviceBattery]
    public var downloadBytesPerSec: Double
    public var uploadBytesPerSec: Double
    public var diskFreeGB: Double
    public var diskTotalGB: Double
    public var diskUsedPercent: Int
    public var batteryHealth: BatteryHealthSnapshot?
    public var wifiSignal: WiFiSignalSnapshot?
    public var todayDataTotalText: String

    public init(
        cpuPercent: Int, memoryPercent: Int, memoryUsedGB: Double, memoryTotalGB: Double,
        wirelessBatteries: [WirelessDeviceBattery],
        downloadBytesPerSec: Double = 0,
        uploadBytesPerSec: Double = 0,
        diskFreeGB: Double = 0,
        diskTotalGB: Double = 0,
        diskUsedPercent: Int = 0,
        batteryHealth: BatteryHealthSnapshot? = nil,
        wifiSignal: WiFiSignalSnapshot? = nil,
        todayDataTotalText: String = "0 KB"
    ) {
        self.cpuPercent = cpuPercent
        self.memoryPercent = memoryPercent
        self.memoryUsedGB = memoryUsedGB
        self.memoryTotalGB = memoryTotalGB
        self.wirelessBatteries = wirelessBatteries
        self.downloadBytesPerSec = downloadBytesPerSec
        self.uploadBytesPerSec = uploadBytesPerSec
        self.diskFreeGB = diskFreeGB
        self.diskTotalGB = diskTotalGB
        self.diskUsedPercent = diskUsedPercent
        self.batteryHealth = batteryHealth
        self.wifiSignal = wifiSignal
        self.todayDataTotalText = todayDataTotalText
    }
}

/// On-demand Mach CPU/Memory telemetry, Darwin network throughput, and IOKit wireless battery reader (zero background polling).
@MainActor @Observable public final class SystemStatsService {
    @ObservationIgnored private var previousTicks: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?
    @ObservationIgnored private var previousNetSample: (timestamp: TimeInterval, rxBytes: UInt64, txBytes: UInt64)?
    @ObservationIgnored private let dataUsageStore: DataUsageStore
    @ObservationIgnored private var lastAsyncRefreshUptime: TimeInterval = 0
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    public private(set) var snapshot = SystemStatsSnapshot(
        cpuPercent: 0, memoryPercent: 0, memoryUsedGB: 0, memoryTotalGB: 0, wirelessBatteries: [])

    public init(dataUsageStore: DataUsageStore = DataUsageStore()) {
        self.dataUsageStore = dataUsageStore
    }

    /// Runs IOKit, CoreWLAN, disk, and network probes off the main thread (throttled) and updates `snapshot` only on change.
    public func refreshAsync(minInterval: TimeInterval = 2.0) {
        let now = ProcessInfo.processInfo.systemUptime
        if refreshTask != nil { return }
        if lastAsyncRefreshUptime > 0, (now - lastAsyncRefreshUptime) < minInterval { return }
        lastAsyncRefreshUptime = now
        let prevTicks = previousTicks
        refreshTask = Task.detached(priority: .utility) { [weak self] in
            let cpuResult = Self.readCPUPercent(previous: prevTicks)
            let mem = Self.readMemory()
            let devices = Self.readWirelessBatteries()
            let counters = Self.readNetworkCounters()
            let disk = Self.readDiskCapacity()
            let health = Self.readBatteryHealth()
            let wifi = Self.readWiFiSignal()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.refreshTask = nil
                self.previousTicks = cpuResult.ticks
                let net = self.readNetworkRates(current: counters)
                let todayUsage = self.dataUsageStore.recordSample(
                    rxBytes: counters.rxBytes, txBytes: counters.txBytes, at: Date())
                let next = SystemStatsSnapshot(
                    cpuPercent: cpuResult.percent,
                    memoryPercent: mem.percent,
                    memoryUsedGB: mem.usedGB,
                    memoryTotalGB: mem.totalGB,
                    wirelessBatteries: devices,
                    downloadBytesPerSec: net.download,
                    uploadBytesPerSec: net.upload,
                    diskFreeGB: disk.freeGB,
                    diskTotalGB: disk.totalGB,
                    diskUsedPercent: disk.usedPercent,
                    batteryHealth: health,
                    wifiSignal: wifi,
                    todayDataTotalText: DataUsageStore.formatBytes(todayUsage.totalBytes))
                if next != self.snapshot {
                    self.snapshot = next
                }
            }
        }
    }

    @discardableResult
    public func refresh() -> SystemStatsSnapshot {
        let cpuResult = Self.readCPUPercent(previous: previousTicks)
        previousTicks = cpuResult.ticks
        let mem = Self.readMemory()
        let devices = Self.readWirelessBatteries()
        let counters = Self.readNetworkCounters()
        let net = readNetworkRates(current: counters)
        let todayUsage = dataUsageStore.recordSample(
            rxBytes: counters.rxBytes, txBytes: counters.txBytes, at: Date())
        let disk = Self.readDiskCapacity()
        let health = Self.readBatteryHealth()
        let wifi = Self.readWiFiSignal()
        let next = SystemStatsSnapshot(
            cpuPercent: cpuResult.percent,
            memoryPercent: mem.percent,
            memoryUsedGB: mem.usedGB,
            memoryTotalGB: mem.totalGB,
            wirelessBatteries: devices,
            downloadBytesPerSec: net.download,
            uploadBytesPerSec: net.upload,
            diskFreeGB: disk.freeGB,
            diskTotalGB: disk.totalGB,
            diskUsedPercent: disk.usedPercent,
            batteryHealth: health,
            wifiSignal: wifi,
            todayDataTotalText: DataUsageStore.formatBytes(todayUsage.totalBytes))
        if next != snapshot {
            snapshot = next
        }
        return next
    }

    nonisolated public static func readDiskCapacity() -> (freeGB: Double, totalGB: Double, usedPercent: Int) {
        let root = URL(fileURLWithPath: "/")
        guard
            let values = try? root.resourceValues(forKeys: [
                .volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey,
            ]),
            let totalBytes = values.volumeTotalCapacity, totalBytes > 0
        else { return (0, 0, 0) }
        let freeBytes = max(Int64(0), values.volumeAvailableCapacityForImportantUsage ?? 0)
        let gb = 1_000_000_000.0
        let totalGB = Double(totalBytes) / gb
        let freeGB = Double(freeBytes) / gb
        let usedFraction = max(0, min(1, 1.0 - (Double(freeBytes) / Double(totalBytes))))
        return (freeGB, totalGB, Int((usedFraction * 100).rounded()))
    }

    private func readNetworkRates(current: (rxBytes: UInt64, txBytes: UInt64)) -> (download: Double, upload: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        guard let prev = previousNetSample else {
            previousNetSample = (now, current.rxBytes, current.txBytes)
            return (0, 0)
        }
        let dt = now - prev.timestamp
        guard dt >= 0.2 else {
            return (snapshot.downloadBytesPerSec, snapshot.uploadBytesPerSec)
        }
        previousNetSample = (now, current.rxBytes, current.txBytes)
        let down = current.rxBytes >= prev.rxBytes ? Double(current.rxBytes - prev.rxBytes) / dt : 0
        let up = current.txBytes >= prev.txBytes ? Double(current.txBytes - prev.txBytes) / dt : 0
        return (down, up)
    }

    nonisolated public static func readNetworkCounters() -> (rxBytes: UInt64, txBytes: UInt64) {
        var firstAddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&firstAddr) == 0, let first = firstAddr else { return (0, 0) }
        defer { freeifaddrs(first) }

        var rxTotal: UInt64 = 0
        var txTotal: UInt64 = 0
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let ptr = cursor {
            let ifa = ptr.pointee
            cursor = ifa.ifa_next
            guard let addr = ifa.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK) else { continue }
            if (Int32(ifa.ifa_flags) & IFF_LOOPBACK) != 0 { continue }
            guard let namePtr = ifa.ifa_name else { continue }
            let name = String(cString: namePtr)
            guard name.hasPrefix("en") || name.hasPrefix("pdp_ip") else { continue }
            guard let rawData = ifa.ifa_data else { continue }
            let data = rawData.assumingMemoryBound(to: if_data.self).pointee
            rxTotal &+= UInt64(data.ifi_ibytes)
            txTotal &+= UInt64(data.ifi_obytes)
        }
        return (rxTotal, txTotal)
    }

    nonisolated public static func formatRate(_ bytesPerSec: Double) -> String {
        guard bytesPerSec.isFinite, bytesPerSec >= 1024 else { return "0 KB/s" }
        if bytesPerSec < 1_048_576 {
            let kb = Int((bytesPerSec / 1024).rounded())
            return "\(kb) KB/s"
        }
        return String(format: "%.1f MB/s", bytesPerSec / 1_048_576)
    }

    private nonisolated static func readCPUPercent(
        previous: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?
    ) -> (percent: Int, ticks: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?) {
        var load = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &load) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return (0, previous) }
        let current = (
            user: UInt64(load.cpu_ticks.0),
            system: UInt64(load.cpu_ticks.1),
            idle: UInt64(load.cpu_ticks.2),
            nice: UInt64(load.cpu_ticks.3)
        )
        guard let prev = previous else { return (0, current) }
        let userDiff = current.user - prev.user
        let sysDiff = current.system - prev.system
        let idleDiff = current.idle - prev.idle
        let niceDiff = current.nice - prev.nice
        let total = userDiff + sysDiff + idleDiff + niceDiff
        guard total > 0 else { return (0, current) }
        let pct = Int(((Double(userDiff + sysDiff + niceDiff) / Double(total)) * 100).rounded())
        return (pct, current)
    }

    private nonisolated static func readMemory() -> (percent: Int, usedGB: Double, totalGB: Double) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / (1024 * 1024 * 1024)
        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let status = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard status == KERN_SUCCESS, totalBytes > 0 else { return (0, 0, totalGB) }
        var pageSize: vm_size_t = 4096
        host_page_size(mach_host_self(), &pageSize)
        let usedPages =
            UInt64(vmStats.active_count) + UInt64(vmStats.wire_count) + UInt64(vmStats.compressor_page_count)
        let usedBytes = Double(usedPages) * Double(pageSize)
        let usedGB = usedBytes / (1024 * 1024 * 1024)
        let percent = min(max(Int(((usedBytes / totalBytes) * 100).rounded()), 0), 100)
        return (percent, usedGB, totalGB)
    }

    nonisolated public static func readWirelessBatteries() -> [WirelessDeviceBattery] {
        var found: [WirelessDeviceBattery] = []
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let list = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]
        for source in list {
            guard
                let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                desc[kIOPSTypeKey] as? String != kIOPSInternalBatteryType,
                let name = desc[kIOPSNameKey] as? String,
                let capacity = desc[kIOPSCurrentCapacityKey] as? Int
            else { continue }
            found.append(WirelessDeviceBattery(id: name, name: name, level: min(max(capacity, 0), 100)))
        }
        var iterator: io_iterator_t = 0
        if IOServiceGetMatchingServices(
            kIOMainPortDefault, IOServiceMatching("AppleDeviceManagementHIDEventService"), &iterator) == KERN_SUCCESS
        {
            defer { IOObjectRelease(iterator) }
            while case let service = IOIteratorNext(iterator), service != 0 {
                defer { IOObjectRelease(service) }
                let product =
                    IORegistryEntryCreateCFProperty(service, "Product" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? String
                let percent =
                    IORegistryEntryCreateCFProperty(service, "BatteryPercent" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? Int
                let left =
                    IORegistryEntryCreateCFProperty(service, "BatteryPercentLeft" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? Int
                let right =
                    IORegistryEntryCreateCFProperty(service, "BatteryPercentRight" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? Int
                let casePct =
                    IORegistryEntryCreateCFProperty(service, "BatteryPercentCase" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? Int
                let resolvedLevel = percent ?? [left, right].compactMap { $0 }.min() ?? casePct
                if let product, let resolvedLevel, !found.contains(where: { $0.name == product }) {
                    found.append(
                        WirelessDeviceBattery(
                            id: product,
                            name: product,
                            level: min(max(resolvedLevel, 0), 100),
                            leftLevel: left.map { min(max($0, 0), 100) },
                            rightLevel: right.map { min(max($0, 0), 100) },
                            caseLevel: casePct.map { min(max($0, 0), 100) }))
                }
            }
        }
        return found
    }

    /// Reads read-only MacBook battery cycle count and health percentage via public IOKit (`AppleSmartBattery`).
    /// Returns `nil` on desktop Macs without an internal battery.
    nonisolated public static func readBatteryHealth() -> BatteryHealthSnapshot? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let cycles =
            IORegistryEntryCreateCFProperty(service, "CycleCount" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Int
        let design =
            IORegistryEntryCreateCFProperty(service, "DesignCapacity" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Int
        let rawMax =
            (IORegistryEntryCreateCFProperty(service, "AppleRawMaxCapacity" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Int)
            ?? (IORegistryEntryCreateCFProperty(service, "MaxCapacity" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Int)
        let isCharging =
            (IORegistryEntryCreateCFProperty(service, "IsCharging" as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Bool) ?? false
        guard let cycles, let design, design > 0, let rawMax, rawMax > 0 else { return nil }
        let pct = min(max(Int((Double(rawMax) / Double(design) * 100.0).rounded()), 1), 100)
        return BatteryHealthSnapshot(cycleCount: cycles, maxCapacityPercent: pct, isCharging: isCharging)
    }

    /// Reads on-demand Wi-Fi RSSI, channel band, and link rate via public `CoreWLAN` (zero background polling).
    nonisolated public static func readWiFiSignal() -> WiFiSignalSnapshot? {
        guard let iface = CWWiFiClient.shared().interface(), iface.powerOn() else { return nil }
        let rssi = iface.rssiValue()
        guard rssi != 0 else { return nil }
        let rate = iface.transmitRate()
        let bandLabel: String =
            switch iface.wlanChannel()?.channelBand {
            case .band2GHz: "2.4 GHz"
            case .band5GHz: "5 GHz"
            case .band6GHz: "6 GHz"
            default: "Wi-Fi"
            }
        return WiFiSignalSnapshot(rssiDBm: rssi, transmitRateMbps: rate, bandLabel: bandLabel)
    }
}

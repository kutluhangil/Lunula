import Darwin
import Foundation
import IOKit
import IOKit.ps
import IslandCore
import Observation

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

    public init(
        cpuPercent: Int, memoryPercent: Int, memoryUsedGB: Double, memoryTotalGB: Double,
        wirelessBatteries: [WirelessDeviceBattery],
        downloadBytesPerSec: Double = 0,
        uploadBytesPerSec: Double = 0,
        diskFreeGB: Double = 0,
        diskTotalGB: Double = 0,
        diskUsedPercent: Int = 0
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
    }
}

/// On-demand Mach CPU/Memory telemetry, Darwin network throughput, and IOKit wireless battery reader (zero background polling).
@MainActor @Observable public final class SystemStatsService {
    @ObservationIgnored private var previousTicks: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?
    @ObservationIgnored private var previousNetSample: (timestamp: TimeInterval, rxBytes: UInt64, txBytes: UInt64)?

    public private(set) var snapshot = SystemStatsSnapshot(
        cpuPercent: 0, memoryPercent: 0, memoryUsedGB: 0, memoryTotalGB: 0, wirelessBatteries: [])

    public init() {}

    @discardableResult
    public func refresh() -> SystemStatsSnapshot {
        let cpu = readCPUPercent()
        let mem = Self.readMemory()
        let devices = Self.readWirelessBatteries()
        let net = readNetworkRates()
        let disk = Self.readDiskCapacity()
        let next = SystemStatsSnapshot(
            cpuPercent: cpu,
            memoryPercent: mem.percent,
            memoryUsedGB: mem.usedGB,
            memoryTotalGB: mem.totalGB,
            wirelessBatteries: devices,
            downloadBytesPerSec: net.download,
            uploadBytesPerSec: net.upload,
            diskFreeGB: disk.freeGB,
            diskTotalGB: disk.totalGB,
            diskUsedPercent: disk.usedPercent)
        snapshot = next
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

    private func readNetworkRates() -> (download: Double, upload: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        let current = Self.readNetworkCounters()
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

    private func readCPUPercent() -> Int {
        var load = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &load) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let current = (
            user: UInt64(load.cpu_ticks.0),
            system: UInt64(load.cpu_ticks.1),
            idle: UInt64(load.cpu_ticks.2),
            nice: UInt64(load.cpu_ticks.3)
        )
        defer { previousTicks = current }
        guard let prev = previousTicks else { return 0 }
        let userDiff = current.user - prev.user
        let sysDiff = current.system - prev.system
        let idleDiff = current.idle - prev.idle
        let niceDiff = current.nice - prev.nice
        let total = userDiff + sysDiff + idleDiff + niceDiff
        guard total > 0 else { return 0 }
        return Int(((Double(userDiff + sysDiff + niceDiff) / Double(total)) * 100).rounded())
    }

    private static func readMemory() -> (percent: Int, usedGB: Double, totalGB: Double) {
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

    public static func readWirelessBatteries() -> [WirelessDeviceBattery] {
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
}

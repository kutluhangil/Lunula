import Foundation
import Testing

@testable import IslandServices

@Suite @MainActor struct SystemStatsV3Tests {
    @Test func refreshPopulatesDiskCapacity() {
        let service = SystemStatsService()
        let snap = service.refresh()
        #expect(snap.diskTotalGB > 0)
        #expect(snap.diskFreeGB >= 0)
        #expect((0...100).contains(snap.diskUsedPercent))
    }
}

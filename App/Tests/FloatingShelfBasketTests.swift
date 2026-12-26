import CoreGraphics
import IslandCore
import IslandCoreTestSupport
import Testing

@testable import Lunula

@Suite struct FloatingShelfBasketTests {
    @Test func hitTestsAllFiveDropRecipePocketsAccurately() {
        let size = FloatingShelfBasketController.panelSize
        #expect(FloatingShelfBasketController.zone(forLocalPoint: CGPoint(x: 98, y: 140), in: size) == .shelf)
        #expect(FloatingShelfBasketController.zone(forLocalPoint: CGPoint(x: 40, y: 58), in: size) == .airDrop)
        #expect(
            FloatingShelfBasketController.zone(forLocalPoint: CGPoint(x: 150, y: 58), in: size) == .removeBackground)
        #expect(FloatingShelfBasketController.zone(forLocalPoint: CGPoint(x: 40, y: 20), in: size) == .compress)
        #expect(FloatingShelfBasketController.zone(forLocalPoint: CGPoint(x: 150, y: 20), in: size) == .ocr)
    }

    @Test @MainActor func targetFrameSnapsToNearestHorizontalEdge() {
        let screen = ScreenDescriptor.mbp14
        let left = FloatingShelfBasketController.targetFrame(
            mouse: CGPoint(x: screen.frame.minX + 100, y: screen.frame.midY), screen: screen)
        let right = FloatingShelfBasketController.targetFrame(
            mouse: CGPoint(x: screen.frame.maxX - 100, y: screen.frame.midY), screen: screen)
        #expect(left.minX < screen.frame.midX)
        #expect(right.maxX > screen.frame.midX)
        #expect(left.size == FloatingShelfBasketController.panelSize)
    }
}

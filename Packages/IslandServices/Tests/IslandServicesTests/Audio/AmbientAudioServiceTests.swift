import IslandCore
import Testing

@testable import IslandServices

@Suite @MainActor struct AmbientAudioServiceTests {
    @Test func initialStateIsIdleAndVolumeClampsSafely() {
        let service = AmbientAudioService()
        #expect(service.isPlaying == false)
        #expect(service.activeMode == .off)

        service.volume = 5.0
        #expect(service.volume <= 0.85)
        service.volume = -1.0
        #expect(service.volume >= 0.05)

        service.setMode(.off)
        service.stop()
        #expect(service.isPlaying == false)
        #expect(service.activeMode == .off)
    }
}

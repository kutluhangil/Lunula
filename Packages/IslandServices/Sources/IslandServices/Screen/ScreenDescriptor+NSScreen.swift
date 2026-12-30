import AppKit
import CoreGraphics
import IslandCore

extension NSScreen {
    /// Returns the screen's `CGDirectDisplayID` across macOS 15 Sequoia and macOS 26 Tahoe+.
    @MainActor
    public var lunulaDisplayID: CGDirectDisplayID? {
        if #available(macOS 26.0, *) {
            return cgDirectDisplayID
        }
        return (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) }
    }
}

extension ScreenDescriptor {
    @MainActor
    public init(_ screen: NSScreen, isMain: Bool) {
        let id = screen.lunulaDisplayID ?? 0
        let top = screen.safeAreaInsets.top
        var menuBar = max(screen.frame.maxY - screen.visibleFrame.maxY, top)
        // Auto-hidden menu bar leaves no inset; fall back to the system thickness.
        if menuBar == 0 { menuBar = NSStatusBar.system.thickness }
        self.init(
            id: id, frame: screen.frame, visibleFrame: screen.visibleFrame, safeAreaTop: top,
            auxiliaryTopLeft: screen.auxiliaryTopLeftArea, auxiliaryTopRight: screen.auxiliaryTopRightArea,
            menuBarHeight: menuBar, isBuiltIn: CGDisplayIsBuiltin(id) != 0, isMain: isMain,
            localizedName: screen.localizedName)
    }
}

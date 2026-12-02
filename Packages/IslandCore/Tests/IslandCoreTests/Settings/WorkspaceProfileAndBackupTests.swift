import Foundation
import Testing

@testable import IslandCore

@Suite struct WorkspaceProfileAndBackupTests {
    @Test func codingPresentingAndFocusProfilesApplyExpectedToolsAndStyle() {
        var coding = IslandSettings.default
        WorkspaceProfile.coding.apply(to: &coding)
        #expect(coding.visualStyle == .lunula)
        #expect(coding.enabledQuickTools.contains(QuickToolID.ai.rawValue))
        #expect(coding.enabledQuickTools.contains(QuickToolID.stats.rawValue))

        var presenting = IslandSettings.default
        WorkspaceProfile.presenting.apply(to: &presenting)
        #expect(presenting.visualStyle == .alcove)
        #expect(presenting.soundsEnabled == false)
        #expect(presenting.enabledQuickTools.contains(QuickToolID.prompt.rawValue))
        #expect(presenting.enabledQuickTools.contains(QuickToolID.mirror.rawValue))

        var focus = IslandSettings.default
        WorkspaceProfile.focus.apply(to: &focus)
        #expect(focus.visualStyle == .alcove)
        #expect(focus.soundsEnabled == false)
    }

    @Test func settingsBackupRoundTripsAndRejectsUnsupportedSchemaVersion() throws {
        var s = IslandSettings.default
        s.visualStyle = .boring
        s.surfaceMaterial = .liquidGlass
        s.expandedWidth = 560

        let encoded = try SettingsBackup.encode(settings: s, exportedAt: Date(timeIntervalSince1970: 1_700_000_000))
        let restored = try SettingsBackup.decode(encoded)
        #expect(restored.visualStyle == .boring)
        #expect(restored.surfaceMaterial == .liquidGlass)
        #expect(restored.expandedWidth == 560)
        #expect(restored.hasCompletedOnboarding == true)

        let badVersion = Data(#"{"schemaVersion":99,"exportedAt":0,"settings":{}}"#.utf8)
        #expect(throws: SettingsBackupError.unsupportedSchemaVersion(99)) {
            _ = try SettingsBackup.decode(badVersion)
        }
    }
}

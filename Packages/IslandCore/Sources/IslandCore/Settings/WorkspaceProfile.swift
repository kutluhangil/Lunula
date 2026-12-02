import Foundation

/// One-tap workspace presets that tune quick tools, visual style, and sound feedback for distinct workflows.
public enum WorkspaceProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case balanced
    case coding
    case presenting
    case focus

    public var id: String { rawValue }

    public var symbolName: String {
        switch self {
        case .balanced: "sparkles"
        case .coding: "chevron.left.forwardslash.chevron.right"
        case .presenting: "play.rectangle.on.rectangle"
        case .focus: "moon.stars.fill"
        }
    }

    public func apply(to settings: inout IslandSettings) {
        switch self {
        case .balanced:
            settings.visualStyle = .lunula
            settings.soundsEnabled = true
            settings.enabledQuickTools = Set(QuickToolID.defaultEnabledOrder)
            settings.quickToolOrder = QuickToolID.defaultOrder
        case .coding:
            let tools = [
                QuickToolID.ai.rawValue,
                QuickToolID.stats.rawValue,
                QuickToolID.clip.rawValue,
                QuickToolID.notes.rawValue,
                QuickToolID.awake.rawValue,
                QuickToolID.record.rawValue,
            ]
            settings.visualStyle = .lunula
            settings.soundsEnabled = true
            settings.enabledQuickTools = Set(tools)
            settings.quickToolOrder = QuickToolID.normalizedOrder(tools)
        case .presenting:
            let tools = [
                QuickToolID.prompt.rawValue,
                QuickToolID.mirror.rawValue,
                QuickToolID.awake.rawValue,
                QuickToolID.mic.rawValue,
            ]
            settings.visualStyle = .alcove
            settings.soundsEnabled = false
            settings.enabledQuickTools = Set(tools)
            settings.quickToolOrder = QuickToolID.normalizedOrder(tools)
        case .focus:
            let tools = [
                QuickToolID.awake.rawValue,
                QuickToolID.notes.rawValue,
                QuickToolID.dictate.rawValue,
            ]
            settings.visualStyle = .alcove
            settings.soundsEnabled = false
            settings.enabledQuickTools = Set(tools)
            settings.quickToolOrder = QuickToolID.normalizedOrder(tools)
        }
    }
}

import Foundation

/// Pure-Foundation mapping from the frontmost macOS app bundle identifier to a recommended `WorkspaceProfile`.
/// Returns `nil` for empty identifiers or Lunula itself so opening Settings never thrashes the active profile.
public enum AutoProfileRules {
    public static let ignoredBundleIDs: Set<String> = [
        "com.kutluhangul.lunula"
    ]

    public static let codingBundleIDs: Set<String> = [
        "com.apple.dt.Xcode",
        "com.microsoft.VSCode",
        "com.microsoft.VSCodeInsiders",
        "com.todesktop.230313mzl4w4u92",  // Cursor
        "dev.zed.Zed",
        "com.exafunction.windsurf",
        "com.apple.Terminal",
        "com.googlecode.iterm2",
        "com.mitchellh.ghostty",
        "dev.warp.Warp-Stable",
        "net.kovidgoyal.kitty",
        "org.alacritty",
        "com.sublimetext.4",
    ]

    public static let codingBundlePrefixes: [String] = [
        "com.jetbrains."
    ]

    public static let presentingBundleIDs: Set<String> = [
        "com.apple.iWork.Keynote",
        "com.microsoft.Powerpoint",
        "us.zoom.xos",
        "com.microsoft.teams2",
        "com.microsoft.teams",
        "com.obsproject.obs-studio",
        "com.timpler.screenstudio",
        "com.loom.desktop",
        "com.apple.FaceTime",
    ]

    public static func recommendedProfile(forBundleID bundleID: String) -> WorkspaceProfile? {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !ignoredBundleIDs.contains(trimmed) else { return nil }
        if presentingBundleIDs.contains(trimmed) {
            return .presenting
        }
        if codingBundleIDs.contains(trimmed)
            || codingBundlePrefixes.contains(where: { trimmed.hasPrefix($0) })
        {
            return .coding
        }
        return .balanced
    }
}

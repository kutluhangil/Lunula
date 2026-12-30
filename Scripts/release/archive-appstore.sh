#!/usr/bin/env bash
# Builds a Mac App Store-compliant Release .xcarchive (no temporary-exception entitlements,
# App Sandbox + Hardened Runtime enabled, ITSAppUsesNonExemptEncryption=false).
#
# Usage:
#   Scripts/release/archive-appstore.sh                      # unsigned local validation archive
#   Scripts/release/archive-appstore.sh --team TEAMID        # signed archive ready for Xcode Organizer -> App Store Connect
set -euo pipefail
cd "$(dirname "$0")/../.."

team_id=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --team) team_id="$2"; shift 2 ;;
        *) echo "usage: $0 [--team APPLE_TEAM_ID]" >&2; exit 64 ;;
    esac
done

Scripts/check-architecture.sh
[[ -f Lunula.xcodeproj/project.pbxproj ]] || Scripts/bootstrap.sh

archive_path="build/Lunula-AppStore.xcarchive"
rm -rf "$archive_path"

sign_args=()
if [[ -n "$team_id" ]]; then
    sign_args+=(
        DEVELOPMENT_TEAM="$team_id"
        CODE_SIGN_STYLE="Automatic"
    )
else
    sign_args+=(
        CODE_SIGN_IDENTITY="-"
        CODE_SIGN_STYLE="Manual"
    )
fi

xcodebuild -project Lunula.xcodeproj \
    -scheme LunulaAppStore \
    -configuration Release \
    -destination "generic/platform=macOS" \
    -archivePath "$archive_path" \
    "${sign_args[@]}" \
    archive -quiet

app="$archive_path/Products/Applications/LunulaAppStore.app"
Scripts/check-entitlements.sh "$app"

# Verify zero temporary-exception entitlements for Mac App Store Review
if codesign -d --entitlements - --xml "$app" 2>/dev/null | grep -q "temporary-exception"; then
    echo "error: temporary-exception entitlement found in App Store archive" >&2
    exit 1
fi

# Verify ITSAppUsesNonExemptEncryption=false in Info.plist
enc=$(/usr/libexec/PlistBuddy -c "Print :ITSAppUsesNonExemptEncryption" "$app/Contents/Info.plist" 2>/dev/null || echo "missing")
if [[ "$enc" != "false" ]]; then
    echo "error: ITSAppUsesNonExemptEncryption must be false (got: $enc)" >&2
    exit 1
fi

echo "App Store archive OK: $archive_path"
echo "Open in Xcode Organizer: open \"$archive_path\""

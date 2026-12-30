cask "lunula" do
  version "4.3.0"
  sha256 "e105aaf8bec7b15c557914590682fe29134d8669f08c45f4d0135a7177f31afc"

  url "https://github.com/kutluhangil/Lunula/releases/download/v4.3.0/Lunula-#{version}.dmg",
      verified: "github.com/kutluhangil/Lunula/"
  name "Lunula"
  desc "Native, sandboxed macOS notch island for media, timers, calendar, shelf, and tools"
  homepage "https://lunula.kutluhangil.dev"

  depends_on macos: ">= :sequoia"

  app "Lunula.app"

  zap trash: [
    "~/Library/Containers/com.kutluhangul.lunula",
    "~/Library/Preferences/com.kutluhangul.lunula.plist",
  ]
end

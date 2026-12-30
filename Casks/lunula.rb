cask "lunula" do
  version "4.4.0"
  sha256 "f22c11bc83016c017f211b45e5a96fe8d1543ac0a40444278826ab727637627d"

  url "https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-#{version}.dmg",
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

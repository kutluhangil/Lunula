<div align="center">

<img src="docs/media/hero.svg" alt="Lunula — the island beside the notch: compact Now Playing, expanded player, focus timer and a file dropped onto the shelf" width="100%">

<p>
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%20Sequoia%20%2B%2026%20Tahoe-f5d27a?style=for-the-badge&labelColor=050407">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift%206-SwiftUI%20%2B%20AppKit-8ab4ff?style=for-the-badge&labelColor=050407">
  <img alt="Sandbox" src="https://img.shields.io/badge/App%20Sandbox-on%20from%20day%20one-ff8fb1?style=for-the-badge&labelColor=050407">
  <img alt="Release" src="https://img.shields.io/badge/release-v4.4.0-32d74b?style=for-the-badge&labelColor=050407">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-f5d27a?style=for-the-badge&labelColor=050407">
</p>

<p><em>A premium "island" around the MacBook notch, built natively with SwiftUI and AppKit.<br>
Fast, quiet when idle, sandboxed, and designed to feel like it shipped with the Mac.<br>
<strong>Website &amp; Interactive Live Notch Demo:</strong> <a href="https://lunula.kutluhangil.dev">lunula.kutluhangil.dev</a> (<a href="https://lunula.kutluhangil.dev/en/">EN</a> · <a href="https://lunula.kutluhangil.dev/privacy/">Privacy</a>) · <strong>Direct DMG:</strong> <a href="https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg">Lunula-4.4.0.dmg</a></em></p>

<img src="docs/qa/shots/island-expanded-offscreen.png" alt="The expanded island under the notch" width="100%">

</div>

<img src="docs/media/divider.svg" width="100%" alt="">

## What it is

*Lunula* is Latin for "little moon": the crescent of light at the edge of a dark shape. The app turns the dark shape at the top of your screen into a living island that shows what matters now and expands when you reach for it.

It is built under strict rules: **App Sandbox and Hardened Runtime from the first commit, no private APIs, no telemetry, one small dependency.** On Macs without a notch, the island sits as a panel at the top of the screen.

<img src="docs/media/divider.svg" width="100%" alt="">

## Features

| | |
|---|---|
| **Now Playing** | Artwork, multi-source switcher (`Music` / `Spotify` / `Browser`), two-finger horizontal notch swipe to skip/reverse tracks, Podcast/Audiobook `±15s` skip toggle, Apple Music "Playing Next" queue, auto-hide while player app is frontmost, inline player volume slider with elastic boundary feel, browser video `1×–2×` speed & `±10s` skip, 8-band live audio spectrum, compact-wing & two-line synced lyrics, and bidirectional browser/YouTube bridge. |
| **Timer & Ambient** | Focus timer with haptic scroll-wheel picker & "Repeat / Stop" completion card, configurable Pomodoro durations, 7-day streak chart, drift-free stopwatch, 20-20-20 eye-rest halo and zero-asset procedural `AVAudioEngine` focus soundscapes (Brown/Pink noise, Rain, Focus Hum). |
| **Calendar & Calls** | Full-day schedule agenda with Join & Copy Link buttons, active call Mic/Mirror strip, and opt-in two-way Apple Reminders sync. |
| **Shelf & File Lab** | Notch shelf with live file-count badge + 5-pocket drop-to-transform floating Pocket (Always / Shake-to-Summon, Shelf, AirDrop, Remove BG, Compress, OCR), MP4/GIF screen recorder, Vision background removal, PDF merge, image/video compression, M4A extract, offline image converter, ZIPs, Vision OCR and AirDrop. |
| **Weather** | Local conditions through Open-Meteo (automatic or manual city), keyless, behind a provider protocol. |
| **Alerts and signals** | Battery, Bluetooth audio connect alerts with AirPods Left/Right/Case battery telemetry, external drives, privacy dots, and early hover `×` / swipe dismissal. |
| **AI, Burnrate & SDKs** | Provider-branded animated notch avatars (Brand Vector default + optional Pixel Mascot for Claude, Antigravity, Codex, Gemini, Cursor, Copilot) with detached metaball bubble & dynamic halo, Burnrate-grade API-equivalent cost (`USD`/`TRY`/`EUR`) covering Claude, Codex/GPT-5, Gemini, DeepSeek, Mistral & Grok, 5h & 7d quota bars with automatic `%80`/`%95`/`Reset` threshold alerts, 14-day burn chart, sandbox kqueue log watcher, multi-session mission strip with 1-click Terminal/IDE jump, in-notch Mini AI (`FoundationModels` / Ollama / BYOK) with explicit `🔒 On-Device` vs `☁️ API` privacy badge, built-in `POST /mcp` JSON-RPC 2.0 server, `127.0.0.1` interactive bridge (`POST /v1/approval`, `POST /v1/question` clickable pills, `POST /v1/plan` Markdown review, restart-safe persistence, `⌘↩`/`⌘⌫`, Privacy Mode), Subtle & Retro 8-Bit agent sound cues, 1-command `examples/hooks/install-hooks.sh`, SSH remote agent forwarding (`examples/hooks/ssh-remote-bridge.sh`), Long Command Islands, and zero-dependency `sdk/lunula-js` + `sdk/LunulaKit` Swift 6 SDKs. |
| **Tools, RSS & Profiles** | Voice-tracked teleprompter with multi-script library, Touch ID-protected local RFC 6238 TOTP (2FA) authenticator, on-device voice dictation, offline macOS 26 translation, categorized clipboard history (Text/Links/Images/Colors/Code) + Clean Links (`utm_*`/`fbclid` stripper) + Plain Text copy + 1-click AI proofread + privacy shield + smart dev transforms + 2FA detector + image OCR & Vision QR scanner + QR generator, `⌘K` Command Palette with unit/currency converter & TR/EN emoji picker, on-demand HTTPS RSS/Atom micro-feed (`LiveFeedStore`), expandable Quick Notes editor, camera quick mirror, live network speed, daily data usage, Wi-Fi `dBm`/band, MacBook battery health, pinned team World Clock & disk/volume stats, context-aware Auto-Profiles and JSON settings backup. |
| **Styles, Home & Displays** | Switchable `Lunula` / `Alcove` / `Boring` layouts, `#000000` Obsidian or macOS 26 `Liquid Glass` (graceful macOS 15 Sequoia fallback), customizable & reorderable Home cards, external/notchless display idle modes (`Hidden` / `Clock` / `AI Quota` / `Glow`), configurable hover/close timing, icon-only tabs, and water-droplet pointer physics. |

<table>
  <tr>
    <td width="50%"><img src="docs/qa/shots/timer-compact-macmini-panel.png" alt="The compact timer"></td>
    <td width="50%"><img src="docs/qa/shots/custom-activity-macmini-panel.png" alt="A custom activity"></td>
  </tr>
  <tr>
    <td align="center"><code>timer</code> · compact island</td>
    <td align="center"><code>custom activity</code> · via lunula://</td>
  </tr>
</table>

<img src="docs/media/divider.svg" width="100%" alt="">

## Architecture

```mermaid
flowchart LR
  APP[App · NSPanel host · wiring] --> F[IslandFeatures<br/>NowPlaying · Timer · Calendar · Shelf · Alerts]
  APP --> S[IslandServices<br/>system bridges · providers · no SwiftUI]
  F --> D[IslandDesign<br/>Ada tokens · components]
  F --> C[IslandCore<br/>pure logic · Foundation only]
  S --> C
```

Four local Swift packages, generated into an Xcode project with XcodeGen so parallel work never fights over `.pbxproj`. Features never see Services directly; the app's composition root wires them together, and an architecture guard script enforces it.

<img src="docs/media/divider.svg" width="100%" alt="">

## Rules it is built under

| Rule | How it is enforced |
|---|---|
| **Quiet when idle** | `Scripts/perf/measure-idle.sh --assert-idle` samples the running app with `top` and fails if the median CPU is above 0.1 % or there is more than one idle wake-up per second. |
| **Sandboxed from day one** | App Sandbox and Hardened Runtime on every build; no private APIs, no telemetry, one small dependency. |
| **Guarded architecture** | `check-architecture.sh` fails the build if IslandCore imports anything beyond Foundation and Observation, if Features import Services, if Services import SwiftUI, if a private API or process escape appears, or if code hops synchronously onto the main queue. |
| **Reproducible project** | `Lunula.xcodeproj` is generated with XcodeGen, and CI checks that the generated plist and entitlements are committed. |
| **No unsigned releases** | The release workflow refuses to run unless every signing secret is present, imports the Developer ID certificate into a temporary keychain and notarises the build. |
| **Tested** | 114 test files across the four packages and the app, run in CI on Linux (`IslandCore`) and macOS with a Release build. |

<img src="docs/media/divider.svg" width="100%" alt="">

## Türkçe özet

**Lunula**, MacBook çentiğinin etrafında yaşayan, tamamen yerel (SwiftUI + AppKit) bir "ada" uygulaması. Çalan müzik, zamanlayıcı, takvim, dosya rafı, hava durumu ve sistem uyarıları çentikte küçük, üzerine gelince büyük görünüyor. İlk günden App Sandbox açık, özel API kullanmıyor, telemetri yok. Boştayken işlemciyi neredeyse hiç kullanmayacak şekilde ölçülerek geliştirildi. Türkçe ve İngilizce.

<img src="docs/media/divider.svg" width="100%" alt="">

## Install

- **Website & Interactive Demo:** [lunula.kutluhangil.dev](https://lunula.kutluhangil.dev) ([English](https://lunula.kutluhangil.dev/en/) · [Privacy Policy](https://lunula.kutluhangil.dev/privacy/))
- **Direct DMG (`v4.4.0` — 16.2 MB · macOS 15 Sequoia & macOS 26 Tahoe):** Download [Lunula-4.4.0.dmg](https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg) from [GitHub Releases](https://github.com/kutluhangil/Lunula/releases/tag/v4.4.0), drag `Lunula.app` to `Applications`, and verify against `SHA256SUMS.txt` (`f22c11bc83016c017f211b45e5a96fe8d1543ac0a40444278826ab727637627d`). For the pre-App Store ad-hoc signed DMG, clear the quarantine flag once on first launch:
  ```sh
  xattr -cr /Applications/Lunula.app
  ```
- **Homebrew Cask:** Install from the release cask (`Casks/lunula.rb`):
  ```sh
  brew install --cask ./Casks/lunula.rb
  ```
- **Mac App Store Archive:** Build a pure App Store-compliant `.xcarchive` (App Sandbox + Hardened Runtime, zero temporary exceptions, `ITSAppUsesNonExemptEncryption=false`) using `./Scripts/release/archive-appstore.sh --team <TEAM_ID>`. Full submission metadata & review notes live in [docs/app-store/app-store-connect-pack.md](docs/app-store/app-store-connect-pack.md).

## Build and test

macOS 15 Sequoia+ (native Liquid Glass & Apple Intelligence on macOS 26 Tahoe), Xcode 16/26+.

```sh
Scripts/bootstrap.sh                                      # installs xcodegen, generates Lunula.xcodeproj
swift test --package-path Packages/IslandCore             # core logic
Scripts/test-all.sh                                       # all packages + app tests
xcodebuild -project Lunula.xcodeproj -scheme Lunula -destination 'platform=macOS' build test
Scripts/lint.sh && Scripts/check-architecture.sh          # format + architecture guard
Scripts/perf/measure-idle.sh --seconds 60 --assert-idle   # idle CPU and wake-ups budget
```

<div align="center">
<br>
<a href="https://github.com/kutluhangil"><img src="docs/media/signature.svg" width="100%" alt="Built by kutluhangil"></a>
<sub>Sandboxed · no private API · no telemetry · MIT licensed · the track in the banner is invented.</sub>
</div>

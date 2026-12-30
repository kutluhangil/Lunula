# Lunula v4.4.0 — Launch Posts & Directory Submissions

Ready-to-post copy for Reddit (`r/macapps`, `r/SwiftUI`), Hacker News (`Show HN`), and notch directories (`notch.macmenubar.com`).

---

## 1. Reddit — `r/macapps`

**Title:**
`[Free / Open Source] Lunula v4.4 — App Sandboxed, zero-private-API macOS 15+ notch island with 0.00% idle CPU, AI Agent approvals/plans, 5-pocket shake shelf & voice teleprompter`

**Body:**
Hi r/macapps!

I've been building **Lunula** — a free, MIT-licensed, native SwiftUI + AppKit notch island for macOS 15 Sequoia and macOS 26 Tahoe (with Pill Mode + customizable idle clock/quota ring on notchless external monitors).

You can actually **try the notch right in your browser** before downloading:
👉 **Interactive Live Demo & DMG:** https://lunula.kutluhangil.dev/en/
👉 **GitHub Repo:** https://github.com/kutluhangil/Lunula

### Why I built it under strict rules
Most notch utilities disable App Sandbox, call private `SkyLight`/`MediaRemote` SPIs, or wake the CPU dozens of times per second. Lunula enforces the opposite via a CI guard script (`check-architecture.sh`) and an idle benchmark (`measure-idle.sh --assert-idle`):
- **App Sandbox + Hardened Runtime** from commit #1
- **Zero private APIs**, zero telemetry, zero startup TCC permission prompts
- **0.00% median idle CPU** and `< 1` wake-up/sec when closed
- **macOS 15 Sequoia + macOS 26 Tahoe** (with native `.glassEffect` Liquid Glass & on-device Apple Intelligence when running on macOS 26)

### What's inside v4.4
- **Interactive AI Agent Bridge & Burnrate Dashboard:** Provider-branded notch animations for Claude Code, Antigravity, Codex, Gemini CLI, Cursor & Copilot CLI; API-equivalent cost (`USD`/`TRY`/`EUR`); `%80`/`%95`/`Reset` quota alerts; clickable **Allow/Deny approvals**, **multiple-choice Q&A**, and **Markdown plan reviews** right inside the notch; Subtle or Retro 8-Bit cues; plus 1-command `install-hooks.sh`, SSH remote forwarding (`ssh-remote-bridge.sh`), built-in `POST /mcp`, and zero-dep `lunula-js` & `LunulaKit` SDKs.
- **Now Playing:** Apple Music, Spotify, and bidirectional Browser/YouTube bridge; two-finger horizontal track swipe; Podcast `±15s` mode; 8-band `CATapDescription` audio spectrum; synced lyrics.
- **Shake-to-Summon 5-Pocket Shelf:** Shake your cursor while dragging files to summon Shelf, AirDrop, Vision Remove BG, Compress, PDF Merge & OCR.
- **Voice-Tracked Teleprompter & Touch ID TOTP (2FA):** Keep eye contact under the camera while on-device Speech follows your script; local Keychain-only RFC 6238 authenticator.
- **Daily Craft Utilities:** Clean Links (`utm_*`/`fbclid` stripper), Vision QR scanner, `⌘K` unit/currency converter & emoji search, pinned World Clock, MacBook Battery Health, Wi-Fi `dBm`, on-demand HTTPS RSS/Atom micro-feed, customizable Home card order, and 0 KB procedural `AVAudioEngine` rain/brown noise.

Feedback, bug reports, and PRs are very welcome!

---

## 2. Hacker News — `Show HN`

**Title:**
`Show HN: Lunula – Sandboxed, zero-private-API macOS 15+ notch island with interactive AI agent bridge and 0.00% idle CPU`

**URL:**
`https://lunula.kutluhangil.dev/en/`

**First Comment:**
Hi HN — I built Lunula (MIT, Swift 6 / SwiftUI + AppKit) as an answer to a question I had after trying existing MacBook notch apps: *how far can you push a notch utility while keeping App Sandbox on, zero private frameworks, and measurably 0.00% idle CPU?*

Architecture highlights:
- 4 local Swift packages (`IslandCore` pure Foundation/Observation, `IslandDesign`, `IslandServices` with zero SwiftUI, `IslandFeatures` with zero Services imports) enforced by `Scripts/check-architecture.sh` (also rejects `SkyLight`, `MediaRemote`, `CGEventPost`, `Process()`, `dlopen`, etc.).
- Loopback-only (`127.0.0.1`) HTTP bridge (`NWListener`) authenticated by a per-session 256-bit Bearer token in a `0600` descriptor file (`agent-bridge.json`), with DNS-rebinding `Host`/`Origin` validation, rate limiting, and instant disconnect cleanup. Supports `POST /v1/approval`, `POST /v1/question`, `POST /v1/plan`, `POST /v1/agent/state`, `POST /v1/usage`, and `POST /mcp` (JSON-RPC 2.0).
- Zero-dependency SDKs in `sdk/lunula-js` (ESM + `.d.ts`) and `sdk/LunulaKit` (Swift 6) plus `examples/hooks/ssh-remote-bridge.sh` for remote-server agent forwarding over `ssh -R`.
- Works on macOS 15 Sequoia and upgrades gracefully to `.glassEffect` Liquid Glass & `FoundationModels` on macOS 26 Tahoe.

Repo: https://github.com/kutluhangil/Lunula

---

## 3. Reddit — `r/SwiftUI`

**Title:**
`Lunula v4.4 (Open Source, Swift 6): Strict 4-package SwiftUI + AppKit notch island targeting macOS 15 Sequoia & macOS 26 Liquid Glass`

**Body:**
Sharing the architecture of **Lunula** (MIT, https://github.com/kutluhangil/Lunula) in case it helps anyone building `NSPanel` / menu-bar / notch utilities in Swift 6:
- **Strict module graph:** `IslandCore` (Foundation + Observation only, Linux-testable), `IslandDesign` (tokens + `FluidIslandShape` water-droplet deformation + Core Animation halo), `IslandServices` (system bridges, no SwiftUI), `IslandFeatures` (views, no Services).
- **Zero-polling discipline:** `TimelineView` runs only when visible; system stats, RSS feeds, and exchange rates refresh strictly on-demand; local agent logs use `DispatchSource` kqueue file watchers via security-scoped bookmarks.
- **macOS 15 + 26 availability:** Uses `#available(macOS 26.0, *)` wrappers for `.glassEffect` and `FoundationModels` while keeping a single codebase targeting macOS 15.0 Sequoia.
- **500+ Swift Testing tests** across all 4 packages + app + `LunulaKit` SDK.

---

## 4. Directory Submission — `notch.macmenubar.com`

- **Name:** Lunula
- **Tagline:** Free, open-source, App Sandboxed macOS 15+ notch island with 0.00% idle CPU, interactive AI agent approvals, 5-pocket shake shelf & voice teleprompter.
- **Website:** https://lunula.kutluhangil.dev/en/
- **GitHub:** https://github.com/kutluhangil/Lunula
- **Pricing:** Free & Open Source (MIT)
- **macOS Requirement:** macOS 15 Sequoia+ (native Liquid Glass & Apple Intelligence on macOS 26 Tahoe)
- **Contact:** destek@kutluhangil.dev

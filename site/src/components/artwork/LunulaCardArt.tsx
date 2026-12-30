import React from "react"

export type ArtCardId =
  | "claude-burn"
  | "antigravity"
  | "codex"
  | "music"
  | "pocket"
  | "glass"
  | "teleprompter"
  | "totp"
  | "timer"
  | "clipboard"
  | "mcp"
  | "weather"
  | "calendar"
  | "sandbox"
  | "spectrum"
  | "hero-shot"

interface ArtCardMeta {
  bg: string
  fg: string
  accent: string
  pill: string
  title: string
  metric: string
  bars?: number[]
  shot?: string
}

const ART_META: Record<ArtCardId, ArtCardMeta> = {
  "claude-burn": {
    bg: "linear-gradient(145deg,#1d1411 0%,#3a1f16 55%,#d97757 140%)",
    fg: "#fff7f3",
    accent: "#d97757",
    pill: "Claude Code · 5h 64%",
    title: "$14.20",
    metric: "API eq · 650K tok",
    bars: [28, 42, 35, 68, 52, 84, 74, 92],
  },
  antigravity: {
    bg: "linear-gradient(145deg,#0f1320 0%,#1d2742 58%,#f5d27a 145%)",
    fg: "#fffdf6",
    accent: "#f5d27a",
    pill: "Antigravity · Live",
    title: "Neon 4",
    metric: "Orbit · 2 agents",
    bars: [32, 58, 46, 72, 66, 88, 60, 78],
  },
  codex: {
    bg: "linear-gradient(145deg,#0c1b17 0%,#12372c 60%,#10a37f 140%)",
    fg: "#f0fff9",
    accent: "#10a37f",
    pill: "Codex · gpt-5.3",
    title: "$6.48",
    metric: "7d 31% · 0.00% idle",
    bars: [22, 48, 40, 60, 70, 56, 80, 64],
  },
  music: {
    bg: "linear-gradient(145deg,#2b1021 0%,#7a2244 55%,#ee6a4b 130%)",
    fg: "#fff5f7",
    accent: "#ff8fb1",
    pill: "Now Playing",
    title: "Midnight",
    metric: "8-band CATap",
    bars: [44, 82, 64, 96, 72, 88, 54, 76],
  },
  pocket: {
    bg: "linear-gradient(145deg,#12225e 0%,#2448d8 65%,#8ab4ff 145%)",
    fg: "#f5f9ff",
    accent: "#8ab4ff",
    pill: "5-Pocket Shelf",
    title: "Drop & Go",
    metric: "Remove BG · OCR",
  },
  glass: {
    bg: "linear-gradient(145deg,#111216 0%,#252936 55%,#7c5cff 145%)",
    fg: "#f5f5f7",
    accent: "#a78bfa",
    pill: "macOS 26",
    title: "Liquid Glass",
    metric: "Droplet Physics",
  },
  teleprompter: {
    bg: "linear-gradient(145deg,#121923 0%,#1e3048 65%,#f5d27a 145%)",
    fg: "#fffdf6",
    accent: "#f5d27a",
    pill: "Voice Follow",
    title: "Script 01",
    metric: "On-device Speech",
  },
  totp: {
    bg: "linear-gradient(145deg,#1c132d 0%,#3d2466 65%,#a78bfa 145%)",
    fg: "#fbf8ff",
    accent: "#c4b5fd",
    pill: "Touch ID · 2FA",
    title: "482 910",
    metric: "CryptoKit · 24s",
  },
  timer: {
    bg: "linear-gradient(145deg,#2d120c 0%,#8c2c16 65%,#f5a623 140%)",
    fg: "#fff8f0",
    accent: "#f5a623",
    pill: "Pomodoro · Rain",
    title: "24:18",
    metric: "0 KB AVAudio",
  },
  clipboard: {
    bg: "linear-gradient(145deg,#0d241b 0%,#184d39 65%,#32d74b 145%)",
    fg: "#f3fff7",
    accent: "#32d74b",
    pill: "Privacy Shield",
    title: "JSON · 2FA",
    metric: "6 Categories",
  },
  mcp: {
    bg: "linear-gradient(145deg,#141418 0%,#262730 65%,#5fcfb8 145%)",
    fg: "#f5fffd",
    accent: "#5fcfb8",
    pill: "POST /mcp",
    title: "6 Tools",
    metric: "127.0.0.1 Bearer",
  },
  weather: {
    bg: "linear-gradient(145deg,#0e2444 0%,#1f5aa6 65%,#f5d27a 145%)",
    fg: "#f7fbff",
    accent: "#f5d27a",
    pill: "Open-Meteo",
    title: "19°C",
    metric: "Daylight Halo",
  },
  calendar: {
    bg: "linear-gradient(145deg,#2b1510 0%,#7a2e1d 65%,#ff9f5a 145%)",
    fg: "#fff8f4",
    accent: "#ff9f5a",
    pill: "In 4 min",
    title: "Design Sync",
    metric: "1-Click Join",
  },
  sandbox: {
    bg: "linear-gradient(145deg,#0c0c0e 0%,#1d1d22 65%,#32d74b 150%)",
    fg: "#f5f5f7",
    accent: "#32d74b",
    pill: "App Sandbox",
    title: "0.00%",
    metric: "Idle CPU · 0 wake",
  },
  spectrum: {
    bg: "linear-gradient(145deg,#250d26 0%,#691f6e 65%,#ff6b9d 140%)",
    fg: "#fff5fb",
    accent: "#ff6b9d",
    pill: "Boring Style",
    title: "120 Hz",
    metric: "Core Animation",
    bars: [62, 92, 48, 86, 98, 70, 84, 52],
  },
  "hero-shot": {
    bg: "linear-gradient(145deg,#0c0c0e 0%,#1a1a22 65%,#f5d27a 155%)",
    fg: "#ffffff",
    accent: "#f5d27a",
    pill: "Lunula v4.2",
    title: "Expanded",
    metric: "Native Swift 6",
    shot: "/shots/island-expanded-offscreen.png",
  },
}

interface Props {
  id: ArtCardId
  compact?: boolean
  className?: string
  style?: React.CSSProperties
}

export function LunulaCardArt({ id, compact = false, className = "", style }: Props) {
  const m = ART_META[id]
  return (
    <div
      className={className}
      style={{
        width: "100%",
        height: "100%",
        background: m.bg,
        color: m.fg,
        position: "relative",
        overflow: "hidden",
        display: "flex",
        flexDirection: "column",
        justifyContent: "space-between",
        padding: compact ? "8px" : "16px",
        fontFamily: "var(--font-body)",
        ...style,
      }}
    >
      {/* Subtle top notch cap */}
      <div
        style={{
          position: "absolute",
          top: 0,
          left: "50%",
          transform: "translateX(-50%)",
          width: compact ? "46%" : "42%",
          height: compact ? "9px" : "16px",
          background: "#000",
          borderBottomLeftRadius: compact ? "6px" : "10px",
          borderBottomRightRadius: compact ? "6px" : "10px",
          boxShadow: `0 4px 16px -2px ${m.accent}55`,
        }}
      />

      {m.shot ? (
        <img
          src={m.shot}
          alt={m.title}
          style={{
            position: "absolute",
            inset: 0,
            width: "100%",
            height: "100%",
            objectFit: "contain",
            padding: compact ? "8px" : "16px",
          }}
        />
      ) : (
        <>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginTop: compact ? 6 : 12 }}>
            <span
              style={{
                fontSize: compact ? 8 : 10,
                fontWeight: 600,
                padding: compact ? "2px 5px" : "3px 8px",
                borderRadius: 999,
                background: "rgba(0,0,0,0.34)",
                border: `1px solid ${m.accent}55`,
                color: m.accent,
                whiteSpace: "nowrap",
                overflow: "hidden",
                textOverflow: "ellipsis",
                maxWidth: "100%",
              }}
            >
              {m.pill}
            </span>
          </div>

          {m.bars && !compact && (
            <div style={{ display: "flex", alignItems: "flex-end", gap: 4, height: 34, margin: "8px 0" }}>
              {m.bars.map((h, i) => (
                <span
                  key={i}
                  style={{
                    flex: 1,
                    height: `${h}%`,
                    borderRadius: 3,
                    background: i >= m.bars!.length - 2 ? m.accent : "rgba(255,255,255,0.28)",
                  }}
                />
              ))}
            </div>
          )}

          <div>
            <div
              style={{
                fontFamily: "var(--font-display)",
                fontSize: compact ? 12 : 24,
                fontWeight: 600,
                letterSpacing: "-0.03em",
                lineHeight: 1.05,
              }}
            >
              {m.title}
            </div>
            {!compact && (
              <div style={{ fontSize: 11, opacity: 0.72, marginTop: 4, fontVariantNumeric: "tabular-nums" }}>
                {m.metric}
              </div>
            )}
          </div>
        </>
      )}
    </div>
  )
}

import React from "react"
import { AgentBrandGlyph } from "@/components/live-tour/AgentBrandGlyph"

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

interface Props {
  id: ArtCardId
  compact?: boolean
  inline?: boolean
  className?: string
  style?: React.CSSProperties
}

const DARK_SHADOW =
  "0 18px 34px -12px rgba(0, 0, 0, 0.52), 0 4px 10px -4px rgba(0, 0, 0, 0.25), inset 0 1px 0 rgba(255, 255, 255, 0.1)"
const GLASS_SHADOW =
  "0 16px 32px -14px rgba(15, 23, 42, 0.22), 0 2px 6px rgba(15, 23, 42, 0.06), inset 0 1px 0 rgba(255, 255, 255, 0.9)"
const ORB_SHADOW =
  "0 16px 30px -10px rgba(0, 0, 0, 0.55), inset 0 1px 1px rgba(255, 255, 255, 0.14)"

const pillBase: React.CSSProperties = {
  display: "inline-flex",
  alignItems: "center",
  gap: 10,
  borderRadius: 999,
  background: "#0a0a0c",
  color: "#f5f5f7",
  border: "1px solid rgba(255, 255, 255, 0.1)",
  boxShadow: DARK_SHADOW,
  whiteSpace: "nowrap",
  fontFamily: "var(--font-body)",
  lineHeight: 1,
}

const glassBase: React.CSSProperties = {
  display: "inline-flex",
  flexDirection: "column",
  alignItems: "flex-start",
  justifyContent: "center",
  borderRadius: 24,
  background: "rgba(255, 255, 255, 0.9)",
  backdropFilter: "blur(18px)",
  WebkitBackdropFilter: "blur(18px)",
  color: "#141416",
  border: "1px solid rgba(20, 20, 22, 0.09)",
  boxShadow: GLASS_SHADOW,
  whiteSpace: "nowrap",
  fontFamily: "var(--font-body)",
}

const mono: React.CSSProperties = {
  fontFamily: 'ui-monospace, "SF Mono", Menlo, monospace',
  fontVariantNumeric: "tabular-nums",
}

function EqBars({ heights, color, compact }: { heights: number[]; color: string; compact?: boolean }) {
  return (
    <span
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: compact ? 2 : 3,
        height: compact ? 14 : 20,
      }}
      aria-hidden="true"
    >
      {heights.map((h, i) => (
        <span
          key={i}
          style={{
            width: compact ? 2.5 : 3,
            height: `${h}%`,
            borderRadius: 99,
            background: i >= heights.length - 3 ? color : "rgba(255,255,255,0.42)",
          }}
        />
      ))}
    </span>
  )
}

function renderInlineChip(id: ArtCardId) {
  switch (id) {
    case "claude-burn":
      return (
        <span
          style={{
            ...pillBase,
            padding: "4px 10px",
            gap: 6,
            fontSize: 12,
            boxShadow: "0 8px 18px -8px rgba(0,0,0,0.45)",
          }}
        >
          <AgentBrandGlyph provider="claude" size={13} />
          <span style={{ fontWeight: 600 }}>Claude</span>
          <span style={{ ...mono, color: "#f5d27a", fontWeight: 700 }}>$14.20</span>
        </span>
      )
    case "antigravity":
      return (
        <span
          style={{
            display: "inline-flex",
            alignItems: "center",
            justifyContent: "center",
            width: 34,
            height: 34,
            borderRadius: "50%",
            background: "#0a0a0c",
            border: "1.5px solid rgba(245, 210, 122, 0.55)",
            boxShadow: "0 8px 18px -8px rgba(0,0,0,0.5)",
          }}
        >
          <AgentBrandGlyph provider="antigravity" size={18} />
        </span>
      )
    case "codex":
      return (
        <span
          style={{
            ...pillBase,
            background: "#0d291f",
            border: "1px solid rgba(16, 163, 127, 0.45)",
            padding: "4px 10px",
            gap: 6,
            fontSize: 12,
            boxShadow: "0 8px 18px -8px rgba(16,163,127,0.45)",
          }}
        >
          <AgentBrandGlyph provider="codex" size={13} />
          <span style={{ fontWeight: 600, color: "#9bf2d3" }}>Codex</span>
        </span>
      )
    default:
      return (
        <span
          style={{
            ...pillBase,
            padding: "4px 10px",
            gap: 5,
            fontSize: 11,
            boxShadow: "0 8px 16px -8px rgba(0,0,0,0.4)",
          }}
        >
          <span style={{ width: 6, height: 6, borderRadius: "50%", background: "#32d74b" }} />
          <span style={{ fontWeight: 600 }}>Lunula</span>
        </span>
      )
  }
}

function renderCapsule(id: ArtCardId, compact: boolean) {
  switch (id) {
    case "claude-burn":
      return (
        <div
          style={{
            ...pillBase,
            padding: compact ? "9px 14px" : "12px 18px",
            gap: compact ? 8 : 11,
          }}
        >
          <AgentBrandGlyph provider="claude" size={compact ? 15 : 18} />
          <span style={{ fontSize: compact ? 11.5 : 13, fontWeight: 600, letterSpacing: "-0.01em" }}>
            Claude Code
          </span>
          <span style={{ width: 1, height: compact ? 14 : 16, background: "rgba(255,255,255,0.16)" }} />
          <span style={{ ...mono, fontSize: compact ? 11.5 : 13, fontWeight: 700, color: "#f5d27a" }}>
            $14.20
          </span>
          <span
            style={{
              ...mono,
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: 600,
              padding: compact ? "3px 7px" : "4px 9px",
              borderRadius: 999,
              background: "rgba(245, 166, 35, 0.2)",
              color: "#f5a623",
              border: "1px solid rgba(245, 166, 35, 0.3)",
            }}
          >
            5h 64%
          </span>
        </div>
      )

    case "antigravity":
      if (compact) {
        return (
          <div style={{ display: "inline-flex", alignItems: "center", gap: 8 }}>
            <div
              style={{
                width: 46,
                height: 46,
                borderRadius: "50%",
                background: "radial-gradient(circle at 32% 28%, #1f2230, #08080a 72%)",
                border: "1.5px solid rgba(245, 210, 122, 0.48)",
                boxShadow: ORB_SHADOW,
                display: "grid",
                placeItems: "center",
              }}
            >
              <AgentBrandGlyph provider="antigravity" size={22} />
            </div>
          </div>
        )
      }
      return (
        <div style={{ display: "inline-flex", alignItems: "center", gap: 10 }}>
          <div
            style={{
              width: 58,
              height: 58,
              borderRadius: "50%",
              background: "radial-gradient(circle at 32% 28%, #222638, #08080a 72%)",
              border: "1.5px solid rgba(245, 210, 122, 0.52)",
              boxShadow: `${ORB_SHADOW}, 0 0 28px -8px rgba(245, 210, 122, 0.45)`,
              display: "grid",
              placeItems: "center",
              flexShrink: 0,
            }}
          >
            <AgentBrandGlyph provider="antigravity" size={28} />
          </div>
          <div style={{ ...pillBase, padding: "10px 15px", gap: 8 }}>
            <span style={{ fontSize: 12.5, fontWeight: 600 }}>Antigravity</span>
            <span
              style={{
                ...mono,
                fontSize: 10.5,
                color: "#8ab4ff",
                background: "rgba(138, 180, 255, 0.14)",
                padding: "3px 8px",
                borderRadius: 999,
              }}
            >
              Neon 4 · 2x
            </span>
          </div>
        </div>
      )

    case "codex":
      return (
        <div
          style={{
            ...pillBase,
            background: "linear-gradient(135deg, #0b241b 0%, #10382a 100%)",
            border: "1px solid rgba(16, 163, 127, 0.42)",
            padding: compact ? "9px 14px" : "12px 18px",
            gap: compact ? 8 : 10,
            boxShadow:
              "0 18px 34px -12px rgba(7, 48, 34, 0.58), inset 0 1px 0 rgba(155, 242, 211, 0.18)",
          }}
        >
          <AgentBrandGlyph provider="codex" size={compact ? 15 : 18} />
          <span style={{ fontSize: compact ? 11.5 : 13, fontWeight: 600, color: "#a7f3d0" }}>
            Codex
          </span>
          <span style={{ ...mono, fontSize: compact ? 10.5 : 12, color: "rgba(236, 253, 245, 0.8)" }}>
            gpt-5.3 · ₺233
          </span>
        </div>
      )

    case "mcp":
      return (
        <div
          style={{
            borderRadius: compact ? 22 : 26,
            background: "#0a0a0c",
            color: "#f5f5f7",
            border: "1px solid rgba(255, 255, 255, 0.11)",
            boxShadow: DARK_SHADOW,
            padding: compact ? "10px 14px" : "13px 16px",
            minWidth: compact ? 210 : 266,
            maxWidth: compact ? 235 : 292,
            fontFamily: "var(--font-body)",
          }}
        >
          <div
            style={{
              display: "flex",
              alignItems: "center",
              justifyContent: "space-between",
              gap: 10,
              marginBottom: compact ? 4 : 6,
            }}
          >
            <span style={{ fontSize: compact ? 10.5 : 11.5, fontWeight: 600, color: "#fff" }}>
              PermissionRequest · Bash
            </span>
            <span style={{ ...mono, fontSize: compact ? 9.5 : 10, color: "#32d74b" }}>
              127.0.0.1
            </span>
          </div>
          <div
            style={{
              ...mono,
              fontSize: compact ? 9.5 : 10.5,
              color: "rgba(255,255,255,0.62)",
              overflow: "hidden",
              textOverflow: "ellipsis",
              whiteSpace: "nowrap",
              marginBottom: compact ? 8 : 10,
            }}
          >
            swift test --package-path IslandCore
          </div>
          <div style={{ display: "flex", justifyContent: "flex-end", gap: 6 }}>
            <span
              style={{
                padding: compact ? "4px 10px" : "5px 12px",
                borderRadius: 999,
                background: "#ef4444",
                color: "#fff",
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: 600,
              }}
            >
              Reddet
            </span>
            <span
              style={{
                padding: compact ? "4px 11px" : "5px 13px",
                borderRadius: 999,
                background: "#22c55e",
                color: "#04230f",
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: 700,
              }}
            >
              İzin Ver ⌘↩
            </span>
          </div>
        </div>
      )

    case "glass":
      return (
        <div
          style={{
            ...glassBase,
            padding: compact ? "10px 15px" : "14px 20px",
            borderRadius: compact ? 22 : 28,
            gap: 4,
          }}
        >
          <span
            style={{
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: 700,
              letterSpacing: "0.09em",
              textTransform: "uppercase",
              color: "#6b7280",
            }}
          >
            LİQUİD GLASS · BOŞTA
          </span>
          <span
            style={{
              fontFamily: "var(--font-display)",
              fontSize: compact ? 13 : 16.5,
              fontWeight: 600,
              letterSpacing: "-0.03em",
              color: "#111113",
            }}
          >
            0.00% CPU · 0 uyanma
          </span>
        </div>
      )

    case "music":
      return (
        <div style={{ display: "inline-flex", alignItems: "center", gap: compact ? 7 : 9 }}>
          <div
            style={{
              width: compact ? 38 : 48,
              height: compact ? 38 : 48,
              borderRadius: "50%",
              background:
                "conic-gradient(from 130deg, #ff6b9d, #ee6a4b, #3a1228, #8c2356, #ff6b9d)",
              boxShadow: `${ORB_SHADOW}, 0 0 0 2px #0a0a0c`,
              display: "grid",
              placeItems: "center",
              flexShrink: 0,
            }}
          >
            <span
              style={{
                width: compact ? 11 : 14,
                height: compact ? 11 : 14,
                borderRadius: "50%",
                background: "#0a0a0c",
                border: "1.5px solid rgba(255,255,255,0.28)",
              }}
            />
          </div>
          <div style={{ ...pillBase, padding: compact ? "9px 13px" : "11px 16px", gap: compact ? 8 : 11 }}>
            <div style={{ display: "flex", flexDirection: "column", gap: 2 }}>
              <span style={{ fontSize: compact ? 11 : 12.5, fontWeight: 600 }}>Midnight</span>
              {!compact && (
                <span style={{ fontSize: 9.5, color: "rgba(255,255,255,0.55)" }}>
                  8-band CATap · 1.25×
                </span>
              )}
            </div>
            <EqBars heights={[38, 86, 56, 100, 68, 92, 48, 76]} color="#ff6b9d" compact={compact} />
          </div>
        </div>
      )

    case "pocket":
      return (
        <div
          style={{
            ...pillBase,
            background: "linear-gradient(135deg, #162e8a 0%, #2448d8 100%)",
            border: "1px solid rgba(147, 197, 253, 0.38)",
            padding: compact ? "8px 12px" : "10px 14px",
            gap: compact ? 5 : 6,
            boxShadow:
              "0 18px 34px -12px rgba(29, 67, 216, 0.5), inset 0 1px 0 rgba(255, 255, 255, 0.25)",
          }}
        >
          <span
            style={{
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: 700,
              padding: compact ? "3px 8px" : "4px 10px",
              borderRadius: 999,
              background: "rgba(255,255,255,0.18)",
              color: "#fff",
            }}
          >
            5-Cep
          </span>
          {(compact ? ["Raf", "BG Sil", "OCR"] : ["Raf", "AirDrop", "BG Sil", "OCR"]).map((slot) => (
            <span
              key={slot}
              style={{
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: 500,
                padding: compact ? "3px 7px" : "4px 9px",
                borderRadius: 999,
                background: "rgba(10, 14, 34, 0.42)",
                color: "#dbeafe",
              }}
            >
              {slot}
            </span>
          ))}
        </div>
      )

    case "teleprompter":
      return (
        <div
          style={{
            borderRadius: compact ? 22 : 26,
            background: "#0b0d12",
            color: "#e5e7eb",
            border: "1px solid rgba(255,255,255,0.11)",
            boxShadow: DARK_SHADOW,
            padding: compact ? "10px 14px" : "12px 17px",
            maxWidth: compact ? 215 : 268,
            display: "flex",
            flexDirection: "column",
            gap: 5,
          }}
        >
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 8 }}>
            <span style={{ display: "inline-flex", alignItems: "center", gap: 5, fontSize: 9.5, color: "#9ca3af" }}>
              <span style={{ width: 6, height: 6, borderRadius: "50%", background: "#32d74b" }} />
              Voice Follow
            </span>
            <span
              style={{
                width: 7,
                height: 7,
                borderRadius: "50%",
                background: "#111827",
                border: "1.5px solid #374151",
              }}
            />
            <span style={{ ...mono, fontSize: 9, color: "#f5d27a" }}>TR · Live</span>
          </div>
          <div style={{ fontSize: compact ? 10.5 : 11.5, lineHeight: 1.38, color: "rgba(255,255,255,0.45)" }}>
            Bugün çentikte{" "}
            <strong style={{ color: "#f5d27a", fontWeight: 600 }}>ses takipli akıllı</strong> prompter
            var.
          </div>
        </div>
      )

    case "totp":
      return (
        <div style={{ display: "inline-flex", alignItems: "center", gap: 8 }}>
          <div
            style={{
              width: compact ? 38 : 46,
              height: compact ? 38 : 46,
              borderRadius: "50%",
              background: "rgba(255, 255, 255, 0.94)",
              border: "2.5px solid #8b5cf6",
              boxShadow: GLASS_SHADOW,
              display: "grid",
              placeItems: "center",
              flexShrink: 0,
            }}
          >
            <span style={{ ...mono, fontSize: compact ? 9.5 : 10.5, fontWeight: 700, color: "#6d28d9" }}>
              24s
            </span>
          </div>
          <div
            style={{
              ...glassBase,
              borderRadius: 999,
              flexDirection: "row",
              alignItems: "center",
              gap: 9,
              padding: compact ? "9px 14px" : "11px 17px",
            }}
          >
            <span style={{ fontSize: 9.5, fontWeight: 700, color: "#7c3aed", letterSpacing: "0.06em" }}>
              TOUCH ID
            </span>
            <span style={{ ...mono, fontSize: compact ? 12.5 : 15, fontWeight: 700, color: "#141416" }}>
              482 910
            </span>
          </div>
        </div>
      )

    case "timer":
      return (
        <div style={{ display: "inline-flex", alignItems: "center", gap: 8 }}>
          <div
            style={{
              width: compact ? 44 : 54,
              height: compact ? 44 : 54,
              borderRadius: "50%",
              background: "#0a0a0c",
              border: "2.5px solid #f5a623",
              boxShadow: `${ORB_SHADOW}, 0 0 24px -8px rgba(245, 166, 35, 0.55)`,
              display: "grid",
              placeItems: "center",
              flexShrink: 0,
            }}
          >
            <span style={{ ...mono, fontSize: compact ? 10.5 : 12.5, fontWeight: 700, color: "#fff" }}>
              24:18
            </span>
          </div>
          <div style={{ ...pillBase, padding: compact ? "8px 12px" : "10px 14px", gap: 7 }}>
            <span style={{ width: 6, height: 6, borderRadius: "50%", background: "#f5a623" }} />
            <span style={{ fontSize: compact ? 10.5 : 12, fontWeight: 600 }}>Yağmur · 0 KB</span>
          </div>
        </div>
      )

    case "clipboard":
      return (
        <div
          style={{
            ...glassBase,
            borderRadius: 999,
            flexDirection: "row",
            alignItems: "center",
            gap: compact ? 7 : 9,
            padding: compact ? "9px 14px" : "11px 17px",
          }}
        >
          <span
            style={{
              width: 8,
              height: 8,
              borderRadius: "50%",
              background: "#16a34a",
              boxShadow: "0 0 0 3px rgba(22, 163, 74, 0.16)",
            }}
          />
          <span style={{ fontSize: compact ? 11 : 12.5, fontWeight: 600, color: "#141416" }}>
            Pano Kalkanı
          </span>
          <span
            style={{
              ...mono,
              fontSize: compact ? 9.5 : 10.5,
              padding: "3px 8px",
              borderRadius: 999,
              background: "#141416",
              color: "#32d74b",
            }}
          >
            JSON · 2FA
          </span>
        </div>
      )

    case "weather":
      return (
        <div
          style={{
            ...glassBase,
            borderRadius: 999,
            flexDirection: "row",
            alignItems: "center",
            gap: 9,
            padding: compact ? "8px 14px" : "10px 16px",
            background: "linear-gradient(135deg, rgba(255,255,255,0.94), rgba(235,245,255,0.92))",
          }}
        >
          <span
            style={{
              width: compact ? 18 : 22,
              height: compact ? 18 : 22,
              borderRadius: "50%",
              background: "radial-gradient(circle at 35% 35%, #fef08a, #f59e0b)",
              boxShadow: "0 0 14px rgba(245, 158, 11, 0.55)",
            }}
          />
          <span style={{ ...mono, fontSize: compact ? 12 : 14, fontWeight: 700, color: "#0f172a" }}>
            19°C
          </span>
          <span style={{ fontSize: compact ? 10 : 11.5, color: "#475569", fontWeight: 500 }}>
            Open-Meteo
          </span>
        </div>
      )

    case "calendar":
      return (
        <div style={{ ...pillBase, padding: compact ? "9px 13px" : "11px 16px", gap: compact ? 8 : 10 }}>
          <span
            style={{
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: 700,
              padding: "3px 7px",
              borderRadius: 999,
              background: "rgba(249, 115, 22, 0.2)",
              color: "#fb923c",
            }}
          >
            4 dk
          </span>
          <span style={{ fontSize: compact ? 11 : 12.5, fontWeight: 600 }}>Design Sync</span>
          <span
            style={{
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: 700,
              padding: "4px 9px",
              borderRadius: 999,
              background: "#22c55e",
              color: "#04230f",
            }}
          >
            Katıl
          </span>
        </div>
      )

    case "sandbox":
      return (
        <div style={{ ...pillBase, padding: compact ? "9px 14px" : "11px 17px", gap: 9 }}>
          <span
            style={{
              width: 8,
              height: 8,
              borderRadius: "50%",
              background: "#32d74b",
              boxShadow: "0 0 10px #32d74b",
            }}
          />
          <span style={{ fontSize: compact ? 11 : 12.5, fontWeight: 600 }}>App Sandbox</span>
          <span style={{ ...mono, fontSize: compact ? 10 : 11, color: "#32d74b" }}>
            476+ test · 0 API
          </span>
        </div>
      )

    case "spectrum":
      return (
        <div style={{ ...pillBase, padding: compact ? "9px 14px" : "12px 18px", gap: 11 }}>
          <span style={{ ...mono, fontSize: compact ? 10 : 11.5, fontWeight: 700, color: "#ff6b9d" }}>
            120 Hz
          </span>
          <EqBars
            heights={[42, 94, 58, 86, 100, 62, 90, 48, 78, 54]}
            color="#ff6b9d"
            compact={compact}
          />
        </div>
      )

    case "hero-shot":
    default:
      return (
        <div style={{ ...pillBase, padding: compact ? "9px 14px" : "12px 18px", gap: 10 }}>
          <AgentBrandGlyph provider="claude" size={16} />
          <span style={{ fontSize: 12.5, fontWeight: 600 }}>Lunula v4.4</span>
          <span style={{ ...mono, fontSize: 11, color: "#32d74b" }}>0.00% CPU</span>
        </div>
      )
  }
}

export function LunulaCardArt({ id, compact = false, inline = false, className = "", style }: Props) {
  if (inline) {
    return (
      <span
        className={className}
        style={{
          display: "inline-flex",
          alignItems: "center",
          justifyContent: "center",
          verticalAlign: "middle",
          ...style,
        }}
      >
        {renderInlineChip(id)}
      </span>
    )
  }

  return (
    <div
      className={className}
      style={{
        width: "100%",
        height: "100%",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        background: "transparent",
        overflow: "visible",
        ...style,
      }}
    >
      {renderCapsule(id, compact)}
    </div>
  )
}

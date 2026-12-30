export type DemoAgentProvider = "claude" | "antigravity" | "codex"
export type DemoAnimStyle = "brandVector" | "pixelMascot"

export function AgentBrandGlyph({
  provider,
  style = "brandVector",
  size = 18,
}: {
  provider: DemoAgentProvider
  style?: DemoAnimStyle
  size?: number
}) {
  const color =
    provider === "claude" ? "#D97757" : provider === "antigravity" ? "#F5D27A" : "#10A37F"

  if (style === "pixelMascot") {
    return (
      <svg
        viewBox="0 0 8 8"
        width={size}
        height={size}
        style={{ animation: "lunula-bob 0.7s ease-in-out infinite", shapeRendering: "crispEdges" }}
        aria-hidden="true"
      >
        <rect x="2" y="0" width="1" height="1" fill={color} />
        <rect x="5" y="0" width="1" height="1" fill={color} />
        <rect x="1" y="1" width="6" height="4" fill={color} />
        <rect x="0" y="2" width="8" height="2" fill={color} />
        <rect x="2" y="2" width="1" height="1" fill="#0A0A0C" />
        <rect x="5" y="2" width="1" height="1" fill="#0A0A0C" />
        <rect x="1" y="5" width="1" height="2" fill={color} />
        <rect x="3" y="5" width="2" height="1" fill={color} />
        <rect x="6" y="5" width="1" height="2" fill={color} />
      </svg>
    )
  }

  if (provider === "claude") {
    return (
      <svg
        viewBox="0 0 24 24"
        width={size}
        height={size}
        style={{ animation: "lunula-spin 6s linear infinite" }}
        aria-hidden="true"
      >
        {[0, 45, 90, 135, 180, 225, 270, 315].map((deg) => (
          <line
            key={deg}
            x1="12"
            y1="5.2"
            x2="12"
            y2="2.2"
            stroke={color}
            strokeWidth="2.3"
            strokeLinecap="round"
            transform={`rotate(${deg} 12 12)`}
          />
        ))}
        <circle cx="12" cy="12" r="3" fill={color} />
      </svg>
    )
  }

  if (provider === "antigravity") {
    return (
      <svg viewBox="0 0 24 24" width={size} height={size} aria-hidden="true">
        <g style={{ transformOrigin: "12px 12px", animation: "lunula-spin 7s linear infinite" }}>
          <ellipse cx="12" cy="12" rx="9.5" ry="4.1" fill="none" stroke="#F5D27A" strokeWidth="1.5" transform="rotate(30 12 12)" />
          <ellipse cx="12" cy="12" rx="9.5" ry="4.1" fill="none" stroke="#8AB4FF" strokeWidth="1.5" transform="rotate(-30 12 12)" />
          <circle cx="20.4" cy="15.8" r="1.5" fill="#fff" />
        </g>
        <polygon
          points="12,7 15.2,12 12,17 8.8,12"
          fill="#F5D27A"
          style={{ animation: "lunula-bob 2.2s ease-in-out infinite" }}
        />
      </svg>
    )
  }

  return (
    <svg
      viewBox="0 0 24 24"
      width={size}
      height={size}
      style={{ animation: "lunula-spin 8s linear infinite" }}
      aria-hidden="true"
    >
      {[0, 60, 120, 180, 240, 300].map((deg) => (
        <path
          key={deg}
          d="M12 4.5 A4.2 4.2 0 0 1 16.5 9.2"
          fill="none"
          stroke={color}
          strokeWidth="2"
          strokeLinecap="round"
          transform={`rotate(${deg} 12 12)`}
        />
      ))}
      <circle cx="12" cy="12" r="2.2" fill={color} />
    </svg>
  )
}

import React from "react"

export type WordPart = string | [string, string]

export function WordReveal({ parts, at = 0 }: { parts: WordPart[]; at?: number }) {
  let idx = at
  const nodes: React.ReactNode[] = []

  parts.forEach((part, pIdx) => {
    const text = typeof part === "string" ? part : part[0]
    const cls = typeof part === "string" ? "" : part[1]
    if (text === "\n") {
      nodes.push(<br key={`br-${pIdx}`} />)
      return
    }
    text
      .split(" ")
      .filter(Boolean)
      .forEach((word, wIdx) => {
        nodes.push(
          <React.Fragment key={`${pIdx}-${wIdx}`}>
            <span className={`ea-w${cls ? ` ${cls}` : ""}`} style={{ ["--i" as string]: idx++ }}>
              {word}
            </span>{" "}
          </React.Fragment>,
        )
      })
  })

  return <>{nodes}</>
}

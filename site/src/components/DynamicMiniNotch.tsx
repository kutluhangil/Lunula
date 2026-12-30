import { useEffect, useState } from "react"
import { Play } from "lucide-react"
import { LunulaCrescent } from "@/components/Icons"
import type { Lang } from "@/data/i18n"

interface SectionMeta {
  id: string
  tr: string
  en: string
}

const SECTIONS: SectionMeta[] = [
  { id: "canli-tur", tr: "Canlı Tur", en: "Live Tour" },
  { id: "vizyon", tr: "AI & Vizyon", en: "AI & Vision" },
  { id: "hikaye", tr: "Özellikler", en: "Features" },
  { id: "arsiv", tr: "Modül Arşivi", en: "Archive" },
  { id: "kurulum", tr: "Ücretsiz Kurulum", en: "Install Free" },
]

/**
 * Floating dynamic mini-notch pill that emerges at top-center once scrolled past Hero,
 * showing current section, circular scroll progress, and a 1-click Live Tour button.
 */
export function DynamicMiniNotch({ lang, snowOn }: { lang: Lang; snowOn: boolean }) {
  const [visible, setVisible] = useState(false)
  const [progress, setProgress] = useState(0)
  const [activeLabel, setActiveLabel] = useState(lang === "tr" ? "Lunula v4.4" : "Lunula v4.4")

  useEffect(() => {
    let raf = 0
    const update = () => {
      raf = 0
      const y = window.scrollY
      const maxScroll = Math.max(1, document.documentElement.scrollHeight - window.innerHeight)
      setVisible(y > 520)
      setProgress(Math.min(1, Math.max(0, y / maxScroll)))

      let current = lang === "tr" ? "Lunula v4.4" : "Lunula v4.4"
      for (const s of SECTIONS) {
        const el = document.getElementById(s.id)
        if (!el) continue
        const rect = el.getBoundingClientRect()
        if (rect.top <= window.innerHeight * 0.45) {
          current = lang === "tr" ? s.tr : s.en
        }
      }
      setActiveLabel(current)
    }

    const onScroll = () => {
      if (!raf) raf = requestAnimationFrame(update)
    }
    update()
    window.addEventListener("scroll", onScroll, { passive: true })
    return () => {
      if (raf) cancelAnimationFrame(raf)
      window.removeEventListener("scroll", onScroll)
    }
  }, [lang])

  const r = 7
  const circ = 2 * Math.PI * r
  const dash = circ * (1 - progress)

  return (
    <div
      className={`ea-mini-notch-wrap${visible ? " is-on" : ""}${snowOn ? " has-snow" : ""}`}
      aria-hidden={!visible}
    >
      <div className="ea-mini-notch">
        {snowOn && <span className="ea-snow-cap" aria-hidden="true" />}
        <span className="text-[#5fcfb8]">
          <LunulaCrescent size={14} />
        </span>
        <span className="text-[11.5px] font-semibold tracking-[-0.01em] text-white/95">
          {activeLabel}
        </span>
        <span className="h-3 w-px bg-white/15" />
        <svg width="18" height="18" viewBox="0 0 18 18" className="-rotate-90" aria-hidden="true">
          <circle cx="9" cy="9" r={r} fill="none" stroke="rgba(255,255,255,0.16)" strokeWidth="2" />
          <circle
            cx="9"
            cy="9"
            r={r}
            fill="none"
            stroke="#5fcfb8"
            strokeWidth="2"
            strokeLinecap="round"
            strokeDasharray={circ}
            strokeDashoffset={dash}
          />
        </svg>
        <a
          href="#canli-tur"
          className="inline-flex items-center gap-1 rounded-full bg-white/14 px-2.5 py-1 text-[10.5px] font-semibold text-white transition hover:bg-white/24"
        >
          <Play size={9} fill="currentColor" />
          {lang === "tr" ? "Dene" : "Try"}
        </a>
      </div>
    </div>
  )
}

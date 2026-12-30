import { useEffect, useRef, useState } from "react"
import {
  Check,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
  ChevronUp,
  CloudRain,
  Copy,
  Cpu,
  Download,
  Eye,
  Github,
  Globe,
  Heart,
  LayoutGrid,
  Mail,
  Moon,
  PenTool,
  Play,
  Snowflake,
  Sparkles,
  Sun,
} from "lucide-react"
import { COPY, type Lang, type TourChapter } from "@/data/i18n"
import { LunulaCardArt, type ArtCardId } from "@/components/artwork/LunulaCardArt"
import { DOODLE_PATHS, LunulaCrescent, PathIcon } from "@/components/Icons"
import { WordReveal } from "@/components/WordReveal"
import { LiveNotchTour } from "@/components/live-tour/LiveNotchTour"
import { SeasonalAtmosphere, type AtmosphereMode } from "@/components/SeasonalAtmosphere"
import { DynamicMiniNotch } from "@/components/DynamicMiniNotch"
import {
  ballsAtRest,
  clamp,
  easeInOutCubic,
  easeOutCubic,
  FOLDER_SLOTS,
  folderBox,
  HERO_DECK_COUNT,
  heroFanLayout,
  heroShowcaseLayout,
  heroStackLayout,
  invLerp,
  lerp,
  mixCard,
  mosaicHeroRect,
  mosaicTilePos,
  type PhysicsBall,
  stageProgress,
  stageScale,
  stepBalls,
  VISION_DECK_COUNT,
  visionFolderCardLayout,
  visionLineLayout,
  widthScale,
  wordLight,
} from "@/lib/choreography"

const HERO_CARDS: ArtCardId[] = [
  "claude-burn",
  "antigravity",
  "mcp",
  "glass",
  "codex",
  "music",
  "pocket",
  "totp",
]

const VISION_CARDS: (ArtCardId | null)[] = [
  "claude-burn",
  null,
  "mcp",
  "antigravity",
  "glass",
  "codex",
  "music",
]

const BAND_A: ArtCardId[] = [
  "claude-burn",
  "music",
  "antigravity",
  "pocket",
  "codex",
  "glass",
  "teleprompter",
  "totp",
  "timer",
  "clipboard",
  "mcp",
  "weather",
  "calendar",
  "sandbox",
  "spectrum",
  "claude-burn",
]

const BAND_B: ArtCardId[] = [
  "spectrum",
  "sandbox",
  "calendar",
  "weather",
  "mcp",
  "clipboard",
  "timer",
  "totp",
  "teleprompter",
  "glass",
  "codex",
  "pocket",
  "antigravity",
  "music",
  "claude-burn",
  "antigravity",
]

const MOSAIC_WALL: (ArtCardId | null)[] = [
  "claude-burn",
  "music",
  "pocket",
  "glass",
  "codex",
  "teleprompter",
  "totp",
  null,
  "antigravity",
  "timer",
  "clipboard",
  "mcp",
  "weather",
  "calendar",
  "sandbox",
]

const ARCHIVE_CARDS: { art: ArtCardId; chapter: TourChapter["id"] }[] = [
  { art: "claude-burn", chapter: "burnrate" },
  { art: "music", chapter: "music" },
  { art: "pocket", chapter: "pocket" },
  { art: "teleprompter", chapter: "teleprompter" },
  { art: "totp", chapter: "totp" },
  { art: "timer", chapter: "timer" },
  { art: "clipboard", chapter: "clipboard" },
  { art: "mcp", chapter: "sandbox" },
]

export function App({ initialLang }: { initialLang: Lang }) {
  const [lang, setLang] = useState<Lang>(initialLang)
  const [dark, setDark] = useState(false)
  const [atmosphere, setAtmosphere] = useState<AtmosphereMode>("snow")
  const [archiveIdx, setArchiveIdx] = useState(0)
  const [liked, setLiked] = useState(false)
  const [copiedIdx, setCopiedIdx] = useState<number | null>(null)
  const [tourJump, setTourJump] = useState<TourChapter["id"] | null>(null)

  const cycleAtmosphere = () => {
    const order: AtmosphereMode[] = ["snow", "rain", "stardust", "off"]
    setAtmosphere((prev) => order[(order.indexOf(prev) + 1) % order.length])
  }

  const handleMagneticMove = (e: React.PointerEvent<HTMLElement>) => {
    const rect = e.currentTarget.getBoundingClientRect()
    const x = ((e.clientX - rect.left) / Math.max(1, rect.width)) * 100
    const y = ((e.clientY - rect.top) / Math.max(1, rect.height)) * 100
    e.currentTarget.style.setProperty("--mx", `${x.toFixed(1)}%`)
    e.currentTarget.style.setProperty("--my", `${y.toFixed(1)}%`)
  }

  const rootRef = useRef<HTMLDivElement | null>(null)
  const navRef = useRef<HTMLElement | null>(null)
  const s1Ref = useRef<HTMLElement | null>(null)
  const s1PinRef = useRef<HTMLDivElement | null>(null)
  const heroRef = useRef<HTMLDivElement | null>(null)
  const showRef = useRef<HTMLDivElement | null>(null)
  const heroCardRefs = useRef<(HTMLDivElement | null)[]>([])

  const s2Ref = useRef<HTMLElement | null>(null)
  const s2PinRef = useRef<HTMLDivElement | null>(null)
  const whetherRef = useRef<HTMLDivElement | null>(null)
  const visionRef = useRef<HTMLDivElement | null>(null)
  const folderRef = useRef<HTMLDivElement | null>(null)
  const visionCardRefs = useRef<(HTMLDivElement | null)[]>([])

  const s3Ref = useRef<HTMLElement | null>(null)
  const s3PinRef = useRef<HTMLDivElement | null>(null)
  const orangeRef = useRef<HTMLDivElement | null>(null)
  const leadRef = useRef<HTMLDivElement | null>(null)
  const wallRefs = useRef<(HTMLDivElement | null)[]>([])

  const bandsRef = useRef<HTMLElement | null>(null)
  const bandARef = useRef<HTMLDivElement | null>(null)
  const bandBRef = useRef<HTMLDivElement | null>(null)

  const limeRef = useRef<HTMLElement | null>(null)
  const marqueeRef = useRef<HTMLDivElement | null>(null)
  const pileRef = useRef<HTMLDivElement | null>(null)
  const ballRefs = useRef<(HTMLSpanElement | null)[]>([])

  const copy = COPY[lang]
  const stageH = "100svh"
  const stageStyle = (mult: number) => ({ height: `calc(${stageH} * ${mult})` })

  useEffect(() => {
    document.documentElement.lang = lang
  }, [lang])

  useEffect(() => {
    const root = rootRef.current
    if (!root) return
    const mq = window.matchMedia("(prefers-reduced-motion: reduce)")
    let reduced = mq.matches
    const onMq = () => {
      reduced = mq.matches
      root.classList.toggle("ea-reduce", reduced)
      schedule()
    }
    root.classList.toggle("ea-reduce", reduced)
    root.classList.add("ea-ready")

    const startedAt = performance.now()
    let rafId = 0
    let lastFrame = startedAt

    const phys: { on: boolean; balls: PhysicsBall[]; W: number; H: number; started: boolean } = {
      on: false,
      balls: [],
      W: 0,
      H: 0,
      started: false,
    }

    const initBalls = () => {
      const box = pileRef.current
      if (!box || phys.started) return
      phys.started = true
      phys.W = box.clientWidth
      phys.H = box.clientHeight
      const r = phys.W < 500 ? 24 : 36
      phys.balls = ballRefs.current.map((_, idx) => ({
        x: r + phys.W * 0.04 + ((idx * 0.618 * phys.W * 0.3) % Math.max(40, phys.W * 0.3)),
        y: -60 - idx * 70 - (idx % 3) * 30,
        vx: (idx % 2 ? 1 : -1) * (40 + ((idx * 37) % 90)),
        vy: 0,
        a: (idx * 47) % 360,
        r,
      }))
      if (reduced || phys.balls.length === 0) {
        for (let k = 0; k < 900; k++) stepBalls(phys.balls, phys.W, phys.H, 1 / 120)
      } else {
        phys.on = true
      }
    }

    const paintBalls = () => {
      phys.balls.forEach((b, i) => {
        const el = ballRefs.current[i]
        if (el) {
          el.style.transform = `translate3d(${(b.x - b.r).toFixed(1)}px,${(b.y - b.r).toFixed(1)}px,0) rotate(${b.a.toFixed(1)}deg)`
        }
      })
    }

    const applyCard = (el: HTMLDivElement | null, t: ReturnType<typeof mixCard>, cw: number, ch: number) => {
      if (!el) return
      el.style.transform = `translate3d(${(t.x - cw / 2).toFixed(1)}px,${(t.y - ch / 2).toFixed(1)}px,0) perspective(1400px) rotateY(${t.ry.toFixed(2)}deg) rotate(${t.r.toFixed(2)}deg) scale(${t.s.toFixed(4)})`
      el.style.opacity = t.o.toFixed(3)
    }

    const toggleCls = (el: Element | null, cls: string, cond: boolean) => {
      if (el) el.classList.toggle(cls, cond)
    }

    const frame = (now: number) => {
      rafId = 0
      const dt = Math.min(0.05, (now - lastFrame) / 1000)
      lastFrame = now
      const elapsed = reduced ? 99 : (now - startedAt) / 1000
      const vw = root.clientWidth
      let needsNext = false

      toggleCls(navRef.current, "ea-solid", root.getBoundingClientRect().top < -40)

      // Stage 1: Hero 3D card deck -> showcase spread
      const s1 = s1Ref.current
      const s1Pin = s1PinRef.current
      if (s1 && s1Pin) {
        const ph = s1Pin.clientHeight
        const p = stageProgress(s1.getBoundingClientRect().top, s1.offsetHeight, ph)
        const introFan = easeInOutCubic(invLerp(elapsed, 1.15, 2.15))
        const collapseT = easeInOutCubic(invLerp(p, 0.06, 0.28))
        const fanMix = introFan * (1 - collapseT)
        const baseY = lerp(ph * (vw < 768 ? 0.6 : 0.65), ph * 0.8, easeInOutCubic(invLerp(p, 0.1, 0.34)))
        const slideT = easeInOutCubic(invLerp(p, 0.34, 0.46))
        const firstShow = heroShowcaseLayout(0, vw, ph)
        const cx = lerp(vw / 2, firstShow.x, slideT)
        const cy = lerp(baseY, firstShow.y, slideT)
        const riseT = easeOutCubic(invLerp(elapsed, 0.25, 1.15))

        for (let i = 0; i < HERO_DECK_COUNT; i++) {
          let cardT = mixCard(
            heroStackLayout(i, HERO_DECK_COUNT, cx, cy, vw, ph),
            heroFanLayout(i, HERO_DECK_COUNT, vw, ph),
            fanMix,
          )
          const spreadT = easeInOutCubic(invLerp(p, 0.44 + i * 0.02, 0.62 + i * 0.02))
          if (spreadT > 0) cardT = mixCard(cardT, heroShowcaseLayout(i, vw, ph), spreadT)
          if (i === HERO_DECK_COUNT - 1 && elapsed < 1.5) {
            cardT = {
              ...cardT,
              y: lerp(ph + 260, cardT.y, riseT),
              r: lerp(-32, cardT.r, easeInOutCubic(invLerp(elapsed, 0.5, 1.5))),
              ry: lerp(0, cardT.ry, riseT),
            }
          } else if (i < HERO_DECK_COUNT - 1) {
            cardT.o = invLerp(elapsed, 0.85, 1.05)
          }
          applyCard(heroCardRefs.current[i], cardT, 310, 140)
        }

        const heroEl = heroRef.current
        if (heroEl) {
          const foot = heroEl.querySelector<HTMLElement>(".ea-hero-foot")
          if (foot) {
            const c0 = heroFanLayout(0, HERO_DECK_COUNT, vw, ph)
            const bottomY = Math.max(
              heroFanLayout(5, HERO_DECK_COUNT, vw, ph).y,
              heroFanLayout(7, HERO_DECK_COUNT, vw, ph).y,
            )
            foot.style.top = `${(bottomY + 62 * c0.s + 26 - heroEl.offsetTop).toFixed(1)}px`
            foot.style.opacity = (1 - invLerp(p, 0.03, 0.12)).toFixed(3)
          }
          const lift = easeInOutCubic(invLerp(p, 0.04, 0.3))
          heroEl.style.transform = `translate3d(0,${(-lift * ph * 0.42).toFixed(1)}px,0)`
          heroEl.style.opacity = (1 - invLerp(p, 0.2, 0.34)).toFixed(3)
          heroEl.style.visibility = p > 0.36 ? "hidden" : "visible"
        }

        toggleCls(s1Pin, "ea-tags1", elapsed > 2.1 && p < 0.2)
        toggleCls(s1Pin, "ea-tags2", p > 0.68)
        toggleCls(showRef.current, "ea-in", p > 0.4)
        if (elapsed < 2.4) needsNext = true
      }

      // Stage 2: Whether text -> Folder Grid + Vision + Doodles
      const s2 = s2Ref.current
      const s2Pin = s2PinRef.current
      if (s2 && s2Pin) {
        const ph = s2Pin.clientHeight
        const p = stageProgress(s2.getBoundingClientRect().top, s2.offsetHeight, ph)
        const readP = invLerp(p, 0, 0.32)
        const sc = stageScale(vw, ph)
        const ox = vw * 0.5
        const oy = vw < 768 ? ph * 0.19 : ph * 0.21

        for (let i = 0; i < VISION_DECK_COUNT; i++) {
          const hop = Math.max(0, Math.sin(clamp(readP * 6 - (VISION_DECK_COUNT - 1 - i) * 0.7, 0, 1) * Math.PI))
          const visIdx = i > 1 ? i - 1 : i
          const col = visIdx % 3
          const row = Math.floor(visIdx / 3)
          const spreadX = vw < 768 ? (col - 1) * 112 * sc : (col - 1) * 265 * sc
          const spreadY = vw < 768 ? (row - 0.5) * 52 * sc : (row - 0.5) * 76 * sc
          let cardT = {
            x: ox + spreadX + hop * 16 * sc * (i % 2 ? 1 : -1),
            y: oy + spreadY - hop * 18 * sc,
            s: (vw < 768 ? 0.48 : 0.76) * sc,
            r: (col - 1) * 2 + (row === 0 ? -1 : 1) + Math.sin(readP * 6 + i) * 1.6,
            ry: -3,
            o: i === 1 ? 0 : 1,
          }
          const lineT = easeInOutCubic(invLerp(p, 0.34 + i * 0.015, 0.52 + i * 0.015))
          if (lineT > 0) cardT = mixCard(cardT, visionLineLayout(i, vw, ph), lineT)
          if (i === 1) cardT.o = invLerp(p, 0.36, 0.46) * (1 - invLerp(p, 0.58, 0.66))
          const slot = Math.max(0, FOLDER_SLOTS[i])
          const folderT = easeInOutCubic(invLerp(p, 0.6 + slot * 0.015, 0.78 + slot * 0.015))
          if (folderT > 0 && i !== 1) cardT = mixCard(cardT, visionFolderCardLayout(i, vw, ph), folderT)
          applyCard(visionCardRefs.current[i], cardT, i === 1 ? 260 : 280, i === 1 ? 186 : 120)
        }

        const sw = s2Pin.querySelectorAll<HTMLElement>(".ea-sw")
        sw.forEach((el, idx) => {
          el.style.opacity = wordLight(reduced ? 1 : readP, idx, sw.length).toFixed(3)
        })

        const wh = whetherRef.current
        if (wh) {
          const fade = invLerp(p, 0.3, 0.4)
          wh.style.opacity = (1 - fade).toFixed(3)
          wh.style.transform = `translate3d(0,${(-fade * 60).toFixed(1)}px,0)`
          wh.style.visibility = p > 0.42 ? "hidden" : "visible"
        }

        const fl = folderRef.current
        if (fl) {
          const box = folderBox(vw, ph)
          const show = easeOutCubic(invLerp(p, 0.6, 0.74))
          fl.style.left = `${box.x.toFixed(1)}px`
          fl.style.top = `${box.y.toFixed(1)}px`
          fl.style.width = `${box.w.toFixed(1)}px`
          fl.style.height = `${(box.head + 3 * box.cellH + 2 * box.gap + (vw < 768 ? 16 : 24 * sc)).toFixed(1)}px`
          fl.style.opacity = show.toFixed(3)
          fl.style.transform = `translate3d(0,${((1 - show) * 40).toFixed(1)}px,0)`
        }

        toggleCls(visionRef.current, "ea-in", p > 0.66)
        toggleCls(s2Pin, "ea-doodled", p > 0.7)
      }

      // Stage 3: Featured Orange Card -> 15-card Mosaic Wall
      const s3 = s3Ref.current
      const s3Pin = s3PinRef.current
      if (s3 && s3Pin) {
        const ph = s3Pin.clientHeight
        const p = stageProgress(s3.getBoundingClientRect().top, s3.offsetHeight, ph)
        const rect = mosaicHeroRect(p, vw, ph)
        const oc = orangeRef.current
        if (oc) {
          oc.style.left = `${rect.x.toFixed(1)}px`
          oc.style.top = `${rect.y.toFixed(1)}px`
          oc.style.width = `${rect.w.toFixed(1)}px`
          oc.style.height = `${rect.h.toFixed(1)}px`
          oc.style.borderRadius = `${rect.rad.toFixed(1)}px`
        }
        toggleCls(s3Pin, "ea-card-on", p > 0.52)

        const lead = leadRef.current
        if (lead) {
          lead.style.transform = `translate3d(-50%,${(-invLerp(p, 0, 0.4) * ph * 0.4).toFixed(1)}px,0)`
          lead.style.opacity = (1 - invLerp(p, 0.12, 0.32)).toFixed(3)
        }

        const sc = stageScale(vw, ph)
        const tw = vw < 768 ? vw * 0.44 : 256 * sc
        const th = vw < 768 ? 72 : 108 * sc
        wallRefs.current.forEach((tile, idx) => {
          if (!tile) return
          const pos = mosaicTilePos(idx, vw, ph)
          const k = easeOutCubic(invLerp(p, 0.35 + (idx % 5) * 0.03, 0.55 + (idx % 5) * 0.03))
          const ox = (pos.x - vw / 2) * (1 - k) * 0.5
          const oy = (pos.y - ph * 0.53) * (1 - k) * 0.5
          tile.style.width = `${tw.toFixed(1)}px`
          tile.style.height = `${th.toFixed(1)}px`
          tile.style.transform = `translate3d(${(pos.x - tw / 2 + ox).toFixed(1)}px,${(pos.y - th / 2 + oy).toFixed(1)}px,0) scale(${(0.7 + 0.3 * k).toFixed(3)})`
          tile.style.opacity = k.toFixed(3)
        })
      }

      // Dual scrolling bands
      const bands = bandsRef.current
      if (bands) {
        const r = bands.getBoundingClientRect()
        const vh = window.innerHeight
        const p = clamp((vh - r.top) / (vh + r.height))
        const ws = widthScale(vw)
        if (bandARef.current) {
          bandARef.current.style.transform = `translate3d(${(40 * ws - p * 420 * ws).toFixed(1)}px,0,0)`
        }
        if (bandBRef.current) {
          bandBRef.current.style.transform = `translate3d(${(-380 * ws + p * 420 * ws).toFixed(1)}px,0,0)`
        }
      }

      // Lime marquee + 2D physics balls
      const lime = limeRef.current
      if (lime) {
        const r = lime.getBoundingClientRect()
        const vh = window.innerHeight
        const track = marqueeRef.current
        if (track) {
          const half = track.scrollWidth / 2 || 1
          const offset = (((window.scrollY * 0.6 + (reduced ? 0 : elapsed * 40)) % half) + half) % half
          track.style.transform = `translate3d(${(-offset).toFixed(1)}px,0,0)`
          if (!reduced && r.bottom > 0 && r.top < vh) needsNext = true
        }
        if (r.top < vh * 0.72 && r.bottom > 0) initBalls()
      }

      if (phys.on) {
        for (let step = 0; step < 4; step++) stepBalls(phys.balls, phys.W, phys.H, dt / 4)
        if (ballsAtRest(phys.balls) && phys.balls.every((b) => b.y > 0)) {
          phys.on = false
        } else {
          needsNext = true
        }
      }
      if (phys.started) paintBalls()

      if (needsNext) rafId = requestAnimationFrame(frame)
    }

    const schedule = () => {
      if (!rafId) rafId = requestAnimationFrame(frame)
    }
    schedule()

    const onPointerMove = (ev: PointerEvent) => {
      const box = pileRef.current
      if (!box || !phys.started || reduced) return
      const rect = box.getBoundingClientRect()
      const px = ev.clientX - rect.left
      const py = ev.clientY - rect.top
      let hit = false
      for (const b of phys.balls) {
        const dx = b.x - px
        const dy = b.y - py
        const dist = Math.hypot(dx, dy)
        if (dist < b.r * 2.2) {
          b.vx += (dx / (dist || 1)) * 520
          b.vy -= 520 + Math.random() * 300
          hit = true
        }
      }
      if (hit) {
        phys.on = true
        schedule()
      }
    }

    const pileBox = pileRef.current
    pileBox?.addEventListener("pointermove", onPointerMove)

    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (e.isIntersecting) e.target.classList.add("ea-in")
        }
      },
      { rootMargin: "0px 0px -10% 0px", threshold: 0.1 },
    )
    root.querySelectorAll("[data-rv]").forEach((el) => io.observe(el))

    const onResize = () => {
      if (pileRef.current && phys.started) {
        phys.W = pileRef.current.clientWidth
        phys.H = pileRef.current.clientHeight
        phys.on = true
      }
      schedule()
    }

    window.addEventListener("scroll", schedule, { passive: true })
    window.addEventListener("resize", onResize)
    mq.addEventListener("change", onMq)

    const heroTimer = window.setTimeout(() => heroRef.current?.classList.add("ea-in"), reduced ? 0 : 120)

    return () => {
      cancelAnimationFrame(rafId)
      window.clearTimeout(heroTimer)
      io.disconnect()
      pileBox?.removeEventListener("pointermove", onPointerMove)
      window.removeEventListener("scroll", schedule)
      window.removeEventListener("resize", onResize)
      mq.removeEventListener("change", onMq)
    }
  }, [])

  const openTourChapter = (ch: TourChapter["id"]) => {
    setTourJump(ch)
    document.getElementById("canli-tur")?.scrollIntoView({ behavior: "smooth" })
  }

  const handleInstallCard = (idx: number, cmd: string) => {
    if (cmd.startsWith("https://")) {
      window.open(cmd, "_blank", "noopener,noreferrer")
      return
    }
    navigator.clipboard?.writeText(cmd).catch(() => {})
    setCopiedIdx(idx)
    window.setTimeout(() => setCopiedIdx(null), 1800)
  }

  const trustIcons = [Cpu, Sparkles, LayoutGrid, Eye, Heart, PenTool, Globe, Cpu, Sparkles, LayoutGrid, Eye, Globe]

  const atmoTitle =
    atmosphere === "snow"
      ? lang === "tr"
        ? "Atmosfer: Kar"
        : "Atmosphere: Snow"
      : atmosphere === "rain"
        ? lang === "tr"
          ? "Atmosfer: Yağmur"
          : "Atmosphere: Rain"
        : atmosphere === "stardust"
          ? lang === "tr"
            ? "Atmosfer: Yıldız Tozu"
            : "Atmosphere: Stardust"
          : lang === "tr"
            ? "Atmosfer: Kapalı"
            : "Atmosphere: Off"

  return (
    <div ref={rootRef} className={`ea-root${dark ? " ea-dark" : ""}${atmosphere === "snow" ? " ea-snow-on" : ""}`}>
      <SeasonalAtmosphere mode={atmosphere} dark={dark} />
      <DynamicMiniNotch lang={lang} snowOn={atmosphere === "snow"} />
      {/* Header (identical Easel layout) */}
      <header ref={navRef} className="ea-nav">
        <a className="ea-brand" href="#top" aria-label="Lunula">
          <span className="ea-logo">
            <LunulaCrescent size={22} />
          </span>
          Lunula
        </a>

        <nav className="ea-links" aria-label="Main">
          {copy.nav.links.map((item) => (
            <a key={item.label} className="ea-link" href={item.href}>
              {item.dot && <i className="ea-dot" aria-hidden="true" />}
              {item.label}
            </a>
          ))}
        </nav>

        <div className="ea-tools">
          <button
            type="button"
            className={`ea-round ea-atmo-btn${atmosphere !== "off" ? " is-active" : ""}`}
            aria-label={atmoTitle}
            title={atmoTitle}
            onClick={cycleAtmosphere}
          >
            {atmosphere === "snow" ? (
              <Snowflake size={14} />
            ) : atmosphere === "rain" ? (
              <CloudRain size={14} />
            ) : atmosphere === "stardust" ? (
              <Sparkles size={14} />
            ) : (
              <span className="text-[10px] opacity-50">○</span>
            )}
          </button>
          <button
            type="button"
            className="ea-round"
            aria-label="Switch language"
            onClick={() => setLang((l) => (l === "tr" ? "en" : "tr"))}
          >
            {copy.nav.langSwitch}
          </button>
          <a
            className="ea-round"
            href="https://github.com/kutluhangil/Lunula"
            target="_blank"
            rel="noopener noreferrer"
            aria-label={copy.nav.githubLabel}
          >
            <Github size={15} />
          </a>
          <button
            type="button"
            className="ea-round"
            aria-label={dark ? copy.nav.themeLight : copy.nav.themeDark}
            aria-pressed={dark}
            onClick={() => setDark((d) => !d)}
          >
            {dark ? <Sun size={15} /> : <Moon size={15} />}
          </button>
        </div>
      </header>

      {/* Stage 1: Hero + 3D Scroll Card Deck -> Selected Work Showcase */}
      <section ref={s1Ref} id="top" className="ea-stage" style={stageStyle(3.4)} aria-label="Hero">
        <div ref={s1PinRef} className="ea-pin" style={{ height: stageH }}>
          <div ref={heroRef} className="ea-hero">
            <h1 className="ea-h1">
              <WordReveal parts={[copy.hero.line1, "\n", copy.hero.line2]} />
            </h1>
            <div className="ea-hero-foot">
              <p className="ea-fade" style={{ ["--d" as string]: "1.5s" }}>
                {copy.hero.sub}
              </p>
              <div className="ea-btns ea-fade" style={{ ["--d" as string]: "1.65s" }}>
                <a className="ea-btn" href="#canli-tur">
                  <Play size={11} fill="currentColor" />
                  {copy.hero.primaryCta}
                </a>
                <a className="ea-ghost" href="#kurulum">
                  {copy.hero.secondaryCta}
                </a>
              </div>
            </div>
          </div>

          <span className="ea-tag ea-t1 ea-blue">{copy.hero.tags[0]}</span>
          <span className="ea-tag ea-t2 ea-mint">{copy.hero.tags[1]}</span>

          <div ref={showRef} id="work" className="ea-show">
            <p className="ea-eyebrow">
              <WordReveal parts={[copy.show.eyebrow]} />
            </p>
            <h2 className="ea-h2 ea-big">
              <WordReveal parts={[copy.show.line1, "\n", [copy.show.accentLine, "ea-red"], "\n", copy.show.line3]} at={2} />
            </h2>
            <p className="ea-body ea-wrapp">
              <WordReveal parts={[copy.show.body]} at={8} />
            </p>
            <div className="ea-btns ea-late">
              <a className="ea-btn" href="#canli-tur">
                {copy.show.primaryCta}
              </a>
              <a className="ea-ghost" href="#hikaye">
                {copy.show.secondaryCta}
              </a>
            </div>
          </div>

          <span className="ea-tag ea-t3 ea-redtag">{copy.hero.tags[2]}</span>
          <span className="ea-tag ea-t4 ea-ink">{copy.hero.tags[3]}</span>

          <div className="ea-updown" aria-hidden="true">
            <ChevronUp size={13} />
            <ChevronDown size={13} />
          </div>

          <div className="ea-deck" aria-hidden="true">
            {HERO_CARDS.map((cardId, i) => (
              <div
                key={`${cardId}-${i}`}
                ref={(el) => {
                  heroCardRefs.current[i] = el
                }}
                className="ea-card ea-c1"
              >
                <LunulaCardArt id={cardId} />
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Section 2: Gate — Perde-style Live Interactive Lunula Demo */}
      <section id="canli-tur" className="ea-sec ea-gate" aria-label={copy.gate.eyebrow}>
        <div className="ea-wrap">
          <div data-rv className="ea-gate-head">
            <p className="ea-eyebrow">
              <WordReveal parts={[copy.gate.eyebrow]} />
            </p>
            <h2 className="ea-h2">
              <WordReveal parts={[copy.gate.line1, "\n", copy.gate.line2]} at={3} />
            </h2>
            <span className="ea-tag ea-ink ea-pop ea-t5">{copy.gate.tag}</span>
          </div>

          <LiveNotchTour copy={copy.gate} lang={lang} externalChapter={tourJump} snowOn={atmosphere === "snow"} />
        </div>
      </section>

      {/* Section 3: Trust / Integrations Marquee */}
      <section className="ea-sec ea-trust" aria-label="Integrations">
        <div className="ea-wrap" data-rv>
          <div className="ea-trust-head">
            <div>
              <h2 className="ea-h3">
                <WordReveal parts={[copy.trust.headingLead, [copy.trust.headingAccent, "ea-grey"]]} />
              </h2>
              <p className="ea-small ea-late">{copy.trust.sub}</p>
            </div>
            <div className="ea-mini-arrows" aria-hidden="true">
              <ChevronLeft size={14} />
              <ChevronRight size={14} />
            </div>
          </div>
        </div>

        <div className="ea-logos">
          <div className="ea-logos-track">
            {[0, 1].map((dup) =>
              copy.trust.items.map((label, idx) => {
                const Icon = trustIcons[idx % trustIcons.length]
                return (
                  <span key={`${dup}-${label}`} className="ea-logo-item" aria-hidden={dup === 1}>
                    <Icon size={17} />
                    {label}
                  </span>
                )
              }),
            )}
          </div>
        </div>
      </section>

      {/* Stage 2: Word-lit Manifesto -> Folder Grid + Vision + Floating Doodles */}
      <section ref={s2Ref} id="vizyon" className="ea-stage" style={stageStyle(3.8)} aria-label="Vision">
        <div ref={s2PinRef} className="ea-pin" style={{ height: stageH }}>
          <div ref={whetherRef} className="ea-whether">
            <p className="ea-ink-text">
              {copy.vision.whetherA.split(" ").map((w, i) => (
                <span key={`a-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
              <span className="ea-chip ea-sw">
                <LunulaCardArt id="claude-burn" inline />
              </span>{" "}
              {copy.vision.whetherBrand.split(" ").map((w, i) => (
                <span key={`br-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
              <br />
              {copy.vision.whetherB.split(" ").map((w, i) => (
                <span key={`b-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
              <span className="ea-sw ea-mintw">{copy.vision.whetherMint} </span>
              {copy.vision.whetherMid.split(" ").map((w, i) => (
                <span key={`m-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
              <br />
              {copy.vision.whetherC.split(" ").map((w, i) => (
                <span key={`c-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
              <span className="ea-chip ea-sw">
                <LunulaCardArt id="antigravity" inline />
              </span>{" "}
              {copy.vision.whetherEnd.split(" ").map((w, i) => (
                <span key={`d-${i}`} className="ea-sw">
                  {w}{" "}
                </span>
              ))}
            </p>
            <div className="ea-iconrow" aria-hidden="true">
              <span>
                <Eye size={13} />
              </span>
              <span>
                <LayoutGrid size={13} />
              </span>
              <span>
                <Sparkles size={13} />
              </span>
            </div>
            <span className="ea-tag ea-ink ea-t6">{copy.vision.tags[0]}</span>
            <span className="ea-tag ea-blue ea-t7">{copy.vision.tags[1]}</span>
          </div>

          <div ref={folderRef} className="ea-folder" aria-hidden="true">
            <div className="ea-folder-tab">
              <span>{copy.vision.folderTop}</span>
              <b>
                <i className="ea-dot" /> {copy.vision.folderAction}
              </b>
            </div>
            <div className="ea-folder-bar">
              <span>{copy.vision.folderBottom}</span>
            </div>
          </div>

          <div ref={visionRef} className="ea-vision">
            <span className="ea-eye">
              <Eye size={16} />
            </span>
            <h2 className="ea-h2 ea-mid">
              <WordReveal parts={[copy.vision.heading1, "\n", copy.vision.heading2]} />
            </h2>
            <p className="ea-small ea-wrapv">
              <WordReveal parts={[copy.vision.sub]} at={5} />
            </p>
            <a className="ea-textlink ea-late" href="#hikaye">
              {copy.vision.cta}
            </a>
          </div>

          <div className="ea-doodles" aria-hidden="true">
            {DOODLE_PATHS.slice(0, 9).map((d, i) => (
              <span key={i} className="ea-doodle" style={{ ["--i" as string]: i }}>
                <PathIcon d={d} size={40} stroke={1.3} />
              </span>
            ))}
          </div>

          <div className="ea-deck" aria-hidden="true">
            {VISION_CARDS.map((cardId, i) =>
              cardId === null ? (
                <div
                  key="info-card"
                  ref={(el) => {
                    visionCardRefs.current[i] = el
                  }}
                  className="ea-card ea-info"
                >
                  <span className="ea-info-dot" />
                  <b>
                    {copy.vision.infoTitle1}
                    <br />
                    {copy.vision.infoTitle2}
                  </b>
                  <small>{copy.vision.infoBadge}</small>
                  <p>{copy.vision.infoBody}</p>
                </div>
              ) : (
                <div
                  key={`v-${cardId}-${i}`}
                  ref={(el) => {
                    visionCardRefs.current[i] = el
                  }}
                  className="ea-card ea-c2"
                >
                  <LunulaCardArt id={cardId} />
                </div>
              ),
            )}
          </div>
          <span className="ea-tag ea-orange ea-t8">{copy.vision.tags[2]}</span>
        </div>
      </section>

      {/* Section 5: Dual Opposite-Scrolling Bands */}
      <section ref={bandsRef} className="ea-bands" aria-label="Workflows">
        <div ref={bandARef} className="ea-band ea-band-a" aria-hidden="true">
          {BAND_A.map((id, i) => (
            <span key={`ba-${i}`} className="ea-av" style={{ ["--y" as string]: `${((i * 37) % 5) * 12 - 24}px` }}>
              <LunulaCardArt id={id} compact />
            </span>
          ))}
        </div>

        <div className="ea-bands-mid" data-rv>
          <span className="ea-spark" aria-hidden="true">
            <LunulaCrescent size={18} />
          </span>
          <h2 className="ea-h2 ea-center">
            <WordReveal parts={[copy.bands.heading1, "\n", copy.bands.heading2]} />
          </h2>
          <p className="ea-small ea-center">
            <WordReveal parts={[copy.bands.sub]} at={6} />
          </p>
        </div>

        <div ref={bandBRef} className="ea-band ea-band-b" aria-hidden="true">
          {BAND_B.map((id, i) => (
            <span key={`bb-${i}`} className="ea-av" style={{ ["--y" as string]: `${((i * 53) % 5) * 12 - 24}px` }}>
              <LunulaCardArt id={id} compact />
            </span>
          ))}
        </div>
      </section>

      {/* Section 6: Asymmetric Bento Story */}
      <section id="hikaye" className="ea-sec ea-story" aria-label="Features">
        <div className="ea-wrap">
          <div data-rv className="ea-center-head">
            <p className="ea-eyebrow">
              <WordReveal parts={[copy.story.eyebrowLead, [copy.story.eyebrowAccent, "ea-bluew"]]} />
            </p>
            <h2 className="ea-h2 ea-center">
              <WordReveal parts={[copy.story.heading1, "\n", copy.story.heading2]} at={3} />
            </h2>
          </div>

          <div className="ea-bento">
            <div className="ea-col">
              <article className="ea-bcard ea-b1" data-rv>
                <span className="ea-label">
                  <Play size={9} fill="currentColor" /> {copy.story.cards.playLabel}
                </span>
                <div className="ea-pile" aria-hidden="true">
                  <div className="ea-pile-item">
                    <LunulaCardArt id="claude-burn" />
                  </div>
                  <div className="ea-pile-item">
                    <LunulaCardArt id="mcp" />
                  </div>
                  <div className="ea-pile-item">
                    <LunulaCardArt id="codex" />
                  </div>
                  <span className="ea-tag ea-blue ea-t9">@burnrate</span>
                </div>
                <h3 className="ea-h4">{copy.story.cards.c1Title}</h3>
                <p className="ea-small">{copy.story.cards.c1Body}</p>
                <button type="button" className="ea-chipbtn" onClick={() => openTourChapter("burnrate")}>
                  {copy.story.cards.c1Cta}
                </button>
              </article>

              <article className="ea-bcard ea-img" data-rv>
                <div className="ea-photo ea-capsule-stage">
                  <div className="flex flex-col items-center gap-3.5">
                    <LunulaCardArt id="pocket" />
                    <div className="flex flex-wrap items-center justify-center gap-3">
                      <LunulaCardArt id="clipboard" compact />
                      <LunulaCardArt id="timer" compact />
                    </div>
                  </div>
                </div>
                <h3 className="ea-h4">{copy.story.cards.c2Title}</h3>
                <p className="ea-small">{copy.story.cards.c2Body}</p>
                <button type="button" className="ea-chipbtn" onClick={() => openTourChapter("pocket")}>
                  {copy.story.cards.c2Cta}
                </button>
              </article>
            </div>

            <div className="ea-col ea-col-r">
              <article className="ea-bcard ea-img" data-rv>
                <div className="ea-photo ea-capsule-stage ea-capsule-stage-cool">
                  <div className="flex flex-col items-center gap-3.5">
                    <LunulaCardArt id="glass" />
                    <LunulaCardArt id="music" />
                  </div>
                </div>
                <h3 className="ea-h4">{copy.story.cards.c3Title}</h3>
                <p className="ea-small">{copy.story.cards.c3Body}</p>
                <button type="button" className="ea-chipbtn" onClick={() => openTourChapter("music")}>
                  {copy.story.cards.c3Cta}
                </button>
              </article>

              <article className="ea-bcard ea-phone-wrap" data-rv>
                <span className="ea-pen" aria-hidden="true">
                  <PenTool size={13} />
                </span>
                <div
                  className="ea-phone"
                  onClick={() => openTourChapter("teleprompter")}
                  role="button"
                  tabIndex={0}
                  onKeyDown={(e) => e.key === "Enter" && openTourChapter("teleprompter")}
                >
                  <small>{copy.story.cards.phoneKicker}</small>
                  <div className="my-2 flex flex-col items-center gap-3">
                    <LunulaCardArt id="teleprompter" compact />
                    <LunulaCardArt id="totp" compact />
                  </div>
                  <b>{copy.story.cards.phoneBold}</b>
                  <em>{copy.story.cards.phoneSub}</em>
                  <small>{copy.story.cards.phoneFoot}</small>
                </div>
              </article>
            </div>
          </div>
        </div>
      </section>

      {/* Section 7: Horizontal Module Archive Rail */}
      <section id="arsiv" className="ea-sec ea-market" aria-label="Archive">
        <div className="ea-wrap">
          <div className="ea-market-grid">
            <div data-rv className="ea-market-head">
              <p className="ea-eyebrow">
                <WordReveal parts={[copy.archive.eyebrowLead, [copy.archive.eyebrowAccent, "ea-purplew"]]} />
              </p>
              <h2 className="ea-h2">
                <WordReveal parts={[copy.archive.heading1, "\n", copy.archive.heading2]} at={2} />
              </h2>
              <p className="ea-small ea-wrapm">
                <WordReveal parts={[copy.archive.sub]} at={4} />
              </p>
              <div className="ea-mini-arrows ea-arc-arrows">
                <button
                  type="button"
                  aria-label={copy.archive.prev}
                  onClick={() => setArchiveIdx((i) => Math.max(0, i - 1))}
                  disabled={archiveIdx === 0}
                >
                  <ChevronLeft size={16} />
                </button>
                <button
                  type="button"
                  aria-label={copy.archive.next}
                  onClick={() => setArchiveIdx((i) => Math.min(ARCHIVE_CARDS.length - 3, i + 1))}
                  disabled={archiveIdx >= ARCHIVE_CARDS.length - 3}
                >
                  <ChevronRight size={16} />
                </button>
              </div>
            </div>

            <div className="ea-market-right" data-rv>
              <a className="ea-viewall" href="#canli-tur">
                {copy.archive.viewAll}
              </a>
              <div className="ea-rail">
                <div className="ea-rail-track" style={{ ["--ci" as string]: archiveIdx }}>
                  {copy.archive.items.map((item, idx) => (
                    <figure
                      key={item.id}
                      className="ea-arc cursor-pointer"
                      style={{ ["--i" as string]: idx }}
                      onClick={() => openTourChapter(ARCHIVE_CARDS[idx].chapter)}
                    >
                      <div className="ea-droplet-glare" onPointerMove={handleMagneticMove}>
                        <LunulaCardArt id={ARCHIVE_CARDS[idx].art} />
                      </div>
                      <figcaption>{item.title}</figcaption>
                    </figure>
                  ))}
                </div>
              </div>
              <div className="ea-progress" aria-hidden="true">
                <i style={{ ["--ci" as string]: archiveIdx }} />
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Stage 3: Featured Release Mosaic Wall */}
      <section ref={s3Ref} className="ea-stage" style={stageStyle(3)} aria-label="Featured release">
        <div ref={s3PinRef} className="ea-pin" style={{ height: stageH }}>
          <div ref={leadRef} className="ea-lead">
            <p className="ea-eyebrow">
              {copy.mosaic.eyebrowLead} <span className="ea-orangew">{copy.mosaic.eyebrowAccent}</span>
            </p>
            <h2 className="ea-h2 ea-center">
              {copy.mosaic.heading1}
              <br />
              {copy.mosaic.heading2}
            </h2>
            <p className="ea-small ea-center">{copy.mosaic.sub}</p>
          </div>

          {MOSAIC_WALL.map((id, idx) =>
            id ? (
              <div
                key={`mw-${idx}`}
                ref={(el) => {
                  wallRefs.current[idx] = el
                }}
                className="ea-wall"
                aria-hidden="true"
              >
                <LunulaCardArt id={id} compact />
              </div>
            ) : null,
          )}

          <div ref={orangeRef} className="ea-orange-card">
            <div
              className="flex h-full w-full flex-col items-center justify-center gap-3.5 p-6 text-center"
              style={{ background: "radial-gradient(circle at 25% 18%, #f87b33 0%, #ea4b17 58%, #9b2209 125%)" }}
            >
              <LunulaCardArt id="claude-burn" compact />
              <LunulaCardArt id="mcp" compact />
              <LunulaCardArt id="glass" compact />
            </div>
            <div className="ea-orange-ui">
              <span className="ea-tag ea-redtag ea-t10">@lunula</span>
              <button
                type="button"
                className={`ea-like${liked ? " on" : ""}`}
                aria-pressed={liked}
                onClick={() => setLiked((l) => !l)}
              >
                <Heart size={11} fill={liked ? "currentColor" : "none"} />
                {liked ? copy.mosaic.liked : copy.mosaic.like}
              </button>
              <div className="ea-by">
                <span className="grid h-7 w-7 place-items-center rounded-lg bg-black/50 text-[#f5d27a]">
                  <LunulaCrescent size={16} />
                </span>
                <span>
                  <b>{copy.mosaic.byTitle}</b>
                  <small>{copy.mosaic.bySub}</small>
                </span>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Section 9: 3 Fanned Free Install Cards + Direct DMG Download Panel */}
      <section id="kurulum" className="ea-sec ea-price" aria-label="Install">
        <div className="ea-wrap ea-price-grid">
          <div data-rv>
            <span className="ea-eye">
              <Download size={16} />
            </span>
            <h2 className="ea-h3">
              <WordReveal parts={[copy.install.heading]} />
            </h2>
            <p className="ea-small ea-wrapp">
              <WordReveal parts={[copy.install.sub]} at={1} />
            </p>
            {copiedIdx !== null && (
              <p className="mt-3 inline-flex items-center gap-1.5 rounded-full bg-[#32d74b]/15 px-3 py-1 text-xs font-medium text-[#16a34a]">
                <Check size={12} /> {copy.install.copied}
              </p>
            )}
          </div>

          <div className="ea-plans" data-rv>
            {copy.install.cards.map((card, i) => (
              <button
                key={card.label}
                type="button"
                onClick={() => handleInstallCard(i, card.cmd)}
                className={`ea-plan ea-p${i + 1}`}
              >
                <small>{card.label}</small>
                {card.badge && <span className="ea-pop-pill">{card.badge}</span>}
                <b>
                  <sup>$</sup>
                  {card.price}
                  <small>{card.unit}</small>
                </b>
                <em>{card.sub}</em>
              </button>
            ))}
          </div>
        </div>

        {/* Direct DMG Package & 3-Step macOS Install Guide */}
        <div className="ea-wrap mt-10">
          <div className="ea-dmg-box" data-rv>
            <div className="flex flex-wrap items-start justify-between gap-4">
              <div>
                <span className="inline-flex items-center gap-1.5 rounded-full bg-[#32d74b]/15 px-3 py-1 font-mono text-[11px] font-semibold text-[#16a34a]">
                  <span className="h-1.5 w-1.5 rounded-full bg-[#22c55e]" />
                  {copy.install.dmg.badge}
                </span>
                <h3 className="ea-h3 mt-2.5">{copy.install.dmg.title}</h3>
                <p className="ea-small mt-1">{copy.install.dmg.meta}</p>
              </div>
              <div className="flex flex-wrap items-center gap-2.5">
                <a
                  className="ea-btn"
                  href={copy.install.dmg.downloadUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  <Download size={13} />
                  {copy.install.dmg.downloadCta}
                </a>
                <button
                  type="button"
                  onClick={() => handleInstallCard(98, copy.install.dmg.sha256)}
                  className="inline-flex h-10 items-center gap-1.5 rounded-full border border-[var(--line)] bg-[var(--bg)] px-4 text-xs font-medium text-[var(--ink)] transition hover:border-[var(--ink)]"
                >
                  <Copy size={12} />
                  {copy.install.dmg.copySha}
                </button>
              </div>
            </div>

            <div className="mt-5 grid gap-5 md:grid-cols-[1.25fr_0.75fr]">
              <div>
                <div className="text-xs font-semibold uppercase tracking-[0.14em] text-[var(--mute)]">
                  {copy.install.dmg.stepsTitle}
                </div>
                <ol className="mt-2.5 space-y-2 text-[13px] leading-relaxed text-[var(--ink)]">
                  <li>
                    <span className="mr-2 inline-grid h-5 w-5 place-items-center rounded-full bg-[var(--ink)] text-[10px] font-bold text-[var(--bg)]">
                      1
                    </span>
                    {copy.install.dmg.steps[0]}
                  </li>
                  <li>
                    <span className="mr-2 inline-grid h-5 w-5 place-items-center rounded-full bg-[var(--ink)] text-[10px] font-bold text-[var(--bg)]">
                      2
                    </span>
                    {copy.install.dmg.steps[1]}
                    <div className="mt-2 flex items-center justify-between gap-2 rounded-xl bg-[#0a0a0c] px-3.5 py-2.5 font-mono text-[11.5px] text-[#f5f5f7]">
                      <code className="truncate">{copy.install.dmg.quarantineCmd}</code>
                      <button
                        type="button"
                        onClick={() => handleInstallCard(99, copy.install.dmg.quarantineCmd)}
                        className="inline-flex shrink-0 items-center gap-1 rounded-full bg-white/14 px-2.5 py-1 text-[10.5px] font-semibold text-white transition hover:bg-white/24"
                      >
                        <Copy size={10} />
                        {copy.install.dmg.copyCmd}
                      </button>
                    </div>
                  </li>
                  <li>
                    <span className="mr-2 inline-grid h-5 w-5 place-items-center rounded-full bg-[var(--ink)] text-[10px] font-bold text-[var(--bg)]">
                      3
                    </span>
                    {copy.install.dmg.steps[2]}
                  </li>
                </ol>
              </div>

              <div className="flex flex-col justify-between gap-3 rounded-2xl border border-[var(--line)] bg-[var(--bg)] p-4">
                <div>
                  <div className="font-mono text-[10.5px] font-semibold uppercase tracking-wider text-[var(--mute)]">
                    {copy.install.dmg.shaLabel}
                  </div>
                  <div className="mt-1 break-all font-mono text-[11px] leading-snug text-[var(--ink)]">
                    {copy.install.dmg.sha256}
                  </div>
                </div>
                <div className="border-t border-[var(--line)] pt-3 text-[12px] leading-relaxed text-[var(--mute)]">
                  {copy.install.dmg.masNote}
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Section 10: Lime Band + Interactive 2D Physics Balls */}
      <section ref={limeRef} className="ea-sec ea-lime-sec" aria-label="Physics playground">
        <div className="ea-lime">
          <span className="ea-water" aria-hidden="true">
            {copy.lime.watermark}
          </span>
          <div className="ea-marquee">
            <div ref={marqueeRef} className="ea-mtrack">
              {[0, 1].map((dup) => (
                <span key={dup} className="ea-mrun" aria-hidden={dup === 1}>
                  {copy.lime.marqueeLead}
                  <span className="ea-mthumbs">
                    <i style={{ background: "#e8203a" }} />
                    <span className="ea-mthumb-box">
                      <LunulaCardArt id="claude-burn" inline />
                    </span>
                    <span className="ea-mthumb-box">
                      <LunulaCardArt id="antigravity" inline />
                    </span>
                  </span>
                  {copy.lime.marqueeMid}
                  <span className="ea-mthumbs">
                    <i style={{ background: "#141414" }} />
                    <span className="ea-mthumb-box">
                      <LunulaCardArt id="codex" inline />
                    </span>
                  </span>
                  {copy.lime.marqueeEnd}
                </span>
              ))}
            </div>
          </div>

          <div ref={pileRef} className="ea-pilebox" title={copy.lime.dragHint}>
            {DOODLE_PATHS.map((d, i) => (
              <span
                key={i}
                ref={(el) => {
                  ballRefs.current[i] = el
                }}
                className="ea-ball"
                aria-hidden="true"
              >
                <PathIcon d={d} size={28} stroke={1.6} />
              </span>
            ))}
          </div>
        </div>
      </section>

      {/* Section 11: Duo Closing Cards */}
      <section className="ea-sec ea-duo" aria-label="Open source and hooks">
        <div className="ea-duo-grid">
          <article className="ea-meet" data-rv>
            <div className="pointer-events-none absolute inset-x-6 top-8 flex flex-col items-center gap-3.5">
              <LunulaCardArt id="sandbox" />
              <div className="flex flex-wrap items-center justify-center gap-3">
                <LunulaCardArt id="spectrum" compact />
                <LunulaCardArt id="glass" compact />
              </div>
            </div>
            <div className="ea-duo-copy">
              <PenTool size={16} />
              <h3 className="ea-h3">
                {copy.duo.leftTitle1}
                <br />
                <span>{copy.duo.leftTitle2}</span>
              </h3>
              <p className="ea-small">{copy.duo.leftBody}</p>
              <a
                className="ea-btn ea-btn-w"
                href="https://github.com/kutluhangil/Lunula"
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.duo.leftCta}
              </a>
            </div>
          </article>

          <article className="ea-arch" data-rv>
            <div className="pointer-events-none absolute inset-x-6 top-8 flex flex-col items-center gap-3">
              <div className="flex flex-wrap items-center justify-center gap-3">
                <LunulaCardArt id="claude-burn" compact />
                <LunulaCardArt id="antigravity" compact />
              </div>
              <LunulaCardArt id="mcp" compact />
              <LunulaCardArt id="codex" compact />
            </div>
            <div className="ea-duo-copy">
              <Sparkles size={16} />
              <h3 className="ea-h3">
                {copy.duo.rightTitle1}
                <br />
                {copy.duo.rightTitle2}
              </h3>
              <p className="ea-small">{copy.duo.rightBody}</p>
              <a
                className="ea-btn"
                href="https://github.com/kutluhangil/Lunula/blob/main/examples/hooks/README.md"
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.duo.rightCta}
              </a>
            </div>
          </article>
        </div>
      </section>

      {/* Footer (4-column Easel layout) */}
      <footer className="ea-foot">
        <div className="ea-wrap ea-foot-grid">
          <div>
            <h2 className="ea-h4">
              {copy.footer.headline}
              <span className="ea-foot-dots">•••</span>
            </h2>
            <p className="ea-small">{copy.footer.desc}</p>
            <a className="ea-mail" href="mailto:destek@kutluhangil.dev">
              destek@kutluhangil.dev
            </a>
            <div className="ea-socials">
              <a href="mailto:destek@kutluhangil.dev" aria-label="Email">
                <Mail size={13} />
              </a>
              <a
                href="https://github.com/kutluhangil/Lunula"
                target="_blank"
                rel="noopener noreferrer"
                aria-label="GitHub"
              >
                <Github size={13} />
              </a>
              <a
                href="https://burnrate.kutluhangil.dev"
                target="_blank"
                rel="noopener noreferrer"
                aria-label="Burnrate"
              >
                <Globe size={13} />
              </a>
            </div>
          </div>

          <ul>
            {copy.footer.col1.map((l) => (
              <li key={l.label}>
                <a href={l.href}>{l.label}</a>
                {l.badge && <span className={l.badge === "new" ? "ea-new" : "ea-soon"}>{l.badge}</span>}
              </li>
            ))}
          </ul>

          <ul>
            {copy.footer.col2.map((l) => (
              <li key={l.label}>
                <a
                  href={l.href}
                  target={l.href.startsWith("http") ? "_blank" : undefined}
                  rel={l.href.startsWith("http") ? "noopener noreferrer" : undefined}
                >
                  {l.label}
                </a>
                {l.badge && <span className={l.badge === "new" ? "ea-new" : "ea-soon"}>{l.badge}</span>}
              </li>
            ))}
          </ul>

          <ul>
            {copy.footer.col3.map((l) => (
              <li key={l.label}>
                <a
                  href={l.href}
                  target={l.href.startsWith("http") ? "_blank" : undefined}
                  rel={l.href.startsWith("http") ? "noopener noreferrer" : undefined}
                >
                  {l.label}
                </a>
              </li>
            ))}
          </ul>

          <span className="ea-copy">{copy.footer.copyright}</span>
        </div>
      </footer>
    </div>
  )
}

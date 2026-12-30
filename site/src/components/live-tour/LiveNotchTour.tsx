import { useEffect, useRef, useState } from "react"
import {
  Check,
  ChevronLeft,
  ChevronRight,
  ClipboardList,
  Cpu,
  FolderOpen,
  Lock,
  Music,
  Pause,
  Play,
  ShieldCheck,
  SkipBack,
  SkipForward,
  Sparkles,
  Timer,
  Type,
  Volume2,
  VolumeX,
  X,
} from "lucide-react"
import type { Lang, SiteCopy, TourChapter } from "@/data/i18n"
import { AgentBrandGlyph, type DemoAgentProvider, type DemoAnimStyle } from "./AgentBrandGlyph"

interface Props {
  copy: SiteCopy["gate"]
  lang: Lang
  externalChapter?: TourChapter["id"] | null
  snowOn?: boolean
}

type VisualStyle = "lunula" | "alcove" | "boring"
type SurfaceMaterial = "obsidian" | "glass"
type Currency = "USD" | "TRY" | "EUR"

const CHAPTER_ICONS = [Music, Cpu, FolderOpen, Type, Timer, ClipboardList, Lock, ShieldCheck] as const

const TRACKS = [
  { title: "Midnight Crescent", artist: "Lunula Synth", dur: "3:42", accent: "#ff8fb1" },
  { title: "Tahoe Glass", artist: "Solaris Tape", dur: "4:08", accent: "#8ab4ff" },
  { title: "Zero Wakeups", artist: "CoreAudio Lab", dur: "2:55", accent: "#f5d27a" },
]

export function LiveNotchTour({ copy, lang, externalChapter, snowOn = false }: Props) {
  const sectionRef = useRef<HTMLDivElement | null>(null)
  const progressRef = useRef<HTMLElement | null>(null)
  const audioCtxRef = useRef<AudioContext | null>(null)
  const audioGainRef = useRef<GainNode | null>(null)

  const [chapterIdx, setChapterIdx] = useState(0)
  const [playing, setPlaying] = useState(true)
  const [visible, setVisible] = useState(false)
  const [notchMode, setNotchMode] = useState<"notch" | "pill">("notch")
  const [visualStyle, setVisualStyle] = useState<VisualStyle>("lunula")
  const [surface, setSurface] = useState<SurfaceMaterial>("obsidian")
  const [expanded, setExpanded] = useState(true)

  // Interactive demo micro-states inside the notch
  const [trackIdx, setTrackIdx] = useState(0)
  const [musicPlaying, setMusicPlaying] = useState(true)
  const [browserSpeed, setBrowserSpeed] = useState(1)
  const [podcastMode, setPodcastMode] = useState(false)
  const [agentProvider, setAgentProvider] = useState<DemoAgentProvider>("claude")
  const [animStyle, setAnimStyle] = useState<DemoAnimStyle>("brandVector")
  const [currency, setCurrency] = useState<Currency>("USD")
  const [approvalDecision, setApprovalDecision] = useState<null | "allow" | "deny">(null)
  const [pocketDropped, setPocketDropped] = useState<string | null>(null)
  const [voiceWordIdx, setVoiceWordIdx] = useState(2)
  const [timerMins, setTimerMins] = useState(25)
  const [ambientMode, setAmbientMode] = useState<"rain" | "brown" | "off">("rain")
  const [ambientAudioPlaying, setAmbientAudioPlaying] = useState(false)
  const [clipCat, setClipCat] = useState<"all" | "code" | "link" | "2fa">("all")
  const [cleanLinksOn, setCleanLinksOn] = useState(true)
  const [totpUnlocked, setTotpUnlocked] = useState(true)

  const elapsedRef = useRef(0)
  const playingRef = useRef(playing)
  const visibleRef = useRef(visible)
  const idxRef = useRef(chapterIdx)
  playingRef.current = playing
  visibleRef.current = visible
  idxRef.current = chapterIdx

  useEffect(() => {
    if (!externalChapter) return
    const found = copy.chapters.findIndex((c) => c.id === externalChapter)
    if (found >= 0) {
      elapsedRef.current = 0
      setChapterIdx(found)
      setExpanded(true)
      setPlaying(false)
    }
  }, [externalChapter, copy.chapters])

  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) setPlaying(false)
    const el = sectionRef.current
    if (!el) return
    const io = new IntersectionObserver(
      ([entry]) => {
        visibleRef.current = entry.isIntersecting
        setVisible(entry.isIntersecting)
      },
      { threshold: 0.2 },
    )
    io.observe(el)
    return () => io.disconnect()
  }, [])

  // Auto-advance Perde-style chapter timeline
  useEffect(() => {
    const bar = progressRef.current
    if (!playing || !visible) {
      if (bar && !playing) bar.style.transform = "scaleX(0)"
      return
    }
    let raf = 0
    let started = performance.now() - elapsedRef.current
    const tick = (now: number) => {
      if (!playingRef.current || !visibleRef.current) return
      const elapsed = now - started
      elapsedRef.current = elapsed
      const dur = copy.chapters[idxRef.current].duration
      if (bar) bar.style.transform = `scaleX(${Math.min(1, elapsed / dur)})`
      if (elapsed >= dur) {
        elapsedRef.current = 0
        started = now
        setChapterIdx((prev) => (prev + 1) % copy.chapters.length)
      }
      raf = requestAnimationFrame(tick)
    }
    raf = requestAnimationFrame(tick)
    return () => cancelAnimationFrame(raf)
  }, [playing, visible, copy.chapters])

  // Gentle voice-tracked teleprompter demo progression when chapter is active
  useEffect(() => {
    if (copy.chapters[chapterIdx].id !== "teleprompter") return
    const id = window.setInterval(() => {
      setVoiceWordIdx((w) => (w + 1) % 10)
    }, 900)
    return () => window.clearInterval(id)
  }, [chapterIdx, copy.chapters])

  // Real 0 KB WebAudio procedural ambient soundscape (Rain / Brown Noise) when user clicks Listen
  useEffect(() => {
    const stopAudio = () => {
      if (audioCtxRef.current) {
        audioCtxRef.current.close().catch(() => {})
        audioCtxRef.current = null
        audioGainRef.current = null
      }
    }
    if (!ambientAudioPlaying || ambientMode === "off") {
      stopAudio()
      return
    }
    try {
      const AC = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext
      if (!AC) return
      const ctx = new AC()
      const bufferSize = ctx.sampleRate * 2
      const buffer = ctx.createBuffer(1, bufferSize, ctx.sampleRate)
      const data = buffer.getChannelData(0)
      let lastOut = 0
      for (let i = 0; i < bufferSize; i++) {
        const white = Math.random() * 2 - 1
        if (ambientMode === "brown") {
          lastOut = (lastOut + 0.02 * white) / 1.02
          data[i] = lastOut * 2.2
        } else {
          data[i] = white * 0.35
        }
      }
      const source = ctx.createBufferSource()
      source.buffer = buffer
      source.loop = true

      const filter = ctx.createBiquadFilter()
      filter.type = ambientMode === "rain" ? "bandpass" : "lowpass"
      filter.frequency.value = ambientMode === "rain" ? 1150 : 340
      filter.Q.value = ambientMode === "rain" ? 0.65 : 0.7

      const gain = ctx.createGain()
      gain.gain.setValueAtTime(0.001, ctx.currentTime)
      gain.gain.exponentialRampToValueAtTime(0.12, ctx.currentTime + 0.35)

      source.connect(filter)
      filter.connect(gain)
      gain.connect(ctx.destination)
      source.start()

      audioCtxRef.current = ctx
      audioGainRef.current = gain
    } catch {
      setAmbientAudioPlaying(false)
    }
    return stopAudio
  }, [ambientAudioPlaying, ambientMode])

  const current = copy.chapters[chapterIdx]
  const stopAuto = () => {
    if (playing) setPlaying(false)
  }

  const jump = (next: number) => {
    elapsedRef.current = 0
    if (progressRef.current) progressRef.current.style.transform = "scaleX(0)"
    setPlaying(false)
    setExpanded(true)
    setChapterIdx((next + copy.chapters.length) % copy.chapters.length)
  }

  const formatMoney = (usd: number) => {
    if (currency === "TRY") return `₺${Math.round(usd * 36)}`
    if (currency === "EUR") return `€${(usd * 0.92).toFixed(2)}`
    return `$${usd.toFixed(2)}`
  }

  const track = TRACKS[trackIdx]
  const isGlass = surface === "glass"
  const islandBg = isGlass ? "rgba(18, 19, 24, 0.72)" : "#050507"
  const islandBorder = isGlass ? "1px solid rgba(255,255,255,0.22)" : "1px solid rgba(255,255,255,0.09)"
  const haloGlow =
    current.id === "burnrate"
      ? "0 20px 55px -12px rgba(217,119,87,0.45), 0 0 0 1px rgba(245,210,122,0.25)"
      : current.id === "music"
        ? "0 20px 55px -12px rgba(255,143,177,0.4)"
        : "0 24px 60px -14px rgba(0,0,0,0.7)"

  const scriptWords =
    lang === "tr"
      ? ["Merhaba,", "bugün", "Lunula", "ile", "çentikte", "yaşayan", "akıllı", "araçları", "canlı", "inceliyoruz."]
      : ["Hello,", "today", "we", "explore", "Lunula's", "native", "notch", "island", "live", "onscreen."]

  return (
    <div ref={sectionRef} className="ea-tour-shell" data-rv style={{ backgroundColor: current.shellBg }}>
      {/* Top bar matching reference card chrome + macOS mode / style / material switches */}
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2 px-1 text-white">
        <div className="flex flex-wrap items-center gap-2">
          <div
            className="inline-flex rounded-full bg-black/30 p-0.5 text-[11px] font-medium backdrop-blur-md"
            role="radiogroup"
            aria-label="Display mode"
          >
            <button
              type="button"
              role="radio"
              aria-checked={notchMode === "notch"}
              onClick={() => {
                stopAuto()
                setNotchMode("notch")
              }}
              className={`rounded-full px-3 py-1 transition ${notchMode === "notch" ? "bg-white text-black" : "text-white/80 hover:text-white"}`}
            >
              {copy.notchMode}
            </button>
            <button
              type="button"
              role="radio"
              aria-checked={notchMode === "pill"}
              onClick={() => {
                stopAuto()
                setNotchMode("pill")
              }}
              className={`rounded-full px-3 py-1 transition ${notchMode === "pill" ? "bg-white text-black" : "text-white/80 hover:text-white"}`}
            >
              {copy.pillMode}
            </button>
          </div>

          <div
            className="inline-flex rounded-full bg-black/30 p-0.5 text-[11px] font-medium backdrop-blur-md"
            role="radiogroup"
            aria-label={copy.styleLabel}
          >
            {(["lunula", "alcove", "boring"] as const).map((st) => (
              <button
                key={st}
                type="button"
                role="radio"
                aria-checked={visualStyle === st}
                onClick={() => {
                  stopAuto()
                  setVisualStyle(st)
                }}
                className={`rounded-full px-2.5 py-1 capitalize transition ${visualStyle === st ? "bg-white text-black" : "text-white/80 hover:text-white"}`}
              >
                {st}
              </button>
            ))}
          </div>

          <div
            className="inline-flex rounded-full bg-black/30 p-0.5 text-[11px] font-medium backdrop-blur-md"
            role="radiogroup"
            aria-label={copy.materialLabel}
          >
            <button
              type="button"
              role="radio"
              aria-checked={surface === "obsidian"}
              onClick={() => {
                stopAuto()
                setSurface("obsidian")
              }}
              className={`rounded-full px-2.5 py-1 transition ${surface === "obsidian" ? "bg-white text-black" : "text-white/80 hover:text-white"}`}
            >
              {copy.obsidian}
            </button>
            <button
              type="button"
              role="radio"
              aria-checked={surface === "glass"}
              onClick={() => {
                stopAuto()
                setSurface("glass")
              }}
              className={`rounded-full px-2.5 py-1 transition ${surface === "glass" ? "bg-white text-black" : "text-white/80 hover:text-white"}`}
            >
              {copy.glass}
            </button>
          </div>
        </div>

        <span className="text-[11px] text-white/80 max-sm:hidden">{copy.tryHint}</span>
      </div>

      {/* macOS 26 Tahoe Interactive Desktop Stage */}
      <div
        className="relative mx-auto w-full overflow-hidden rounded-[18px] border border-white/15"
        style={{
          minHeight: "430px",
          background:
            "radial-gradient(circle at 18% 20%, rgba(138,180,255,0.42), transparent 44%), radial-gradient(circle at 82% 24%, rgba(245,210,122,0.34), transparent 46%), radial-gradient(circle at 52% 88%, rgba(217,119,87,0.35), transparent 52%), linear-gradient(160deg, #0b0d17 0%, #151a2e 52%, #11131e 100%)",
          boxShadow: "0 30px 80px -24px rgba(0,0,0,0.65)",
        }}
      >
        {/* macOS Menu Bar */}
        <div className="relative z-10 flex h-8 items-center justify-between bg-black/28 px-4 text-[11px] font-medium text-white/85 backdrop-blur-md">
          <div className="flex items-center gap-3.5">
            <span className="font-semibold"></span>
            <span className="font-semibold">Lunula</span>
            <span className="opacity-70 max-sm:hidden">File</span>
            <span className="opacity-70 max-sm:hidden">Edit</span>
            <span className="opacity-70 max-sm:hidden">Window</span>
          </div>
          <div className="flex items-center gap-3 tabular-nums opacity-85">
            <span className="max-sm:hidden">Wi-Fi</span>
            <span className="max-sm:hidden">98%</span>
            <span>12:30</span>
          </div>
        </div>

        {/* Live Lunula Island (Hardware Notch or Pill Mode) + Detached Metaball Bubble */}
        <div
          className="relative z-20 flex flex-col items-center px-3"
          style={{ marginTop: notchMode === "notch" ? "-32px" : "10px" }}
        >
          <div className="relative flex items-start justify-center gap-2.5">
            <div
              onClick={() => {
                if (!expanded) {
                  stopAuto()
                  setExpanded(true)
                }
              }}
              className="relative transition-all duration-500"
              style={{
                width: expanded ? "min(560px, 92vw)" : "276px",
                background: islandBg,
                border: islandBorder,
                backdropFilter: isGlass ? "blur(24px) saturate(160%)" : undefined,
                WebkitBackdropFilter: isGlass ? "blur(24px) saturate(160%)" : undefined,
                borderRadius: notchMode === "notch" ? (expanded ? "0 0 26px 26px" : "0 0 18px 18px") : "24px",
                boxShadow: haloGlow,
                color: "#f5f5f7",
              }}
            >
              {/* Organic snow cap along top edge in Pill Mode when snow is active */}
              {snowOn && notchMode === "pill" && <span className="ea-snow-cap" aria-hidden="true" />}

              {/* Hardware notch camera cap */}
              {notchMode === "notch" && (
                <div
                  className="pointer-events-none mx-auto flex h-7 w-[148px] items-center justify-center rounded-b-[14px] bg-black"
                  aria-hidden="true"
                >
                  <span className="h-2 w-2 rounded-full bg-[#19202e] ring-1 ring-white/10" />
                </div>
              )}

              {/* Compact / Top wing bar */}
              <div
                className="flex items-center justify-between px-4"
                style={{
                  marginTop: notchMode === "notch" ? "-26px" : "0px",
                  height: "32px",
                }}
              >
                <div className="flex items-center gap-2">
                  {current.id === "burnrate" ? (
                    <AgentBrandGlyph provider={agentProvider} style={animStyle} size={16} />
                  ) : (
                    <span className="h-2 w-2 rounded-full bg-[#f5d27a]" />
                  )}
                  <span className="text-[11px] font-semibold tracking-tight text-white/90">
                    {current.id === "burnrate"
                      ? agentProvider === "claude"
                        ? "Claude Code"
                        : agentProvider === "antigravity"
                          ? "Antigravity"
                          : "Codex"
                      : "Lunula"}
                  </span>
                </div>

                <div className="flex items-center gap-2">
                  <span className="font-mono text-[10.5px] font-semibold tabular-nums text-[#f5d27a]">
                    {current.id === "burnrate"
                      ? `${formatMoney(14.2)} · 5h 64%`
                      : current.id === "timer"
                        ? `${timerMins}:00`
                        : "0.00% CPU"}
                  </span>
                  <button
                    type="button"
                    onClick={(e) => {
                      e.stopPropagation()
                      stopAuto()
                      setExpanded((v) => !v)
                    }}
                    className="rounded-full bg-white/10 px-2 py-0.5 text-[10px] text-white/80 hover:bg-white/20"
                  >
                    {expanded ? (lang === "tr" ? "Daralt" : "Compact") : lang === "tr" ? "Genişlet" : "Expand"}
                  </button>
                </div>
              </div>

              {/* Expanded interactive island body */}
              {expanded && (
                <div className="px-4 pb-4 pt-2.5 text-left">
                  {/* Chapter 1: Music */}
                  {current.id === "music" && (
                    <div className="flex flex-col gap-3">
                      <div className="flex items-center gap-3.5">
                        <div
                          className="relative flex h-14 w-14 shrink-0 items-center justify-center rounded-xl shadow-lg"
                          style={{
                            background: `linear-gradient(135deg, ${track.accent}, #1b1526)`,
                          }}
                        >
                          <Music size={22} className="text-white" />
                        </div>
                        <div className="min-w-0 flex-1">
                          <div className="flex items-center gap-2">
                            <p className="truncate text-[14px] font-semibold text-white">{track.title}</p>
                            <span className="rounded-full bg-white/10 px-2 py-0.5 text-[10px] text-white/75">
                              {visualStyle}
                            </span>
                          </div>
                          <p className="truncate text-[11.5px] text-white/60">
                            {track.artist} · {track.dur}
                          </p>
                          {/* 8-band live spectrum */}
                          <div className="mt-2 flex h-4 items-end gap-1">
                            {[0.4, 0.9, 0.65, 1, 0.72, 0.86, 0.52, 0.78].map((h, i) => (
                              <span
                                key={i}
                                className="w-1.5 rounded-full"
                                style={{
                                  height: `${h * 100}%`,
                                  background: track.accent,
                                  transformOrigin: "bottom",
                                  animation: musicPlaying
                                    ? `lunula-eq ${0.55 + (i % 4) * 0.14}s ease-in-out infinite`
                                    : undefined,
                                }}
                              />
                            ))}
                          </div>
                        </div>

                        <div className="flex items-center gap-1.5">
                          <button
                            type="button"
                            aria-label="Previous track"
                            onClick={() => {
                              stopAuto()
                              setTrackIdx((i) => (i + TRACKS.length - 1) % TRACKS.length)
                            }}
                            className="grid h-8 w-8 place-items-center rounded-full bg-white/10 hover:bg-white/20"
                          >
                            <SkipBack size={13} />
                          </button>
                          <button
                            type="button"
                            aria-label="Play pause"
                            onClick={() => {
                              stopAuto()
                              setMusicPlaying((p) => !p)
                            }}
                            className="grid h-9 w-9 place-items-center rounded-full bg-white text-black"
                          >
                            {musicPlaying ? <Pause size={14} /> : <Play size={14} />}
                          </button>
                          <button
                            type="button"
                            aria-label="Next track"
                            onClick={() => {
                              stopAuto()
                              setTrackIdx((i) => (i + 1) % TRACKS.length)
                            }}
                            className="grid h-8 w-8 place-items-center rounded-full bg-white/10 hover:bg-white/20"
                          >
                            <SkipForward size={13} />
                          </button>
                        </div>
                      </div>

                      <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl bg-white/[0.06] px-3 py-2 text-[11px]">
                        <span className="text-white/70">
                          {lang === "tr" ? "Sıradaki:" : "Playing Next:"}{" "}
                          <strong className="text-white">{TRACKS[(trackIdx + 1) % TRACKS.length].title}</strong>
                        </span>
                        <div className="flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setPodcastMode((pm) => !pm)
                            }}
                            className={`rounded-full px-2 py-0.5 font-mono text-[10px] transition ${
                              podcastMode ? "bg-[#f5d27a] font-semibold text-black" : "bg-white/12 text-white/75"
                            }`}
                          >
                            ±15s
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              const speeds = [1, 1.25, 1.5, 2]
                              setBrowserSpeed(speeds[(speeds.indexOf(browserSpeed) + 1) % speeds.length])
                            }}
                            className="rounded-full bg-white/12 px-2 py-0.5 font-mono text-[10px] text-[#f5d27a]"
                          >
                            Web {browserSpeed}×
                          </button>
                          <Volume2 size={13} className="text-white/60" />
                        </div>
                      </div>
                    </div>
                  )}

                  {/* Chapter 2: Burnrate AI & Agent Animations */}
                  {current.id === "burnrate" && (
                    <div className="flex flex-col gap-2.5">
                      {/* Provider + Animation Style + Currency controls */}
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex items-center gap-1">
                          {(["claude", "antigravity", "codex"] as const).map((prov) => (
                            <button
                              key={prov}
                              type="button"
                              onClick={() => {
                                stopAuto()
                                setAgentProvider(prov)
                              }}
                              className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[10.5px] font-semibold capitalize transition ${
                                agentProvider === prov ? "bg-white text-black" : "bg-white/10 text-white/75"
                              }`}
                            >
                              <AgentBrandGlyph provider={prov} style={animStyle} size={13} />
                              {prov}
                            </button>
                          ))}
                        </div>

                        <div className="flex items-center gap-1">
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setAnimStyle((s) => (s === "brandVector" ? "pixelMascot" : "brandVector"))
                            }}
                            className="rounded-full bg-white/12 px-2.5 py-1 text-[10px] font-medium text-[#f5d27a]"
                          >
                            {animStyle === "brandVector"
                              ? lang === "tr"
                                ? "Marka Vektör"
                                : "Brand Vector"
                              : lang === "tr"
                                ? "Piksel Maskot"
                                : "Pixel Mascot"}
                          </button>
                          {(["USD", "TRY", "EUR"] as const).map((c) => (
                            <button
                              key={c}
                              type="button"
                              onClick={() => {
                                stopAuto()
                                setCurrency(c)
                              }}
                              className={`rounded-md px-1.5 py-0.5 font-mono text-[10px] font-semibold ${
                                currency === c ? "bg-[#f5d27a] text-black" : "bg-white/10 text-white/70"
                              }`}
                            >
                              {c === "USD" ? "$" : c === "TRY" ? "₺" : "€"}
                            </button>
                          ))}
                        </div>
                      </div>

                      {/* API Cost + 5h/7d Quota Bars */}
                      <div className="grid grid-cols-2 gap-2.5 rounded-xl bg-white/[0.06] p-3">
                        <div>
                          <div className="text-[10px] text-white/55">
                            {lang === "tr" ? "Bugün · API Karşılığı" : "Today · API Equivalent"}
                          </div>
                          <div className="mt-0.5 font-mono text-[20px] font-bold tabular-nums text-[#f5d27a]">
                            {formatMoney(agentProvider === "claude" ? 14.2 : agentProvider === "antigravity" ? 8.6 : 6.48)}
                          </div>
                          <div className="font-mono text-[10px] text-white/60">In 340K · Out 112K · Cache 210K</div>
                        </div>
                        <div className="flex flex-col justify-center gap-2">
                          <div>
                            <div className="flex justify-between font-mono text-[10px]">
                              <span>5h {lang === "tr" ? "Limit" : "Quota"} · 1h 42m</span>
                              <span className="text-[#f5a623]">64%</span>
                            </div>
                            <div className="mt-1 h-1.5 overflow-hidden rounded-full bg-white/15">
                              <div className="h-full w-[64%] rounded-full bg-[#f5a623]" />
                            </div>
                          </div>
                          <div>
                            <div className="flex justify-between font-mono text-[10px]">
                              <span>7d {lang === "tr" ? "Haftalık" : "Weekly"}</span>
                              <span className="text-[#32d74b]">38%</span>
                            </div>
                            <div className="mt-1 h-1.5 overflow-hidden rounded-full bg-white/15">
                              <div className="h-full w-[38%] rounded-full bg-[#32d74b]" />
                            </div>
                          </div>
                        </div>
                      </div>

                      {/* Interactive Approval Banner */}
                      <div className="flex items-center justify-between gap-2 rounded-xl border border-[#f5d27a]/35 bg-[#f5d27a]/10 px-3 py-2">
                        <div className="min-w-0">
                          <div className="text-[10.5px] font-semibold text-[#f5d27a]">
                            {approvalDecision === "allow"
                              ? lang === "tr"
                                ? "✓ İzin verildi · Ajan devam ediyor"
                                : "✓ Allowed · Agent resumed"
                              : approvalDecision === "deny"
                                ? lang === "tr"
                                  ? "✕ Reddedildi"
                                  : "✕ Denied"
                                : "PermissionRequest · Bash"}
                          </div>
                          <div className="truncate font-mono text-[10.5px] text-white/75">
                            swift test --package-path Packages/IslandCore
                          </div>
                        </div>
                        <div className="flex shrink-0 items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setApprovalDecision("deny")
                            }}
                            className="inline-flex items-center gap-1 rounded-full bg-[#ff453a] px-2.5 py-1 text-[10px] font-semibold text-white"
                          >
                            <X size={10} /> {lang === "tr" ? "Reddet" : "Deny"}
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setApprovalDecision("allow")
                            }}
                            className="inline-flex items-center gap-1 rounded-full bg-[#32d74b] px-2.5 py-1 text-[10px] font-semibold text-black"
                          >
                            <Check size={10} /> {lang === "tr" ? "İzin Ver" : "Allow"}
                          </button>
                        </div>
                      </div>
                    </div>
                  )}

                  {/* Chapter 3: 5-Pocket Shake Shelf */}
                  {current.id === "pocket" && (
                    <div className="flex flex-col gap-2.5">
                      <div className="flex items-center justify-between text-[11px] text-white/70">
                        <span>{lang === "tr" ? "Salla-Aç 5-Cep Dönüştürücü" : "Shake-to-Summon 5-Pocket Basket"}</span>
                        <span className="text-[#8ab4ff]">
                          {pocketDropped ?? (lang === "tr" ? "Bir cebe tıkla" : "Click a pocket")}
                        </span>
                      </div>
                      <div className="grid grid-cols-5 gap-2">
                        {[
                          { k: "shelf", label: lang === "tr" ? "Raf" : "Shelf", res: "hero.png → Shelf" },
                          { k: "airdrop", label: "AirDrop", res: "AirDrop Ready" },
                          { k: "nobg", label: lang === "tr" ? "Arka Plan" : "Remove BG", res: "hero-nobg.png" },
                          { k: "zip", label: lang === "tr" ? "Sıkıştır" : "Compress", res: "720p · -68%" },
                          { k: "ocr", label: "OCR", res: "Text → Clipboard" },
                        ].map((p) => (
                          <button
                            key={p.k}
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setPocketDropped(`✓ ${p.res}`)
                            }}
                            className="flex flex-col items-center justify-center gap-1 rounded-xl border border-white/12 bg-white/[0.07] py-3 text-[10.5px] font-medium text-white hover:border-[#8ab4ff] hover:bg-[#8ab4ff]/20"
                          >
                            <Sparkles size={14} className="text-[#8ab4ff]" />
                            <span>{p.label}</span>
                          </button>
                        ))}
                      </div>
                    </div>
                  )}

                  {/* Chapter 4: Voice Teleprompter */}
                  {current.id === "teleprompter" && (
                    <div className="flex flex-col gap-2.5">
                      <div className="flex items-center justify-between text-[11px]">
                        <span className="inline-flex items-center gap-1.5 text-[#f5d27a]">
                          <span className="h-2 w-2 rounded-full bg-[#32d74b]" />
                          {lang === "tr" ? "Ses Takibi Aktif · Kamera Altı" : "Voice Follow Active · Under Camera"}
                        </span>
                        <span className="font-mono text-[10px] text-white/60">Script 1 / 3</span>
                      </div>
                      <p className="rounded-xl bg-white/[0.06] p-3 text-[14px] leading-relaxed">
                        {scriptWords.map((word, idx) => (
                          <span
                            key={idx}
                            onClick={() => {
                              stopAuto()
                              setVoiceWordIdx(idx)
                            }}
                            className="mr-1.5 inline-block cursor-pointer transition-colors"
                            style={{
                              color:
                                idx === voiceWordIdx
                                  ? "#f5d27a"
                                  : idx < voiceWordIdx
                                    ? "rgba(255,255,255,0.4)"
                                    : "rgba(255,255,255,0.92)",
                              fontWeight: idx === voiceWordIdx ? 700 : 400,
                            }}
                          >
                            {word}
                          </span>
                        ))}
                      </p>
                    </div>
                  )}

                  {/* Chapter 5: Timer & Ambient Audio */}
                  {current.id === "timer" && (
                    <div className="flex items-center justify-between gap-4 rounded-xl bg-white/[0.06] p-3">
                      <div>
                        <div className="text-[10.5px] text-white/60">
                          {lang === "tr" ? "Haptik Süre Tekerleği" : "Haptic Minute Dial"}
                        </div>
                        <div className="mt-1 flex items-center gap-1.5">
                          {[15, 25, 45, 60].map((m) => (
                            <button
                              key={m}
                              type="button"
                              onClick={() => {
                                stopAuto()
                                setTimerMins(m)
                              }}
                              className={`rounded-lg px-2.5 py-1 font-mono text-[12px] font-semibold ${
                                timerMins === m ? "bg-[#f5a623] text-black" : "bg-white/10 text-white/75"
                              }`}
                            >
                              {m}m
                            </button>
                          ))}
                        </div>
                      </div>
                      <div className="flex flex-col items-end gap-1.5">
                        <span className="text-[10px] text-white/55">0 KB AVAudioEngine · WebAudio</span>
                        <div className="flex flex-wrap items-center justify-end gap-1">
                          {(["rain", "brown", "off"] as const).map((a) => (
                            <button
                              key={a}
                              type="button"
                              onClick={() => {
                                stopAuto()
                                setAmbientMode(a)
                                if (a === "off") setAmbientAudioPlaying(false)
                              }}
                              className={`rounded-full px-2.5 py-0.5 text-[10px] capitalize ${
                                ambientMode === a ? "bg-white text-black" : "bg-white/10 text-white/70"
                              }`}
                            >
                              {a}
                            </button>
                          ))}
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              if (ambientMode === "off") setAmbientMode("rain")
                              setAmbientAudioPlaying((on) => !on)
                            }}
                            className={`inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-[10px] font-semibold transition ${
                              ambientAudioPlaying
                                ? "bg-[#32d74b] text-black"
                                : "bg-[#f5a623]/25 text-[#f5d27a] hover:bg-[#f5a623]/40"
                            }`}
                          >
                            {ambientAudioPlaying ? <VolumeX size={10} /> : <Volume2 size={10} />}
                            {ambientAudioPlaying
                              ? lang === "tr"
                                ? "Sustur"
                                : "Mute"
                              : lang === "tr"
                                ? "Dinle"
                                : "Listen"}
                          </button>
                        </div>
                      </div>
                    </div>
                  )}

                  {/* Chapter 6: Clipboard & Notes */}
                  {current.id === "clipboard" && (
                    <div className="flex flex-col gap-2">
                      <div className="flex flex-wrap items-center justify-between gap-1.5">
                        <div className="flex items-center gap-1.5">
                          {(["all", "code", "link", "2fa"] as const).map((cat) => (
                            <button
                              key={cat}
                              type="button"
                              onClick={() => {
                                stopAuto()
                                setClipCat(cat)
                              }}
                              className={`rounded-full px-2.5 py-0.5 text-[10px] uppercase ${
                                clipCat === cat ? "bg-[#32d74b] font-semibold text-black" : "bg-white/10 text-white/75"
                              }`}
                            >
                              {cat}
                            </button>
                          ))}
                        </div>
                        <button
                          type="button"
                          onClick={() => {
                            stopAuto()
                            setCleanLinksOn((c) => !c)
                          }}
                          className={`rounded-full px-2.5 py-0.5 text-[10px] font-medium transition ${
                            cleanLinksOn ? "bg-[#32d74b]/20 text-[#32d74b]" : "bg-white/10 text-white/60"
                          }`}
                        >
                          {cleanLinksOn ? "✓ Clean URL" : "UTM Raw"}
                        </button>
                      </div>
                      <div className="grid grid-cols-2 gap-2 text-[11px]">
                        <div className="rounded-lg bg-white/[0.06] p-2.5">
                          <div className="flex items-center gap-1.5">
                            <span className="rounded-full bg-[#32d74b]/20 px-2 py-0.5 font-mono text-[9.5px] text-[#32d74b]">
                              2FA · 482 910
                            </span>
                            <span className="rounded-full bg-white/10 px-1.5 py-0.5 font-mono text-[9px] text-white/75">
                              QR Scan
                            </span>
                          </div>
                          <p className="mt-1.5 truncate font-mono text-[10.5px] text-white/75">
                            {clipCat === "code"
                              ? '{"sandbox":true,"cpu":0}'
                              : cleanLinksOn
                                ? "https://lunula.kutluhangil.dev"
                                : "https://lunula.kutluhangil.dev?utm_source=x"}
                          </p>
                        </div>
                        <div className="rounded-lg bg-white/[0.06] p-2.5">
                          <span className="text-[10px] text-[#f5d27a]">
                            {lang === "tr" ? "⌘K Birim & Döviz · AI Pano" : "⌘K Converter · AI Clipboard"}
                          </span>
                          <p className="mt-1 font-mono text-[10.5px] text-white/80">
                            {lang === "tr"
                              ? "$14.20 → ₺511.20 · 90°F → 32.2°C"
                              : "$14.20 → ₺511.20 · 90°F → 32.2°C"}
                          </p>
                        </div>
                      </div>
                    </div>
                  )}

                  {/* Chapter 7: Touch ID TOTP & Apple Intelligence */}
                  {current.id === "totp" && (
                    <div className="grid grid-cols-2 gap-2.5">
                      <div className="rounded-xl bg-white/[0.06] p-3">
                        <div className="flex items-center justify-between text-[10px] text-white/60">
                          <span>GitHub · RFC 6238</span>
                          <button
                            type="button"
                            onClick={() => {
                              stopAuto()
                              setTotpUnlocked((u) => !u)
                            }}
                            className="text-[#c4b5fd]"
                          >
                            {totpUnlocked ? "Touch ID ✓" : "Unlock"}
                          </button>
                        </div>
                        <div className="mt-1.5 font-mono text-[20px] font-bold tracking-wider text-[#c4b5fd]">
                          {totpUnlocked ? "749 218" : "••• •••"}
                        </div>
                        <div className="mt-1 text-[10px] text-white/50">Keychain-only · 0% idle CPU</div>
                      </div>
                      <div className="rounded-xl bg-white/[0.06] p-3">
                        <div className="text-[10px] text-[#f5d27a]">Apple Intelligence · On-device</div>
                        <p className="mt-1 text-[11px] leading-snug text-white/85">
                          {lang === "tr"
                            ? "FoundationModels ile sıfır API anahtarı ve sıfır ağ trafiğiyle çentikte canlı özet."
                            : "Live streaming answers via macOS 26 FoundationModels with zero API key."}
                        </p>
                      </div>
                    </div>
                  )}

                  {/* Chapter 8: Sandbox, Telemetry & World Clock */}
                  {current.id === "sandbox" && (
                    <div className="flex flex-col gap-2">
                      <div className="grid grid-cols-3 gap-2 text-center">
                        {[
                          { v: "0.00%", l: lang === "tr" ? "Boşta CPU" : "Idle CPU", c: "#32d74b" },
                          { v: "0", l: lang === "tr" ? "Özel API" : "Private APIs", c: "#f5d27a" },
                          { v: "476+", l: lang === "tr" ? "Yeşil Test" : "Passing Tests", c: "#8ab4ff" },
                        ].map((stat) => (
                          <div key={stat.l} className="rounded-xl bg-white/[0.06] py-2.5">
                            <div className="font-mono text-[18px] font-bold" style={{ color: stat.c }}>
                              {stat.v}
                            </div>
                            <div className="mt-0.5 text-[10px] text-white/65">{stat.l}</div>
                          </div>
                        ))}
                      </div>
                      <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl bg-white/[0.06] px-3 py-1.5 font-mono text-[10px] text-white/75">
                        <span>Wi-Fi -52 dBm · 5 GHz</span>
                        <span>{lang === "tr" ? "Pil %96 · 84 döngü" : "Battery 96% · 84 cyc"}</span>
                        <span className="text-[#f5d27a]">SF 02:15 · Tokyo 19:15</span>
                      </div>
                    </div>
                  )}
                </div>
              )}
            </div>

            {/* Detached Metaball Bubble visible alongside the island */}
            <div
              className="mt-0.5 hidden h-8 w-8 shrink-0 items-center justify-center rounded-full border border-white/15 bg-black shadow-lg sm:flex"
              title="Detached Metaball Bubble"
              style={{ animation: "lunula-pulse-ring 3.2s ease-in-out infinite" }}
            >
              <AgentBrandGlyph provider={agentProvider} style={animStyle} size={15} />
            </div>
          </div>
        </div>

        {/* Subtle desktop floating widgets in background */}
        <div className="pointer-events-none absolute bottom-5 left-5 right-5 flex items-end justify-between text-[11px] text-white/45">
          <div className="rounded-xl border border-white/10 bg-black/25 px-3 py-2 backdrop-blur-md">
            <span className="font-mono text-white/75">~/Lunula</span> · Swift 6 · App Sandbox + Hardened Runtime
          </div>
          <div className="hidden rounded-xl border border-white/10 bg-black/25 px-3 py-2 font-mono backdrop-blur-md sm:block">
            ⌘1 Home · ⌘2 Shelf · ⌘3 Tools · ⌘↩ Allow
          </div>
        </div>
      </div>

      {/* Perde-style Chapter Controls Bar + 8-icon Dock */}
      <div className="mt-4 flex flex-col items-center gap-3">
        <div className="flex w-full max-w-[680px] items-center gap-1.5 rounded-full bg-black/32 p-1.5 text-white backdrop-blur-md">
          <button
            type="button"
            aria-label={copy.prev}
            onClick={() => jump(chapterIdx - 1)}
            className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-white/10 hover:bg-white/20"
          >
            <ChevronLeft size={18} />
          </button>
          <button
            type="button"
            aria-label={playing ? copy.pause : copy.play}
            onClick={() => setPlaying((p) => !p)}
            className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-white text-black"
          >
            {playing ? <Pause size={15} /> : <Play size={15} />}
          </button>
          <div className="relative min-w-0 flex-1 px-2.5 pb-2 pt-0.5" aria-live="polite">
            <div className="flex items-baseline gap-2">
              <span className="truncate text-[13.5px] font-semibold">{current.name}</span>
              <span className="shrink-0 font-mono text-[11px] text-white/65 tabular-nums">
                {chapterIdx + 1} {copy.of} {copy.chapters.length}
              </span>
            </div>
            <p className="mt-0.5 line-clamp-1 text-[12px] text-white/75">{current.line}</p>
            <span className="absolute bottom-0 left-2.5 right-2.5 h-[2px] overflow-hidden rounded-full bg-white/20">
              <i
                ref={progressRef}
                className="block h-full w-full origin-left scale-x-0 bg-white"
              />
            </span>
          </div>
          <button
            type="button"
            aria-label={copy.next}
            onClick={() => jump(chapterIdx + 1)}
            className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-white/10 hover:bg-white/20"
          >
            <ChevronRight size={18} />
          </button>
        </div>

        {/* 8-icon Perde-style Dock */}
        <ol
          className="m-0 flex list-none flex-wrap justify-center gap-1.5 rounded-2xl bg-black/28 p-1.5 backdrop-blur-md"
          aria-label={copy.eyebrow}
        >
          {copy.chapters.map((ch, i) => {
            const Icon = CHAPTER_ICONS[i]
            const active = i === chapterIdx
            return (
              <li key={ch.id}>
                <button
                  type="button"
                  aria-current={active ? "true" : undefined}
                  aria-label={`${i + 1}. ${ch.name}`}
                  title={ch.name}
                  onClick={() => jump(i)}
                  className={`grid h-11 w-11 place-items-center rounded-xl transition ${
                    active ? "bg-white text-black shadow-md" : "text-white/75 hover:bg-white/12 hover:text-white"
                  }`}
                >
                  <Icon size={18} />
                </button>
              </li>
            )
          })}
        </ol>
      </div>
    </div>
  )
}

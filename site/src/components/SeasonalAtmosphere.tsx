import { useEffect, useRef } from "react"

export type AtmosphereMode = "snow" | "rain" | "stardust" | "off"

interface Particle {
  x: number
  y: number
  vx: number
  vy: number
  r: number
  alpha: number
  phase: number
  drift: number
}

/**
 * Full-viewport ambient particle canvas inspired by lo.cafe/notchnook:
 * - Snow mode: soft drifting flakes that swirl away from the cursor and settle visually onto capsules.
 * - Rain mode: angled crisp droplets with soft sheen.
 * - Stardust mode: warm amber/mint/cobalt floating firefly motes.
 * Automatically pauses when `mode === "off"`, tab is hidden, or `prefers-reduced-motion` is enabled.
 */
export function SeasonalAtmosphere({ mode, dark }: { mode: AtmosphereMode; dark: boolean }) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null)

  useEffect(() => {
    if (mode === "off") return
    const canvas = canvasRef.current
    if (!canvas) return
    const ctx = canvas.getContext("2d")
    if (!ctx) return

    const mq = window.matchMedia("(prefers-reduced-motion: reduce)")
    if (mq.matches) return

    let width = window.innerWidth
    let height = window.innerHeight
    const dpr = Math.min(window.devicePixelRatio || 1, 2)

    const resize = () => {
      width = window.innerWidth
      height = window.innerHeight
      canvas.width = Math.floor(width * dpr)
      canvas.height = Math.floor(height * dpr)
      canvas.style.width = `${width}px`
      canvas.style.height = `${height}px`
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
    }
    resize()

    const count = mode === "rain" ? 85 : mode === "snow" ? 68 : 44
    const makeParticle = (scatterY: boolean): Particle => {
      if (mode === "rain") {
        return {
          x: Math.random() * (width + 120) - 60,
          y: scatterY ? Math.random() * height : -20 - Math.random() * 80,
          vx: -1.6 - Math.random() * 0.8,
          vy: 10 + Math.random() * 6,
          r: 1 + Math.random() * 0.7,
          alpha: 0.18 + Math.random() * 0.25,
          phase: Math.random() * Math.PI * 2,
          drift: 0,
        }
      }
      if (mode === "stardust") {
        return {
          x: Math.random() * width,
          y: scatterY ? Math.random() * height : height + 10,
          vx: (Math.random() - 0.5) * 0.35,
          vy: -0.25 - Math.random() * 0.45,
          r: 1.4 + Math.random() * 2.2,
          alpha: 0.28 + Math.random() * 0.48,
          phase: Math.random() * Math.PI * 2,
          drift: 0.3 + Math.random() * 0.6,
        }
      }
      // Snow
      return {
        x: Math.random() * width,
        y: scatterY ? Math.random() * height : -12 - Math.random() * 40,
        vx: (Math.random() - 0.5) * 0.35,
        vy: 0.55 + Math.random() * 1.1,
        r: 1.6 + Math.random() * 2.7,
        alpha: 0.38 + Math.random() * 0.48,
        phase: Math.random() * Math.PI * 2,
        drift: 0.35 + Math.random() * 0.75,
      }
    }

    const particles: Particle[] = Array.from({ length: count }, () => makeParticle(true))
    const pointer = { x: -9999, y: -9999, active: false }

    const onPointerMove = (e: PointerEvent) => {
      pointer.x = e.clientX
      pointer.y = e.clientY
      pointer.active = true
    }
    const onPointerLeave = () => {
      pointer.active = false
    }

    window.addEventListener("resize", resize)
    window.addEventListener("pointermove", onPointerMove, { passive: true })
    window.addEventListener("pointerleave", onPointerLeave)

    const stardustColors = ["#f5d27a", "#5fcfb8", "#8ab4ff", "#d97757"]
    let rafId = 0
    let last = performance.now()

    const tick = (now: number) => {
      rafId = requestAnimationFrame(tick)
      if (document.hidden) {
        last = now
        return
      }
      const dt = Math.min(0.05, (now - last) / 1000) * 60
      last = now

      ctx.clearRect(0, 0, width, height)

      for (let i = 0; i < particles.length; i++) {
        const p = particles[i]
        p.phase += 0.018 * dt

        // Pointer wind push (lo.cafe feel)
        if (pointer.active && mode !== "rain") {
          const dx = p.x - pointer.x
          const dy = p.y - pointer.y
          const dist = Math.hypot(dx, dy)
          const radius = 120
          if (dist > 1 && dist < radius) {
            const force = ((radius - dist) / radius) * 0.55 * dt
            p.vx += (dx / dist) * force
            p.vy += (dy / dist) * force * 0.65
          }
        }

        if (mode === "snow") {
          p.vx *= 0.96
          p.x += (p.vx + Math.sin(p.phase) * p.drift * 0.55) * dt
          p.y += Math.max(0.35, p.vy) * dt
          p.vy += (0.85 - p.vy) * 0.02 * dt
          if (p.y > height + 14 || p.x < -20 || p.x > width + 20) {
            particles[i] = makeParticle(false)
          }
          ctx.beginPath()
          ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2)
          ctx.fillStyle = dark
            ? `rgba(255, 255, 255, ${p.alpha.toFixed(2)})`
            : `rgba(176, 194, 218, ${(p.alpha * 0.85).toFixed(2)})`
          ctx.fill()
          if (!dark && p.r > 2.4) {
            ctx.beginPath()
            ctx.arc(p.x - 0.5, p.y - 0.5, p.r * 0.52, 0, Math.PI * 2)
            ctx.fillStyle = `rgba(255, 255, 255, ${(p.alpha * 0.95).toFixed(2)})`
            ctx.fill()
          }
        } else if (mode === "rain") {
          p.x += p.vx * dt
          p.y += p.vy * dt
          if (p.y > height + 24) {
            particles[i] = makeParticle(false)
          }
          ctx.beginPath()
          ctx.moveTo(p.x, p.y)
          ctx.lineTo(p.x + p.vx * 1.5, p.y + p.vy * 1.35)
          ctx.strokeStyle = dark
            ? `rgba(148, 197, 255, ${p.alpha.toFixed(2)})`
            : `rgba(71, 114, 184, ${(p.alpha * 0.65).toFixed(2)})`
          ctx.lineWidth = p.r
          ctx.lineCap = "round"
          ctx.stroke()
        } else {
          // Stardust
          p.vx *= 0.96
          p.x += (p.vx + Math.cos(p.phase) * p.drift * 0.4) * dt
          p.y += p.vy * dt
          if (p.y < -14 || p.x < -20 || p.x > width + 20) {
            particles[i] = makeParticle(false)
          }
          const twinkle = 0.55 + 0.45 * Math.sin(p.phase * 1.9)
          ctx.beginPath()
          ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2)
          ctx.globalAlpha = p.alpha * twinkle
          ctx.fillStyle = stardustColors[i % stardustColors.length]
          ctx.fill()
          ctx.globalAlpha = 1
        }
      }
    }

    rafId = requestAnimationFrame(tick)

    return () => {
      cancelAnimationFrame(rafId)
      window.removeEventListener("resize", resize)
      window.removeEventListener("pointermove", onPointerMove)
      window.removeEventListener("pointerleave", onPointerLeave)
    }
  }, [mode, dark])

  if (mode === "off") return null

  return (
    <canvas
      ref={canvasRef}
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-20"
    />
  )
}

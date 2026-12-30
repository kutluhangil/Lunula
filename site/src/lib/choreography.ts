export interface CardTransform {
  x: number
  y: number
  s: number
  r: number
  ry: number
  o: number
}

export interface PhysicsBall {
  x: number
  y: number
  vx: number
  vy: number
  a: number
  r: number
}

export const clamp = (v: number, min = 0, max = 1) => Math.min(max, Math.max(min, v))
export const lerp = (a: number, b: number, t: number) => a + (b - a) * t
export const invLerp = (v: number, a: number, b: number) => clamp((v - a) / (b - a))
export const easeInOutCubic = (t: number) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2)
export const easeOutCubic = (t: number) => 1 - Math.pow(1 - t, 3)

export const stageProgress = (top: number, height: number, pinHeight: number) =>
  clamp(-top / Math.max(1, height - pinHeight))

export const mixCard = (a: CardTransform, b: CardTransform, t: number): CardTransform => ({
  x: lerp(a.x, b.x, t),
  y: lerp(a.y, b.y, t),
  s: lerp(a.s, b.s, t),
  r: lerp(a.r, b.r, t),
  ry: lerp(a.ry, b.ry, t),
  o: lerp(a.o, b.o, t),
})

export const widthScale = (w: number) => (w >= 1024 ? w / 1440 : w >= 768 ? w / 1180 : Math.max(0.5, w / 640))
export const stageScale = (w: number, h: number) => Math.min(widthScale(w), Math.max(0.5, h / 862))

export const HERO_DECK_COUNT = 8

// Two-tier floating constellation of organic notch capsules & metaball orbs
export function heroFanLayout(i: number, _count: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  if (w < 768) {
    // 2 staggered horizontal rows of 4 floating capsules on mobile
    const col = i % 2
    const row = Math.floor(i / 2)
    return {
      x: w * (col === 0 ? 0.3 : 0.7) + (row % 2 ? 12 : -12),
      y: h * (0.47 + row * 0.085),
      s: 0.56 * sc,
      r: (col === 0 ? -2.5 : 2.5) + (row - 1.5),
      ry: -4,
      o: 1,
    }
  }
  // Desktop: airy 2-row floating constellation below the headline, zero overlap
  const slots: { dx: number; dy: number; r: number; s: number }[] = [
    { dx: -445, dy: -46, r: -2.5, s: 1.02 }, // Claude Code pill
    { dx: -165, dy: -66, r: 1.5, s: 1.04 },  // Antigravity orb + pill
    { dx: 135, dy: -52, r: -1.8, s: 1.02 },  // PermissionRequest capsule
    { dx: 445, dy: -36, r: 2.2, s: 1.0 },    // Liquid Glass 0.00% CPU capsule
    { dx: -355, dy: 52, r: 2.0, s: 0.98 },   // Codex emerald pill
    { dx: -85, dy: 64, r: -1.5, s: 1.0 },    // Midnight music orb + pill
    { dx: 205, dy: 58, r: 1.8, s: 0.98 },    // 5-Cep pocket bar
    { dx: 450, dy: 68, r: -2.0, s: 0.96 },   // Touch ID 2FA orb + pill
  ]
  const slot = slots[i] ?? { dx: 0, dy: 0, r: 0, s: 1 }
  return {
    x: w / 2 + slot.dx * sc,
    y: h * 0.58 + slot.dy * sc,
    s: slot.s * sc,
    r: slot.r,
    ry: -6,
    o: 1,
  }
}

export function heroStackLayout(i: number, count: number, cx: number, cy: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  const d = i - (count - 1) / 2
  return {
    x: cx + d * 4 * sc,
    y: cy - d * 6 * sc,
    s: 0.86 * sc,
    r: d * 1.4 - 2,
    ry: -5,
    o: 1,
  }
}

export function heroShowcaseLayout(i: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  if (w < 768) {
    const col = i % 2
    const row = Math.floor(i / 2)
    return {
      x: w * (col === 0 ? 0.3 : 0.72),
      y: h * (0.58 + row * 0.085),
      s: 0.55 * sc,
      r: 0,
      ry: -4,
      o: 1,
    }
  }
  // Right-side diagonal floating ribbon alongside the left editorial headline
  const col = i % 2
  const row = Math.floor(i / 2)
  return {
    x: w * (col === 0 ? 0.62 : 0.84) + (row % 2 ? 14 : -14) * sc,
    y: h * (0.24 + row * 0.175),
    s: 0.94 * sc,
    r: col === 0 ? -1.5 : 1.5,
    ry: -6,
    o: 1,
  }
}

export const VISION_DECK_COUNT = 7
export const FOLDER_SLOTS = [3, -1, 0, 1, 2, 4, 5] as const

export function visionLineLayout(i: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  return w < 768
    ? { x: w * 0.22 + (i % 3) * w * 0.28, y: h * (0.25 + Math.floor(i / 3) * 0.16), s: 0.54 * sc, r: 0, ry: -4, o: 1 }
    : { x: 210 * sc + i * 168 * sc, y: h * 0.24 + (i % 2 ? 56 : -14) * sc + i * h * 0.055, s: 0.9 * sc, r: (i % 2 ? 2 : -2), ry: -5, o: 1 }
}

export function folderBox(w: number, h: number) {
  const sc = stageScale(w, h)
  if (w < 768) {
    const fw = w * 0.9
    const gap = 10
    const cellW = (fw - gap) / 2
    const cellH = 88
    return { x: w * 0.05, y: h * 0.44, w: fw, cellW, cellH, cell: cellH, gap, head: 90, cols: 2 }
  }
  const fw = 640 * sc
  const gap = 14 * sc
  const cellW = (fw - 36 * sc - gap) / 2
  const cellH = 112 * sc
  return { x: w - 96 * sc - fw, y: h / 2 - 265 * sc, w: fw, cellW, cellH, cell: cellH, gap, head: 132 * sc, cols: 2 }
}

export function visionFolderCardLayout(i: number, w: number, h: number): CardTransform {
  const box = folderBox(w, h)
  const slot = Math.max(0, FOLDER_SLOTS[i])
  const col = slot % box.cols
  const row = Math.floor(slot / box.cols)
  const padX = w < 768 ? 0 : 18 * stageScale(w, h)
  return {
    x: box.x + padX + box.cellW / 2 + col * (box.cellW + box.gap),
    y: box.y + box.head + box.cellH / 2 + row * (box.cellH + box.gap),
    s: w < 768 ? 0.54 * stageScale(w, h) : 0.86 * stageScale(w, h),
    r: 0,
    ry: 0,
    o: FOLDER_SLOTS[i] < 0 ? 0 : 1,
  }
}

export const wordLight = (p: number, idx: number, total: number) => 0.18 + 0.82 * clamp((p * (total + 2) - idx) / 2)

export function mosaicHeroRect(p: number, w: number, h: number) {
  const sc = stageScale(w, h)
  const k = easeInOutCubic(invLerp(p, 0, 0.5))
  const tw = Math.min(368 * sc, w * 0.66)
  const th = tw * (410 / 368)
  const from = { x: w * 0.04, y: h * 0.76, w: w * 0.92, h: h * 0.88 }
  const to = { x: w / 2 - tw / 2, y: h * 0.53 - th / 2, w: tw, h: th }
  return {
    x: lerp(from.x, to.x, k),
    y: lerp(from.y, to.y, k),
    w: lerp(from.w, to.w, k),
    h: lerp(from.h, to.h, k),
    rad: lerp(28, 32, k),
  }
}

export function mosaicTilePos(i: number, w: number, h: number) {
  const sc = stageScale(w, h)
  const cols = w < 768 ? 3 : 5
  const col = i % cols
  const row = Math.floor(i / cols)
  const step = w < 768 ? w * 0.34 : 302 * sc
  const rowY = [0.2, 0.53, 0.86][row] ?? 0.53
  return { x: w / 2 + (col - (cols - 1) / 2) * step, y: h * rowY }
}

export function stepBalls(balls: PhysicsBall[], w: number, h: number, dt: number, gravity = 2600) {
  for (const b of balls) {
    b.vy += gravity * dt
    b.x += b.vx * dt
    b.y += b.vy * dt
    if (b.y + b.r > h) {
      b.y = h - b.r
      b.vy = -b.vy * 0.28
      b.vx *= 0.92
      if (Math.abs(b.vy) < 30) b.vy = 0
    }
    if (b.x - b.r < 0) {
      b.x = b.r
      b.vx = Math.abs(b.vx) * 0.4
    }
    if (b.x + b.r > w) {
      b.x = w - b.r
      b.vx = -Math.abs(b.vx) * 0.4
    }
    b.a += (b.vx * dt * 180) / (Math.PI * b.r)
  }
  for (let i = 0; i < balls.length; i++) {
    for (let j = i + 1; j < balls.length; j++) {
      const a = balls[i]
      const b = balls[j]
      const dx = b.x - a.x
      const dy = b.y - a.y
      const dist = Math.hypot(dx, dy) || 0.001
      const minD = a.r + b.r
      if (dist >= minD) continue
      const nx = dx / dist
      const ny = dy / dist
      const overlap = (minD - dist) / 2
      a.x -= nx * overlap
      a.y -= ny * overlap
      b.x += nx * overlap
      b.y += ny * overlap
      const relV = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
      if (relV < 0) {
        const imp = (-1.25 * relV) / 2
        a.vx -= imp * nx
        a.vy -= imp * ny
        b.vx += imp * nx
        b.vy += imp * ny
      }
    }
  }
}

export const ballsAtRest = (balls: PhysicsBall[]) =>
  balls.every((b) => Math.abs(b.vx) < 6 && Math.abs(b.vy) < 6)

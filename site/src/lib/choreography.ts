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

export function heroFanLayout(i: number, count: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  const d = i - (count - 1) / 2
  const step = w < 768 ? Math.min(40, (w - 150) / (count - 1)) : 120 * sc
  return {
    x: w / 2 + d * step,
    y: h * (w < 768 ? 0.6 : 0.65) + d * d * 1.2 * sc,
    s: 0.92 * sc,
    r: d * 2.4,
    ry: -18,
    o: 1,
  }
}

export function heroStackLayout(i: number, count: number, cx: number, cy: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  const d = i - (count - 1) / 2
  return {
    x: cx + d * 2.5 * sc,
    y: cy - d * 1.8 * sc,
    s: 0.84 * sc,
    r: d * 1.6 - 5,
    ry: -10,
    o: 1,
  }
}

export function heroShowcaseLayout(i: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  return w < 768
    ? { x: w * 0.27 + i * w * 0.13, y: h * 0.66 + i * h * 0.035, s: 0.62 * sc, r: 0, ry: -8, o: 1 }
    : { x: w * 0.473 + i * 155 * sc, y: h * 0.62 + i * 40 * sc, s: sc, r: 0, ry: -12, o: 1 }
}

export const VISION_DECK_COUNT = 7
export const FOLDER_SLOTS = [3, -1, 0, 1, 2, 4, 5] as const

export function visionLineLayout(i: number, w: number, h: number): CardTransform {
  const sc = stageScale(w, h)
  return w < 768
    ? { x: w * 0.2 + i * w * 0.1, y: h * 0.3 + i * h * 0.075, s: 0.55 * sc, r: 0, ry: -6, o: 1 }
    : { x: 190 * sc + i * 172 * sc, y: h * 0.22 + i * h * 0.1, s: sc, r: 0, ry: -8, o: 1 }
}

export function folderBox(w: number, h: number) {
  const sc = stageScale(w, h)
  if (w < 768) {
    const fw = w * 0.88
    const gap = 8
    const cell = (fw - 2 * gap) / 3
    return { x: w * 0.06, y: h * 0.42, w: fw, cell, gap, head: 92 }
  }
  const fw = 606 * sc
  return { x: w - 102 * sc - fw, y: h / 2 - 290 * sc, w: fw, cell: 192 * sc, gap: 12 * sc, head: 140 * sc }
}

export function visionFolderCardLayout(i: number, w: number, h: number): CardTransform {
  const box = folderBox(w, h)
  const slot = Math.max(0, FOLDER_SLOTS[i])
  const col = slot % 3
  const row = Math.floor(slot / 3)
  return {
    x: box.x + box.cell / 2 + col * (box.cell + box.gap),
    y: box.y + box.head + box.cell / 2 + row * (box.cell + box.gap),
    s: box.cell / 230,
    r: 0,
    ry: 0,
    o: FOLDER_SLOTS[i] < 0 ? 0 : 1,
  }
}

export const wordLight = (p: number, idx: number, total: number) => 0.18 + 0.82 * clamp((p * (total + 2) - idx) / 2)

export function mosaicHeroRect(p: number, w: number, h: number) {
  const sc = stageScale(w, h)
  const k = easeInOutCubic(invLerp(p, 0, 0.5))
  const tw = Math.min(390 * sc, w * 0.62)
  const th = tw * (460 / 390)
  const from = { x: w * 0.03, y: h * 0.76, w: w * 0.94, h: h * 0.9 }
  const to = { x: w / 2 - tw / 2, y: h * 0.53 - th / 2, w: tw, h: th }
  return {
    x: lerp(from.x, to.x, k),
    y: lerp(from.y, to.y, k),
    w: lerp(from.w, to.w, k),
    h: lerp(from.h, to.h, k),
    rad: lerp(18, 16, k),
  }
}

export function mosaicTilePos(i: number, w: number, h: number) {
  const sc = stageScale(w, h)
  const cols = w < 768 ? 3 : 5
  const col = i % cols
  const row = Math.floor(i / cols)
  const step = w < 768 ? w * 0.33 : 246 * sc
  const rowY = [0.21, 0.53, 0.86][row] ?? 0.53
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

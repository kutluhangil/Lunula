export const DOODLE_PATHS = [
  "M12 3l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.4 6.8 19.2l1-5.9L3.5 9.2l5.9-.8z",
  "M12 3l7 9-7 9-7-9z M5 12h14",
  "M12 8a4 4 0 1 0 .01 0 M8 15a4 4 0 1 0 .01 0 M16 15a4 4 0 1 0 .01 0",
  "M4 12l16-7-6 16-3-7z",
  "M12 20s-7-4.5-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.5-7 10-7 10z",
  "M6 18c0-8 5-12 12-12 0 7-4 12-12 12z M6 18l7-7",
  "M13 3L5 13h6l-1 8 8-10h-6z",
  "M12 3l6 4v10l-6 4-6-4V7z M12 3v18 M6 7l12 10 M18 7L6 17",
  "M12 4a8 8 0 1 0 .01 0 M12 4v16 M4 12h16 M6.5 6.5l11 11",
  "M5 19l4-12 4 8 3-5 3 9z",
  "M12 5v14 M5 12h14 M7 7l10 10 M17 7L7 17",
  "M8 4h8l3 6-7 10L5 10z M5 10h14 M10 4l2 6 2-6",
  "M4 16c4-8 12-8 16 0 M8 16a4 4 0 0 0 8 0",
  "M6 6h12v12H6z M9 9h6v6H9z",
]

export function PathIcon({
  d,
  size = 16,
  stroke = 1.6,
  fill = "none",
}: {
  d: string
  size?: number
  stroke?: number
  fill?: string
}) {
  return (
    <svg
      viewBox="0 0 24 24"
      width={size}
      height={size}
      fill={fill}
      stroke="currentColor"
      strokeWidth={stroke}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d={d} />
    </svg>
  )
}

export function LunulaCrescent({ size = 22 }: { size?: number }) {
  return (
    <svg viewBox="0 0 24 24" width={size} height={size} fill="none" aria-hidden="true">
      <path
        d="M15.4 4.2A8.2 8.2 0 1 0 20.3 17.1A6.4 6.4 0 1 1 15.4 4.2Z"
        fill="currentColor"
      />
      <circle cx="17.8" cy="6.6" r="1.4" fill="#F5D27A" />
    </svg>
  )
}

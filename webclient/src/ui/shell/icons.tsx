/** Icones do shell: SVG de traco (grade 24), herdam a cor do texto. */
const PATHS = {
  shield: "M12 3l7 3v5c0 5-3.5 8.5-7 10-3.5-1.5-7-5-7-10V6l7-3z",
  sword: "M14 4l6 6-9 9-3-3 6-6 3-3zM5 19l-2 2M8 16l-3 3M4 13l3 3",
  bag: "M6 8h12l1 12H5L6 8zM9 8V6a3 3 0 016 0v2",
  chat: "M4 5h16v11H9l-5 4V5z",
  map: "M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2V6zM9 4v14M15 6v14",
  more: "M5 12h.01M12 12h.01M19 12h.01",
  user: "M12 12a4 4 0 100-8 4 4 0 000 8zM4 21a8 8 0 0116 0",
  store: "M4 9h16l-1 11H5L4 9zM3 9l2-4h14l2 4M9 13v2M15 13v2",
  market: "M3 5h18M5 5v14h14V5M9 9h6M9 13h6",
  proficiency: "M14 3l7 7-4 4-7-7 4-4zM10 10l-7 7v4h4l7-7M8 14l2 2",
  forge: "M4 15h13l3-3-4-4-3 3H8l-4 4zM7 15v5M17 15v5M5 20h14",
  quest: "M6 3h9l4 4v14H6V3zM15 3v4h4M9 12h6M9 16h4",
  tasks: "M9 4h6v3H9V4zM7 5H5v16h14V5h-2M8.5 12l2 2 4-4M8.5 17l2 2 4-4",
  wheel: "M12 21a9 9 0 100-18 9 9 0 000 18zM12 15a3 3 0 100-6 3 3 0 000 6zM12 3v6M12 15v6M3 12h6M15 12h6",
  prey: "M12 3l2.5 5 5.5.8-4 3.9.9 5.5L12 15.6 7.1 18.2l.9-5.5-4-3.9 5.5-.8L12 3z",
  beast: "M5 8c0-3 3-4 7-4s7 1 7 4c0 4-2 6-2 9a5 5 0 01-10 0c0-3-2-5-2-9zM9 10h.01M15 10h.01",
  outfit: "M8 4l4 2 4-2 4 4-3 2v11H7V10L4 8l4-4z",
  heart: "M12 20s-7-4.5-7-10a4 4 0 017-2.5A4 4 0 0119 10c0 5.5-7 10-7 10z",
  target: "M12 21a9 9 0 100-18 9 9 0 000 18zM12 15a3 3 0 100-6 3 3 0 000 6zM12 2v3M12 19v3M2 12h3M19 12h3",
  zap: "M13 2L4 14h7l-1 8 9-12h-7l1-8z",
  route: "M6 19a2 2 0 100-4 2 2 0 000 4zM18 9a2 2 0 100-4 2 2 0 000 4zM8 17h6a4 4 0 000-8h-4",
  settings: "M12 15a3 3 0 100-6 3 3 0 000 6zM19 12a7 7 0 00-.1-1l2-1.5-2-3.5-2.3.9a7 7 0 00-1.7-1L14.5 3h-5l-.4 2.4a7 7 0 00-1.7 1L5.1 5.5l-2 3.5 2 1.5a7 7 0 000 2l-2 1.5 2 3.5 2.3-.9a7 7 0 001.7 1l.4 2.4h5l.4-2.4a7 7 0 001.7-1l2.3.9 2-3.5-2-1.5c.1-.3.1-.7.1-1z",
  chev: "M9 6l6 6-6 6",
  stop: "M6 6h12v12H6z",
  play: "M7 5v14l12-7L7 5z",
  expand: "M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5",
  collapse: "M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5",
  coin: "M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v10M9.5 9.5h3.5a1.75 1.75 0 010 3.5H11a1.75 1.75 0 000 3.5h3.5",
  clock: "M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v5l3 2",
  flask: "M9 3h6M10 3v6l-5 9a2 2 0 002 3h10a2 2 0 002-3l-5-9V3",
  bless: "M12 3v18M5 9h14M8 15h8",
  logout: "M10 4H5v16h5M14 8l4 4-4 4M18 12H9",
  x: "M6 6l12 12M18 6L6 18",
  eye: "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 15a3 3 0 100-6 3 3 0 000 6z",
  hand: "M8 13V6a2 2 0 014 0v5M12 11V4a2 2 0 014 0v7M16 11V6a2 2 0 014 0v8a7 7 0 01-7 7h-1a7 7 0 01-5.7-2.9l-3.2-4.6a2 2 0 013.1-2.5L8 13",
  check: "M5 13l4 4L19 7",
  send: "M4 12l16-8-6 16-2.5-6L4 12z",
  keyboard: "M3 7h18v10H3V7zM7 11h.01M11 11h.01M15 11h.01M8.5 14h7",
} as const;

export type IconName = keyof typeof PATHS;

export function Icon({ name, size = 18, className }: { name: IconName; size?: number; className?: string }) {
  return (
    <svg className={`sh-ico${className ? ` ${className}` : ""}`} width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <path d={PATHS[name]} />
    </svg>
  );
}

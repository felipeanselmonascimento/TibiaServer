import type { GameSession } from "@/core/game/GameSession";
import type { IMapRenderer } from "@/render/IMapRenderer";

/** um frame longo e o que aconteceu dentro dele */
export interface LongFrame {
  at: string;
  /** ms desde o frame anterior */
  ms: number;
  /** ms gastos no draw do mapa no frame */
  drawMs: number;
  packets: number;
  bytes: number;
  opcodes: Record<string, number>;
  changed: number;
  map: number;
  sheets: number;
  sprites: number;
  longTaskMs: number;
}

/**
 * Monitor de engasgadas: mede o intervalo entre rAFs e, quando um frame passa do
 * limite, anota o que rolou nele (pacotes por opcode, eventos de modelo, folhas de
 * sprite carregadas, custo do draw, long tasks do browser) e avisa no console.
 * Ligar pelo F12: `__perf.enable()` (persiste em localStorage "elysera.perf"),
 * `__perf.dump()` lista os ultimos frames longos, `__perf.disable()` desliga.
 * Custo desligado: zero (nao instala nada).
 */
export class PerfMonitor {
  static readonly STORAGE_KEY = "elysera.perf";
  readonly frames: LongFrame[] = [];
  threshold = 50;
  private raf = 0;
  private observer: PerformanceObserver | null = null;
  private restore: Array<() => void> = [];
  private counters = { packets: 0, bytes: 0, changed: 0, map: 0, longTaskMs: 0, opcodes: new Map<number, number>() };

  constructor(private readonly session: GameSession, private readonly renderer: IMapRenderer) {}

  static wanted(): boolean {
    try { return localStorage.getItem(PerfMonitor.STORAGE_KEY) === "1" || new URLSearchParams(location.search).get("perf") === "1"; } catch { return false; }
  }

  start(): void {
    if (this.raf) return;
    const s = this.session;
    const c = this.counters;
    // pacotes: envolve o parse (unico ponto por onde todo pacote do servidor passa)
    const parser = (s as unknown as { parser: { parse(bytes: Uint8Array): void } }).parser;
    const parse = parser.parse.bind(parser);
    parser.parse = (b: Uint8Array) => { c.packets++; c.bytes += b.length; c.opcodes.set(b[0]!, (c.opcodes.get(b[0]!) ?? 0) + 1); parse(b); };
    this.restore.push(() => { parser.parse = parse; });
    this.restore.push(s.events.on("changed", () => { c.changed++; }), s.events.on("map", () => { c.map++; }));
    try {
      this.observer = new PerformanceObserver((list) => { for (const e of list.getEntries()) c.longTaskMs += e.duration; });
      this.observer.observe({ entryTypes: ["longtask"] });
    } catch { this.observer = null; }
    let last = performance.now();
    let sheets = this.renderer.stats().sheetsLoaded;
    const tick = () => {
      this.raf = requestAnimationFrame(tick);
      const now = performance.now();
      const dt = now - last;
      last = now;
      const st = this.renderer.stats();
      if (dt > this.threshold) {
        const opcodes: Record<string, number> = {};
        for (const [op, n] of c.opcodes) opcodes[`0x${op.toString(16).padStart(2, "0")}`] = n;
        const f: LongFrame = { at: new Date().toLocaleTimeString(), ms: Math.round(dt), drawMs: Math.round(st.drawMs * 10) / 10, packets: c.packets, bytes: c.bytes, opcodes, changed: c.changed, map: c.map, sheets: st.sheetsLoaded - sheets, sprites: st.spritesDrawn, longTaskMs: Math.round(c.longTaskMs) };
        this.frames.push(f);
        if (this.frames.length > 100) this.frames.shift();
        console.warn(`[perf] frame de ${f.ms} ms (draw ${f.drawMs} ms, long task ${f.longTaskMs} ms): ${f.packets} pacotes ${JSON.stringify(opcodes)}, changed ${f.changed}, map ${f.map}, folhas +${f.sheets}, sprites ${f.sprites}`);
      }
      c.packets = 0; c.bytes = 0; c.changed = 0; c.map = 0; c.longTaskMs = 0; c.opcodes.clear();
      sheets = st.sheetsLoaded;
    };
    this.raf = requestAnimationFrame(tick);
    console.info(`[perf] monitor ligado (frames > ${this.threshold} ms viram console.warn; __perf.dump() lista)`);
  }

  stop(): void {
    if (this.raf) cancelAnimationFrame(this.raf);
    this.raf = 0;
    this.observer?.disconnect();
    this.observer = null;
    for (const r of this.restore.splice(0)) r();
  }

  /** tabela dos frames longos (console.table no F12) */
  dump(): LongFrame[] { console.table(this.frames); return this.frames; }
}

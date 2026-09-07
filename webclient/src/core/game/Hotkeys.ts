/**
 * Hotkeys F1..F12 (+Shift/Ctrl): texto para falar ou item para usar. Modelo puro;
 * a persistencia e' de quem chama (ISettings) e o disparo e' da sessao.
 */
export type HotkeyMode = "text" | "textAuto" | "use" | "useSelf" | "useTarget";

export interface Hotkey {
  key: string; // ex.: "F1", "Shift+F1", "Ctrl+F1"
  mode: HotkeyMode;
  text: string;
  itemId: number;
}

export const HOTKEY_KEYS: readonly string[] = (() => {
  const keys: string[] = [];
  for (const mod of ["", "Shift+", "Ctrl+"]) for (let i = 1; i <= 12; i++) keys.push(`${mod}F${i}`);
  return keys;
})();

export class Hotkeys {
  private readonly map = new Map<string, Hotkey>();
  version = 0;

  get(key: string): Hotkey | undefined { return this.map.get(key); }
  all(): Hotkey[] { return HOTKEY_KEYS.map((k) => this.map.get(k) ?? { key: k, mode: "text", text: "", itemId: 0 }); }

  set(hotkey: Hotkey): void {
    if (!hotkey.text && !hotkey.itemId) this.map.delete(hotkey.key);
    else this.map.set(hotkey.key, { ...hotkey });
    this.version++;
  }

  clear(key: string): void { this.map.delete(key); this.version++; }

  /** nome canonico da tecla apertada ("Ctrl+F3"); null se nao e' F1..F12 */
  static keyName(ev: { key: string; shiftKey: boolean; ctrlKey: boolean }): string | null {
    if (!/^F([1-9]|1[0-2])$/.test(ev.key)) return null;
    return `${ev.ctrlKey ? "Ctrl+" : ev.shiftKey ? "Shift+" : ""}${ev.key}`;
  }

  toJSON(): Hotkey[] { return [...this.map.values()]; }

  load(raw: string | null): void {
    this.map.clear();
    if (!raw) return;
    try {
      for (const h of JSON.parse(raw) as Hotkey[]) if (h && typeof h.key === "string") this.map.set(h.key, h);
    } catch { /* json invalido: comeca vazio */ }
    this.version++;
  }
}

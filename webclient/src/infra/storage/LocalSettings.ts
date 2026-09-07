/** Preferencias do jogador no proprio browser (email lembrado etc.). Tolerante a storage bloqueado. */
export interface ISettings {
  get(key: string): string | null;
  set(key: string, value: string): void;
  remove(key: string): void;
}

export class LocalSettings implements ISettings {
  constructor(private readonly prefix = "elysera.") {}
  get(key: string): string | null {
    try { return localStorage.getItem(this.prefix + key); } catch { return null; }
  }
  set(key: string, value: string): void {
    try { localStorage.setItem(this.prefix + key, value); } catch { /* privado/bloqueado: ignora */ }
  }
  remove(key: string): void {
    try { localStorage.removeItem(this.prefix + key); } catch { /* idem */ }
  }
}

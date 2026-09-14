/**
 * Filtro de loot: os itens que a Loot Pouch / quick loot NAO devem pegar.
 *
 * O Canary guarda a lista SO' na memoria do jogador (Player::quickLootListItemIds, via
 * 0x91 QuickLootBlackWhitelist) e a esquece no logout — quem persiste e' o client. Aqui
 * ela mora no localStorage por PERSONAGEM (`elysera.lootskip.<player id>` — o id vem no
 * 0x0A do login; o NOME so' chega com a criatura no mapa, depois do enter game) e o GameSession
 * reenvia a cada entrada no jogo e a cada mudanca. Modo sempre "skipped" (0): tudo entra,
 * menos o que esta' na lista — e' o que o playerQuickLootCorpse honra item a item na auto
 * loot da pouch (game.cpp: `listed && ignoreListItems` -> continue).
 */
export const LOOT_SKIP_PREFIX = "elysera.lootskip.";

export interface KeyValueStore {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
}

function browserStore(): KeyValueStore | null {
  try { return typeof localStorage !== "undefined" ? localStorage : null; } catch { return null; }
}

export class LootFilter {
  private ids = new Set<number>();
  private key = "";
  /** avisado depois de qualquer mudanca (o GameSession manda o 0x91 e redesenha) */
  onChange: (() => void) | null = null;

  constructor(private readonly store: KeyValueStore | null = browserStore()) {}

  /** carrega a lista do personagem (chave = id do jogador, conhecido desde o login) */
  load(character: string | number): void {
    this.key = LOOT_SKIP_PREFIX + String(character).trim().toLowerCase();
    this.ids = new Set();
    try {
      const raw = this.store?.getItem(this.key);
      if (raw) for (const n of JSON.parse(raw) as unknown[]) if (typeof n === "number" && n > 0) this.ids.add(n);
    } catch { /* lista corrompida: comeca vazia */ }
  }

  has(id: number): boolean { return this.ids.has(id); }
  get size(): number { return this.ids.size; }
  /** ids ordenados — e' a ordem que vai no pacote e na tela */
  list(): number[] { return [...this.ids].sort((a, b) => a - b); }

  add(id: number): void { if (!this.ids.has(id)) { this.ids.add(id); this.commit(); } }
  remove(id: number): void { if (this.ids.delete(id)) this.commit(); }
  toggle(id: number): boolean { const on = !this.ids.has(id); if (on) this.add(id); else this.remove(id); return on; }
  clear(): void { if (this.ids.size > 0) { this.ids.clear(); this.commit(); } }

  private commit(): void {
    try { if (this.key) this.store?.setItem(this.key, JSON.stringify(this.list())); } catch { /* sem storage: vale so' na sessao */ }
    this.onChange?.();
  }
}

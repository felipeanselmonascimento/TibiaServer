/**
 * Supply Stash (0x29, sendOpenStash do Canary): a lista inteira de (item, quantidade)
 * guardada. O servidor manda o pacote ao usar a stash do locker E de novo depois de cada
 * guardar/retirar, entao a janela so' espelha o ultimo 0x29 — nao ha' estado local.
 */
export interface StashEntry { id: number; count: number }

export class Stash {
  open = false;
  /** flag do 0x2A: so' em cima do tile especial em frente ao locker o servidor aceita guardar/retirar */
  available = false;
  entries: StashEntry[] = [];

  set(entries: StashEntry[]): void { this.entries = entries; this.open = true; }
  close(): void { this.open = false; }
  get total(): number { return this.entries.reduce((n, e) => n + e.count, 0); }
  countOf(id: number): number { return this.entries.find((e) => e.id === id)?.count ?? 0; }
}

/** item "your supply stash" do locker (items.xml 28750): usar = pedir a lista (0x29) */
export const SUPPLY_STASH_ITEM = 28750;

/** acoes do 0x28 (Stash_Actions_t do Canary) */
export const StashAction = { StowItem: 0, StowContainer: 1, StowStack: 2, Withdraw: 3 } as const;
export type StashActionValue = (typeof StashAction)[keyof typeof StashAction];

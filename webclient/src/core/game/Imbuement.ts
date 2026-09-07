/** acao do 0xEB / 0xB2 (ImbuementAction do Canary): 0 = escolher item, 1 = item escolhido, 2 = scroll */
export const ImbuementAction = { Open: 0, PickItem: 1, Scroll: 2 } as const;
export const IMBUEMENT_TIER_NAMES = ["Basic", "Intricate", "Powerful"];

export interface ImbuementSource { itemId: number; name: string; count: number }

export interface ImbuementInfo {
  id: number;
  name: string;
  description: string;
  /** 0 basic / 1 intricate / 2 powerful (baseID - 1) */
  tier: number;
  iconId: number;
  /** segundos */
  duration: number;
  sources: ImbuementSource[];
  cost: number;
}

export interface ImbuementSlot { imbuement: ImbuementInfo; duration: number; removeCost: number }

/** O que o 0xEB manda para uma acao. */
export interface ImbuementWindowData {
  action: number;
  hasEmptyScrolls: boolean;
  itemId: number;
  tier: number;
  /** null = slot livre */
  slots: Array<ImbuementSlot | null>;
  imbuements: ImbuementInfo[];
  /** o que o jogador tem dos materiais (item id -> quantidade) */
  needed: Map<number, number>;
  /** scroll: tem slot livre no pergaminho */
  freeSlots: boolean;
}

export class Imbuing {
  open = false;
  data: ImbuementWindowData | null = null;
  /** mensagem do 0xED tipo 1 (resultado de aplicar/remover) */
  message = "";

  set(d: ImbuementWindowData): void { this.data = d; this.open = true; }
  close(): void { this.open = false; this.data = null; this.message = ""; }
  hasSources(imb: ImbuementInfo): boolean { return imb.sources.every((s) => (this.data?.needed.get(s.itemId) ?? 0) >= s.count); }
}

export function formatDuration(seconds: number): string {
  const h = Math.floor(seconds / 3600);
  const m = Math.floor((seconds % 3600) / 60);
  return h > 0 ? `${h}h${m ? ` ${m}m` : ""}` : `${m}m`;
}

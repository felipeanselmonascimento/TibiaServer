/** acoes do 0xBF (ForgeAction_t do Canary) */
export const ForgeAction = { Fusion: 0, Transfer: 1, DustToSliver: 2, SliverToCore: 3, IncreaseLimit: 4 } as const;
/** bonus do 0x8A (fusao): 0 nenhum, 1 dust nao gasto, 2 cores mantidos, 3 gold mantido, 4 2o item nao perde tier, 5 2o item sobrevive, 6 2o item sobe tier, 7 +2 tiers, 8 sem perda de tier na falha */
export const FORGE_BONUS_NAMES: Record<number, string> = {
  0: "sem bonus", 1: "dust nao foi gasto", 2: "exaltation cores mantidos", 3: "gold mantido", 4: "o segundo item nao perdeu tier",
  5: "o segundo item sobreviveu", 6: "o segundo item tambem subiu de tier", 7: "subiu dois tiers", 8: "sem perda de tier na falha",
};

export interface ForgeTierPrice { tier: number; price: bigint }
export interface ForgeClassPrices { classId: number; tiers: ForgeTierPrice[] }

/** 0x86 (sendForgingData): precos por classe/tier, cores por tier, convergencia, custos de conversao e limites de dust */
export interface ForgeConfig {
  classes: ForgeClassPrices[];
  /** tier -> exaltation cores para melhorar a chance */
  fusionCores: Array<{ tier: number; cores: number }>;
  convergenceFusion: ForgeTierPrice[];
  convergenceTransfer: ForgeTierPrice[];
  dustToSliverCost: number;
  sliverAmount: number;
  sliverToCoreCost: number;
  dustPercentUpgrade: number;
  dustLevel: number;
  maxDust: number;
  fusionDust: number;
  convergenceFusionDust: number;
  transferDust: number;
  convergenceTransferDust: number;
  baseSuccessRate: number;
  bonusSuccessRate: number;
  tierLossReduction: number;
}

export interface ForgeItem { id: number; tier: number; count: number }
export interface ForgeTransfer { donors: ForgeItem[]; receivers: ForgeItem[] }

/** 0x87 (sendOpenForge): o que o jogador pode fundir/transferir */
export interface ForgeOpenData {
  fusion: ForgeItem[];
  convergenceFusion: ForgeItem[][];
  transfers: ForgeTransfer[];
  convergenceTransfers: ForgeTransfer[];
  dustLevel: number;
}

export interface ForgeResult { action: number; convergence: boolean; success: boolean; leftId: number; leftTier: number; rightId: number; rightTier: number; bonus: number; coreCount: number }
export interface ForgeHistoryEntry { createdAt: number; action: number; description: string; bonus: boolean }

export class Forge {
  open = false;
  config: ForgeConfig | null = null;
  data: ForgeOpenData | null = null;
  result: ForgeResult | null = null;
  history: { page: number; lastPage: number; entries: ForgeHistoryEntry[] } | null = null;

  setConfig(c: ForgeConfig): void { this.config = c; }
  setData(d: ForgeOpenData): void { this.data = d; this.open = true; }
  setResult(r: ForgeResult): void { this.result = r; }
  setHistory(page: number, lastPage: number, entries: ForgeHistoryEntry[]): void { this.history = { page, lastPage, entries }; }
  /** so' tira da tela; a lista fica para quando o jogador abrir de novo pelo menu
      (e' o que o client de PC faz: o botao dele so' esconde a janela) */
  hide(): void { this.open = false; this.result = null; }
  /** o servidor mandou fechar (0x89): ai a lista morre junto */
  close(): void { this.open = false; this.data = null; this.result = null; }

  /** preco de fundir/transferir um item da classe no tier atual (tabela do 0x86: tier 0 = do 0 para o 1) */
  price(classId: number, tier: number): bigint {
    const c = this.config?.classes.find((x) => x.classId === classId);
    return c?.tiers.find((t) => t.tier === tier)?.price ?? 0n;
  }
  coresFor(tier: number): number { return this.config?.fusionCores.find((x) => x.tier === tier)?.cores ?? 0; }
}

/**
 * Reward Wall (recompensa diaria). Tres pacotes do servidor, todos do modulo Lua
 * `data/modules/scripts/daily_reward` do Canary:
 *
 *   0xE4 DailyRewardBasic  — a TABELA dos 7 dias (free e premium, um par por dia)
 *   0xE2 OpenRewardWall    — o estado do jogador (streak, se ja' coletou, tokens)
 *   0xE5 DailyRewardHistory— as ultimas coletas
 *
 * Usar uma reward shrine (itens 25720..25723 / 25802 / 25803) manda os TRES na
 * mesma resposta, sem nenhuma mensagem de texto: sem parse aqui o client engolia
 * o pacote inteiro (a politica do parser e' descartar o resto no opcode
 * desconhecido) e tocar no altar simplesmente nao fazia nada.
 *
 * Formato conferido byte a byte contra ProtocolGame::parseDailyReward /
 * parseOpenRewardWall / parseRewardHistory do client (client/src/client).
 */

/** dia com escolha (redeemMode 1): o jogador tira `itemsToSelect` itens desta lista */
export interface DailyRewardItem { itemId: number; name: string; weight: number }

/** dia de pacote fixo (redeemMode 2): tipo 1 = item, 2 = prey wildcard, 3 = xp boost (count = minutos no itemId) */
export interface DailyRewardBundle { bundleType: number; itemId: number; name: string; count: number }

export interface DailyRewardDay {
  redeemMode: number;
  itemsToSelect: number;
  selectableItems: DailyRewardItem[];
  bundleItems: DailyRewardBundle[];
}

export interface DailyRewardBonus { name: string; id: number }

export interface DailyRewardData {
  days: number;
  freeRewards: DailyRewardDay[];
  premiumRewards: DailyRewardDay[];
  bonuses: DailyRewardBonus[];
  maxUnlockableDragons: number;
}

/** 0xE2: 1 = a parede abriu por uma shrine (coleta gratis), 0 = pelo botao do painel */
export interface RewardWall {
  bonusShrine: number;
  nextRewardTime: number;
  dayStreakDay: number;
  wasDailyRewardTaken: number;
  errorMessage: string;
  tokens: number;
  timeLeft: number;
  dayStreakLevel: number;
}

export interface RewardHistoryEntry { timestamp: number; premium: boolean; description: string; daystreak: number }

/** de onde a parede foi aberta — o mesmo enum do mod game_dailyreward do client */
export const OPEN_FROM_PANEL = 0;
export const OPEN_FROM_SHRINE = 1;

export class DailyReward {
  data: DailyRewardData | null = null;
  wall: RewardWall | null = null;
  history: RewardHistoryEntry[] = [];
  historyRequested = false;
  open = false;

  setData(d: DailyRewardData): void { this.data = d; }
  setWall(w: RewardWall): void { this.wall = w; this.open = true; }
  setHistory(h: RewardHistoryEntry[]): void { this.history = h; }
  close(): void { this.open = false; this.historyRequested = false; }

  /** ja' coletou hoje */
  get claimed(): boolean { return (this.wall?.wasDailyRewardTaken ?? 0) !== 0; }

  /** indice 0-based do dia que esta' em jogo (o pacote manda a streak, os dias vem 1-based) */
  get dayIndex(): number { return this.wall?.dayStreakDay ?? 0; }

  /**
   * O dia de hoje na coluna certa. O client escolhe a lista pelo premium do
   * jogador (isPremium no mod), nao por nada que venha no pacote.
   */
  day(premium: boolean, index = this.dayIndex): DailyRewardDay | null {
    const rows = premium ? this.data?.premiumRewards : this.data?.freeRewards;
    return rows?.[index] ?? null;
  }
}

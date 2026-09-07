/** Blessings do Canary (enums/player_blessings.hpp): valor 1..8; no wire do 0x9B o id e' 1 << valor */
export const BLESSING_NAMES: Record<number, string> = {
  1: "Twist of Fate", 2: "The Wisdom of Solitude", 3: "The Spark of the Phoenix", 4: "The Fire of the Suns",
  5: "The Spiritual Shielding", 6: "The Embrace of Tibia", 7: "Heart of the Mountain", 8: "Blood of the Mountain",
};
/** sub-acoes do OPEN_USEFUL_THINGS da loja (gamestore/constants.lua) por blessing, + "todas" PvE/PvP */
export const BLESSING_STORE_SUBACTION: Record<number, number> = { 1: 3, 2: 4, 3: 5, 4: 6, 5: 7, 6: 8, 7: 10, 8: 9 };
export const BLESSING_STORE_ALL_PVE = 11;
export const BLESSING_STORE_ALL_PVP = 12;

export interface BlessingEntry { value: number; name: string; count: number; storeCount: number }

export interface BlessLogEntry { timestamp: number; color: number; message: string }

/** Tudo que o 0x9B (sendBlessingWindow) manda. */
export interface BlessDialog {
  blessings: BlessingEntry[];
  promoted: boolean;
  promotionReduction: number;
  pvpMinXpLoss: number;
  pvpMaxXpLoss: number;
  pveXpLoss: number;
  equipPvpLoss: number;
  equipPveLoss: number;
  skull: boolean;
  aol: boolean;
  logs: BlessLogEntry[];
}

/** Estado das bencaos: bits do 0x9C (bit 0 = brilho; bit v = tem a blessing v) + estado visual 1/2/3. */
export class Blessings {
  dialog: BlessDialog | null = null;
  open = false;
  bits = 0;
  /** 1 = desligado (< 5), 2 = normal (5+), 3 = verde (7 = todas) */
  visualState = 0;

  setStatus(bits: number, state: number): void { this.bits = bits; this.visualState = state; }
  setDialog(d: BlessDialog): void { this.dialog = d; this.open = true; }
  close(): void { this.open = false; }
  has(value: number): boolean { return (this.bits & (1 << value)) !== 0; }
  get glow(): boolean { return (this.bits & 1) !== 0; }
  /** quantas das 7 regulares (sem Twist of Fate) */
  get count(): number { let n = 0; for (let v = 2; v <= 8; v++) if (this.has(v)) n++; return n; }
}

/** id do wire (1 << valor) -> valor 1..8 */
export function blessingValueFromId(id: number): number {
  for (let v = 1; v <= 8; v++) if (id === 1 << v) return v;
  return 0;
}

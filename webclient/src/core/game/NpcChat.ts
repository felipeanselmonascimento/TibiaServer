/**
 * Conversa com NPC. Quem MANDA na janela e' o pacote 0x1C (npc_dialog.lua do
 * datapack): ele abre, troca os botoes e fecha. A fala do NPC (0xAA, NpcFrom)
 * so' entra como linha — nunca abre a janela sozinha, senao a despedida
 * ("Good bye."), que chega ~1 s depois do clique em bye, reabria o que o bye
 * acabou de fechar. Mesma regra do mod game_npcdialog do client.
 */
export interface NpcLine { who: "npc" | "player"; name: string; text: string; at: number }
export interface NpcButton { id: number; text: string }

/** BUTTON do server/data/modules/scripts/npc/npc_dialog.lua */
export const NpcButtonId = {
  Trade: 0, TradePotion: 1, TradeEquipment: 2, Sail: 3, DepositAll: 4, Withdraw: 5,
  Balance: 6, Yes: 7, No: 8, Bye: 9, AdventurerStone: 12,
} as const;

/** silencio depois de um fechamento deliberado: a fala atrasada nao reabre a janela */
const MUTE_AFTER_CLOSE = 3000;
const MAX_LINES = 60;

export class NpcChat {
  open = false;
  /** ids dos NPCs em conversa (o 0x1C manda todos os que estao em alcance) */
  npcIds: number[] = [];
  npcName = "";
  buttons: NpcButton[] = [];
  lines: NpcLine[] = [];
  private closedAt = -Infinity;
  version = 0;

  /** 0x1C com status 0: abre (ou atualiza) a janela com os botoes do servidor */
  setWindow(data: { npcIds: number[]; buttons: NpcButton[] }, now: number): void {
    if (this.open && this.npcIds[0] !== data.npcIds[0]) this.lines = [];
    this.npcIds = data.npcIds;
    this.buttons = data.buttons;
    this.open = true;
    this.closedAt = -Infinity;
    void now;
    this.version++;
  }

  /** fim da conversa: 0x1C com status != 0, ou o jogador fechando */
  close(now: number, deliberate: boolean): void {
    if (!this.open && !deliberate) return;
    this.open = false;
    this.buttons = [];
    this.npcIds = [];
    if (deliberate) this.closedAt = now;
    this.version++;
  }

  /** a fala de NPC nos 3 s seguintes a um fechamento deliberado e' descartada */
  muted(now: number): boolean { return now - this.closedAt < MUTE_AFTER_CLOSE; }

  addNpcLine(name: string, text: string, now: number): void {
    if (this.muted(now)) return;
    this.npcName = name || this.npcName;
    this.push({ who: "npc", name, text, at: now });
  }

  addPlayerLine(name: string, text: string, now: number): void {
    this.push({ who: "player", name, text, at: now });
  }

  private push(line: NpcLine): void {
    this.lines.push(line);
    if (this.lines.length > MAX_LINES) this.lines.shift();
    this.version++;
  }

  reset(): void {
    this.open = false;
    this.buttons = [];
    this.npcIds = [];
    this.lines = [];
    this.npcName = "";
    this.closedAt = -Infinity;
    this.version++;
  }
}

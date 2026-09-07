/** Uma quest do 0xF0: id, nome e se ja' foi concluida. */
export interface QuestEntry { id: number; name: string; completed: boolean }

/** Missao de uma quest (0xF1): o `id` e' o mission id global, que o tracker (0xD0) usa. */
export interface QuestMission { id: number; name: string; description: string }

/** Missao rastreada (0xD0): o servidor manda quest + missao + descricao atual. */
export interface TrackedMission { missionId: number; questId: number; questName: string; missionName: string; description: string }

/**
 * Estado do quest log e do quest tracker. Puro; o parser alimenta e a UI le.
 * `lines` guarda as missoes por quest ja' pedidas (0xF1 chega uma quest por vez).
 */
export class QuestLog {
  quests: QuestEntry[] = [];
  readonly lines = new Map<number, QuestMission[]>();
  tracked: TrackedMission[] = [];
  /** quantas missoes ainda cabem no tracker (o servidor manda no 0xD0 tipo 1) */
  remainingSlots = 0;
  /** ja' recebeu um 0xF0 nesta sessao */
  loaded = false;

  setQuests(quests: QuestEntry[]): void { this.quests = quests; this.loaded = true; }
  setLine(questId: number, missions: QuestMission[]): void { this.lines.set(questId, missions); }
  setTracked(remaining: number, missions: TrackedMission[]): void { this.remainingSlots = remaining; this.tracked = missions; }

  /** 0xD0 tipo 0: atualiza uma missao rastreada no lugar (ou acrescenta se nao existia) */
  updateTracked(m: TrackedMission): void {
    const i = this.tracked.findIndex((t) => t.missionId === m.missionId && t.questId === m.questId);
    if (i >= 0) this.tracked[i] = m; else this.tracked.push(m);
  }

  isTracked(missionId: number): boolean { return this.tracked.some((t) => t.missionId === missionId); }
  trackedIds(): number[] { return this.tracked.map((t) => t.missionId); }
}

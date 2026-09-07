/** [id, name, description, grade] — achievements.json (staticdata.dat campo 2) */
export type RawAchievement = [number, string, string, number];

export interface AchievementDef { id: number; name: string; description: string; grade: number }

/** Catalogo de achievements: o 0xDA so' manda nome/descricao dos secretos; o resto vem daqui. */
export class AchievementIndex {
  private readonly byId = new Map<number, AchievementDef>();
  constructor(raw: RawAchievement[] = []) {
    for (const [id, name, description, grade] of raw) this.byId.set(id, { id, name, description, grade });
  }
  get(id: number): AchievementDef | undefined { return this.byId.get(id); }
  get size(): number { return this.byId.size; }
}

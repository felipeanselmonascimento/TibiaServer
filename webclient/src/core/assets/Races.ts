import type { Outfit } from "../game/Outfit";
import { EMPTY_OUTFIT } from "../game/Outfit";

/** [raceId, name, lookType, head, body, legs, feet, addons, lookItem, boss(0/1)] — races.json do build_assets.py */
export type RawRace = [number, string, number, number, number, number, number, number, number, number];

export interface Race { id: number; name: string; outfit: Outfit; boss: boolean }

/** Raca (monstro/boss) do staticdata.dat: nome e outfit por race id — prey, bestiary, task board. */
export class RaceIndex {
  private readonly byId = new Map<number, Race>();

  constructor(raw: RawRace[] = []) {
    for (const [id, name, lookType, head, body, legs, feet, addons, lookItem, boss] of raw) {
      const outfit: Outfit = { ...EMPTY_OUTFIT, lookType: lookItem ? 0 : lookType, lookTypeEx: lookItem, head, body, legs, feet, addons };
      this.byId.set(id, { id, name, outfit, boss: boss === 1 });
    }
  }

  get(id: number): Race | undefined { return this.byId.get(id); }
  nameOf(id: number): string { return this.byId.get(id)?.name ?? `#${id}`; }
  get size(): number { return this.byId.size; }
  *all(): IterableIterator<Race> { yield* this.byId.values(); }
}

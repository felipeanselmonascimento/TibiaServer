import { SHEET_SIZE, SPRITE_SIZES, type RawSheet, type SpriteRef } from "./AssetTypes";
import type { ThingTypes } from "./ThingTypes";
import { ThingCategory } from "./ThingTypes";

/** Resolve sprite id -> folha/retangulo (o layout e' o do OTClient: colunas de 384/w). */
export class SheetIndex {
  private readonly sheets: RawSheet[];

  constructor(sheets: RawSheet[]) {
    this.sheets = [...sheets].sort((a, b) => a[0] - b[0]);
  }

  find(spriteId: number): RawSheet | undefined {
    let lo = 0;
    let hi = this.sheets.length - 1;
    while (lo <= hi) {
      const mid = (lo + hi) >> 1;
      const s = this.sheets[mid]!;
      if (spriteId < s[0]) hi = mid - 1;
      else if (spriteId > s[1]) lo = mid + 1;
      else return s;
    }
    return undefined;
  }

  resolve(spriteId: number): SpriteRef | undefined {
    const sheet = this.find(spriteId);
    if (!sheet) return undefined;
    const [w, h] = SPRITE_SIZES[sheet[2]] ?? [32, 32];
    const columns = SHEET_SIZE / w;
    const offset = spriteId - sheet[0];
    return { file: sheet[3], x: (offset % columns) * w, y: Math.floor(offset / columns) * h, w, h };
  }

  /** preenche width/height (em tiles) de cada tipo pela folha do 1o sprite, como o OTClient */
  applySizes(types: ThingTypes): void {
    for (const category of [ThingCategory.Item, ThingCategory.Creature, ThingCategory.Effect, ThingCategory.Missile] as const) {
      for (const t of types.all(category)) {
        for (const g of t.groups) {
          const first = g.spriteIds[0];
          if (!first) continue;
          const sheet = this.find(first);
          if (!sheet) continue;
          const [w, h] = SPRITE_SIZES[sheet[2]] ?? [32, 32];
          t.width = w / 32;
          t.height = h / 32;
        }
      }
    }
  }
}

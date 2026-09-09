import type { SheetIndex } from "@/core/assets/SheetIndex";
import type { FrameGroup, ThingType } from "@/core/assets/ThingTypes";

/**
 * Auras (Customize Character) no client web.
 *
 * A tabela espelha `client/mods/game_attachedeffects/auras.lua`, que e' GERADO pelo
 * tools/auras/add_aura.py: o id 1..8 do outfit (`lookAura`) aponta para uma aparencia
 * de CRIATURA em 3001..3008, e cada uma tem o seu deslocamento. Todas sao `onTop` la',
 * ou seja: a aura vai na FRENTE do personagem.
 *
 * O sinal segue o desenhador do client (`AttachedEffect::draw`: `point = dest - offset`),
 * entao offset (-7,-5) empurra a arte 7 para a direita e 5 para baixo.
 */
export interface AuraArt { thing: number; dx: number; dy: number }

const AURA_ART: Record<number, AuraArt> = {
  1: { thing: 3001, dx: -7, dy: -5 },
  2: { thing: 3002, dx: -7, dy: -5 },
  3: { thing: 3003, dx: -5, dy: -5 },
  4: { thing: 3004, dx: -5, dy: -5 },
  5: { thing: 3005, dx: 0, dy: 0 },
  6: { thing: 3006, dx: -24, dy: -21 },
  7: { thing: 3007, dx: -40, dy: -40 },
  8: { thing: 3008, dx: -31, dy: -30 },
};

/** aura nova instalada depois desta tabela: o add_aura.py sempre usa 3000 + id */
export function auraArt(id: number): AuraArt {
  return AURA_ART[id] ?? { thing: 3000 + id, dx: 0, dy: 0 };
}

/**
 * Teto de folhas de sprite que uma aura pode tocar. NAO e' capricho: as auras grandes
 * tem centenas de quadros espalhados em dezenas de folhas de 384x384 —
 *
 *   Frost Shards  116 quadros em 52 folhas -> ~29 MB de bitmap decodificado
 *   Arcane Bloom  196 quadros em 88 folhas -> ~50 MB
 *
 * e a animacao passa por TODAS em poucos segundos. No desktop isso e' um arquivo local;
 * no browser sao dezenas de PNG decodificados e mantidos vivos ao mesmo tempo, o que
 * travava o client no celular. Com o teto em 12 folhas (~6,8 MB) seis das oito auras
 * animam INTEIRAS; as duas maiores rodam um ciclo de 27 quadros.
 */
export const AURA_MAX_SHEETS = 12;

const capCache = new WeakMap<FrameGroup, number>();

/** quantos quadros da aura cabem no teto de folhas (>= 1); memorizado por grupo */
export function auraPhaseCap(type: ThingType, g: FrameGroup, sheets: SheetIndex): number {
  const hit = capCache.get(g);
  if (hit !== undefined) return hit;
  const files = new Set<string>();
  let phases = 0;
  for (let p = 0; p < g.phases; p++) {
    for (let x = 0; x < g.patternWidth; x++) {
      const ref = sheets.resolve(type.spriteId(g, 0, x, 0, 0, p));
      if (ref) files.add(ref.file);
    }
    if (files.size > AURA_MAX_SHEETS) break;
    phases = p + 1;
  }
  const cap = Math.max(1, phases);
  capCache.set(g, cap);
  return cap;
}

import type { RawAuraAtlas } from "@/core/assets/AssetTypes";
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
 * Teto de folhas de sprite do PLANO B — quando o `index.json` nao traz o atlas da aura
 * (assets gerados antes do tools/webclient/aura_atlas.py).
 *
 * As auras grandes tem centenas de quadros espalhados em dezenas de folhas de 384x384:
 * Frost Shards 116 quadros em 50 folhas (~30 MB decodificados), Arcane Bloom 196 em 78
 * (~51 MB), e a animacao passa por TODAS em segundos. Sem o atlas, o jeito e' cortar a
 * animacao — seis das oito rodam inteiras, as duas maiores rodam 27 quadros.
 *
 * COM atlas nao ha teto: a animacao inteira da Arcane Bloom cabe em 2 MB.
 */
export const AURA_MAX_SHEETS = 12;

export interface AuraPlan {
  /** quantos quadros o ciclo tem (todos, se ha atlas) */
  cap: number;
  /** duracao (ms) de cada quadro do ciclo */
  durations: number[];
  /** soma das duracoes — o ciclo inteiro */
  total: number;
  /** atlas recortado da aura, quando os assets o trazem */
  atlas: RawAuraAtlas | undefined;
  /** plano B: todo sprite id do ciclo, nas 4 direcoes, para pre-carregar as folhas */
  spriteIds: number[];
}

const planCache = new WeakMap<FrameGroup, AuraPlan>();

/**
 * Plano de desenho da aura: quadros do ciclo, as duracoes DELES e ou o atlas ou a lista
 * de sprites a pre-carregar. Memorizado por grupo.
 */
export function auraPlan(type: ThingType, g: FrameGroup, sheets: SheetIndex, atlas?: RawAuraAtlas): AuraPlan {
  const hit = planCache.get(g);
  if (hit !== undefined) return hit;
  let cap = g.phases;
  const ids: number[] = [];
  if (!atlas) {
    // sem atlas, o ciclo para na folha que estourar o teto
    const files = new Set<string>();
    let phases = 0;
    for (let p = 0; p < g.phases; p++) {
      const frame: number[] = [];
      for (let x = 0; x < g.patternWidth; x++) {
        const id = type.spriteId(g, 0, x, 0, 0, p);
        const ref = sheets.resolve(id);
        if (ref) files.add(ref.file);
        frame.push(id);
      }
      if (files.size > AURA_MAX_SHEETS) break;
      ids.push(...frame);
      phases = p + 1;
    }
    cap = Math.max(1, phases);
  }
  // As duracoes sao as dos quadros do ciclo: cortar a animacao e' uma coisa,
  // embaralhar a ordem e' outra. O `% cap` sobre a fase da animacao INTEIRA (o que se
  // fazia antes) pulava quadro e repetia a pausa longa fora de lugar.
  const durations: number[] = [];
  for (let p = 0; p < cap; p++) durations.push(Math.max(1, g.durations[p]?.[0] ?? 75));
  const plan: AuraPlan = { cap, durations, total: durations.reduce((a, b) => a + b, 0), atlas, spriteIds: ids };
  planCache.set(g, plan);
  return plan;
}

/** quadro da vez pelas duracoes do proprio grupo */
export function auraPhase(plan: AuraPlan, now: number): number {
  if (plan.cap <= 1) return 0;
  let t = now % plan.total;
  for (let i = 0; i < plan.cap; i++) {
    t -= plan.durations[i]!;
    if (t < 0) return i;
  }
  return 0;
}

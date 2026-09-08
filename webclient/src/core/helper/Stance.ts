import { Direction, type DirectionValue, type Position } from "@/core/game/Position";
import type { AvoidMode } from "./CostMap";

/**
 * Postura: como o personagem se comporta com o bicho na frente (a aba Targeting do
 * ElfBot NG, lida do binario — tools/elfbot_re/ELFBOT_NG_TARGETING.md).
 *
 *  chase     melee: o chase do jogo cola no alvo, o Helper bate; so' sai do tile se ele for ruim (campo, wave)
 *  distance  manter N SQMs: vai ate' o alvo e para a N SQMs dele; recua de quem chega mais perto
 *            que isso sem sair do alcance, pelo tile mais barato (ElfBot "Dist N")
 */
export type StanceMode = "chase" | "distance";
export interface StanceSetting {
  mode: StanceMode;
  /** SQMs a manter no modo "distance" (1..6) */
  distance: number;
  /** vida (%) abaixo da qual ele larga o alvo e se afasta; 0 = nunca */
  fleeBelow: number;
  /** o que esse monstro solta: marca as linhas na frente dele como perigo */
  avoid: AvoidMode;
  /** 0..5: peso do campo de perigo em volta do monstro (0 = ignora) */
  danger: number;
}
/** regra por monstro (Count + faixa de HP, como no ElfBot: uma linha por situacao) */
export interface StanceRule extends StanceSetting {
  name: string;
  /** a regra vale quando ha' pelo menos N desse monstro na tela (1 = sempre) */
  minCount: number;
  /** faixa de vida (%) do ALVO em que a regra vale (0..100) */
  hpMin: number;
  hpMax: number;
  /** prioridade no auto target: maior ganha; 0 = normal */
  priority: number;
  enabled: boolean;
}

export const STANCE_MODES: Array<{ value: StanceMode; label: string }> = [
  { value: "chase", label: "Melee (persegue)" },
  { value: "distance", label: "Manter distancia" },
];
export const AVOID_MODES: Array<{ value: AvoidMode; label: string }> = [
  { value: "none", label: "area: nenhuma" },
  { value: "wave", label: "area: wave (cone)" },
  { value: "beam", label: "area: beam (linha)" },
];

const DIRS: Array<[number, number, DirectionValue]> = [
  [0, -1, Direction.North], [1, 0, Direction.East], [0, 1, Direction.South], [-1, 0, Direction.West],
  [1, -1, Direction.NorthEast], [1, 1, Direction.SouthEast], [-1, 1, Direction.SouthWest], [-1, -1, Direction.NorthWest],
];
export const chebyshev = (a: Position, b: Position): number => Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y));
const at = (p: Position, dx: number, dy: number): Position => ({ x: p.x + dx, y: p.y + dy, z: p.z });
/** custo que entra na nota de um passo (Infinity = nao pisa) */
const costPenalty = (c: number): number => (Number.isFinite(c) ? Math.min(c, 900) / 10 : Infinity);
/** um tile "ruim" o bastante para valer sair dele mesmo sem bicho (campo, wave) */
const BAD_TILE = 30;

export interface StepContext {
  me: Position;
  /** monstros vivos a vista (posicoes) */
  monsters: Position[];
  target: Position | null;
  setting: StanceSetting;
  /** custo do tile pelo CostMap (Infinity = nao da' para pisar) */
  cost: (pos: Position) => number;
  /** custo do tile atual */
  costHere: number;
}

/** regra que vale para um monstro agora: a mais especifica (maior minCount, faixa de HP mais estreita), senao o padrao */
export function stanceFor(name: string, hpPercent: number, countOnScreen: number, rules: StanceRule[], fallback: StanceSetting): StanceSetting & { priority: number } {
  const n = name.trim().toLowerCase();
  let best: StanceRule | null = null;
  for (const r of rules) {
    if (!r.enabled || r.name.trim().toLowerCase() !== n) continue;
    if (countOnScreen < r.minCount) continue;
    const lo = Math.min(r.hpMin, r.hpMax), hi = Math.max(r.hpMin, r.hpMax);
    if (hpPercent < lo || hpPercent > hi) continue;
    if (!best || r.minCount > best.minCount || (r.minCount === best.minCount && (hi - lo) < Math.abs(best.hpMax - best.hpMin))) best = r;
  }
  return best
    ? { mode: best.mode, distance: best.distance, fleeBelow: best.fleeBelow, avoid: best.avoid, danger: best.danger, priority: best.priority }
    : { ...fallback, priority: 0 };
}

/** melhor vizinho por uma nota (maior = melhor); null se nenhum bate a nota atual */
function bestNeighbour(ctx: StepContext, score: (pos: Position) => number, current: number): DirectionValue | null {
  let best: DirectionValue | null = null, bestScore = current;
  for (const [dx, dy, dir] of DIRS) {
    const pos = at(ctx.me, dx, dy);
    const c = ctx.cost(pos);
    if (!Number.isFinite(c)) continue;
    let sc = score(pos) - costPenalty(c);
    if (dx !== 0 && dy !== 0) sc -= 1.5; // diagonal custa o dobro no jogo
    if (sc > bestScore) { best = dir; bestScore = sc; }
  }
  return best;
}

/** sair de um tile ruim (campo, wave) para o vizinho mais barato, se houver um BEM melhor (diferenca >= BAD_TILE) */
function leaveBadTile(ctx: StepContext): DirectionValue | null {
  if (ctx.costHere < BAD_TILE) return null;
  return bestNeighbour(ctx, () => 0, -costPenalty(ctx.costHere) + BAD_TILE / 10);
}

/**
 * Aproximar ate' o alcance: alvo mais longe que `keep`, da' o passo que mais encurta a distancia
 * sem entrar no raio dele nem no de outro monstro, descontando o custo do tile. null = ja' esta'
 * a `keep` ou menos (ou nada melhora).
 */
export function approachStep(ctx: StepContext, keep: number): DirectionValue | null {
  if (!ctx.target) return null;
  const t = ctx.target;
  if (chebyshev(ctx.me, t) <= keep) return null;
  const score = (pos: Position): number => {
    const dt = chebyshev(pos, t);
    if (dt < keep) return -1000; // nao entra no raio do alvo
    let sc = -dt * 10;
    for (const m of ctx.monsters) { const dm = chebyshev(pos, m); if (dm < keep) sc -= (keep - dm) * 8; }
    return sc;
  };
  return bestNeighbour(ctx, score, score(ctx.me) - costPenalty(ctx.costHere));
}

/**
 * Kiting com o mapa de custos: com algum monstro mais perto que `keep`, escolhe o passo que
 * mais afasta os monstros proximos (distancia minima, depois quantos ficam colados, depois a
 * soma), preferindo nao sair do alcance do alvo e descontando o custo do tile (campo, wave,
 * perigo). Sem bicho colado: sai do tile se ele for ruim, senao vai ate' o alvo ficar a `keep`
 * SQMs (ele nao espera o bicho vir). null = fica.
 */
export function keepDistanceStep(ctx: StepContext, keep: number): DirectionValue | null {
  const close = ctx.monsters.filter((m) => chebyshev(ctx.me, m) < keep);
  if (close.length === 0) return leaveBadTile(ctx) ?? approachStep(ctx, keep);
  const score = (pos: Position): number => {
    let worst = 99, adjacent = 0, sum = 0;
    for (const m of close) {
      const d = chebyshev(pos, m);
      worst = Math.min(worst, d);
      if (d <= 1) adjacent++;
      sum += d;
    }
    let sc = worst * 10 - adjacent * 3 + sum * 0.1;
    if (ctx.target) {
      const d = chebyshev(pos, ctx.target);
      if (d > keep) sc -= (d - keep) * 6; // saiu do alcance: pesa, mas nao proibe
    }
    return sc;
  };
  return bestNeighbour(ctx, score, score(ctx.me) - costPenalty(ctx.costHere));
}

/** o passo da postura (null = nao anda); melee so' sai de tile ruim */
export function chooseStep(ctx: StepContext): DirectionValue | null {
  return ctx.setting.mode === "distance" ? keepDistanceStep(ctx, ctx.setting.distance) : leaveBadTile(ctx);
}

/** fuga: passo que mais afasta de todos os monstros a vista (usado com fleeBelow) */
export function fleeStep(ctx: StepContext): DirectionValue | null {
  return keepDistanceStep({ ...ctx, target: null }, 7);
}

/** compat: a assinatura antiga (sem mapa de custos) — usada nos testes e onde nao ha' mapa */
export function chooseKiteStep(me: Position, monsters: Position[], target: Position | null, keep: number, canStep: (pos: Position) => boolean): DirectionValue | null {
  const ctx: StepContext = { me, monsters, target, setting: { mode: "distance", distance: keep, fleeBelow: 0, avoid: "none", danger: 0 }, cost: (p) => (canStep(p) ? 1 : Infinity), costHere: 1 };
  return keepDistanceStep(ctx, keep);
}

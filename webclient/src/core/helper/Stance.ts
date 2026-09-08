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
  /** o piso deixa andar (ignorando criaturas) — por onde os MONSTROS chegam; sem isso deriva de `cost` */
  walkable?: (pos: Position) => boolean;
  /** direcao do passo anterior da postura (ha' menos de ~1,5 s), para o momentum; null/undefined = nenhum */
  lastDir?: DirectionValue | null;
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

/** tempo de um passo no servidor: reto = 1, diagonal = 3 (o client tambem trava 3x na diagonal) */
const STEP_STRAIGHT = 1;
const STEP_DIAGONAL = 3;
/** ate' onde o jogador olha (peso do caminho: tempo + custo dos tiles) */
const HORIZON = 9;
/** raio da area analisada em volta do jogador (tiles) */
const SEARCH_RADIUS = 8;
/** ate' onde o monstro e' seguido no mapa (alem disso = longe) */
const MONSTER_FAR = 30;
/** raio do "espaco" medido em volta de um tile (quantos tiles se alcanca dali em N passos) */
const ROOM_DEPTH = 3;
/**
 * Velocidade suposta do monstro em relacao ao jogador (0.7 = ele anda 7 tiles enquanto o jogador
 * anda 10). Quem mantem distancia costuma ser mais rapido (haste + vocacao ranged); e supor que
 * ele e' mais lento e' o que faz o personagem CORRER para o espaco aberto em vez de esperar
 * encostado na parede — com velocidade igual nenhum passo ganha folga e a busca ficaria parada.
 */
const MONSTER_SPEED = 0.7;
/**
 * Com bicho mais perto que `keep`, ficar parado paga isto: parado e' certeza de ser alcancado, entao
 * so' fica quando todo passo possivel e' bem pior (ex.: o unico tile livre encosta num monstro).
 */
const STAY_PENALTY = 8;
/** continuar na mesma direcao do passo anterior ganha isto; inverter perde (sem vai-e-volta) */
const MOMENTUM = 10;

/** grade em volta do jogador (raio SEARCH_RADIUS + 1 de borda para os vizinhos) */
const GRID_R = SEARCH_RADIUS + 1;
const GRID_W = GRID_R * 2 + 1;
const GRID_N = GRID_W * GRID_W;
/** vizinhos como deslocamento de indice na grade: [offset, dx, tempo do passo, direcao] */
const NEIGHBOURS: Array<[number, number, number, DirectionValue]> = DIRS.map(([dx, dy, dir]) => [dx + dy * GRID_W, dx, dx !== 0 && dy !== 0 ? STEP_DIAGONAL : STEP_STRAIGHT, dir]);
const NO_TIME = 0x7fff;

/** Dijkstra na grade (fila por balde, pesos inteiros): tempo (reto 1, diagonal 3) + custo dos tiles */
function search(sources: number[], passable: Uint8Array, penaltyAt: (i: number, arrival: number) => number, maxWeight: number, time: Int16Array, first: Int8Array, pathPenalty: Float32Array): void {
  time.fill(NO_TIME);
  const weight = new Int16Array(GRID_N).fill(NO_TIME);
  const buckets: number[][] = [];
  const push = (i: number, w: number, t: number, f: number, pen: number) => {
    if (w >= weight[i]!) return;
    weight[i] = w; time[i] = t; first[i] = f; pathPenalty[i] = pen;
    (buckets[w] ??= []).push(i);
  };
  for (const s of sources) push(s, 0, 0, -1, 0);
  const done = new Uint8Array(GRID_N);
  for (let w = 0; w <= maxWeight; w++) {
    const bucket = buckets[w];
    if (!bucket) continue;
    for (const i of bucket) {
      if (done[i] || weight[i] !== w) continue;
      done[i] = 1;
      const x = i % GRID_W;
      for (const [off, dx, step, dir] of NEIGHBOURS) {
        const j = i + off, nx = x + dx;
        if (nx < 0 || nx >= GRID_W || j < 0 || j >= GRID_N || !passable[j] || done[j]) continue;
        const arrival = time[i]! + step;
        const pen = penaltyAt(j, arrival);
        const nw = w + step + Math.round(pen);
        if (nw > maxWeight) continue;
        push(j, nw, arrival, first[i] === -1 ? dir : first[i]!, pathPenalty[i]! + pen);
      }
    }
  }
}

/**
 * Kiting com busca de caminho (e nao so' o vizinho): com algum monstro mais perto que `keep`,
 * olha todos os tiles alcancaveis ate' HORIZON e escolhe o destino com mais FOLGA — tempo que
 * o monstro mais proximo leva para encostar nele (caminho real, contornando parede) menos o
 * tempo que o jogador leva para chegar la' — desempatando por espaco em volta (nao entra em
 * beco nem canto), "pista" (quantos tiles dali ainda afastam do bicho: correr reto contra a
 * parede tem pista zero, e' o que faz virar antes de bater), caminho curto/barato (campo,
 * wave, perigo) e alcance do alvo. Devolve o 1o passo desse caminho. Com bicho perto, ficar
 * parado paga STAY_PENALTY: parado e' certeza de cerco. Sem bicho perto: sai do tile se ele
 * for ruim, senao vai ate' o alvo ficar a `keep` SQMs. null = fica.
 */
export function keepDistanceStep(ctx: StepContext, keep: number): DirectionValue | null {
  // REGRA DURA: bicho encostado (1 SQM) nunca fica no tile — sai sempre que houver para onde,
  // mesmo com mais monstro chegando (keep 1 e' a excecao: ali "1 SQM" e' a distancia pedida)
  const touching = keep > 1 ? ctx.monsters.filter((m) => m.z === ctx.me.z && chebyshev(ctx.me, m) <= 1).length : 0;
  const close = ctx.monsters.filter((m) => m.z === ctx.me.z && chebyshev(ctx.me, m) < keep);
  if (close.length === 0 && touching === 0) return leaveBadTile(ctx) ?? approachStep(ctx, keep);
  const cx = ctx.me.x - GRID_R, cy = ctx.me.y - GRID_R, z = ctx.me.z;
  const posOf = (i: number): Position => { const x = i % GRID_W; return { x: cx + x, y: cy + (i - x) / GRID_W, z }; };
  const indexOf = (p: Position): number => {
    const x = p.x - cx, y = p.y - cy;
    return x < 0 || y < 0 || x >= GRID_W || y >= GRID_W ? -1 : x + y * GRID_W;
  };
  const meIdx = indexOf(ctx.me);
  const monsters = ctx.monsters.filter((m) => m.z === z);
  const monsterIdx = monsters.map(indexOf).filter((i) => i >= 0);
  const monsterSet = new Set(monsterIdx);
  // o jogador pisa onde o custo e' finito (sem criatura); o monstro pisa onde o piso deixa,
  // inclusive onde ha' criatura (eles se empurram) e no tile do jogador (que vai sair dali)
  const mine = new Uint8Array(GRID_N), theirs = new Uint8Array(GRID_N), penalty = new Float32Array(GRID_N);
  for (let i = 0; i < GRID_N; i++) {
    const p = posOf(i);
    const c = i === meIdx ? ctx.costHere : ctx.cost(p);
    const ok = Number.isFinite(c);
    mine[i] = ok ? 1 : 0;
    penalty[i] = ok ? costPenalty(c) : 0;
    theirs[i] = (ctx.walkable ? ctx.walkable(p) : ok || monsterSet.has(i) || i === meIdx) ? 1 : 0;
  }
  const theirTime = new Int16Array(GRID_N);
  search(monsterIdx, theirs, () => 0, MONSTER_FAR, theirTime, new Int8Array(GRID_N), new Float32Array(GRID_N));
  // tempo ate' o monstro mais perto ENCOSTAR no tile (chegar a 1 SQM dele, que e' onde ele bate)
  const threat = new Int16Array(GRID_N);
  for (let i = 0; i < GRID_N; i++) {
    let t = theirTime[i]!;
    const x = i % GRID_W;
    for (const [off, dx] of NEIGHBOURS) {
      const j = i + off, nx = x + dx;
      if (nx < 0 || nx >= GRID_W || j < 0 || j >= GRID_N) continue;
      const tj = theirTime[j]!;
      if (tj < t) t = tj;
    }
    threat[i] = t === NO_TIME ? MONSTER_FAR : t;
  }
  const threatHere = threat[meIdx]!;
  // caminho do jogador: alem do custo do tile, paga por passar onde a folga fica PIOR do que a de
  // agora (senao um destino longe e bom e' alcancado por um caminho que raspa no monstro). A referencia
  // e' a folga atual, limitada a 1: ja' colado, tudo e' ruim e ficar parado nao pode virar a opcao boa
  const safeMargin = Math.min(threatHere - MONSTER_SPEED, 1);
  // espaco em volta de um tile: quantos se alcanca dali em ROOM_DEPTH passos (beco/canto = pouco) e,
  // desses, quantos ainda afastam do bicho mais do que onde o jogador esta' agora (a pista)
  const stamp = new Int32Array(GRID_N);
  let stampId = 0;
  const roomAround = (start: number): { room: number; runway: number } => {
    stampId++;
    stamp[start] = stampId;
    let frontier = [start], room = 0, runway = 0;
    for (let d = 0; d < ROOM_DEPTH && frontier.length; d++) {
      const next: number[] = [];
      for (const i of frontier) {
        const x = i % GRID_W;
        for (const [off, dx] of NEIGHBOURS) {
          const j = i + off, nx = x + dx;
          if (nx < 0 || nx >= GRID_W || j < 0 || j >= GRID_N || stamp[j] === stampId || !mine[j]) continue;
          stamp[j] = stampId;
          next.push(j);
          room++;
          if (threat[j]! > threatHere) runway++;
        }
      }
      frontier = next;
    }
    return { room, runway };
  };
  // nota estatica de um destino alcancado em `t` de tempo com `pen` de custo acumulado
  const staticScore = (i: number, t: number, pen: number): number => {
    const p = posOf(i);
    // folga: quanto o monstro ainda esta' longe quando o jogador chega la' (parado, ele anda 1)
    const margin = threat[i]! - MONSTER_SPEED * Math.max(t, 1);
    let sc = Math.min(margin, keep) * 10;
    const { room, runway } = roomAround(i);
    sc += room + runway;
    let adjacent = 0;
    for (const m of monsters) if (chebyshev(p, m) <= 1) adjacent++;
    sc -= adjacent * 3;
    sc -= t + pen;
    if (ctx.target) {
      const d = chebyshev(p, ctx.target);
      if (d > keep) sc -= (d - keep) * 6; // saiu do alcance: pesa, mas nao proibe
    }
    return sc;
  };
  const dangerAt = (i: number, arrival: number): number => penalty[i]! + Math.max(0, safeMargin - (threat[i]! - MONSTER_SPEED * arrival)) * 4;
  // melhor nota estatica POR 1o PASSO: uma busca a partir de cada vizinho livre (senao a diagonal,
  // que custa 3, nunca aparece como 1o passo — todo destino chega mais barato por reto+reto — e
  // e' justamente ela que solta do bicho colado). -1 = ficar. O rollout entra por cima, por direcao.
  const bestByDir = new Map<number, number>();
  let anyFreeStep = false; // algum 1o passo que nao encosta em monstro
  const myTime = new Int16Array(GRID_N), myFirst = new Int8Array(GRID_N), myPenalty = new Float32Array(GRID_N);
  for (const [off, dx, step, dir] of NEIGHBOURS) {
    const n = meIdx + off, nx = (meIdx % GRID_W) + dx;
    if (nx < 0 || nx >= GRID_W || n < 0 || n >= GRID_N || !mine[n]) continue;
    const pen0 = dangerAt(n, step);
    search([n], mine, (i, arrival) => dangerAt(i, arrival + step), HORIZON - step - Math.round(pen0), myTime, myFirst, myPenalty);
    // o 1o passo que ainda deixa bicho encostado e' o ultimo recurso (20 por monstro)
    let touchPen = 0;
    const np = posOf(n);
    for (const m of monsters) if (chebyshev(np, m) <= 1) touchPen += 20;
    if (touchPen === 0) anyFreeStep = true;
    // momentum: seguir na direcao do passo anterior vale, inverter custa (senao ele treme no lugar)
    if (ctx.lastDir !== undefined && ctx.lastDir !== null) {
      const last = DIRS.find((d) => d[2] === ctx.lastDir)!;
      const dy = (off - dx) / GRID_W;
      if (dir === ctx.lastDir) touchPen -= MOMENTUM;
      else if (last[0] === -dx && last[1] === -dy) touchPen += MOMENTUM;
    }
    let best = -Infinity;
    for (let i = 0; i < GRID_N; i++) {
      const t = myTime[i]!;
      if (t === NO_TIME || i === meIdx) continue;
      const sc = staticScore(i, t + step, myPenalty[i]! + pen0) - touchPen;
      if (sc > best) best = sc;
    }
    bestByDir.set(dir, best);
  }
  // ficar so' entra na disputa sem bicho encostado E quando todo passo possivel encosta em alguem:
  // com bicho mais perto que `keep`, parado e' certeza de cerco — o Helper anda
  if (touching === 0 && !anyFreeStep) bestByDir.set(-1, staticScore(meIdx, 0, 0) - STAY_PENALTY - costPenalty(ctx.costHere));
  if (bestByDir.size === 0) return null;
  let bestDir = -1, bestScore = -Infinity;
  for (const [d, sc] of bestByDir) if (sc > bestScore) { bestScore = sc; bestDir = d; }
  return bestDir < 0 ? null : (bestDir as DirectionValue);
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
export function chooseKiteStep(me: Position, monsters: Position[], target: Position | null, keep: number, canStep: (pos: Position) => boolean, lastDir: DirectionValue | null = null): DirectionValue | null {
  const occupied = new Set(monsters.map((m) => `${m.x},${m.y}`));
  const cost = (p: Position) => (canStep(p) && !occupied.has(`${p.x},${p.y}`) ? 1 : Infinity);
  const ctx: StepContext = { me, monsters, target, setting: { mode: "distance", distance: keep, fleeBelow: 0, avoid: "none", danger: 0 }, cost, costHere: 1, walkable: (p) => canStep(p), lastDir };
  return keepDistanceStep(ctx, keep);
}

import type { GameMap } from "./GameMap";
import { DIRECTION_DELTA, Direction, positionKey, type DirectionValue, type Position } from "./Position";
import type { Tile } from "./Tile";

/** corta um caminho no primeiro tile que o client ainda nao viu (o servidor nao anda no escuro) */
export function knownPrefix(map: GameMap, from: Position, path: DirectionValue[]): DirectionValue[] {
  const out: DirectionValue[] = [];
  let p = from;
  for (const d of path) {
    const [dx, dy] = DIRECTION_DELTA[d];
    p = { x: p.x + dx, y: p.y + dy, z: p.z };
    if (map.getTile(p) === undefined) break;
    out.push(d);
  }
  return out;
}

/** tile andavel para o click-to-walk (Tile::isWalkable do OTClient) */
export function isWalkable(tile: Tile | undefined, ignoreCreatures = false): boolean {
  if (!tile || !tile.ground) return false;
  for (const t of tile.things) {
    if (t.isItem) { if (t.type.isNotWalkable) return false; }
    else if (!ignoreCreatures && !t.passable) return false;
  }
  return true;
}

/** wild growth: andavel no .dat, mas o servidor barra (ITEM_WILD_GROWTH do gamelib) */
const ITEM_WILD_GROWTH = 2130;

/**
 * Resultado de um passo manual, espelho do walking.lua do .exe:
 * - `walkable`: tile conhecido e livre — o client preve (prewalk) e manda;
 * - `server`: tile vazio (void) ou mudanca de andar por elevacao — manda sem prever e o
 *   servidor decide;
 * - `blocked`: parede, criatura nao passavel ou tile desconhecido — NEM manda; o client
 *   mesmo diz "Sorry, not possible." (mandar rendia o "There is not enough room." do Canary).
 */
export type StepKind = "walkable" | "server" | "blocked";

export function classifyStep(map: GameMap, from: Position, to: Position): StepKind {
  const tile = map.getTile(to);
  if (tile && isWalkable(tile) && !tile.things.some((t) => t.isItem && t.type.id === ITEM_WILD_GROWTH)) return "walkable";
  // subir por pilha de 3+ itens com elevacao (parcels) quando o tile de cima e' livre
  const here = map.getTile(from);
  if (here && here.elevation >= 3 && to.z > 0 && isWalkable(map.getTile({ x: to.x, y: to.y, z: to.z - 1 }))) return "server";
  // descer para um tile de baixo que tem elevacao 3+
  const below = map.getTile({ x: to.x, y: to.y, z: to.z + 1 });
  if (below && below.elevation >= 3) return "server";
  if (tile && tile.isEmpty) return "server";
  return "blocked";
}

export interface PathOptions {
  /** tile que o client ainda nao viu conta como andavel (custo 2): e' como um bot anda para longe
   *  sem ter o mapa inteiro — manda o trecho conhecido e recalcula conforme a tela revela */
  optimistic?: boolean;
}

/**
 * A* nos tiles conhecidos do andar. Diagonal custa 3x (o servidor tambem atrasa o
 * passo diagonal). Devolve as direcoes ate' `to` ou null se nao ha' caminho.
 */
export function findPath(map: GameMap, from: Position, to: Position, maxSteps = 128, opts: PathOptions = {}): DirectionValue[] | null {
  if (from.z !== to.z) return null;
  if (from.x === to.x && from.y === to.y) return [];
  const optimistic = opts.optimistic === true;
  const known = (p: Position) => map.getTile(p) !== undefined;
  if (known(to) ? !isWalkable(map.getTile(to), true) : !optimistic) return null; // destino com criatura: o servidor para ao lado
  const dirs: DirectionValue[] = [Direction.North, Direction.East, Direction.South, Direction.West, Direction.NorthEast, Direction.SouthEast, Direction.SouthWest, Direction.NorthWest];
  const start = positionKey(from);
  const goal = positionKey(to);
  const gScore = new Map<number, number>([[start, 0]]);
  const cameFrom = new Map<number, [number, DirectionValue]>();
  const open: Array<{ key: number; pos: Position; f: number }> = [{ key: start, pos: from, f: heuristic(from, to) }];
  const closed = new Set<number>();
  const limit = Math.max(Math.abs(to.x - from.x), Math.abs(to.y - from.y)) + 8;
  while (open.length) {
    let bi = 0;
    for (let i = 1; i < open.length; i++) if (open[i]!.f < open[bi]!.f) bi = i;
    const cur = open.splice(bi, 1)[0]!;
    if (cur.key === goal) {
      const path: DirectionValue[] = [];
      let k = goal;
      while (k !== start) { const [prev, d] = cameFrom.get(k)!; path.push(d); k = prev; }
      path.reverse();
      return path.length > maxSteps ? null : path;
    }
    closed.add(cur.key);
    const g = gScore.get(cur.key)!;
    for (const d of dirs) {
      const [dx, dy] = DIRECTION_DELTA[d];
      const np = { x: cur.pos.x + dx, y: cur.pos.y + dy, z: from.z };
      if (Math.abs(np.x - from.x) > limit || Math.abs(np.y - from.y) > limit) continue;
      const nk = positionKey(np);
      if (closed.has(nk)) continue;
      const isGoal = nk === goal;
      const tile = map.getTile(np);
      let step = d >= Direction.NorthEast ? 3 : 1;
      if (tile === undefined) { if (!optimistic) continue; step += 1; }
      else if (!isWalkable(tile, isGoal)) continue;
      const cost = g + step;
      if (cost >= (gScore.get(nk) ?? Infinity)) continue;
      gScore.set(nk, cost);
      cameFrom.set(nk, [cur.key, d]);
      const existing = open.find((o) => o.key === nk);
      const f = cost + heuristic(np, to);
      if (existing) existing.f = f; else open.push({ key: nk, pos: np, f });
    }
  }
  return null;
}

function heuristic(a: Position, b: Position): number {
  return Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y));
}

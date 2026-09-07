import type { GameMap } from "./GameMap";
import { DIRECTION_DELTA, Direction, positionKey, type DirectionValue, type Position } from "./Position";
import type { Tile } from "./Tile";

/** tile andavel para o click-to-walk (Tile::isWalkable do OTClient) */
export function isWalkable(tile: Tile | undefined, ignoreCreatures = false): boolean {
  if (!tile || !tile.ground) return false;
  for (const t of tile.things) {
    if (t.isItem) { if (t.type.isNotWalkable) return false; }
    else if (!ignoreCreatures && !t.passable) return false;
  }
  return true;
}

/**
 * A* nos tiles conhecidos do andar. Diagonal custa 3x (o servidor tambem atrasa o
 * passo diagonal). Devolve as direcoes ate' `to` ou null se nao ha' caminho.
 */
export function findPath(map: GameMap, from: Position, to: Position, maxSteps = 128): DirectionValue[] | null {
  if (from.z !== to.z) return null;
  if (from.x === to.x && from.y === to.y) return [];
  if (!isWalkable(map.getTile(to), true)) return null; // destino com criatura: o servidor para ao lado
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
      if (!isWalkable(map.getTile(np), isGoal)) continue;
      const cost = g + (d >= Direction.NorthEast ? 3 : 1);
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

import { describe, it, expect } from "vitest";
import { GameMap } from "@/core/game/GameMap";
import { Creature, Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import { findPath, isWalkable } from "@/core/game/Pathfinder";
import { Direction } from "@/core/game/Position";

const ground = new ThingType(100, ThingCategory.Item, { g: 100 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "grass");
const wall = new ThingType(102, ThingCategory.Item, { b: 1, up: 1 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "wall");

function grid(w: number, h: number, walls: Array<[number, number]> = []): GameMap {
  const map = new GameMap();
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) map.addThing(new Item(ground), { x, y, z: 7 }, -1);
  for (const [x, y] of walls) map.addThing(new Item(wall), { x, y, z: 7 }, -1);
  return map;
}

describe("Pathfinder", () => {
  it("linha reta e diagonal", () => {
    const map = grid(5, 5);
    expect(findPath(map, { x: 0, y: 0, z: 7 }, { x: 3, y: 0, z: 7 })).toEqual([Direction.East, Direction.East, Direction.East]);
    // diagonal custa 3: 2 retos (2) ganham de 1 diagonal (3)
    const p = findPath(map, { x: 0, y: 0, z: 7 }, { x: 1, y: 1, z: 7 })!;
    expect(p.length).toBe(2);
  });

  it("contorna parede e recusa destino bloqueado/desconhecido", () => {
    const map = grid(5, 3, [[2, 0], [2, 1]]);
    const p = findPath(map, { x: 0, y: 0, z: 7 }, { x: 4, y: 0, z: 7 })!;
    expect(p).not.toBeNull();
    // passa por y=2
    let x = 0, y = 0;
    let touchedBottom = false;
    for (const d of p) {
      const delta = { [Direction.North]: [0, -1], [Direction.East]: [1, 0], [Direction.South]: [0, 1], [Direction.West]: [-1, 0], [Direction.NorthEast]: [1, -1], [Direction.SouthEast]: [1, 1], [Direction.SouthWest]: [-1, 1], [Direction.NorthWest]: [-1, -1] }[d]!;
      x += delta[0]!; y += delta[1]!;
      if (y === 2) touchedBottom = true;
      expect(isWalkable(map.getTile({ x, y, z: 7 }))).toBe(true);
    }
    expect(touchedBottom).toBe(true);
    expect(x).toBe(4); expect(y).toBe(0);
    expect(findPath(map, { x: 0, y: 0, z: 7 }, { x: 2, y: 0, z: 7 })).toBeNull();
    expect(findPath(map, { x: 0, y: 0, z: 7 }, { x: 9, y: 9, z: 7 })).toBeNull();
  });

  it("criatura nao passavel bloqueia o tile (menos o destino)", () => {
    const map = grid(3, 1);
    const c = new Creature(); c.id = 5; c.passable = false;
    map.addThing(c, { x: 1, y: 0, z: 7 }, -1);
    expect(findPath(map, { x: 0, y: 0, z: 7 }, { x: 2, y: 0, z: 7 })).toBeNull();
    expect(findPath(map, { x: 0, y: 0, z: 7 }, { x: 1, y: 0, z: 7 })).toEqual([Direction.East]);
  });
});

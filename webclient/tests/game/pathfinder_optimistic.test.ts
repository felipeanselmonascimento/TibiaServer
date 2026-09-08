import { describe, expect, it } from "vitest";
import { GameMap } from "@/core/game/GameMap";
import { findPath, knownPrefix } from "@/core/game/Pathfinder";
import { Item } from "@/core/game/Thing";
import { ThingType } from "@/core/assets/ThingTypes";

// mapa 5x5 conhecido em volta de (10,10); fora dele nada foi visto
function knownMap(): GameMap {
  const map = new GameMap();
  const ground = new ThingType(100, 0, { g: 100 }, [], "");
  for (let y = 8; y <= 12; y++) for (let x = 8; x <= 12; x++) {
    const t = map.getOrCreateTile({ x, y, z: 7 });
    t.things.push(new Item(ground));
  }
  return map;
}

describe("A* otimista (rota do Helper)", () => {
  it("sem otimismo, node fora do mapa conhecido nao tem caminho", () => {
    expect(findPath(knownMap(), { x: 10, y: 10, z: 7 }, { x: 30, y: 10, z: 7 })).toBeNull();
  });
  it("otimista: acha caminho pelo desconhecido e o prefixo conhecido para na borda vista", () => {
    const map = knownMap();
    const from = { x: 10, y: 10, z: 7 };
    const path = findPath(map, from, { x: 30, y: 10, z: 7 }, 128, { optimistic: true });
    expect(path).not.toBeNull();
    expect(path!.length).toBe(20);
    expect(knownPrefix(map, from, path!).length).toBe(2); // (11,10) e (12,10) sao conhecidos; (13,10) nao
  });
});

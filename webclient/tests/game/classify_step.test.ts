import { describe, it, expect } from "vitest";
import { GameMap } from "@/core/game/GameMap";
import { Creature, Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import { classifyStep } from "@/core/game/Pathfinder";

const ground = new ThingType(100, ThingCategory.Item, { g: 100 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "grass");
const wall = new ThingType(102, ThingCategory.Item, { b: 1, up: 1 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "wall");
const parcel = new ThingType(2854, ThingCategory.Item, { el: 8 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "parcel");
const wildGrowth = new ThingType(2130, ThingCategory.Item, {}, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "wild growth");

const at = (x: number, y: number, z = 7) => ({ x, y, z });

/** espelho do walking.lua do .exe: parede/criatura/desconhecido = "Sorry, not possible." sem ir ao servidor */
describe("classifyStep", () => {
  it("tile livre = prewalk; parede, criatura e desconhecido = bloqueado no client", () => {
    const map = new GameMap();
    for (let x = 0; x < 4; x++) map.addThing(new Item(ground), at(x, 0), -1);
    map.addThing(new Item(wall), at(2, 0), -1);
    const c = new Creature(); c.id = 9; c.passable = false;
    map.addThing(c, at(3, 0), -1);
    expect(classifyStep(map, at(0, 0), at(1, 0))).toBe("walkable");
    expect(classifyStep(map, at(1, 0), at(2, 0))).toBe("blocked");
    expect(classifyStep(map, at(2, 0), at(3, 0))).toBe("blocked");
    expect(classifyStep(map, at(0, 0), at(0, 1))).toBe("blocked"); // nunca visto
  });

  it("wild growth anda no .dat mas o client nao preve", () => {
    const map = new GameMap();
    map.addThing(new Item(ground), at(0, 0), -1);
    map.addThing(new Item(ground), at(1, 0), -1);
    map.addThing(new Item(wildGrowth), at(1, 0), -1);
    expect(classifyStep(map, at(0, 0), at(1, 0))).toBe("blocked");
  });

  it("void e mudanca de andar por elevacao ficam com o servidor", () => {
    const map = new GameMap();
    map.addThing(new Item(ground), at(0, 0), -1);
    map.addThing(new Item(ground), at(1, 0), -1);
    map.addThing(new Item(wall), at(1, 0), -1);
    // 3 parcels embaixo do jogador + tile de cima livre = sobe
    for (let i = 0; i < 3; i++) map.addThing(new Item(parcel), at(0, 0), -1);
    map.addThing(new Item(ground), at(1, 0, 6), -1);
    expect(classifyStep(map, at(0, 0), at(1, 0))).toBe("server");
    // descer: tile de baixo com 3 parcels
    const map2 = new GameMap();
    map2.addThing(new Item(ground), at(0, 0), -1);
    map2.addThing(new Item(ground), at(1, 0, 8), -1);
    for (let i = 0; i < 3; i++) map2.addThing(new Item(parcel), at(1, 0, 8), -1);
    expect(classifyStep(map2, at(0, 0), at(1, 0))).toBe("server");
    // tile vazio (void) conhecido
    const map3 = new GameMap();
    map3.addThing(new Item(ground), at(0, 0), -1);
    const t = map3.getOrCreateTile(at(1, 0));
    expect(t.isEmpty).toBe(true);
    expect(classifyStep(map3, at(0, 0), at(1, 0))).toBe("server");
  });
});

import { describe, it, expect } from "vitest";
import { Tile } from "@/core/game/Tile";
import { Creature, Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";

const groups = [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]] as never;
const type = (id: number, flags: Record<string, unknown>, name = "") => new ThingType(id, ThingCategory.Item, flags as never, groups, name);

const ground = type(100, { g: 100 }, "grass");
const border = type(101, { c: 1 }, "border");
const wall = type(102, { b: 1, up: 1 }, "wall");
const onTop = type(103, { t: 1 }, "cover");
const door = type(5007, { us: 1, up: 1, um: 1 }, "door");
const ladder = type(1386, { b: 1, fu: 1 }, "ladder");
const splash = type(2016, { sp: 1 }, "blood");
const rope = type(3003, { mu: 1, tk: 1 }, "rope");
const hidden = type(460, { b: 1, il: 1 }, "ignored");

const at = (things: Array<Item | Creature>) => {
  const tile = new Tile({ x: 1, y: 1, z: 7 });
  for (const t of things) tile.addThing(t, -1);
  return tile;
};

/** porte de Tile::getTop*Thing (client/src/client/tile.cpp) */
describe("alvo do clique no tile", () => {
  it("use pega o item de cima, nunca o chao nem a poca", () => {
    expect(at([new Item(ground), new Item(door)]).topUseThing?.id).toBe(5007);
    expect(at([new Item(ground), new Item(splash)]).topUseThing?.id).toBe(100);
    expect(at([new Item(ground), new Item(wall)]).topUseThing?.id).toBe(102);
    expect(at([new Item(ground)]).topUseThing?.id).toBe(100);
  });

  it("forceuse ganha do item comum em cima dele (escada com item no chao)", () => {
    const tile = at([new Item(ground), new Item(ladder), new Item(rope)]);
    expect(tile.topUseThing?.id).toBe(1386);
  });

  it("use ignora criatura; multiuso mira nela", () => {
    const c = new Creature(); c.id = 77;
    const tile = at([new Item(ground), new Item(door), c]);
    expect(tile.topUseThing?.id).toBe(5007);
    expect(tile.topMultiUseThing()?.id).toBe(77);
    // o proprio jogador so' vale se estiver sozinho
    const me = new Creature(); me.id = 42;
    const alone = at([new Item(ground), me]);
    expect(alone.topMultiUseThing(42)?.id).toBe(42);
    expect(alone.topCreature(42)?.id).toBe(42);
  });

  it("look pula item marcado como ignore look e prefere a criatura", () => {
    const c = new Creature(); c.id = 9;
    expect(at([new Item(ground), new Item(hidden)]).topLookThing?.id).toBe(100);
    expect(at([new Item(ground), new Item(door), c]).topLookThing?.id).toBe(9);
    expect(at([new Item(ground), new Item(border), new Item(onTop)]).topLookThing?.id).toBe(100);
  });
});

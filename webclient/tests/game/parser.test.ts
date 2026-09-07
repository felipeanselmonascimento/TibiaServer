import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import { Tile } from "@/core/game/Tile";
import { Creature, Item, StackPriority } from "@/core/game/Thing";

const GROUP = (sprites = 1): [number, number, number, number, number, number, number[], 0, number, number, number, number] =>
  [2, 1, 1, 1, 1, 1, Array.from({ length: sprites }, (_, i) => i + 1), 0, 0, 0, 0, 0];

/** appearances minimo: 100 = chao, 101 = borda, 102 = parede (bottom), 103 = item comum, 104 = stackable, 105 = container */
const INDEX: RawAppearanceIndex = {
  version: "t",
  objects: [
    [100, { g: 120 }, [GROUP()]],
    [101, { c: 1 }, [GROUP()]],
    [102, { b: 1, up: 1 }, [GROUP()]],
    [103, {}, [GROUP()]],
    [104, { st: 1 }, [GROUP()]],
    [105, { ct: 1 }, [GROUP()]],
    [106, { t: 1 }, [GROUP()]],
  ],
  outfits: [[128, {}, [GROUP()]]],
  effects: [[3, {}, [GROUP()]]],
  missiles: [],
};

function makeParser() {
  const map = new GameMap();
  map.awareRange = { left: 1, top: 1, right: 1, bottom: 1 }; // 3x3 para a fixture ficar pequena
  const player = new LocalPlayer();
  player.id = 0x10000001;
  const events: string[] = [];
  const parser = new GameParser({
    map, player, things: new ThingTypes(INDEX), now: () => 1000,
    events: {
      onMapDescription: () => events.push("map"),
      onTextMessage: (m, t) => events.push(`msg:${m}:${t}`),
      onUnknownOpcode: (op) => events.push(`unknown:${op}`),
      onTalk: (t) => events.push(`talk:${t.name}:${t.text}`),
    },
  });
  return { map, player, parser, events };
}

function tile(out: OutputMessage, items: number[], creature?: { id: number; name: string; known?: boolean }, skip = 0) {
  for (const id of items) {
    out.addU16(id);
    if (id === 104) out.addU8(3); // count
    if (id === 105) out.addU8(0); // container type
  }
  if (creature) {
    out.addU16(creature.known ? 0x62 : 0x61);
    if (creature.known) out.addU32(creature.id);
    else { out.addU32(0); out.addU32(creature.id); out.addU8(0); out.addString(creature.name); }
    out.addU8(100); // health
    out.addU8(2); // direction south
    out.addU16(128).addU8(1).addU8(2).addU8(3).addU8(4).addU8(0); // outfit
    out.addU16(0); // mount
    out.addU8(0).addU8(0); // light
    out.addU16(220); // speed
    out.addU8(0); // icons
    out.addU8(0).addU8(0); // skull, shield
    if (!creature.known) out.addU8(0); // emblem
    out.addU8(0); // creature type (player)
    out.addU8(1); // vocation (player)
    out.addU8(0); // icon
    out.addU8(0xff); // mark
    out.addU8(0); // inspection
    out.addU8(1); // unpass
  }
  out.addU16(0xff00 | skip);
}

describe("GameParser: mapa", () => {
  it("0x64 preenche 3x3 x 8 andares e posiciona o jogador", () => {
    const { map, player, parser, events } = makeParser();
    const out = new OutputMessage(1024);
    out.addU8(0x64).addU16(1000).addU16(1000).addU8(7);
    // andar 7: 9 tiles, o do meio com o jogador
    for (let i = 0; i < 9; i++) {
      if (i === 4) tile(out, [100, 101], { id: 0x10000001, name: "Knight 2" });
      else if (i === 8) tile(out, [100, 102, 103, 104]);
      else tile(out, [100]);
    }
    // andares 6..0 vazios: skip de 9 tiles cada (0xff08 = pula os 8 seguintes alem deste)
    for (let z = 6; z >= 0; z--) out.addU16(0xff08);
    parser.parse(out.toBytes());
    expect(events).toContain("map");
    expect(player.position).toEqual({ x: 1000, y: 1000, z: 7 });
    expect(map.centralPosition).toEqual({ x: 1000, y: 1000, z: 7 });
    const center = map.getTile({ x: 1000, y: 1000, z: 7 })!;
    expect(center.things.length).toBe(3);
    expect(center.things[2]).toBe(player);
    expect(player.name).toBe("Knight 2");
    expect(player.outfit.head).toBe(1);
    const corner = map.getTile({ x: 1001, y: 1001, z: 7 })!;
    expect(corner.things.map((t) => (t as Item).id)).toEqual([100, 102, 103, 104]);
    expect((corner.things[3] as Item).count).toBe(3);
    expect(map.getTile({ x: 999, y: 999, z: 6 })).toBeUndefined();
  });

  it("0x6D move a criatura e 0x6C remove", () => {
    const { map, player, parser } = makeParser();
    const out = new OutputMessage(1024);
    out.addU8(0x64).addU16(1000).addU16(1000).addU8(7);
    for (let i = 0; i < 9; i++) tile(out, [100], i === 4 ? { id: 0x10000001, name: "Knight 2" } : undefined);
    for (let z = 6; z >= 0; z--) out.addU16(0xff08);
    parser.parse(out.toBytes());
    player.speed = 220;
    const move = new OutputMessage(32).addU8(0x6d).addU16(1000).addU16(1000).addU8(7).addU8(1).addU16(1001).addU16(1000).addU8(7);
    parser.parse(move.toBytes());
    expect(player.position).toEqual({ x: 1001, y: 1000, z: 7 });
    expect(map.getTile({ x: 1000, y: 1000, z: 7 })!.things.length).toBe(1);
    expect(map.getTile({ x: 1001, y: 1000, z: 7 })!.things[1]).toBe(player);
    expect(player.walk).not.toBeNull();
    expect(player.walk!.duration).toBeGreaterThan(0);
    const remove = new OutputMessage(16).addU8(0x6c).addU16(1001).addU16(1000).addU8(7).addU8(1);
    parser.parse(remove.toBytes());
    expect(map.getTile({ x: 1001, y: 1000, z: 7 })!.things.length).toBe(1);
  });

  it("opcode desconhecido descarta o resto do pacote sem quebrar", () => {
    const { parser, events } = makeParser();
    const out = new OutputMessage(64).addU8(0xb4).addU8(30).addString("oi").addU8(0x99).addU8(1).addU8(2);
    parser.parse(out.toBytes());
    expect(events).toEqual(["msg:30:oi", "unknown:153"]);
  });

  it("0xAA fala com posicao", () => {
    const { parser, events } = makeParser();
    const out = new OutputMessage(64).addU8(0xaa).addU32(5).addString("Bob").addU8(0).addU16(10).addU8(1).addU16(1).addU16(2).addU8(7).addString("hi");
    parser.parse(out.toBytes());
    expect(events).toEqual(["talk:Bob:hi"]);
  });
});

describe("Tile: ordem de empilhamento", () => {
  const things = new ThingTypes(INDEX);
  const item = (id: number) => new Item(things.get(id, 0)!);
  it("insere por prioridade quando stackPos = -1", () => {
    const t = new Tile({ x: 1, y: 1, z: 7 });
    t.addThing(item(100), -1);
    t.addThing(item(103), -1);
    t.addThing(item(101), -1);
    t.addThing(item(102), -1);
    const c = new Creature(); t.addThing(c, -1);
    t.addThing(item(106), -1);
    const other = item(103); t.addThing(other, -1);
    expect(t.things.map((x) => x.isCreature ? "C" : (x as Item).id)).toEqual([100, 101, 102, 106, "C", 103, 103]);
    expect(t.things[5]).toBe(other); // item novo entra no topo da pilha de itens comuns
    expect(c.stackPriority).toBe(StackPriority.Creature);
    expect(c.stackPos).toBe(4);
  });
});

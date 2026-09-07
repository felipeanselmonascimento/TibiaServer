import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser, type NpcTradeOffer, type VipEntry } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Hotkeys } from "@/core/game/Hotkeys";
import { Item } from "@/core/game/Thing";
import { positionKey } from "@/core/game/Position";

const things = new ThingTypes({ version: "t", objects: [[100, { g: 120, am: 129 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]]], [101, { c: 1, am: 24 }, [[2, 1, 1, 1, 1, 1, [2], 0, 0, 0, 0, 0]]]], outfits: [], effects: [], missiles: [] });

describe("parser: VIP e loja de NPC", () => {
  it("0xD2/0xD3 e 0x7A/0x7B/0x7C", () => {
    const map = new GameMap(); const player = new LocalPlayer();
    const vips: VipEntry[] = []; const states: Array<[number, number]> = [];
    let trade: NpcTradeOffer | null = null; let goods: Array<{ itemId: number; amount: number }> = []; let closed = 0;
    const parser = new GameParser({ map, player, things, now: () => 0, events: {
      onVipAdd: (e) => vips.push(e), onVipState: (id, s) => states.push([id, s]),
      onOpenNpcTrade: (t) => { trade = t; }, onPlayerGoods: (g) => { goods = g; }, onCloseNpcTrade: () => closed++,
    } });
    const m = new OutputMessage(256)
      .addU8(0xd2).addU32(7).addString("Ana").addString("amiga").addU32(3).addU8(1).addU8(1).addU8(1).addU8(2)
      .addU8(0xd3).addU32(7).addU8(0)
      .addU8(0x7a).addString("Sam").addU16(3031).addString("gold coin").addU16(2)
        .addU16(3031).addU8(1).addString("gold coin").addU32(10).addU32(0xffffffff).addU32(1)
        .addU16(3492).addU8(1).addString("sword").addU32(3500).addU32(85).addU32(25)
      .addU8(0x7b).addU16(1).addU16(3492).addU16(3)
      .addU8(0x7c);
    parser.parse(m.toBytes());
    expect(vips[0]).toMatchObject({ id: 7, name: "Ana", description: "amiga", iconId: 3, notifyLogin: true, status: 1, groups: [2] });
    expect(states).toEqual([[7, 0]]);
    expect(trade!.npcName).toBe("Sam");
    expect(trade!.items[0]).toMatchObject({ itemId: 3031, buyPrice: 0, sellPrice: 1 });
    expect(trade!.items[1]).toMatchObject({ itemId: 3492, name: "sword", weight: 3500, buyPrice: 85, sellPrice: 25 });
    expect(goods).toEqual([{ itemId: 3492, amount: 3 }]);
    expect(closed).toBe(1);
  });
});

describe("Hotkeys", () => {
  it("nomeia teclas, guarda e recarrega em JSON", () => {
    const h = new Hotkeys();
    expect(Hotkeys.keyName({ key: "F3", shiftKey: false, ctrlKey: false })).toBe("F3");
    expect(Hotkeys.keyName({ key: "F12", shiftKey: true, ctrlKey: false })).toBe("Shift+F12");
    expect(Hotkeys.keyName({ key: "F1", shiftKey: true, ctrlKey: true })).toBe("Ctrl+F1");
    expect(Hotkeys.keyName({ key: "a", shiftKey: false, ctrlKey: false })).toBeNull();
    h.set({ key: "F1", mode: "text", text: "exura", itemId: 0 });
    h.set({ key: "Shift+F2", mode: "useSelf", text: "", itemId: 266 });
    h.set({ key: "F3", mode: "text", text: "", itemId: 0 }); // vazio nao guarda
    const raw = JSON.stringify(h.toJSON());
    const h2 = new Hotkeys();
    h2.load(raw);
    expect(h2.get("F1")?.text).toBe("exura");
    expect(h2.get("Shift+F2")).toMatchObject({ mode: "useSelf", itemId: 266 });
    expect(h2.get("F3")).toBeUndefined();
    expect(h2.all().length).toBe(36);
  });
});

describe("GameMap: cor de minimapa", () => {
  it("a ultima coisa com automap manda", () => {
    const map = new GameMap();
    const pos = { x: 10, y: 10, z: 7 };
    map.addThing(new Item(things.get(100, 0)!), pos, -1);
    expect(map.minimapColors.get(positionKey(pos))).toBe(129);
    map.addThing(new Item(things.get(101, 0)!), pos, -1);
    expect(map.minimapColors.get(positionKey(pos))).toBe(24);
  });
});

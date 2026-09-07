import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeApplyImbuement, encodeClearImbuement, encodeImbuementAction } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Imbuing, formatDuration, type ImbuementWindowData } from "@/core/game/Imbuement";

const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0];
const things = new ThingTypes({ version: "t", outfits: [], effects: [], missiles: [], objects: [[3492, { uc: 2 }, [GROUP()], "sword"], [5880, {}, [GROUP()], "vampire teeth"]] });

function info(m: OutputMessage, id: number, name: string, tier: number) {
  m.addU32(id).addString(name).addString("desc").addU8(tier).addU16(1).addU32(72000).addU8(1).addU16(5880).addString("vampire teeth").addU16(25).addU32(5000);
}

describe("imbuement: 0xEB/0xEC/0xED -> 0xB2/0xD5/0xD6/0xD7", () => {
  it("parseia as 3 acoes (escolher, item com slots e catalogo, pergaminhos), o fechar e a mensagem", () => {
    const imb = new Imbuing(); const seen: ImbuementWindowData[] = []; const msgs: string[] = []; let closed = 0;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onImbuementWindow: (d) => { seen.push(d); imb.set(d); }, onCloseImbuementWindow: () => closed++, onImbuementResult: (t) => msgs.push(t),
    } });
    const m = new OutputMessage(1024);
    m.addU8(0xeb).addU8(0).addU8(1).addU16(0).addU32(0);
    // item 3492 (classificacao 2 -> tier), 2 slots: 1 ativo + 1 livre; 2 imbuements; 1 material
    m.addU8(0xeb).addU8(1).addU8(0).addU16(3492).addU8(1).addU8(2).addU8(1); info(m, 7, "Basic Vampirism", 0); m.addU32(36000).addU32(15000); m.addU8(0);
    m.addU16(2); info(m, 7, "Basic Vampirism", 0); info(m, 8, "Intricate Vampirism", 1);
    m.addU32(1).addU16(5880).addU16(100);
    m.addU8(0xeb).addU8(2).addU8(1).addU8(1).addU8(0).addU16(1); info(m, 9, "Powerful Vampirism", 2); m.addU32(0);
    m.addU8(0xed).addU8(1).addString("Applied.");
    m.addU8(0xec);
    parser.parse(m.toBytes());
    expect(seen.map((d) => d.action)).toEqual([0, 1, 2]);
    const pick = seen[1]!;
    expect(pick).toMatchObject({ itemId: 3492, tier: 1 });
    expect(pick.slots.length).toBe(2);
    expect(pick.slots[0]).toMatchObject({ duration: 36000, removeCost: 15000 }); expect(pick.slots[0]!.imbuement.name).toBe("Basic Vampirism");
    expect(pick.slots[1]).toBeNull();
    expect(pick.imbuements.map((i) => [i.name, i.tier, i.cost])).toEqual([["Basic Vampirism", 0, 5000], ["Intricate Vampirism", 1, 5000]]);
    expect(pick.imbuements[0]!.sources).toEqual([{ itemId: 5880, name: "vampire teeth", count: 25 }]);
    expect(pick.needed.get(5880)).toBe(100);
    const scroll = seen[2]!;
    expect(scroll.freeSlots).toBe(true); expect(scroll.imbuements[0]!.tier).toBe(2);
    expect(msgs).toEqual(["Applied."]); expect(closed).toBe(1);
    imb.set(pick); expect(imb.hasSources(pick.imbuements[0]!)).toBe(true);
    imb.set(scroll); expect(imb.hasSources(scroll.imbuements[0]!)).toBe(false);
    expect(formatDuration(72000)).toBe("20h"); expect(formatDuration(90)).toBe("1m");
  });

  it("pacotes do client", () => {
    expect([...encodeImbuementAction(1, { x: 0xffff, y: 5, z: 0 }, 3492, 0)]).toEqual([0xb2, 1, 0xff, 0xff, 5, 0, 0, 0xa4, 0x0d, 0]);
    expect([...encodeImbuementAction(2)]).toEqual([0xb2, 2]);
    expect([...encodeApplyImbuement(1, 7)]).toEqual([0xd5, 1, 7, 0, 0, 0]);
    expect([...encodeClearImbuement(0)]).toEqual([0xd6, 0]);
  });
});

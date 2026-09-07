import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Blessings, BLESSING_STORE_SUBACTION, blessingValueFromId } from "@/core/game/Blessings";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

describe("blessings: 0x9C status e 0x9B janela", () => {
  it("parseia o dialogo retro (7 bencaos, id = 1 << valor), perdas, skull/aol e historico; status com bits", () => {
    const b = new Blessings();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onBlessings: (bits, st) => b.setStatus(bits, st), onBlessDialog: (d) => b.setDialog(d),
    } });
    const m = new OutputMessage(512);
    m.addU8(0x9b).addU8(7);
    for (let v = 2; v <= 8; v++) m.addU16(1 << v).addU8(v <= 6 ? 1 : 0).addU8(0);
    m.addU8(1).addU8(30).addU8(40).addU8(49).addU8(40).addU8(10).addU8(10).addU8(0).addU8(0)
      .addU8(2).addU32(1700000000).addU8(0).addString("Bought The Wisdom of Solitude.").addU32(1700000100).addU8(0).addString("Died.");
    // status: bits das 5 regulares (2..6) + brilho no bit 0; estado 2 = normal
    m.addU8(0x9c).addU16((1 << 2) | (1 << 3) | (1 << 4) | (1 << 5) | (1 << 6) | 1).addU8(2);
    parser.parse(m.toBytes());
    const d = b.dialog!;
    expect(d.blessings.map((e) => e.value)).toEqual([2, 3, 4, 5, 6, 7, 8]);
    expect(d.blessings[0]).toMatchObject({ name: "The Wisdom of Solitude", count: 1 });
    expect(d.blessings[6]).toMatchObject({ name: "Blood of the Mountain", count: 0 });
    expect(d).toMatchObject({ promoted: true, promotionReduction: 30, pvpMinXpLoss: 40, pvpMaxXpLoss: 49, pveXpLoss: 40, equipPvpLoss: 10, skull: false, aol: false });
    expect(d.logs.length).toBe(2); expect(d.logs[1]!.message).toBe("Died.");
    expect(b.open).toBe(true);
    expect(b.visualState).toBe(2); expect(b.glow).toBe(true); expect(b.count).toBe(5);
    expect(b.has(2)).toBe(true); expect(b.has(8)).toBe(false);
    expect(blessingValueFromId(1 << 5)).toBe(5); expect(blessingValueFromId(3)).toBe(0);
    expect(BLESSING_STORE_SUBACTION[7]).toBe(10); // Heart of the Mountain = BLESSING_HEART (10); Blood = 9
  });
});

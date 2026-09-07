import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeBestiaryOverview, encodeBestiarySearch, encodeBestiaryTracker, encodeBuyCharmRune } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Bestiary, charmName, type BestiaryMonster } from "@/core/game/Bestiary";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

/** double do Tibia: u8 precisao + u32 (v*10^p + INT_MAX) */
function addDouble(m: OutputMessage, v: number, precision = 3) { m.addU8(precision).addU32(Math.round(v * 10 ** precision) + 0x7fffffff); }

describe("bestiario: 0xD5/0xD6/0xD7/0xD8/0xB9/0xD9 -> 0xE1..0xE4/0x2A", () => {
  it("parseia classes, visao geral, ficha (estagio 4), charms e tracker", () => {
    const b = new Bestiary();
    let monster: BestiaryMonster | null = null;
    const changed: number[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onBestiaryClasses: (c) => b.setClasses(c), onBestiaryOverview: (n, e, p) => b.setOverview(n, e, p),
      onBestiaryMonster: (m) => { monster = m; b.setMonster(m); }, onBestiaryCharms: (c, ch, s, f) => b.setCharms(c, ch, s, f),
      onBestiaryTracker: (boss, l) => b.setTracker(boss, l), onBestiaryEntryChanged: (r) => changed.push(r),
    } });
    const m = new OutputMessage(1024);
    m.addU8(0xd5).addU16(2).addString("Amphibic").addU16(10).addU16(3).addString("Vermin").addU16(20).addU16(20);
    m.addU8(0xd6).addString("Vermin").addU16(2).addU16(21).addU8(4).addU8(0).addU16(50).addU16(39).addU8(0).addU16(0).addU16(120);
    m.addU8(0xd7).addU16(21).addString("Vermin").addU8(4).addU16(50).addU16(120).addU32(999).addU16(5).addU16(25).addU16(250).addU8(1).addU8(0)
      .addU8(2).addU16(3492).addU8(1).addU8(0).addString("gold coin").addU8(1).addU16(0).addU8(3).addU8(0)
      .addU16(15).addU8(0).addU8(2).addU32(20).addU32(0).addU16(300).addU16(1);
    addDouble(m, 0.5);
    m.addU8(2).addU8(0).addU16(100).addU8(1).addU16(110).addU16(1).addString("Sewers.");
    m.addU8(0xd8).addU64(100000n).addU8(2).addU8(0).addU8(2).addU8(1).addU16(21).addU32(5000).addU8(7).addU8(0).addU8(0).addU8(5).addU16(1).addU32(21);
    m.addU8(0xb9).addU8(0).addU8(1).addU16(21).addU32(999).addU16(5).addU16(25).addU16(250).addU8(4);
    m.addU8(0xd9).addU16(39);
    parser.parse(m.toBytes());
    expect(b.classes.map((c) => [c.name, c.unlocked, c.count])).toEqual([["Amphibic", 3, 10], ["Vermin", 20, 20]]);
    expect(b.overviews.get("Vermin")).toEqual([{ raceId: 21, progress: 4, occurrence: 0, animusBonus: 50 }, { raceId: 39, progress: 0, occurrence: 0, animusBonus: 0 }]);
    expect(b.animusPoints).toBe(120);
    const mo = monster!;
    expect(mo).toMatchObject({ raceId: 21, currentLevel: 4, kills: 999, firstUnlock: 5, secondUnlock: 25, toUnlock: 250, stars: 1 });
    expect(mo.loot).toEqual([{ itemId: 3492, difficulty: 1, special: 0, name: "gold coin", stackable: true }, { itemId: 0, difficulty: 3, special: 0, name: "", stackable: false }]);
    expect(mo.stats).toMatchObject({ charmPoints: 15, attackMode: 0, maxHealth: 20, speed: 300, armor: 1 });
    expect(mo.stats!.mitigation).toBeCloseTo(0.5, 3);
    expect(mo.elements).toEqual([[0, 100], [1, 110]]);
    expect(mo.location).toBe("Sewers.");
    expect(b.charms).toEqual([{ id: 0, tier: 2, assigned: true, raceId: 21, removeCost: 5000 }, { id: 7, tier: 0, assigned: false, raceId: 0, removeCost: 0 }]);
    expect(b.resetAllCharmsCost).toBe(100000);
    expect(b.availableCharmSlots).toBe(5);
    expect(b.finishedRaceIds).toEqual([21]);
    expect(b.tracker).toEqual([{ raceId: 21, kills: 999, stages: [5, 25, 250], completed: true }]);
    expect(b.isTracked(21)).toBe(true);
    expect(changed).toEqual([39]);
    expect(charmName(0)).toBe("Wound"); expect(charmName(24)).toBe("Overflux");
  });

  it("pacotes do client na ordem que o Canary le", () => {
    expect([...encodeBestiaryOverview("Vermin")]).toEqual([0xe2, 0, 6, 0, ...Buffer.from("Vermin")]);
    expect([...encodeBestiaryOverview([21, 39])]).toEqual([0xe2, 1, 2, 0, 21, 0, 39, 0]);
    expect([...encodeBestiarySearch(21)]).toEqual([0xe3, 21, 0]);
    expect([...encodeBuyCharmRune(1, 7, 21)]).toEqual([0xe4, 1, 7, 21, 0]); // action ANTES do charm id
    expect([...encodeBestiaryTracker(21, true)]).toEqual([0x2a, 21, 0, 1]);
  });
});

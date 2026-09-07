import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { InputMessage } from "@/core/protocol/InputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodePreyAction } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer, ResourceType } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Prey, PreyState, formatPreyTime, preyBonusText, type PreySlot } from "@/core/game/Prey";
import { RaceIndex } from "@/core/assets/Races";

const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 4, 3, 2, 2, 1, [1], 0, 0, 0, 0, 0];
const things = new ThingTypes({ version: "t", objects: [], effects: [], missiles: [], outfits: [[21, {}, [GROUP()]], [39, {}, [GROUP()]]] });

/** monstro como o sendPreyData escreve: nome + looktype (+ cores/addons ou lookTypeEx) — SEM montaria e sem bloco OTCR */
function monster(m: OutputMessage, name: string, look: number) { m.addString(name).addU16(look).addU8(0).addU8(0).addU8(0).addU8(0).addU8(0); }

describe("prey: 0xE8/0xE7/0xE9/0xEE -> 0xEB", () => {
  it("parseia os 6 estados do slot e os precos", () => {
    const prey = new Prey();
    const player = new LocalPlayer();
    const slots: PreySlot[] = [];
    const parser = new GameParser({ map: new GameMap(), player, things, now: () => 0, otcr: true, events: {
      onPreyData: (s) => { slots.push(s); prey.setSlot(s); },
      onPreyTimeLeft: (id, t) => prey.setTimeLeft(id, t),
      onPreyPrices: (p, wc, d) => prey.setPrices(p, wc, d),
    } });
    const m = new OutputMessage(1024);
    m.addU8(0xe8).addU8(0).addU8(PreyState.Locked).addU8(1).addU32(0).addU8(3);
    m.addU8(0xe8).addU8(1).addU8(PreyState.Inactive).addU32(600).addU8(3);
    m.addU8(0xe8).addU8(2).addU8(PreyState.Active); monster(m, "Rat", 21); m.addU8(2).addU16(15).addU8(3).addU16(7200).addU32(0).addU8(1);
    m.addU8(0xe8).addU8(0).addU8(PreyState.Selection).addU8(2); monster(m, "Rat", 21); monster(m, "Cave Rat", 39); m.addU32(0).addU8(3);
    m.addU8(0xe8).addU8(1).addU8(PreyState.SelectionChangeMonster).addU8(3).addU16(10).addU8(2).addU8(1); monster(m, "Rat", 21); m.addU32(5).addU8(3);
    m.addU8(0xe8).addU8(2).addU8(PreyState.ListSelection).addU16(2).addU16(21).addU16(39).addU32(0).addU8(3);
    m.addU8(0xe7).addU8(2).addU16(99);
    m.addU8(0xe9).addU32(12345).addU8(1).addU8(5);
    m.addU8(0xee).addU8(ResourceType.PreyWildcards).addU64(7n);
    parser.parse(m.toBytes());
    expect(slots.map((s) => s.state)).toEqual([0, 1, 2, 3, 4, 5]);
    expect(slots[0]).toMatchObject({ unlockState: 1, wildcards: 3 });
    expect(slots[1]).toMatchObject({ nextFreeReroll: 600 });
    expect(slots[2]).toMatchObject({ monster: { name: "Rat" }, bonus: { type: 2, value: 15, grade: 3 }, timeLeft: 7200, option: 1 });
    expect(slots[2]!.monster!.outfit.lookType).toBe(21);
    expect(slots[3]!.monsters.map((x) => x.name)).toEqual(["Rat", "Cave Rat"]);
    expect(slots[4]).toMatchObject({ bonus: { type: 3, value: 10, grade: 2 }, nextFreeReroll: 5 });
    expect(slots[5]!.raceIds).toEqual([21, 39]);
    // o ultimo 0xE8 de cada slot vence; o 0xE7 mexe so' no tempo
    expect(prey.slots[2]!.state).toBe(PreyState.ListSelection);
    expect(prey.slots[2]!.timeLeft).toBe(99);
    expect(prey).toMatchObject({ rerollPrice: 12345, bonusRerollWildcards: 1, listAllWildcards: 5 });
    expect(player.resources.get(ResourceType.PreyWildcards)).toBe(7);
  });

  it("0xEB: argumento por acao (indice u8, opcao u8, race id u16)", () => {
    expect([...encodePreyAction(0, 0)]).toEqual([0xeb, 0, 0]);
    expect([...encodePreyAction(1, 2, 4)]).toEqual([0xeb, 1, 2, 4]);
    expect([...encodePreyAction(2, 5, 1)]).toEqual([0xeb, 2, 5, 1]);
    const m = new InputMessage(encodePreyAction(0, 4, 1234));
    m.getU8(); m.getU8(); m.getU8();
    expect(m.getU16()).toBe(1234);
  });

  it("textos e racas", () => {
    expect(formatPreyTime(0)).toBe("Free");
    expect(formatPreyTime(3661)).toBe("01:01");
    expect(preyBonusText({ type: 0, value: 12, grade: 1 })).toContain("+12%");
    const races = new RaceIndex([[21, "Rat", 21, 0, 0, 0, 0, 0, 0, 0], [1000, "Ferumbras", 0, 0, 0, 0, 0, 0, 3000, 1]]);
    expect(races.nameOf(21)).toBe("Rat");
    expect(races.nameOf(5)).toBe("#5");
    expect(races.get(1000)).toMatchObject({ boss: true, outfit: { lookType: 0, lookTypeEx: 3000 } });
  });
});

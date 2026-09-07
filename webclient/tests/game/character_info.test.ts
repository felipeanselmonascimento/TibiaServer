import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeCharacterInfoRequest } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { CharacterInfo, CharacterInfoType } from "@/core/game/CharacterInfo";

const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0];
const OGROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 4, 3, 2, 2, 1, [1], 0, 0, 0, 0, 0];
const things = new ThingTypes({ version: "t", effects: [], missiles: [], outfits: [[128, {}, [OGROUP()]]], objects: [[3031, { st: 1 }, [GROUP()]], [3492, { uc: 2 }, [GROUP()]]] });
const dbl = (m: OutputMessage, v: number) => m.addU8(3).addU32(Math.round(v * 1000) + 0x7fffffff);

function header(m: OutputMessage, type: number, error = 0) { return m.addU8(0xda).addU8(type).addU8(error); }

describe("cyclopedia > character (0xDA)", () => {
  it("parseia base, geral, batalhas, achievements, itens (tier so' com classificacao), aparencias, loja, badges, titulos", () => {
    const ci = new CharacterInfo();
    const types: number[] = []; const errors: Array<[number, number]> = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, characterInfo: ci, events: {
      onCharacterInfo: (t) => types.push(t), onCharacterInfoError: (t, e) => errors.push([t, e]),
    } });
    const m = new OutputMessage(2048);
    // base: outfit sem montaria + bloco OTCR + u8 + titulo
    header(m, 0).addString("Knight 3").addString("Elite Knight").addU16(494).addU16(128).addU8(1).addU8(2).addU8(3).addU8(4).addU8(0).addU16(0).addU16(1).addU16(0).addString("").addU8(1).addString("Champion");
    header(m, 1).addU64(12345678n).addU16(494).addU16(4500).addU16(100).addU16(0).addU16(50).addU16(150).addU16(30).addU8(0)
      .addU32(7000).addU32(7475).addU32(40).addU32(2470).addU8(100).addU16(2520).addU16(300).addU16(60).addU16(600).addU16(500).addU32(1147900).addU32(1000000).addU32(500000).addU8(8).addU8(1)
      .addU16(10).addU16(9).addU16(1).addU16(2500);
    for (const id of [11, 9, 8, 10, 7, 6, 13]) m.addU8(id).addU16(100).addU16(90).addU16(5).addU16(1234);
    m.addU8(1).addU8(1).addU16(3);
    header(m, 3).addU16(1).addU16(2).addU16(1).addU32(1700000000).addString("Killed by a rat.");
    header(m, 4).addU16(1).addU16(1).addU16(0);
    header(m, 5).addU16(300).addU16(1).addU16(2).addU16(1).addU32(1700000000).addU8(0).addU16(99).addU32(1700000001).addU8(1).addString("Secret").addString("Shh").addU8(2);
    header(m, 6).addU16(2).addU16(3031).addU32(500).addU16(3492).addU8(2).addU32(1).addU16(0).addU16(0).addU16(0).addU16(0);
    header(m, 7).addU16(1).addU16(128).addString("Citizen").addU8(3).addU8(0).addU32(1000).addU8(1).addU8(2).addU8(3).addU8(4).addU16(0).addU16(1).addU16(1).addString("Familiar").addU8(0).addU32(0);
    header(m, 8).addU32(0).addU32(0).addU8(1).addString("Twist of Fate").addU8(1).addU8(2).addU8(5).addU8(0).addU8(1).addU8(0).addU8(0).addU8(0).addU8(0).addU16(1).addU16(3031).addString("gold").addU8(1);
    header(m, 10).addU8(1).addU8(1).addU8(1).addString("Loyal").addU8(1).addU32(7).addString("Badge");
    header(m, 11).addU8(2).addU8(1).addU8(2).addString("Champion").addString("desc").addU8(1).addU8(1);
    header(m, 13, 2); // sem permissao
    parser.parse(m.toBytes());
    expect(errors).toEqual([[13, 2]]);
    expect(types).toEqual([0, 1, 3, 4, 5, 6, 7, 8, 10, 11]);
    expect(ci.base).toMatchObject({ name: "Knight 3", vocation: "Elite Knight", level: 494, title: "Champion" });
    expect(ci.base!.outfit).toMatchObject({ lookType: 128, head: 1, feet: 4, aura: 1 });
    expect(ci.general).toMatchObject({ experience: 12345678n, levelPercent: 45, health: 7000, maxMana: 2470, magicLevelPercent: 25, capacity: 1147900 });
    expect(ci.general!.skills.map((s) => s.id)).toEqual([11, 9, 8, 10, 7, 6, 13]);
    expect(ci.general!.skills[0]).toMatchObject({ level: 100, base: 90, percent: 12.34 });
    expect(ci.general!.specializedMagic).toEqual([[1, 3]]);
    expect(ci.deaths).toMatchObject({ page: 1, pages: 2 }); expect(ci.deaths!.entries[0]!.cause).toBe("Killed by a rat.");
    expect(ci.pvpKills!.entries).toEqual([]);
    expect(ci.achievements).toMatchObject({ points: 300, secretsUnlocked: 1 });
    expect(ci.achievements!.list[1]).toMatchObject({ id: 99, secret: true, name: "Secret", grade: 2 });
    expect(ci.items!.inventory).toEqual([{ itemId: 3031, tier: 0, amount: 500 }, { itemId: 3492, tier: 2, amount: 1 }]);
    expect(ci.appearances!.outfits[0]).toMatchObject({ id: 128, name: "Citizen", addons: 3, current: true });
    expect(ci.appearances!.colors).toEqual([1, 2, 3, 4]);
    expect(ci.appearances!.familiars[0]!.name).toBe("Familiar");
    expect(ci.store).toMatchObject({ preySlots: 2, preyWildcards: 5, charmExpansion: true });
    expect(ci.store!.houseItems).toEqual([{ itemId: 3031, name: "gold", count: 1 }]);
    expect(ci.badges).toMatchObject({ loyaltyTitle: "Loyal" }); expect(ci.badges!.badges[0]!.name).toBe("Badge");
    expect(ci.titles).toMatchObject({ current: 2 }); expect(ci.titles!.titles[0]).toMatchObject({ id: 2, name: "Champion", unlocked: true });
    expect(ci.errors.get(13)).toBe(2);
    expect(ci.has(0)).toBe(true); expect(ci.has(13)).toBe(false);
  });

  it("parseia offence/defence/misc (15.25: >= 1510 e >= 1521) byte a byte", () => {
    const ci = new CharacterInfo();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, characterInfo: ci, events: {} });
    const m = new OutputMessage(2048);
    header(m, 13);
    for (let i = 0; i < 6; i++) dbl(m, 0.1 * (i + 1)); // crit chance
    for (let i = 0; i < 6; i++) dbl(m, 0.2); // crit damage
    for (let i = 0; i < 5; i++) dbl(m, 0.03); // life leech
    for (let i = 0; i < 5; i++) dbl(m, 0.04); // mana leech
    for (let i = 0; i < 4; i++) dbl(m, 0.05); // onslaught
    dbl(m, 0.0); // cleave
    for (let i = 0; i < 7; i++) m.addU16(10 + i); // perfect shot
    m.addU16(5).addU16(5).addU16(0); // flat
    m.addU16(60).addU16(5).addU16(55).addU8(8).addU16(100).addU16(0).addU8(0); dbl(m, 0.25); m.addU8(1); // arma: espada, 25% fogo
    m.addU8(0); // accuracy
    dbl(m, 0.1); m.addU16(1).addString("Demons"); dbl(m, 1.25); // powerful foes + alvos
    m.addU8(0); dbl(m, 0); dbl(m, 0); m.addU8(0); dbl(m, 0); dbl(m, 0); // crit por elemento/runas/auto-attack
    m.addU16(1).addU16(2).addU16(3).addU16(4); // ganhos
    m.addU8(1).addU8(8); dbl(m, 0.1); dbl(m, 10); m.addU8(0); m.addU8(0); // skills extras
    dbl(m, 0); dbl(m, 0); dbl(m, 0); m.addU8(0); // >= 1521
    header(m, 14);
    for (let i = 0; i < 5; i++) dbl(m, 0.02); // dodge (5 doubles)
    m.addU32(100).addU16(50); dbl(m, 0.5); m.addU16(3).addU16(40).addU16(0).addU16(30).addU16(20).addU8(6).addU16(100).addU16(0);
    for (let i = 0; i < 5; i++) dbl(m, 0.06); // mitigation
    m.addU8(2).addU8(4).addU8(1); dbl(m, 0.9); m.addU8(4).addU8(4); dbl(m, 1.1);
    header(m, 15);
    for (let i = 0; i < 5; i++) dbl(m, 0.01); // momentum + unused
    for (let i = 0; i < 4; i++) dbl(m, 0.02); // transcendence
    for (let i = 0; i < 3; i++) dbl(m, 0.03); // amplification
    m.addU8(5).addU8(7).addU8(1).addU16(36723).addU8(0).addU8(0).addU32(3600).addU8(0).addU8(1).addU16(1).addU8(2); dbl(m, 0.5); m.addU8(0).addU8(0);
    parser.parse(m.toBytes());
    expect(ci.offence!.critChance.total).toBeCloseTo(0.1, 3);
    expect(ci.offence!.perfectShot).toEqual([10, 11, 12, 13, 14, 15, 16]);
    expect(ci.offence!.weapon).toMatchObject({ attack: 60, skillType: 8, skillLevel: 100, elementType: 1 });
    expect(ci.offence!.weapon.elementDamage).toBeCloseTo(0.25, 3);
    expect(ci.offence!.specificTargets[0]).toMatchObject({ name: "Demons" });
    expect(ci.offence!.extraDamageSkills[0]).toMatchObject({ skillId: 8 });
    expect(ci.offence!.lifeGainKill).toBe(3);
    expect(ci.defence).toMatchObject({ magicShieldCapacity: 100, armor: 40, mantra: 0, defense: 30, defenseSkillType: 6, shieldingSkill: 100 });
    expect(ci.defence!.resistances.map((r) => r.element)).toEqual([1, 4]);
    expect(ci.defence!.resistances[1]!.value).toBeCloseTo(1.1, 3);
    expect(ci.misc).toMatchObject({ blessings: 5, totalBlessings: 7 });
    expect(ci.misc!.concoctions).toEqual([{ id: 36723, duration: 3600 }]);
    expect(ci.misc!.weaponAugments[0]).toMatchObject({ spellId: 1, type: 2 });
  });

  it("0xE5: id + tipo (+ paginacao nas batalhas)", () => {
    expect([...encodeCharacterInfoRequest(0, CharacterInfoType.GeneralStats)]).toEqual([0xe5, 0, 0, 0, 0, 1]);
    expect([...encodeCharacterInfoRequest(0, CharacterInfoType.RecentDeaths, 30, 2)]).toEqual([0xe5, 0, 0, 0, 0, 3, 30, 0, 2, 0]);
  });
});

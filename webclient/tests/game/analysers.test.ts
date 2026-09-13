import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { HuntAnalyser, hoursMinutes, sessionClock, xpBoostLeft } from "@/core/game/Analysers";
import type { Outfit } from "@/core/game/Outfit";

const things = new ThingTypes({ version: "t", objects: [[3031, { st: 1 }, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], "gold coin"]], outfits: [], effects: [], missiles: [] });
const price = (id: number) => ({ 3031: 1, 3035: 100, 238: 1000, 3725: 200 }[id] ?? 0); // gold, platinum, mana potion (market), brown mushroom

describe("Hunting Session / Loot / Supply Analyser (motor)", () => {
  it("loot e supplies somam por item, valor e' consultado na hora, balanco = loot - supplies", () => {
    const h = new HuntAnalyser();
    h.start(1000);
    h.addLoot(3031, "gold coin", 57); h.addLoot(3031, "gold coin", 3); h.addLoot(3035, "platinum coin", 2);
    h.addSupply(238); h.addSupply(238); h.addSupply(238);
    expect(h.loot.get(3031)?.count).toBe(60);
    expect(h.lootValue(price)).toBe(60 + 200);
    expect(h.suppliesValue(price)).toBe(3000);
    expect(h.balance(price)).toBe(260 - 3000);
    expect(h.sortedLoot(price)[0]?.id).toBe(3035); // mais valioso primeiro
  });

  it("XP: so' a diferenca positiva entre leituras do 0xA0 conta; a 1a leitura e' a base", () => {
    const h = new HuntAnalyser();
    h.start(0);
    h.onExperience(1000n); expect(h.xpGain).toBe(0);
    h.onExperience(1500n); expect(h.xpGain).toBe(500);
    h.onExperience(1400n); expect(h.xpGain).toBe(500); // morreu: nao desconta
    h.onExperience(1700n); expect(h.xpGain).toBe(800);
    h.start(5000); expect(h.xpGain).toBe(0);
    h.onExperience(1900n); expect(h.xpGain).toBe(200); // a base sobrevive ao reinicio
  });

  it("taxa por hora: '—' no 1o minuto, depois total/horas com o tempo aparado em 5 min", () => {
    const h = new HuntAnalyser();
    h.start(0);
    expect(h.perHour(1000, 30_000)).toBeNull();
    expect(h.perHour(1000, 60_000)).toBe(12_000); // 1 min vale como 5: 1000 * 12
    expect(h.perHour(1000, 300_000)).toBe(12_000);
    expect(h.perHour(1000, 600_000)).toBe(6_000);
    expect(h.perHour(1000, 3_600_000)).toBe(1_000);
  });

  it("impacto: 0 = cura, 1 = dano; kills por nome", () => {
    const h = new HuntAnalyser();
    h.start(0);
    h.addImpact(1, 120); h.addImpact(1, 80); h.addImpact(0, 50); h.addImpact(2, 999);
    expect(h.damage).toBe(200); expect(h.healing).toBe(50);
    h.addKill("Rat", 21); h.addKill("Rat", 21); h.addKill("Cave Rat", 56);
    expect(h.killCount).toBe(3);
    expect(h.sortedKills()[0]).toEqual({ name: "Rat", lookType: 21, count: 2 });
  });

  it("Store Boost: hh:mm do que resta, descontado pelo relogio local desde o ultimo 0xA0", () => {
    expect(hoursMinutes(0)).toBe("00:00");
    expect(hoursMinutes(3599)).toBe("00:59");
    expect(hoursMinutes(2 * 3600 + 5 * 60 + 9)).toBe("02:05");
    const st = { xpBoostTime: 600, xpBoostAt: 1_000_000 };
    expect(xpBoostLeft(st, 1_000_000)).toBe(600);
    expect(xpBoostLeft(st, 1_000_000 + 90_000)).toBe(510);
    expect(xpBoostLeft(st, 1_000_000 + 999_000)).toBe(0);
    expect(xpBoostLeft({ xpBoostTime: 0, xpBoostAt: 0 }, 5)).toBe(0);
  });

  it("relogio da sessao no formato do PC", () => {
    expect(sessionClock(0)).toBe("00:00h");
    expect(sessionClock(83 * 60_000)).toBe("01:23h");
  });
});

describe("pacotes dos analysers (0xCC/0xCE/0xCF/0xD1)", () => {
  it("parseia os quatro e nao derruba o resto do pacote", () => {
    const got: string[] = [];
    let kill: { name: string; outfit: Outfit; n: number } | null = null;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onImpactTracker: (t, a, e, tg) => got.push(`impact ${t} ${a} ${e} ${tg}`),
      onSupplyTracker: (id) => got.push(`supply ${id}`),
      onLootTracker: (item, name) => got.push(`loot ${item.id} x${item.count} ${name}`),
      onKillTracker: (name, outfit, corpse) => { kill = { name, outfit, n: corpse.length }; },
      onDeath: () => got.push("death"),
    } });
    const m = new OutputMessage(256);
    m.addU8(0xcc).addU8(0).addU32(50);                       // cura
    m.addU8(0xcc).addU8(1).addU32(120).addU8(1);             // dano de fogo
    m.addU8(0xcc).addU8(2).addU32(33).addU8(0).addString("Rat"); // recebido (input analyser)
    m.addU8(0xce).addU16(238);                               // mana potion consumida
    m.addU8(0xcf).addU16(3031).addU8(57).addString("").addString("gold coin"); // loot: id + count + shader OTCR ("") + nome
    m.addU8(0xd1).addString("Rat").addU16(21).addU8(0).addU8(0).addU8(0).addU8(0).addU8(0).addU8(1).addU16(3031).addU8(5).addString("");
    m.addU8(0x28).addU8(1).addU8(0);                         // Death logo atras
    parser.parse(m.toBytes());
    expect(got).toEqual(["impact 0 50 0 ", "impact 1 120 1 ", "impact 2 33 0 Rat", "supply 238", "loot 3031 x57 gold coin", "death"]);
    expect(kill).toMatchObject({ name: "Rat", n: 1 }); // looktype 21 vira 0 aqui: o fixture nao tem outfits (isValid)
  });
});

import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Bestiary } from "@/core/game/Bestiary";

/** Replay dos 0xD5/0xD8/0xD6/0xD7 REAIS do Knight 3 (tools/webclient/probe_m3_bestiary.sh). Sem assets. */
const fixturePath = join(process.cwd(), "tests/fixtures/bestiary_knight3.json");

describe("replay do bestiario real (Knight 3)", () => {
  it("parseia classes, charms, visao geral e ficha sem sobrar byte", () => {
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { classes: number; charms: number; overviewClass: string; overviewEntries: number; raceId: number; level: number; kills: number } };
    const b = new Bestiary();
    const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] }), now: () => 0, otcr: true, events: {
      onBestiaryClasses: (c) => b.setClasses(c), onBestiaryOverview: (n, e, p) => b.setOverview(n, e, p),
      onBestiaryMonster: (m) => b.setMonster(m), onBestiaryCharms: (c, ch, s, f) => b.setCharms(c, ch, s, f),
      onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    const e = fixture.expect;
    expect(b.classes.length).toBe(e.classes);
    expect(b.classes[0]!.name).toBe("Amphibic");
    expect(b.classes.every((c) => /^[A-Za-z -]*$/.test(c.name))).toBe(true); // classe sem criatura vem com nome vazio
    expect(b.charms.length).toBe(e.charms);
    expect(b.charms.map((c) => c.id)).toEqual([...Array(25).keys()]);
    const ov = b.overviews.get(e.overviewClass)!;
    expect(ov.length).toBe(e.overviewEntries);
    const m = b.monsters.get(e.raceId)!;
    expect(m).toMatchObject({ currentLevel: e.level, kills: e.kills, className: "Mammal" });
    expect(m.stats).not.toBeNull();
    expect(m.elements).toBeNull(); // estagio 2 ainda nao mostra elementos
  });
});

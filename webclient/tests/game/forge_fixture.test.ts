import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Forge } from "@/core/game/Forge";

/** Replay dos 0x86/0x87/0x88 REAIS (fatias por opcode; !forgetest seed no Knight 3). Sem assets. */
const fixturePath = join(process.cwd(), "tests/fixtures/forge_knight3.json");

describe("replay da forja real (Knight 3)", () => {
  it("config, itens e historico sem sobrar byte", () => {
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { classes: number; fusionGroups: number; transferGroups: number; historyEntries: number } };
    const forge = new Forge(); const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] }), now: () => 0, otcr: true, events: {
      onForgeConfig: (c) => forge.setConfig(c), onOpenForge: (d) => forge.setData(d), onForgeHistory: (p, l, e) => forge.setHistory(p, l, e),
      onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    const c = forge.config!;
    expect(c.classes.length).toBe(fixture.expect.classes);
    expect(c.classes.find((x) => x.classId === 4)!.tiers.length).toBe(10);
    expect(c.classes.every((x) => x.tiers.every((t) => t.price > 0n))).toBe(true);
    expect(c.fusionCores.length).toBe(10);
    expect(c.baseSuccessRate).toBeGreaterThan(0);
    expect(c.maxDust).toBeGreaterThan(c.dustLevel);
    const d = forge.data!;
    expect(d.fusion.length).toBe(fixture.expect.fusionGroups);
    expect(d.fusion.every((f) => f.count >= 2)).toBe(true);
    expect(d.transfers.length).toBe(fixture.expect.transferGroups);
    expect(d.transfers[0]!.donors[0]!.tier).toBeGreaterThan(1);
    expect(d.transfers[0]!.receivers.every((r) => r.tier === 0)).toBe(true);
    expect(forge.history!.entries.length).toBe(fixture.expect.historyEntries);
    expect(forge.history!.entries.every((h) => h.description.length > 0 && h.createdAt > 1700000000)).toBe(true);
  });
});

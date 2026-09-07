import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Blessings } from "@/core/game/Blessings";

/** Replay do 0x9B REAL (Canary em modo retro: 7 bencaos sem Twist of Fate). Sem assets. */
const fixturePath = join(process.cwd(), "tests/fixtures/blessings_knight3.json");

describe("replay da janela de blessings real (Knight 3)", () => {
  it("parseia as 7 bencaos, perdas e historico sem sobrar byte", () => {
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { blessings: number; owned: number; equipLoss: number } };
    const b = new Blessings(); const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] }), now: () => 0, otcr: true, events: {
      onBlessDialog: (d) => b.setDialog(d), onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    const d = b.dialog!;
    expect(d.blessings.length).toBe(fixture.expect.blessings);
    expect(d.blessings.map((e) => e.value)).toEqual([2, 3, 4, 5, 6, 7, 8]); // retro: sem Twist of Fate (1)
    expect(d.blessings.filter((e) => e.count > 0).length).toBe(fixture.expect.owned);
    expect(d.equipPvpLoss).toBe(fixture.expect.equipLoss);
    expect(d.promotionReduction).toBe(30);
  });
});

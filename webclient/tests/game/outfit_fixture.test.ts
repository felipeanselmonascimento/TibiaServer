import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import type { OutfitWindowData } from "@/core/game/Outfit";

/**
 * Replay do 0xC8 REAL (7.265 bytes) que o Canary 15.25 mandou em modo OTCR para o
 * Knight 3 (@test3) — tools/webclient/probe_m3_outfit.sh grava o payload em base64.
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/outfit_window_knight3.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay do 0xC8 real (Knight 3)", () => {
  it("parseia a janela inteira sem sobrar byte", () => {
    const index = JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex;
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { outfits: number; store: number; mounts: number; familiars: number; auras: number } };
    let data: OutfitWindowData | null = null;
    const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes(index), now: () => 0, otcr: true, events: {
      onOpenOutfitWindow: (d) => { data = d; }, onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    const d = data!;
    expect(d.current.lookType).toBe(128);
    expect(d.outfits.length).toBe(fixture.expect.outfits);
    expect(d.outfits.filter((o) => o.mode === 1).length).toBe(fixture.expect.store);
    expect(d.mounts.length).toBe(fixture.expect.mounts);
    expect(d.familiars.length).toBe(fixture.expect.familiars);
    expect(d.auras.length).toBe(fixture.expect.auras);
    expect(d.outfits[0]).toMatchObject({ id: 128, name: "Citizen" });
    // os nomes sao texto legivel (se o cursor desalinhar, vira lixo)
    for (const o of d.outfits) expect(o.name).toMatch(/^[\w' ()/-]+$/);
    for (const m of d.mounts) expect(m.name).toMatch(/^[\w' ()/-]+$/);
  });
});

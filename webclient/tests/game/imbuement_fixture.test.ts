import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import type { ImbuementWindowData } from "@/core/game/Imbuement";

/**
 * Replay dos 0xEB REAIS (acao 0 abrir, 1 sanguine blade escolhida, 2 pergaminhos), fatiados
 * por opcode pela sonda. Precisa do index.json: o tier so' e' lido em item com classificacao.
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/imbuement_knight3.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay da janela de imbuement real (Knight 3)", () => {
  it("parseia as 3 acoes sem sobrar byte", () => {
    const index = JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex;
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { actions: number[]; itemId: number; slots: number; imbuements: number; scrollImbuements: number } };
    const seen: ImbuementWindowData[] = []; const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes(index), now: () => 0, otcr: true, events: {
      onImbuementWindow: (d) => seen.push(d), onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(seen.map((d) => d.action)).toEqual(fixture.expect.actions);
    const pick = seen[1]!;
    expect(pick.itemId).toBe(fixture.expect.itemId);
    expect(pick.slots.length).toBe(fixture.expect.slots);
    expect(pick.imbuements.length).toBe(fixture.expect.imbuements);
    expect(pick.imbuements.every((i) => i.name.length > 0 && i.cost > 0 && i.sources.length > 0)).toBe(true);
    expect(new Set(pick.imbuements.map((i) => i.tier))).toEqual(new Set([0, 1, 2]));
    const scroll = seen[2]!;
    expect(scroll.imbuements.length).toBe(fixture.expect.scrollImbuements);
    expect(scroll.imbuements.every((i) => i.sources.some((s) => s.itemId === 51442))).toBe(true); // pergaminho em branco sempre na lista
  });
});

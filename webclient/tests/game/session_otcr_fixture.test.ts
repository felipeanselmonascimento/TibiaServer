import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser, GameFeature } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import { Prey } from "@/core/game/Prey";

/**
 * Replay de bytes REAIS no modo OTCR (OS 11): 0x43 com features, shader em todo
 * item/outfit/criatura, 0x6D com duracao do passo. Capturado no depot de Thais com
 * o Knight Noob 2 (tests/fixtures/session_otcr_knightnoob2.json).
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/session_otcr_knightnoob2.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay da sessao real em modo OTCR (Knight Noob 2)", () => {
  const index = hasAssets ? (JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex) : null;
  const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { position: { x: number; y: number; z: number }; payloads: string[] };

  it("parseia login + passos sem opcode desconhecido e recebe as features", () => {
    const map = new GameMap();
    const player = new LocalPlayer();
    const unknown: string[] = [];
    let moves = 0;
    let features: Set<number> | null = null;
    const prey = new Prey();
    const parser = new GameParser({
      map, player, things: new ThingTypes(index!), now: () => 0, otcr: true,
      events: {
        onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
        onFeatures: (f) => { features = new Set(f); },
        onLocalPlayerMoved: () => moves++,
        onPreyData: (s) => prey.setSlot(s),
        onPreyPrices: (p, wc, d) => prey.setPrices(p, wc, d),
      },
    });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(features).not.toBeNull();
    expect([...features!]).toEqual(expect.arrayContaining([GameFeature.ItemShader, GameFeature.WingsAurasEffectsShader]));
    expect(player.name).toBe("Knight Noob 2");
    expect(player.inventory.filter(Boolean).length).toBeGreaterThan(3);
    expect(player.position).toEqual(fixture.position);
    expect(moves).toBe(2);
    // a duracao do passo veio do servidor (u16 no 0x6D)
    expect(player.lastStepDuration).toBeGreaterThan(0);
    let known = 0;
    for (const t of map.tilesInRange(player.position, 10, 8, player.position.z)) if (t.things.length) known++;
    expect(known).toBeGreaterThan(300);
    // o bundle do login traz os 3 slots de prey (0xE8) e os precos (0xE9)
    expect(prey.loaded).toBe(true);
    expect(prey.rerollPrice).toBeGreaterThan(0);
    expect(prey.slots.every((s) => s.state >= 0 && s.state <= 6)).toBe(true);
    expect(player.resources.size).toBeGreaterThan(0);
  });
});

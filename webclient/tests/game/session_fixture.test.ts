import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";

/**
 * Replay de bytes REAIS do servidor local (tests/fixtures/session_knight2.json,
 * capturado com __game.recordPayloads): o parser tem que engolir o bundle de
 * login inteiro sem opcode desconhecido e deixar o mapa/jogador coerentes.
 * Precisa do index.json convertido (gitignored): sem ele o teste e' pulado.
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/session_knight2.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay da sessao real (Knight 2)", () => {
  const index = hasAssets ? (JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex) : null;
  const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { position: { x: number; y: number; z: number }; payloads: string[] };

  it("parseia login + passos sem opcode desconhecido", () => {
    const map = new GameMap();
    const player = new LocalPlayer();
    const unknown: string[] = [];
    const states: string[] = [];
    let talks = 0;
    let messages = 0;
    const parser = new GameParser({
      map, player, things: new ThingTypes(index!), now: () => 0,
      events: {
        onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
        onChallenge: () => states.push("challenge"),
        onLoginSuccess: () => states.push("login"),
        onPendingGame: () => states.push("pending"),
        onEnterGame: () => states.push("enter"),
        onTalk: () => talks++,
        onTextMessage: () => messages++,
      },
    });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(states.slice(0, 4)).toEqual(["challenge", "login", "pending", "enter"]);
    expect(player.id).toBe(268435483);
    expect(player.name).toBe("Knight 2");
    expect(player.stats.level).toBe(478);
    expect(player.stats.maxHealth).toBeGreaterThan(0);
    expect(player.position).toEqual(fixture.position);
    expect(map.centralPosition).toEqual(fixture.position);
    // o jogador esta' no proprio tile
    const tile = map.getTile(player.position);
    expect(tile?.things.includes(player)).toBe(true);
    // 22x18 tiles do andar do jogador conhecidos
    let known = 0;
    for (const t of map.tilesInRange(player.position, 10, 8, player.position.z)) if (t.things.length) known++;
    expect(known).toBeGreaterThan(200);
    expect(messages).toBeGreaterThan(0);
  });
});

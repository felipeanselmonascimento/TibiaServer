import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import { CharacterInfo, CharacterInfoType } from "@/core/game/CharacterInfo";

/**
 * Replay dos 0xDA REAIS do Knight 3 gravados por tools/webclient/probe_m3_character.sh — so'
 * os que chegaram como 1o opcode do pacote (os outros vieram atras de um 0xEE no mesmo
 * pacote e a sonda nao os separa). Precisa do index.json: o item summary le o tier so' de
 * item com classificacao, e a inspecao le itens inteiros.
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/character_knight3.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay da Cyclopedia > Character real (Knight 3)", () => {
  it("parseia os tipos gravados sem sobrar byte", () => {
    const index = JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex;
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { types: number[]; name: string; level: number; achievements: number; titles: number } };
    const ci = new CharacterInfo();
    const unknown: string[] = []; const types = new Set<number>();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes(index), now: () => 0, otcr: true, characterInfo: ci, events: {
      onCharacterInfo: (t) => types.add(t), onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect([...types].sort((a, b) => a - b)).toEqual(fixture.expect.types);
    const has = (t: number) => fixture.expect.types.includes(t);
    if (has(CharacterInfoType.BaseInformation)) expect(ci.base).toMatchObject({ name: fixture.expect.name, level: fixture.expect.level });
    if (has(CharacterInfoType.GeneralStats)) { expect(ci.general!.level).toBe(fixture.expect.level); expect(ci.general!.skills.length).toBe(7); }
    if (has(CharacterInfoType.RecentDeaths)) expect(ci.deaths!.pages).toBeGreaterThan(0);
    if (has(CharacterInfoType.Achievements)) expect(ci.achievements!.list.length).toBe(fixture.expect.achievements);
    if (has(CharacterInfoType.ItemSummary)) expect(ci.items!.inventory.length).toBeGreaterThan(0);
    if (has(CharacterInfoType.OutfitsMounts)) expect(ci.appearances!.outfits.length).toBeGreaterThan(0);
    if (has(CharacterInfoType.StoreSummary)) expect(ci.store!.blessings.length).toBe(8);
    if (has(CharacterInfoType.Badges)) expect(ci.badges!.badges).toBeDefined();
    if (has(CharacterInfoType.Titles)) expect(ci.titles!.titles.length).toBe(fixture.expect.titles);
    if (has(CharacterInfoType.OffenceStats)) { expect(ci.offence!.perfectShot.length).toBe(7); expect(ci.offence!.critChance.total).toBeGreaterThanOrEqual(0); }
    if (has(CharacterInfoType.DefenceStats)) expect(ci.defence!.mitigation.total).toBeGreaterThan(0);
    if (has(CharacterInfoType.MiscStats)) expect(ci.misc!.totalBlessings).toBe(7);
  });
});

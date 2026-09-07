import { describe, it, expect } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { RawAppearanceIndex } from "@/core/assets/AssetTypes";
import { Market } from "@/core/game/Market";

/**
 * Replay dos 0xF6/0xF9/0xF8 REAIS (market vazio do servidor local; os pacotes vem com os
 * 0xEE/0xF2/0xDF de saldo no mesmo bundle). Precisa do index.json: o tier so' e' lido em
 * item com classificacao.
 */
const indexPath = join(process.cwd(), "public/webassets/index.json");
const fixturePath = join(process.cwd(), "tests/fixtures/market_knight3.json");
const hasAssets = existsSync(indexPath);

describe.skipIf(!hasAssets)("replay do market real (Knight 3)", () => {
  it("entra, navega um item (ofertas + ficha), minhas ofertas e historico sem sobrar byte", () => {
    const index = JSON.parse(readFileSync(indexPath, "utf-8")) as RawAppearanceIndex;
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { itemId: number; descriptions: Array<[string, string]> } };
    const market = new Market();
    const unknown: string[] = []; const requests: number[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes(index), now: () => 0, otcr: true, events: {
      onMarketEnter: (n, items) => market.enter(n, items), onMarketDetail: (d) => market.setDetail(d),
      onMarketOffers: (r, id, t, b, s) => { requests.push(r); market.setOffers(r, id, t, b, s); },
      onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(market.open).toBe(true);
    expect(requests).toEqual(expect.arrayContaining([3, 2, 1]));
    expect(market.browsing).toMatchObject({ request: 3, itemId: fixture.expect.itemId });
    expect(market.detail!.itemId).toBe(fixture.expect.itemId);
    expect(market.detail!.descriptions).toEqual(fixture.expect.descriptions);
  });
});

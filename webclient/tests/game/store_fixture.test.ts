import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { GameParser } from "@/core/protocol/GameParser";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Store, type StorePage } from "@/core/game/Store";

/** Replay dos 0xFB/0xFC (Home, categoria, busca)/0xFD/0xDF REAIS do gamestore do Canary. Sem assets. */
const fixturePath = join(process.cwd(), "tests/fixtures/store_knight3.json");

describe("replay da loja real (Knight 3)", () => {
  it("categorias, Home com banners, categoria, busca, historico e saldo sem sobrar byte", () => {
    const fixture = JSON.parse(readFileSync(fixturePath, "utf-8")) as { payloads: string[]; expect: { categories: number; roots: number; pages: string[]; historyPages: number } };
    const store = new Store(); const pages: StorePage[] = []; const unknown: string[] = [];
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things: new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] }), now: () => 0, otcr: true, events: {
      onStoreCategories: (c) => store.setCategories(c), onStorePage: (p) => { pages.push(p); store.setPage(p); },
      onStoreHistory: (page, n, e) => { store.history = { page, pages: n, entries: e }; }, onCoinBalance: (c, t, a) => store.setCoins(c, t, a),
      onUnknownOpcode: (op, off, _p, trace) => unknown.push(`${op}@${off} ${trace}`),
    } });
    for (const b64 of fixture.payloads) parser.parse(Uint8Array.from(Buffer.from(b64, "base64")));
    expect(unknown).toEqual([]);
    expect(store.categories.length).toBe(fixture.expect.categories);
    expect(store.roots().length).toBe(fixture.expect.roots);
    expect(pages.map((p) => p.name)).toEqual(fixture.expect.pages);
    const home = pages[0]!;
    expect(home.offers.length).toBeGreaterThan(0);
    expect(home.banners.length).toBeGreaterThan(0);
    expect(home.banners.every((b) => b.image.endsWith(".png"))).toBe(true);
    for (const page of pages.slice(1)) expect(page.offers.every((o) => o.subOffers.length > 0 && o.name.length > 0)).toBe(true);
    expect(store.history!.pages).toBe(fixture.expect.historyPages);
    expect(store.history!.entries.every((e) => e.description.length > 0)).toBe(true);
    expect(store.coins).toBeGreaterThan(0);
  });
});

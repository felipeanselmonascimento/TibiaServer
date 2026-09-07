import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeMarketAcceptOffer, encodeMarketBrowse, encodeMarketCancelOffer, encodeMarketCreateOffer } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Market, MarketRequest, type MarketDetail } from "@/core/game/Market";

const GROUP = (): [number, number, number, number, number, number, number[], 0, number, number, number, number] => [0, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0];
const things = new ThingTypes({ version: "t", effects: [], missiles: [], outfits: [], objects: [[3031, { st: 1, mk: 30 }, [GROUP()], "gold coin"], [3492, { uc: 2, mk: 20 }, [GROUP()], "sword"]] });

describe("market: 0xF6/0xF7/0xF8/0xF9 -> 0xF4..0xF8", () => {
  it("entrar (tier so' com classificacao), ofertas por item / minhas / historico, ficha com 26 descricoes e sair", () => {
    const market = new Market();
    let detail: MarketDetail | null = null;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onMarketEnter: (n, items) => market.enter(n, items), onMarketLeave: () => market.leave(),
      onMarketDetail: (d) => { detail = d; market.setDetail(d); }, onMarketOffers: (r, id, t, b, s) => market.setOffers(r, id, t, b, s),
    } });
    const m = new OutputMessage(1024);
    m.addU8(0xf6).addU8(1).addU16(2).addU16(3031).addU16(500).addU16(3492).addU8(2).addU16(1);
    // browse por item com tier
    m.addU8(0xf9).addU8(3).addU16(3492).addU8(2).addU32(1).addU32(1700000000).addU16(7).addU16(1).addU64(5000n).addString("Ana").addU32(1).addU32(1700000001).addU16(8).addU16(2).addU64(9000n).addString("");
    // minhas ofertas: item id (+tier) dentro da oferta, sem nome
    m.addU8(0xf9).addU8(2).addU32(0).addU32(1).addU32(1700000002).addU16(9).addU16(3031).addU16(100).addU64(1n);
    // historico: + estado
    m.addU8(0xf9).addU8(1).addU32(1).addU32(1700000003).addU16(10).addU16(3492).addU8(1).addU16(1).addU64(4000n).addU8(3).addU32(0);
    // ficha: 26 strings (vazias = u16 0), depois 2 listas de stats
    m.addU8(0xf8).addU16(3492).addU8(2).addString("12").addString("30 physical");
    for (let i = 0; i < 23; i++) m.addU16(0);
    m.addString("2");
    m.addU8(1).addU32(3).addU64(15000n).addU64(6000n).addU64(4000n).addU8(0);
    m.addU8(0xf7);
    parser.parse(m.toBytes());
    expect(market.depotItems).toEqual([{ itemId: 3031, tier: 0, count: 500 }, { itemId: 3492, tier: 2, count: 1 }]);
    expect(market.offersCount).toBe(1);
    expect(market.ownOffers).toEqual([{ timestamp: 1700000002, counter: 9, action: 1, itemId: 3031, tier: 0, amount: 100, price: 1n, playerName: "", state: 0 }]);
    expect(market.history[0]).toMatchObject({ itemId: 3492, tier: 1, action: 0, price: 4000n, state: 3 });
    const d = detail!;
    expect(d.itemId).toBe(3492); expect(d.tier).toBe(2);
    expect(d.descriptions).toEqual([["Armor", "12"], ["Attack", "30 physical"], ["Tier", "2"]]);
    expect(d.buyStats).toEqual([{ transactions: 3, total: 15000n, highest: 6000n, lowest: 4000n }]);
    expect(d.sellStats).toEqual([]);
    // o 0xF7 fechou e limpou o browse; as ofertas do item ja' tinham chegado antes
    expect(market.open).toBe(false);
    expect(market.buyOffers).toEqual([]);
  });

  it("browse por item guarda compra/venda e nome do jogador", () => {
    const market = new Market();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: { onMarketOffers: (r, id, t, b, s) => market.setOffers(r, id, t, b, s) } });
    const m = new OutputMessage(256).addU8(0xf9).addU8(3).addU16(3031).addU32(1).addU32(1).addU16(1).addU16(10).addU64(2n).addString("Bob").addU32(0);
    parser.parse(m.toBytes());
    expect(market.browsing).toEqual({ request: MarketRequest.ItemBrowse, itemId: 3031, tier: 0 });
    expect(market.buyOffers[0]).toMatchObject({ playerName: "Bob", amount: 10, price: 2n, action: 0 });
  });

  it("pacotes do client: browse (tier so' com classificacao), criar, cancelar, aceitar", () => {
    expect([...encodeMarketBrowse(things, 2)]).toEqual([0xf5, 2]);
    expect([...encodeMarketBrowse(things, 3, 3031)]).toEqual([0xf5, 3, 0xd7, 0x0b]);
    expect([...encodeMarketBrowse(things, 3, 3492, 2)]).toEqual([0xf5, 3, 0xa4, 0x0d, 2]);
    expect([...encodeMarketCreateOffer(things, 1, 3031, 0, 100, 5n, true)]).toEqual([0xf6, 1, 0xd7, 0x0b, 100, 0, 5, 0, 0, 0, 0, 0, 0, 0, 1]);
    expect([...encodeMarketCreateOffer(things, 0, 3492, 1, 1, 1n, false)].slice(0, 6)).toEqual([0xf6, 0, 0xa4, 0x0d, 1, 1]);
    expect([...encodeMarketCancelOffer(1, 2)]).toEqual([0xf7, 1, 0, 0, 0, 2, 0]);
    expect([...encodeMarketAcceptOffer(1, 2, 3)]).toEqual([0xf8, 1, 0, 0, 0, 2, 0, 3, 0]);
  });
});

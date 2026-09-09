import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeBuyStoreOffer, encodeOpenStore, encodeOpenTransactionHistory, encodeRequestTransactionHistory, encodeStoreOffers } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Store, StoreAction, storeOfferAddons } from "@/core/game/Store";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

describe("loja: 0xFB/0xFC/0xFD/0xFE/0xE0/0xE1/0xDF/0xF2 -> 0xFA/0xFB/0xFC/0xFD/0xFE", () => {
  it("categorias, pagina de categoria (sub-ofertas, sale, disabled, item/outfit/mount), Home com banners, historico, saldo, erro, compra", () => {
    const store = new Store(); const player = new LocalPlayer();
    const errors: string[] = []; let purchase = ""; let request: [number, number] | null = null; const updating: boolean[] = [];
    const parser = new GameParser({ map: new GameMap(), player, things, now: () => 0, otcr: true, events: {
      onStoreCategories: (c) => store.setCategories(c), onStorePage: (p) => store.setPage(p),
      onStoreHistory: (page, pages, e) => { store.history = { page, pages, entries: e }; }, onStorePurchase: (m) => { purchase = m; },
      onStoreError: (_t, m) => errors.push(m), onStoreRequestPurchaseData: (id, t) => { request = [id, t]; },
      onCoinBalance: (c, t, a) => store.setCoins(c, t, a), onCoinBalanceUpdating: (u) => updating.push(u),
    } });
    const m = new OutputMessage(2048);
    m.addU8(0xfb).addU16(2).addString("Outfits").addU8(0).addU8(1).addString("Category_Outfits.png").addU16(0).addString("Female").addU8(1).addU8(0).addString("Outfits");
    // pagina normal: 2 ofertas
    m.addU8(0xfc).addString("Outfits").addU32(0).addU8(0).addU8(0).addU16(0).addU16(1).addString("You need premium.").addU16(2);
    m.addString("Frozen Vulpes").addU8(1).addU32(300).addU16(1).addU32(870).addU8(1).addU8(0).addU8(2).addU32(1800000000).addU32(1000).addU8(1).addU16(688).addU8(0).addU16(0).addU16(0).addU32(0).addU8(0).addU16(0);
    m.addString("Rune Master").addU8(2).addU32(11).addU16(1).addU32(600).addU8(0).addU8(1).addU8(1).addU16(0).addU8(1).addU32(12).addU16(1).addU32(900).addU8(0).addU8(0).addU8(0)
      .addU8(2).addU16(1328).addU8(1).addU8(2).addU8(3).addU8(4).addU8(0).addU16(0).addU16(0).addU32(0).addU8(1).addU16(1).addString("desc").addU8(0).addU16(0);
    // Home: 1 oferta + 1 banner
    m.addU8(0xfc).addString("Home").addU32(0).addU8(0).addU8(0).addU16(0).addU16(0).addU16(1)
      .addString("XP Boost").addU8(1).addU32(50).addU16(1).addU32(30).addU8(1).addU8(0).addU8(0).addU8(0).addString("Product_XpBoost.png").addU8(0).addU16(0).addU16(0).addU32(0).addU8(0).addU16(0)
      .addU8(1).addString("Banner_1.png").addU8(4).addU32(50).addU8(0).addU8(0).addU8(5);
    m.addU8(0xfd).addU32(0).addU32(1).addU8(1).addU32(0).addU32(1700000000).addU8(0).addI32(-870).addU8(1).addString("Frozen Vulpes").addU8(0);
    m.addU8(0xf2).addU8(0).addU8(0xf2).addU8(1);
    m.addU8(0xdf).addU8(1).addU32(1000).addU32(200).addU32(0);
    m.addU8(0xe0).addU8(2).addString("Not enough coins.");
    m.addU8(0xe1).addU32(11).addU8(1);
    m.addU8(0xfe).addU8(0).addString("You have purchased Frozen Vulpes.");
    parser.parse(m.toBytes());
    expect(store.categories.map((c) => [c.name, c.parent])).toEqual([["Outfits", ""], ["Female", "Outfits"]]);
    expect(store.roots().length).toBe(1); expect(store.children("Outfits")[0]!.name).toBe("Female");
    // a ultima pagina foi a Home; a de Outfits ja' passou pelo setPage — testamos a Home aqui
    expect(store.page!.name).toBe("Home");
    expect(store.page!.offers[0]).toMatchObject({ name: "XP Boost", show: 0, icon: "Product_XpBoost.png" });
    expect(store.page!.offers[0]!.subOffers[0]).toMatchObject({ id: 50, price: 30, coinType: 1 });
    expect(store.page!.banners).toEqual([{ image: "Banner_1.png", type: 4, offerId: 50 }]);
    expect(store.page!.bannerDelay).toBe(5);
    expect(store.history).toMatchObject({ page: 0, pages: 1 });
    expect(store.history!.entries[0]).toMatchObject({ amount: -870, coinType: 1, description: "Frozen Vulpes" });
    expect(updating).toEqual([true, false]);
    expect(store.coins).toBe(1000); expect(store.transferableCoins).toBe(200);
    expect(player.resources.get(90)).toBe(1000);
    expect(errors).toEqual(["Not enough coins."]);
    expect(request).toEqual([11, 1]);
    expect(purchase).toBe("You have purchased Frozen Vulpes.");
  });

  it("pagina de categoria: sub-ofertas com sale, disabled com motivo, outfit com cores", () => {
    const store = new Store();
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: { onStorePage: (p) => store.setPage(p) } });
    const m = new OutputMessage(1024);
    m.addU8(0xfc).addString("Outfits").addU32(0).addU8(0).addU8(0).addU16(0).addU16(1).addString("You need premium.").addU16(2);
    m.addString("Frozen Vulpes").addU8(1).addU32(300).addU16(1).addU32(870).addU8(1).addU8(0).addU8(2).addU32(1800000000).addU32(1000).addU8(1).addU16(688).addU8(0).addU16(0).addU16(0).addU32(0).addU8(0).addU16(0);
    m.addString("Rune Master").addU8(2).addU32(11).addU16(1).addU32(600).addU8(0).addU8(1).addU8(1).addU16(0).addU8(1).addU32(12).addU16(1).addU32(900).addU8(0).addU8(0).addU8(0)
      .addU8(2).addU16(1328).addU8(1).addU8(2).addU8(3).addU8(4).addU8(0).addU16(0).addU16(0).addU32(0).addU8(1).addU16(1).addString("desc").addU8(0).addU16(0);
    parser.parse(m.toBytes());
    const p = store.page!;
    expect(p.disableReasons).toEqual(["You need premium."]);
    expect(p.offers[0]).toMatchObject({ name: "Frozen Vulpes", show: 1, mountId: 688 });
    expect(p.offers[0]!.subOffers[0]).toMatchObject({ id: 300, price: 870, state: 2, validUntil: 1800000000, basePrice: 1000 });
    expect(p.offers[1]).toMatchObject({ name: "Rune Master", show: 2, outfitId: 1328, colors: [1, 2, 3, 4], configurable: true });
    expect(p.offers[1]!.subOffers[0]).toMatchObject({ id: 11, disabled: true, disableReason: 0, state: 1 });
    expect(p.offers[1]!.subOffers[1]).toMatchObject({ id: 12, price: 900, disabled: false });
    expect(store.imageUrl("x.png")).toBe("64/x.png");
  });

  it("pacotes do client: abrir, acoes com a cauda de 2 bytes, comprar, historico", () => {
    expect([...encodeOpenStore()]).toEqual([0xfa, 0, 0, 0]);
    expect([...encodeStoreOffers(StoreAction.OpenHome)]).toEqual([0xfb, 0, 0, 0]);
    expect([...encodeStoreOffers(StoreAction.OpenCategory, "Outfits", "")]).toEqual([0xfb, 2, 7, 0, ...Buffer.from("Outfits"), 0, 0, 0, 0]);
    expect([...encodeStoreOffers(StoreAction.OpenOffer, 300)]).toEqual([0xfb, 4, 44, 1, 0, 0, 0, 0]);
    expect([...encodeStoreOffers(StoreAction.OpenSearch, "ab")]).toEqual([0xfb, 5, 2, 0, 97, 98, 0, 0]);
    expect([...encodeBuyStoreOffer(300)]).toEqual([0xfc, 44, 1, 0, 0, 0]);
    expect([...encodeBuyStoreOffer(11, 1, "Bob")]).toEqual([0xfc, 11, 0, 0, 0, 1, 3, 0, 66, 111, 98]);
    expect([...encodeOpenTransactionHistory(10)]).toEqual([0xfd, 10]);
    expect([...encodeRequestTransactionHistory(2, 10)]).toEqual([0xfe, 2, 0, 0, 0, 10]);
  });
});

describe("vitrine: addons e icone de moeda", () => {
  it("oferta de outfit desenha com os 2 addons; Retro (962..975) sem addon", () => {
    // o 0xFC nao manda addon nenhum; todo outfit da loja tem addon 3 no catalogo, menos
    // os Retro — a mesma excecao que o servidor faz no 0xC8
    expect(storeOfferAddons(2604)).toBe(3);
    expect(storeOfferAddons(1874)).toBe(3);
    expect(storeOfferAddons(961)).toBe(3);
    expect(storeOfferAddons(962)).toBe(0);
    expect(storeOfferAddons(975)).toBe(0);
    expect(storeOfferAddons(976)).toBe(3);
  });

  it("abrir categoria: o NOME vai na 1a string e a 2a vai vazia (o Canary ignora a 2a)", () => {
    // mandar o pai na 1a string fazia o getCategoryByName devolver a primeira subclasse
    // dele, e toda subcategoria de Cosmetics abria "Exclusive Outfits"
    const m = encodeStoreOffers(StoreAction.OpenCategory, "Mounts", "");
    expect(m[0]).toBe(0xfb);
    expect(m[1]).toBe(StoreAction.OpenCategory);
    expect(new DataView(m.buffer, m.byteOffset).getUint16(2, true)).toBe("Mounts".length);
    expect(new TextDecoder().decode(m.slice(4, 4 + 6))).toBe("Mounts");
    // string vazia (u16 0) + cauda de 2 bytes (sort, serviceType)
    expect([...m.slice(10)]).toEqual([0, 0, 0, 0]);
  });

  it("icone de moeda sai de 64/, como o resto do acervo (na raiz da 404)", () => {
    const store = new Store();
    store.imagesUrl = "https://updates.elysera.online/store/";
    expect(store.coinIconUrl(1)).toBe("https://updates.elysera.online/store/64/Tibia_Coins_Small.png");
    expect(store.coinIconUrl(0)).toBe("https://updates.elysera.online/store/64/Transferable_Tibia_Coins.png");
  });

  it("pagina nova nao derruba o `loading`: quem libera a janela e' a UI depois de pintar", () => {
    const store = new Store();
    store.loading = true;
    store.setPage({ name: "Outfits", redirectId: 0, disableReasons: [], offers: [], banners: [], bannerDelay: 0, tooManyResults: false });
    expect(store.loading).toBe(true);
    expect(store.ready).toBe(false);
  });
});

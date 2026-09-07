/** acao da oferta (MarketAction_t) */
export const MarketAction = { Buy: 0, Sell: 1 } as const;
/** var do 0xF9 / browseId do 0xF5 */
export const MarketRequest = { OwnHistory: 1, OwnOffers: 2, ItemBrowse: 3 } as const;
/** estado de oferta no historico */
export const OFFER_STATE_NAMES: Record<number, string> = { 0: "ativa", 1: "cancelada", 2: "expirada", 3: "aceita", 255: "aceita" };

/** categorias do appearances (flag mk) — nomes do gamelib/market.lua do OTClient */
export const MARKET_CATEGORY_NAMES: Record<number, string> = {
  1: "Armors", 2: "Amulets", 3: "Boots", 4: "Containers", 5: "Decoration", 6: "Food", 7: "Helmets and Hats", 8: "Legs", 9: "Others",
  10: "Potions", 11: "Rings", 12: "Runes", 13: "Shields", 14: "Tools", 15: "Valuables", 16: "Ammunition", 17: "Axes", 18: "Clubs",
  19: "Distance Weapons", 20: "Swords", 21: "Wands and Rods", 22: "Premium Scrolls", 23: "Tibia Coins", 24: "Creature Products",
  25: "Quivers", 26: "Soul Cores", 27: "Fist Weapons", 28: "Unknown", 29: "Unknown", 30: "Gold", 31: "Unassigned",
};

/** rotulos das 26 descricoes do 0xF8, NA ORDEM QUE O CANARY MANDA (sendMarketDetail), nao a do enum do OTClient */
export const MARKET_DETAIL_LABELS = [
  "Armor", "Attack", "Container", "Defense", "Description", "Expires", "Combat", "Min. level", "Min. magic level", "Vocation", "Rune",
  "Ability", "Charges", "Weapon type", "Weight", "Augment", "Imbuing slots", "Magic shield", "Cleave", "Reflection", "Perfect shot",
  "Classification", "Elemental bond", "Mantra", "Imbuement effect", "Tier",
];

export interface MarketOffer {
  timestamp: number;
  counter: number;
  action: number;
  itemId: number;
  tier: number;
  amount: number;
  price: bigint;
  /** so' no browse por item ("" = anonimo) */
  playerName: string;
  /** so' no historico (OFFER_STATE_NAMES) */
  state: number;
}

export interface MarketStats { transactions: number; total: bigint; highest: bigint; lowest: bigint }
export interface MarketDetail { itemId: number; tier: number; descriptions: Array<[string, string]>; buyStats: MarketStats[]; sellStats: MarketStats[] }
export interface DepotItem { itemId: number; tier: number; count: number }

/** Estado do market (0xF6 entrar, 0xF9 ofertas, 0xF8 ficha, 0xF7 sair). */
export class Market {
  open = false;
  /** ofertas proprias ativas (limite do servidor) */
  offersCount = 0;
  /** o que esta' no depot e pode ser vendido */
  depotItems: DepotItem[] = [];
  /** ultimo browse: var + item */
  browsing: { request: number; itemId: number; tier: number } | null = null;
  buyOffers: MarketOffer[] = [];
  sellOffers: MarketOffer[] = [];
  ownOffers: MarketOffer[] = [];
  history: MarketOffer[] = [];
  detail: MarketDetail | null = null;

  enter(offersCount: number, depotItems: DepotItem[]): void { this.open = true; this.offersCount = offersCount; this.depotItems = depotItems; }
  leave(): void { this.open = false; this.browsing = null; this.buyOffers = []; this.sellOffers = []; this.detail = null; }

  setOffers(request: number, itemId: number, tier: number, buy: MarketOffer[], sell: MarketOffer[]): void {
    if (request === MarketRequest.OwnOffers) { this.ownOffers = [...buy, ...sell]; return; }
    if (request === MarketRequest.OwnHistory) { this.history = [...buy, ...sell]; return; }
    this.browsing = { request, itemId, tier };
    this.buyOffers = buy;
    this.sellOffers = sell;
  }

  setDetail(detail: MarketDetail): void { this.detail = detail; }

  depotCount(itemId: number, tier = 0): number { return this.depotItems.find((d) => d.itemId === itemId && d.tier === tier)?.count ?? 0; }
}

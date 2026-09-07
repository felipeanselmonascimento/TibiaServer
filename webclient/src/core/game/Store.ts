/** GameStore.ActionType do Canary (byte 1 do 0xFB do client) */
export const StoreAction = { OpenHome: 0, OpenPremiumBoost: 1, OpenCategory: 2, OpenUsefulThings: 3, OpenOffer: 4, OpenSearch: 5 } as const;
/** GameStore.ConverType (como a oferta e' desenhada) — numeracao do CANARY (o const.h do OTClient troca outfit/item) */
export const StoreShow = { None: 0, Mount: 1, Outfit: 2, Item: 3, Hireling: 4 } as const;
/** GameStore.States */
export const StoreState = { None: 0, New: 1, Sale: 2, Timed: 3 } as const;
/** tipo de moeda da oferta: 0 = tibia coin (transferivel), 1 = normal */
export const StoreCoinType = { Transferable: 0, Normal: 1 } as const;

export interface StoreCategory { name: string; state: number; icons: string[]; parent: string }

export interface StoreSubOffer {
  id: number;
  count: number;
  price: number;
  coinType: number;
  disabled: boolean;
  /** indice em StorePage.disableReasons (-1 = nenhum) */
  disableReason: number;
  state: number;
  validUntil: number;
  basePrice: number;
}

export interface StoreOffer {
  name: string;
  subOffers: StoreSubOffer[];
  show: number;
  icon: string;
  mountId: number;
  itemId: number;
  outfitId: number;
  /** hireling: outfits macho/femea */
  maleOutfitId: number;
  femaleOutfitId: number;
  colors: [number, number, number, number];
  tryOnType: number;
  collection: number;
  popularity: number;
  newUntil: number;
  configurable: boolean;
}

export interface StoreBanner { image: string; type: number; offerId: number }

/** Uma pagina de ofertas (0xFC): categoria normal ou "Home" (ofertas simples + banners). */
export interface StorePage {
  name: string;
  redirectId: number;
  disableReasons: string[];
  offers: StoreOffer[];
  banners: StoreBanner[];
  bannerDelay: number;
  tooManyResults: boolean;
}

export interface StoreHistoryEntry { time: number; mode: number; amount: number; coinType: number; description: string }

/** Estado da loja (0xFB/0xFC/0xFD/0xFE/0xE0/0xE1/0xDF/0xF2). */
export class Store {
  open = false;
  /** URL base das imagens (login) — as ofertas mandam so' o nome do arquivo */
  imagesUrl = "";
  coinsPacketSize = 0;
  categories: StoreCategory[] = [];
  page: StorePage | null = null;
  history: { page: number; pages: number; entries: StoreHistoryEntry[] } | null = null;
  coins = 0;
  transferableCoins = 0;
  auctionCoins = 0;
  /** servidor esta' recalculando o saldo (0xF2 acao 0) */
  updating = false;
  lastError: { type: number; message: string } | null = null;
  purchaseMessage = "";
  /** o servidor quer mais dados para fechar a compra (0xE1): nome (1) / hireling (3) */
  purchaseRequest: { offerId: number; type: number } | null = null;
  loading = false;

  setCategories(list: StoreCategory[]): void { this.categories = list; this.open = true; }
  setPage(page: StorePage): void { this.page = page; this.loading = false; }
  setCoins(coins: number, transferable: number, auction: number): void { this.coins = coins; this.transferableCoins = transferable; this.auctionCoins = auction; }
  close(): void { this.open = false; this.page = null; this.lastError = null; this.purchaseMessage = ""; this.purchaseRequest = null; }

  imageUrl(icon: string): string { return icon ? `${this.imagesUrl}64/${icon}` : ""; }
  /** icones de moeda ficam na RAIZ do acervo (nao em 64/): Tibia_Coins_Small.png / Transferable_Tibia_Coins.png */
  coinIconUrl(coinType: number): string { return `${this.imagesUrl}${coinType === 1 ? "Tibia_Coins_Small.png" : "Transferable_Tibia_Coins.png"}`; }
  /** categorias raiz e as filhas de cada uma (o 0xFB manda tudo numa lista com `parent`) */
  roots(): StoreCategory[] { return this.categories.filter((c) => !c.parent); }
  children(name: string): StoreCategory[] { return this.categories.filter((c) => c.parent === name); }
}

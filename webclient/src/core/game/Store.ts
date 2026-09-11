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

/**
 * Addons que o desenho de uma oferta de outfit deve mostrar. O 0xFC nao manda addon
 * nenhum (`senders.lua` escreve looktype + as 4 cores do jogador e para ai'), mas TODO
 * outfit vendido na loja vem com `addon = 3` no catalogo — menos os Retro, que nao tem
 * addon. E' a mesma regra que o proprio servidor aplica no 0xC8 (`sendOutfitWindow`:
 * addons 3, salvo looktype 962..975). Sem isso a vitrine mostra o outfit pelado, que e'
 * justamente a versao que ninguem quer comprar.
 */
export const RETRO_OUTFIT_FIRST = 962;
export const RETRO_OUTFIT_LAST = 975;
export function storeOfferAddons(lookType: number): number {
  return lookType >= RETRO_OUTFIT_FIRST && lookType <= RETRO_OUTFIT_LAST ? 0 : 3;
}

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
  /**
   * A janela so' aparece quando a loja esta' PRONTA: categorias + primeira pagina
   * chegaram e as primeiras ofertas ja' foram pintadas (a UI chama `session.storeReady`).
   * Abrir antes disso punha uma vitrine vazia na tela e travava o jogo enquanto dezenas
   * de outfits decodificavam folha de sprite. Ate' la' fica o overlay de "carregando".
   */
  ready = false;
  /** progresso do aquecimento, para o overlay ("12/80 ofertas") */
  warmProgress = "";

  setCategories(list: StoreCategory[]): void { this.categories = list; this.open = true; }
  /**
   * Pagina nova (0xFC). NAO derruba o `loading`: quem faz isso e' a UI, depois de
   * pintar as primeiras ofertas — ver `ready`.
   */
  setPage(page: StorePage): void { this.page = page; }
  setCoins(coins: number, transferable: number, auction: number): void { this.coins = coins; this.transferableCoins = transferable; this.auctionCoins = auction; }
  close(): void { this.open = false; this.ready = false; this.loading = false; this.warmProgress = ""; this.page = null; this.lastError = null; this.purchaseMessage = ""; this.purchaseRequest = null; }

  /**
   * Arte da oferta. O acervo tem uma pasta por tamanho (13/, 32/, 64/) e a oferta usa
   * a de 64. Nome que JA' vem com pasta passa direto: os banners da Home saem do
   * servidor como "64/banner_x.png" (gamestore.lua) e prefixar de novo dava
   * `.../store/64/64/banner_x.png` — 404, os quatro quadrados vazios da vitrine.
   */
  imageUrl(icon: string): string { return icon ? `${this.imagesUrl}${icon.includes("/") ? "" : "64/"}${icon}` : ""; }
  /**
   * Icone da arvore de categorias: vem da pasta de 13 px, que e' onde o acervo tem
   * TODOS eles (no 64/ so' existem 11 dos 31 — dai metade das abas sem icone). E' o
   * tamanho que o cliente oficial usa na lista.
   */
  categoryIconUrl(icon: string): string { return icon ? `${this.imagesUrl}${icon.includes("/") ? "" : "13/"}${icon}` : ""; }
  /**
   * Icone de moeda. Fica em `64/` como todo o resto do acervo — a raiz da 404 (conferido
   * em updates.elysera.online/store), e era esse o quadradinho quebrado ao lado do preco.
   */
  coinIconUrl(coinType: number): string { return this.imageUrl(coinType === 1 ? "Tibia_Coins_Small.png" : "Transferable_Tibia_Coins.png"); }
  /** categorias raiz e as filhas de cada uma (o 0xFB manda tudo numa lista com `parent`) */
  roots(): StoreCategory[] { return this.categories.filter((c) => !c.parent); }
  children(name: string): StoreCategory[] { return this.categories.filter((c) => c.parent === name); }
}

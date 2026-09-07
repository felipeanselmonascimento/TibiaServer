export interface Outfit {
  /** looktype de criatura (0 = usa lookTypeEx: item ou invisivel) */
  lookType: number;
  /** item id quando lookType == 0; 0 = invisivel */
  lookTypeEx: number;
  head: number;
  body: number;
  legs: number;
  feet: number;
  addons: number;
  mount: number;
  /** extras do modo OTCR (attachedeffects.xml): 0/"" quando nao ha' */
  wings: number;
  aura: number;
  effect: number;
  shader: string;
}

export const EMPTY_OUTFIT: Readonly<Outfit> = Object.freeze({
  lookType: 0, lookTypeEx: 0, head: 0, body: 0, legs: 0, feet: 0, addons: 0, mount: 0, wings: 0, aura: 0, effect: 0, shader: "",
});

/** cores de outfit (Outfit::getColor do OTClient): 7 linhas x 19 colunas = 133 */
export const OUTFIT_COLOR_ROWS = 7;
export const OUTFIT_COLOR_COLUMNS = 19;
export const OUTFIT_COLORS = OUTFIT_COLOR_ROWS * OUTFIT_COLOR_COLUMNS;

/**
 * Entrada de uma lista da janela de outfit (0xC8). `mode`: 0 = disponivel,
 * 1 = so' na loja (o wire traz o offerId, ignorado), 2/3 = tooltips fixos do
 * client oficial (golden/royal outfit — o Canary manda addons=3 nesses).
 */
export interface OutfitChoice { id: number; name: string; addons: number; mode: number }
export interface MountChoice { id: number; name: string; mode: number }
export interface FamiliarChoice { id: number; name: string; mode: number }
/** wings/auras/effects/shaders do modo OTCR: (id, nome) — o 0xD3 devolve o id (shader vai pelo NOME) */
export interface AttachedChoice { id: number; name: string }

/** Tudo que o servidor manda no 0xC8 (ChooseOutfit): o que o jogador pode vestir. */
export interface OutfitWindowData {
  current: Outfit;
  /** cores da montaria (o Canary manda mas nao usa em 15.25 — guardadas para o eco no 0xD3) */
  mountColors: [number, number, number, number];
  familiar: number;
  outfits: OutfitChoice[];
  mounts: MountChoice[];
  familiars: FamiliarChoice[];
  mounted: boolean;
  randomizeMount: boolean;
  wings: AttachedChoice[];
  auras: AttachedChoice[];
  effects: AttachedChoice[];
  shaders: AttachedChoice[];
}

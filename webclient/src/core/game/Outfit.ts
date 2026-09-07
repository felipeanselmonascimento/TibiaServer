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
}

export const EMPTY_OUTFIT: Readonly<Outfit> = Object.freeze({
  lookType: 0, lookTypeEx: 0, head: 0, body: 0, legs: 0, feet: 0, addons: 0, mount: 0,
});

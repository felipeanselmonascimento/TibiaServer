/** Classe do bestiario (0xD5): nome + total de criaturas + quantas o jogador ja' desbloqueou. */
export interface BestiaryClass { index: number; name: string; count: number; unlocked: number }

/** Linha da visao geral de uma classe (0xD6): progresso 0..4 (0 = nunca matou) */
export interface BestiaryOverviewEntry { raceId: number; progress: number; occurrence: number; animusBonus: number }

export interface BestiaryLoot { itemId: number; difficulty: number; special: number; name: string; stackable: boolean }

/** Ficha da criatura (0xD7); campos de estagio superior ficam null ate' o jogador chegar la'. */
export interface BestiaryMonster {
  raceId: number;
  className: string;
  currentLevel: number;
  animusBonus: number;
  animusPoints: number;
  kills: number;
  firstUnlock: number;
  secondUnlock: number;
  toUnlock: number;
  stars: number;
  occurrence: number;
  loot: BestiaryLoot[];
  stats: { charmPoints: number; attackMode: number; maxHealth: number; experience: number; speed: number; armor: number; mitigation: number } | null;
  /** id do elemento (ELEMENT_NAMES) -> % de dano recebido (100 = neutro) */
  elements: Array<[number, number]> | null;
  location: string;
}

export const ELEMENT_NAMES: Record<number, string> = { 0: "Physical", 1: "Fire", 2: "Earth", 3: "Energy", 4: "Ice", 5: "Holy", 6: "Death", 7: "Healing" };
export const OCCURRENCE_NAMES = ["Common", "Uncommon", "Rare", "Very Rare"];
export const ATTACK_MODE_NAMES = ["Melee", "Distance", "No attack"];

/** Charm (0xD8, >= 14.10): tier 0 = trancado; `assigned` = tem criatura escolhida */
export interface CharmData { id: number; tier: number; assigned: boolean; raceId: number; removeCost: number }

/** acoes do 0xE4 (IOBestiary::sendBuyCharmRune) */
export const CharmAction = { Unlock: 0, Assign: 1, Remove: 2, ResetAll: 3 } as const;

/** catalogo dos charms (data/scripts/systems/bestiary_charms.lua): id -> [nome, major?] */
export const CHARM_CATALOG: Array<[string, boolean]> = [
  ["Wound", true], ["Enflame", true], ["Poison", true], ["Freeze", true], ["Zap", true], ["Curse", true],
  ["Cripple", false], ["Parry", true], ["Dodge", true], ["Adrenaline Burst", false], ["Numb", false], ["Cleanse", false],
  ["Bless", false], ["Scavenge", false], ["Gut", false], ["Low Blow", true], ["Divine Wrath", true], ["Vampiric Embrace", false],
  ["Void's Call", false], ["Savage Blow", true], ["Fatal Hold", false], ["Void Inversion", false], ["Carnage", true],
  ["Overpower", true], ["Overflux", true],
];
export function charmName(id: number): string { return CHARM_CATALOG[id]?.[0] ?? `Charm #${id}`; }
export function charmIsMajor(id: number): boolean { return CHARM_CATALOG[id]?.[1] ?? true; }

/** Criatura no tracker (0xB9): kills e os 3 marcos; `completed` = estagio 4 */
export interface TrackedCreature { raceId: number; kills: number; stages: [number, number, number]; completed: boolean }

/** Estado do bestiario e dos charms. Puro; parser alimenta, UI le. */
export class Bestiary {
  classes: BestiaryClass[] = [];
  /** por nome de classe (o 0xD6 ecoa o nome pedido; busca por ids volta com "") */
  readonly overviews = new Map<string, BestiaryOverviewEntry[]>();
  readonly monsters = new Map<number, BestiaryMonster>();
  animusPoints = 0;
  charms: CharmData[] = [];
  resetAllCharmsCost = 0;
  availableCharmSlots = 0;
  /** race ids com bestiario completo (podem receber charm) */
  finishedRaceIds: number[] = [];
  tracker: TrackedCreature[] = [];
  bossTracker: TrackedCreature[] = [];
  loaded = false;

  setClasses(classes: BestiaryClass[]): void { this.classes = classes; this.loaded = true; }
  setOverview(name: string, entries: BestiaryOverviewEntry[], animusPoints: number): void { this.overviews.set(name, entries); this.animusPoints = animusPoints; }
  setMonster(m: BestiaryMonster): void { this.monsters.set(m.raceId, m); }
  setCharms(resetAllCost: number, charms: CharmData[], slots: number, finished: number[]): void {
    this.resetAllCharmsCost = resetAllCost; this.charms = charms; this.availableCharmSlots = slots; this.finishedRaceIds = finished;
  }
  setTracker(isBoss: boolean, list: TrackedCreature[]): void { if (isBoss) this.bossTracker = list; else this.tracker = list; }
  isTracked(raceId: number): boolean { return this.tracker.some((t) => t.raceId === raceId); }
}

/** progresso 1..4 -> estrelas cheias (o 0xD6 manda 0 para nunca morta; a ficha tem piso 1) */
export function progressStars(level: number): number { return Math.max(0, Math.min(4, level)); }

import type { Outfit } from "./Outfit";

/** estados do slot (PreyDataState_t do Canary / Otc::PreyState_t) */
export const PreyState = { Locked: 0, Inactive: 1, Active: 2, Selection: 3, SelectionChangeMonster: 4, ListSelection: 5, WildcardSelection: 6 } as const;
/** bonus (PreyBonus_t) */
export const PreyBonus = { Damage: 0, Defense: 1, Experience: 2, Loot: 3 } as const;
/** acoes do 0xEB (PreyAction_t) */
export const PreyAction = { ListReroll: 0, BonusReroll: 1, MonsterSelection: 2, ListAllCards: 3, ListAllSelection: 4, Option: 5 } as const;
/** opcao do slot (PreyOption_t): 1 = reroll automatico, 2 = travado */
export const PreyOption = { None: 0, AutomaticReroll: 1, Locked: 2 } as const;

export const PREY_SLOTS = 3;

export const PREY_BONUS_NAMES: Record<number, string> = { 0: "Damage Boost", 1: "Damage Reduction", 2: "Bonus XP", 3: "Improved Loot" };

export interface PreyMonster { name: string; outfit: Outfit }
export interface PreyBonusInfo { type: number; value: number; grade: number }

/** Um slot de prey como o 0xE8 descreve (campos ausentes ficam no default). */
export interface PreySlot {
  id: number;
  state: number;
  /** locked: 1 = pode desbloquear (premium) */
  unlockState: number;
  /** ativo: o monstro escolhido */
  monster: PreyMonster | null;
  /** selecao: os 9 candidatos */
  monsters: PreyMonster[];
  /** list selection / wildcard: race ids do bestiario */
  raceIds: number[];
  bonus: PreyBonusInfo | null;
  /** segundos restantes do bonus ativo */
  timeLeft: number;
  /** segundos ate' o proximo reroll gratis (0 = ja') */
  nextFreeReroll: number;
  wildcards: number;
  option: number;
}

export function emptyPreySlot(id: number): PreySlot {
  return { id, state: PreyState.Locked, unlockState: 0, monster: null, monsters: [], raceIds: [], bonus: null, timeLeft: 0, nextFreeReroll: 0, wildcards: 0, option: 0 };
}

/** Estado do sistema de prey: 3 slots + precos (0xE9). */
export class Prey {
  readonly slots: PreySlot[] = [emptyPreySlot(0), emptyPreySlot(1), emptyPreySlot(2)];
  /** reroll da lista em gold; bonus reroll e "list all" em wildcards */
  rerollPrice = 0;
  bonusRerollWildcards = 0;
  listAllWildcards = 0;
  /** ja' recebeu algum 0xE8 */
  loaded = false;

  setSlot(slot: PreySlot): void {
    if (slot.id < 0 || slot.id >= PREY_SLOTS) return;
    this.slots[slot.id] = slot;
    this.loaded = true;
  }

  setTimeLeft(id: number, seconds: number): void {
    const s = this.slots[id];
    if (s) s.timeLeft = seconds;
  }

  setPrices(rerollPrice: number, bonusRerollWildcards: number, listAllWildcards: number): void {
    this.rerollPrice = rerollPrice;
    this.bonusRerollWildcards = bonusRerollWildcards;
    this.listAllWildcards = listAllWildcards;
  }
}

/** "hh:mm" do prey.lua (0 = Free) */
export function formatPreyTime(seconds: number): string {
  if (seconds <= 0) return "Free";
  const h = Math.floor(seconds / 3600);
  const m = Math.floor(seconds / 60 - h * 60);
  return `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}`;
}

export function preyBonusText(b: PreyBonusInfo | null): string {
  if (!b) return "No active bonus.";
  switch (b.type) {
    case PreyBonus.Damage: return `You deal +${b.value}% extra damage against your prey creature.`;
    case PreyBonus.Defense: return `You take ${b.value}% less damage from your prey creature.`;
    case PreyBonus.Experience: return `Killing your prey creature rewards +${b.value}% extra XP.`;
    case PreyBonus.Loot: return `Your prey creature has a +${b.value}% chance to drop additional loot.`;
    default: return "No active bonus.";
  }
}

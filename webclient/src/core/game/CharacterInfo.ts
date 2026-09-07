import type { Outfit } from "./Outfit";
import type { Item } from "./Thing";

/** tipos do 0xDA (CyclopediaCharacterInfoType_t do Canary); 2 e 12 nao sao mandados */
export const CharacterInfoType = {
  BaseInformation: 0, GeneralStats: 1, CombatStats: 2, RecentDeaths: 3, RecentPvpKills: 4, Achievements: 5, ItemSummary: 6,
  OutfitsMounts: 7, StoreSummary: 8, Inspection: 9, Badges: 10, Titles: 11, Wheel: 12, OffenceStats: 13, DefenceStats: 14, MiscStats: 15,
} as const;

/** ids "hardcoded" de skill do CipBia (HardcodedSkillIds do Canary) */
export const CIPBIA_SKILL_NAMES: Record<number, string> = { 1: "Magic Level", 6: "Shielding", 7: "Distance Fighting", 8: "Sword Fighting", 9: "Club Fighting", 10: "Axe Fighting", 11: "Fist Fighting", 13: "Fishing" };
/** CipbiaElement_t */
export const CIPBIA_ELEMENT_NAMES: Record<number, string> = { 0: "Physical", 1: "Fire", 2: "Earth", 3: "Energy", 4: "Ice", 5: "Holy", 6: "Death", 7: "Healing", 8: "Drown", 9: "Life Drain", 10: "Mana Drain", 11: "Agony", 12: "Undefined" };

export interface CharacterBaseInfo { name: string; vocation: string; level: number; outfit: Outfit; title: string }

export interface CharacterSkill { id: number; level: number; base: number; loyalty: number; percent: number }
export interface CharacterGeneralStats {
  experience: bigint; level: number; levelPercent: number; baseXpGain: number; lowLevelBonus: number; xpBoostPercent: number;
  staminaBonus: number; xpBoostTime: number; canBuyXpBoost: boolean; health: number; maxHealth: number; mana: number; maxMana: number;
  soul: number; staminaMinutes: number; regeneration: number; offlineTraining: number; speed: number; baseSpeed: number;
  capacity: number; baseCapacity: number; freeCapacity: number; magicLevel: number; baseMagicLevel: number; loyaltyMagicLevel: number; magicLevelPercent: number;
  skills: CharacterSkill[];
  /** magia especializada por elemento (CipBia) */
  specializedMagic: Array<[number, number]>;
}

export interface RecentDeath { timestamp: number; cause: string }
export interface RecentPvpKill { timestamp: number; description: string; status: number }
export interface PagedList<T> { page: number; pages: number; entries: T[] }

export interface CharacterAchievement { id: number; timestamp: number; secret: boolean; name: string; description: string; grade: number }
export interface CharacterAchievements { points: number; secretsUnlocked: number; list: CharacterAchievement[] }

export interface ItemSummaryEntry { itemId: number; tier: number; amount: number }
export interface CharacterItemSummary { inventory: ItemSummaryEntry[]; store: ItemSummaryEntry[]; stash: ItemSummaryEntry[]; depot: ItemSummaryEntry[]; inbox: ItemSummaryEntry[] }

export interface AppearanceEntry { id: number; name: string; addons: number; type: number; current: boolean }
export interface CharacterAppearances { outfits: AppearanceEntry[]; colors: [number, number, number, number]; mounts: AppearanceEntry[]; mountColors: [number, number, number, number]; familiars: AppearanceEntry[] }

export interface CharacterStoreSummary {
  xpBoostTime: number; dailyRewardXpBoostTime: number; blessings: Array<{ name: string; obtained: number }>; preySlots: number; preyWildcards: number;
  permanentWeeklyTask: boolean; instantRewards: number; charmExpansion: boolean; hirelings: number; hirelingSkills: number[]; hirelingOutfits: number[];
  houseItems: Array<{ itemId: number; name: string; count: number }>;
}

export interface InspectionItem { slot: number; name: string; item: Item; imbuements: number[]; descriptions: Array<[string, string]> }
export interface CharacterInspection { items: InspectionItem[]; playerName: string; outfit: Outfit; descriptions: Array<[string, string]> }

export interface CharacterBadges { showAccount: boolean; online: boolean; premium: boolean; loyaltyTitle: string; badges: Array<{ id: number; name: string }> }
export interface CharacterTitle { id: number; name: string; description: string; permanent: boolean; unlocked: boolean }
export interface CharacterTitles { current: number; titles: CharacterTitle[] }

export interface ElementValue { element: number; value: number }
export interface SkillBonus { skillId: number; a: number; b: number }
export interface CharacterOffenceStats {
  critChance: { total: number; equipment: number; flat: number; imbuement: number; wheel: number; concoction: number };
  critDamage: { total: number; equipment: number; flat: number; imbuement: number; wheel: number; concoction: number };
  lifeLeech: { total: number; equipment: number; imbuement: number; wheel: number; event: number };
  manaLeech: { total: number; equipment: number; imbuement: number; wheel: number; event: number };
  onslaught: { total: number; base: number; bonus: number; event: number };
  cleave: number; perfectShot: number[]; flatDamage: { total: number; base: number; wheel: number };
  weapon: { attack: number; flatModifier: number; damage: number; skillType: number; skillLevel: number; skillModifier: number; element: number; elementDamage: number; elementType: number };
  accuracy: Array<{ range: number; chance: number }>;
  powerfulFoes: number; specificTargets: Array<{ name: string; value: number }>;
  critChanceElements: ElementValue[]; runeCritChance: number; autoAttackCritChance: number;
  critDamageElements: ElementValue[]; runeCritDamage: number; autoAttackCritDamage: number;
  lifeGainHit: number; manaGainHit: number; lifeGainKill: number; manaGainKill: number;
  extraDamageSkills: SkillBonus[]; extraDamageSpells: SkillBonus[]; extraHealingSpells: SkillBonus[];
  damageHighHp: number; damageLowHp: number; armorPenetration: number; elementalPierce: ElementValue[];
}
export interface CharacterDefenceStats {
  dodge: { total: number; base: number; bonus: number; wheel: number };
  magicShieldCapacity: number; magicShieldFlat: number; magicShieldPercent: number;
  reflectPhysical: number; armor: number; mantra: number; defense: number; defenseEquipment: number; defenseSkillType: number; shieldingSkill: number; defenseWheel: number;
  mitigation: { total: number; base: number; equipment: number; shield: number; wheel: number };
  resistances: ElementValue[];
}
export interface TimedEffect { id: number; duration: number }
export interface Augment { spellId: number; type: number; value: number }
export interface CharacterMiscStats {
  momentum: { total: number; base: number; bonus: number; wheel: number };
  transcendence: { total: number; base: number; bonus: number; wheel: number };
  amplification: { total: number; base: number; bonus: number };
  blessings: number; totalBlessings: number;
  concoctions: TimedEffect[]; foods: TimedEffect[];
  weaponAugments: Augment[]; wheelAugments: Augment[]; equippedAugments: Augment[];
}

/** Tudo que a Cyclopedia > Character recebe; cada aba chega num 0xDA separado. */
export class CharacterInfo {
  base: CharacterBaseInfo | null = null;
  general: CharacterGeneralStats | null = null;
  deaths: PagedList<RecentDeath> | null = null;
  pvpKills: PagedList<RecentPvpKill> | null = null;
  achievements: CharacterAchievements | null = null;
  items: CharacterItemSummary | null = null;
  appearances: CharacterAppearances | null = null;
  store: CharacterStoreSummary | null = null;
  inspection: CharacterInspection | null = null;
  badges: CharacterBadges | null = null;
  titles: CharacterTitles | null = null;
  offence: CharacterOffenceStats | null = null;
  defence: CharacterDefenceStats | null = null;
  misc: CharacterMiscStats | null = null;
  /** tipo -> codigo de erro do servidor (1 sem dados, 2/3 sem permissao) */
  readonly errors = new Map<number, number>();

  has(type: number): boolean {
    switch (type) {
      case CharacterInfoType.BaseInformation: return this.base !== null;
      case CharacterInfoType.GeneralStats: return this.general !== null;
      case CharacterInfoType.RecentDeaths: return this.deaths !== null;
      case CharacterInfoType.RecentPvpKills: return this.pvpKills !== null;
      case CharacterInfoType.Achievements: return this.achievements !== null;
      case CharacterInfoType.ItemSummary: return this.items !== null;
      case CharacterInfoType.OutfitsMounts: return this.appearances !== null;
      case CharacterInfoType.StoreSummary: return this.store !== null;
      case CharacterInfoType.Inspection: return this.inspection !== null;
      case CharacterInfoType.Badges: return this.badges !== null;
      case CharacterInfoType.Titles: return this.titles !== null;
      case CharacterInfoType.OffenceStats: return this.offence !== null;
      case CharacterInfoType.DefenceStats: return this.defence !== null;
      case CharacterInfoType.MiscStats: return this.misc !== null;
      default: return true;
    }
  }

  clear(): void {
    this.base = null; this.general = null; this.deaths = null; this.pvpKills = null; this.achievements = null; this.items = null;
    this.appearances = null; this.store = null; this.inspection = null; this.badges = null; this.titles = null;
    this.offence = null; this.defence = null; this.misc = null; this.errors.clear();
  }
}

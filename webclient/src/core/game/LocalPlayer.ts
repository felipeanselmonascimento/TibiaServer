import { Creature, type Item } from "./Thing";
import { conditionsOf, type ConditionIcon } from "./PlayerConditions";
import type { Position } from "./Position";

export interface PlayerStats {
  health: number;
  maxHealth: number;
  mana: number;
  maxMana: number;
  manaShield: number;
  maxManaShield: number;
  freeCapacity: number;
  totalCapacity: number;
  experience: bigint;
  level: number;
  levelPercent: number;
  magicLevel: number;
  magicLevelPercent: number;
  soul: number;
  stamina: number;
  baseSpeed: number;
  regenerationTime: number;
  offlineTrainingTime: number;
  /** XP boost da loja: % em cima e segundos restantes no ultimo 0xA0 (o relogio local desconta a partir de `xpBoostAt`) */
  xpBoostPercent: number;
  xpBoostTime: number;
  xpBoostAt: number;
}

export interface SkillInfo { level: number; baseLevel: number; percent: number }

export const InventorySlot = {
  Head: 1, Neck: 2, Back: 3, Body: 4, Right: 5, Left: 6, Legs: 7, Feet: 8, Ring: 9, Ammo: 10,
} as const;
export const INVENTORY_SLOTS = 10;
/** slot 11 = purse (Store Inbox): onde chegam as compras da loja e onde a Loot Pouch mora */
export const INVENTORY_SLOT_PURSE = 11;

/** tipos do 0xEE (Otc::ResourceTypes_t) que a UI usa */
export const ResourceType = {
  BankBalance: 0, GoldEquipped: 1, PreyWildcards: 10, DailyRewardStreak: 20, Charm: 30, TaskHunting: 50,
  ForgeDust: 70, ForgeSliver: 71, ForgeCores: 72, WheelPoints: 80,
} as const;

/** O personagem local: a criatura + os dados que so' ele recebe (stats, skills, inventario, prewalk). */
export class LocalPlayer extends Creature {
  known = false;
  premium = false;
  states = 0n;
  /** cooldown por spell (0xA4) e por grupo (0xA5): timestamp (ms) em que libera */
  readonly spellCooldowns = new Map<number, number>();
  readonly groupCooldowns = new Map<number, number>();
  /** ids (client) das spells que o servidor diz que o personagem conhece (0x9F) */
  knownSpells: number[] = [];
  /** IconPz do OTClient (const.h): bit 14 dos player states */
  get isInPz(): boolean { return (this.states & (1n << 14n)) !== 0n; }
  /** os icones de condicao acesos (0xA2), na ordem do client oficial */
  /** fome so' depois do 1o 0xA0 (maxHealth > 0): antes dele o regenerationTime e' 0 por nao ter chegado */
  get conditions(): ConditionIcon[] { return conditionsOf(this.states, this.stats.maxHealth > 0 && this.stats.regenerationTime === 0); }
  /** saldos do 0xEE por tipo (ResourceType); u64 do wire cabe em number para o que a UI mostra */
  readonly resources = new Map<number, number>();
  serverBeat = 50;
  canReportBugs = false;
  stats: PlayerStats = {
    health: 0, maxHealth: 0, mana: 0, maxMana: 0, manaShield: 0, maxManaShield: 0,
    freeCapacity: 0, totalCapacity: 0, experience: 0n, level: 0, levelPercent: 0,
    magicLevel: 0, magicLevelPercent: 0, soul: 0, stamina: 0, baseSpeed: 0,
    regenerationTime: 0, offlineTrainingTime: 0, xpBoostPercent: 0, xpBoostTime: 0, xpBoostAt: 0,
  };
  /** 0 fist .. 6 fishing */
  skills: SkillInfo[] = [];
  /** speedA/B/C do "new speed law" (0x17) */
  speedFormula: { a: number; b: number; c: number } | null = null;
  /** indice = slot (1..10); 0 fica vazio */
  inventory: Array<Item | null> = new Array(INVENTORY_SLOT_PURSE + 1).fill(null);
  /** prewalk classico: passos previstos ainda nao confirmados pelo 0x6D (o 1o e' o proximo) */
  preWalks: Position[] = [];
  /** posicao prevista (destino do prewalk) — null quando esta' sincronizado com o servidor */
  predictedPosition: Position | null = null;
  walkLockedUntil = 0;
  /** ids de alvo/seguido (0 = nenhum) */
  attackingId = 0;
  followingId = 0;
  chaseMode = 0;
  safeFight = true;
  pvpMode = 0;
  /** monge (0xC1 MonkData): pontos de harmonia (0..5) e estado sereno */
  harmony = 0;
  serene = false;
  /** vocacao (id de client: 3/4 = mago, 5 = monge; +10 = promovido) */
  get isMage(): boolean { const v = this.vocation % 10; return v === 3 || v === 4; }
  get isMonk(): boolean { return this.vocation % 10 === 5; }

  constructor() { super(true); }

  /** onde o jogador "esta'" para a camera e o desenho (previsao vence) */
  get visualPosition(): Position { return this.predictedPosition ?? this.position; }

  /**
   * Creature::stopWalk + LocalPlayer::resetPreWalk: teleporte tambem derruba a PREVISAO.
   * O OTClient tem o failsafe do `adjustInvalidPosEvent` para previsao orfa; aqui o
   * teleporte e' o proprio sinal — previsao no andar velho faria o `visualPosition`
   * (camera e desenho) apontar para um andar onde o jogador nao esta' mais.
   */
  override stopWalk(): void {
    super.stopWalk();
    this.preWalks = [];
    this.predictedPosition = null;
  }

  /**
   * Velocidade calculada da "new speed law" — a MESMA conta do Canary
   * (Creature::getStepDuration: a*ln(stepSpeed + b) + c com o valor que ele manda no
   * wire, sem /2). O OTClient usa speed/2 (herança do wire do TFS, que manda a metade) e
   * subestima: lvl 8 (117) dava 150 -> 1000 ms/tile contra 294 -> 510 ms do servidor.
   */
  calculatedStepSpeed(speed: number): number {
    const f = this.speedFormula;
    if (!f || f.a === 0 || f.b === 0 || f.c === 0) return speed;
    if (speed <= -f.b) return 1;
    return Math.max(1, Math.floor(f.a * Math.log(speed + f.b) + f.c + 0.5));
  }
}

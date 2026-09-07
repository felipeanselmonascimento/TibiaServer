import { Creature } from "./Thing";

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
}

export interface SkillInfo { level: number; baseLevel: number; percent: number }

/** O personagem local: a criatura + os dados que so' ele recebe (stats, skills...). */
export class LocalPlayer extends Creature {
  known = false;
  premium = false;
  states = 0n;
  serverBeat = 50;
  canReportBugs = false;
  stats: PlayerStats = {
    health: 0, maxHealth: 0, mana: 0, maxMana: 0, manaShield: 0, maxManaShield: 0,
    freeCapacity: 0, totalCapacity: 0, experience: 0n, level: 0, levelPercent: 0,
    magicLevel: 0, magicLevelPercent: 0, soul: 0, stamina: 0, baseSpeed: 0,
    regenerationTime: 0, offlineTrainingTime: 0,
  };
  /** 0 fist .. 6 fishing */
  skills: SkillInfo[] = [];
  /** speedA/B/C do "new speed law" (0x17) */
  speedFormula: { a: number; b: number; c: number } | null = null;

  constructor() { super(true); }

  /** velocidade calculada do OTClient (Creature::m_calculatedStepSpeed) */
  calculatedStepSpeed(speed: number): number {
    const f = this.speedFormula;
    if (!f || f.a === 0 || f.b === 0 || f.c === 0) return speed;
    if (speed <= -f.b) return 1;
    return Math.max(1, Math.floor(f.a * Math.log(speed / 2 + f.b) + f.c + 0.5));
  }
}

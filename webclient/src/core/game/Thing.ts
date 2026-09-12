import type { ThingType } from "../assets/ThingTypes";
import type { Position } from "./Position";
import type { Outfit } from "./Outfit";
import type { DirectionValue } from "./Position";
import { Direction } from "./Position";

/** prioridade de empilhamento no tile (Thing::getStackPriority do OTClient) */
export const StackPriority = { Ground: 0, GroundBorder: 1, OnBottom: 2, OnTop: 3, Creature: 4, CommonItem: 5 } as const;

export interface Light { intensity: number; color: number }

export class Item {
  position: Position = { x: 0, y: 0, z: 0 };
  stackPos = -1;
  /** contagem (stackable) ou subtipo (fluido) */
  count = 1;
  tier = 0;
  charges = 0;
  duration = 0;
  quickLootFlags = 0;

  constructor(readonly type: ThingType) {}

  get id(): number { return this.type.id; }
  get isCreature(): false { return false; }
  get isItem(): true { return true; }

  get stackPriority(): number {
    const t = this.type;
    if (t.isGround) return StackPriority.Ground;
    if (t.isGroundBorder) return StackPriority.GroundBorder;
    if (t.isOnBottom) return StackPriority.OnBottom;
    if (t.isOnTop) return StackPriority.OnTop;
    return StackPriority.CommonItem;
  }
  get isCommon(): boolean { return this.stackPriority === StackPriority.CommonItem; }
}

export interface CreatureIcon { icon: number; category: number; count: number }

/** Estado de um passo em andamento (o servidor e' a autoridade; aqui so' se anima). */
export interface WalkState {
  from: Position;
  to: Position;
  direction: DirectionValue;
  startedAt: number;
  duration: number;
}

export class Creature {
  id = 0;
  name = "";
  creatureType = 0;
  masterId = 0;
  position: Position = { x: 0, y: 0, z: 0 };
  stackPos = -1;
  outfit: Outfit = { lookType: 0, lookTypeEx: 0, head: 0, body: 0, legs: 0, feet: 0, addons: 0, mount: 0, wings: 0, aura: 0, effect: 0, shader: "" };
  /** modo OTCR: shader da criatura e ids de attached effects (auras etc.) */
  shader = "";
  attachedEffects: number[] = [];
  healthPercent = 100;
  direction: DirectionValue = Direction.South;
  speed = 0;
  baseSpeed = 0;
  skull = 0;
  shield = 0;
  emblem = 0;
  icon = 0;
  icons: CreatureIcon[] = [];
  light: Light = { intensity: 0, color: 0 };
  passable = false;
  vocation = 0;
  staticSquare: number | null = null;
  timedSquare: number | null = null;
  timedSquareAt = 0;
  typing = false;
  /** walk em curso (null = parado) */
  walk: WalkState | null = null;
  /** ultimo passo: guarda a duracao para a animacao dos pes */
  lastStepDuration = 0;

  constructor(readonly isLocalPlayer = false) {}

  get isCreature(): true { return true; }
  get isItem(): false { return false; }
  get stackPriority(): number { return StackPriority.Creature; }
  get isCommon(): false { return false; }
  /** CreatureType do 0x6A/0x95 (0 player, 1 monstro, 2 npc, 3/4 summon) */
  get isNpc(): boolean { return this.creatureType === 2; }
  get isPlayer(): boolean { return this.creatureType === 0; }
  get isMonster(): boolean { return this.creatureType === 1 || this.creatureType === 3 || this.creatureType === 4; }
  get isWalking(): boolean { return this.walk !== null; }

  /** Creature::stopWalk do OTClient: corta a animacao do passo em curso */
  stopWalk(): void { this.walk = null; }

  /** fracao 0..1 do passo (1 = chegou) */
  walkProgress(now: number): number {
    if (!this.walk) return 1;
    if (this.walk.duration <= 0) return 1;
    return Math.min(1, (now - this.walk.startedAt) / this.walk.duration);
  }
}

export type Thing = Item | Creature;

export class Effect {
  position: Position = { x: 0, y: 0, z: 0 };
  constructor(readonly type: ThingType, readonly startedAt: number) {}
  get id(): number { return this.type.id; }
}

export class Missile {
  constructor(readonly type: ThingType, readonly from: Position, readonly to: Position, readonly startedAt: number) {}
  get id(): number { return this.type.id; }
}

/**
 * Balao de fala sobre a cabeca (StaticText do OTClient). Falas seguidas do MESMO
 * falante, no MESMO modo e na MESMA posicao entram no balao que ja' esta' la' —
 * e' o que faz "Fulano says:" com duas linhas em vez de dois balaos empilhados.
 * Cada linha morre na sua hora (`until`); o balao some quando fica sem linha.
 */
export class StaticText {
  readonly messages: Array<{ text: string; until: number }> = [];
  constructor(
    readonly position: Position,
    readonly name: string,
    readonly mode: number,
    /** "Fulano says:" (vazio em monstro/pocao, que saem so' com o texto) */
    readonly header: string,
    readonly color: number,
  ) {}
  /** o que vai na tela: cabecalho + uma linha por fala */
  compose(): string {
    const body = this.messages.map((m) => m.text).join("\n");
    return this.header ? `${this.header}\n${body}` : body;
  }
}

export class AnimatedText {
  constructor(readonly text: string, readonly color: number, readonly position: Position, readonly startedAt: number) {}
}

import type { Position } from "./Position";
import { Creature, Effect, Item, StackPriority, type Thing } from "./Thing";

export const TILE_MAX_THINGS = 10;

/**
 * Pilha de coisas de um tile. A ORDEM tem que bater byte a byte com a do
 * servidor, porque ele referencia coisas por (posicao, stackPos): espelho de
 * Tile::addThing do OTClient (prioridade + regra do 854 para criaturas).
 */
export class Tile {
  readonly things: Thing[] = [];
  readonly effects: Effect[] = [];

  constructor(readonly position: Position) {}

  get ground(): Item | undefined {
    const first = this.things[0];
    return first && first.isItem && first.type.isGround ? first : undefined;
  }

  /** Tile::isLookPossible: nenhum item que bloqueia projetil (parede, porta fechada...) */
  get isLookPossible(): boolean {
    for (const t of this.things) if (t.isItem && t.type.blocksProjectile) return false;
    return true;
  }

  get groundSpeed(): number {
    return this.ground?.type.groundSpeed || 100;
  }

  get isEmpty(): boolean { return this.things.length === 0 && this.effects.length === 0; }

  /** Tile::getElevation do OTClient: CONTAGEM de coisas com elevacao (nao a soma) */
  get elevation(): number {
    let n = 0;
    for (const t of this.things) if (t.isItem && t.type.hasElevation) n++;
    return n;
  }

  get creatures(): Creature[] {
    return this.things.filter((t): t is Creature => t.isCreature);
  }

  getThing(stackPos: number): Thing | undefined { return this.things[stackPos]; }

  // ------------------------------------------------------ escolha do alvo do clique
  // Porte de Tile::getTop*Thing (client/src/client/tile.cpp): o que o clique acerta nao
  // e' o topo da pilha, e cada acao tem a sua regra. Sem isso, "usar" caia no chao ou
  // num tapete e o servidor ignorava em silencio.
  private isBase(t: Thing): boolean {
    return t.isItem && (t.type.isGround || t.type.isGroundBorder || t.type.isOnBottom || t.type.isOnTop);
  }

  /** primeira criatura (o jogador local so' se nao houver outra) */
  topCreature(localPlayerId = 0): Creature | undefined {
    let own: Creature | undefined;
    for (const t of this.things) {
      if (!t.isCreature) continue;
      if (t.id === localPlayerId) own = t;
      else return t;
    }
    return own;
  }

  /** Tile::getTopLookThing */
  get topLookThing(): Thing | undefined {
    if (this.isEmpty) return undefined;
    for (const t of this.things) {
      if (t.isItem && t.type.isIgnoreLook) continue;
      if (!this.isBase(t)) return t;
    }
    return this.things[0];
  }

  /** Tile::getTopUseThing (criatura nunca e' alvo de use simples) */
  get topUseThing(): Thing | undefined {
    if (this.isEmpty) return undefined;
    for (const t of this.things) {
      if (!t.isItem) continue;
      if (t.type.isForceUse || (!this.isBase(t) && !t.type.isSplash)) return t;
    }
    for (let i = this.things.length - 1; i > 0; --i) {
      const t = this.things[i]!;
      if (t.isItem && !t.type.isSplash) return t;
    }
    return this.things[0];
  }

  /** Tile::getTopMultiUseThing: alvo de um "usar com" (criatura ganha de tudo) */
  topMultiUseThing(localPlayerId = 0): Thing | undefined {
    if (this.isEmpty) return undefined;
    const creature = this.topCreature(localPlayerId);
    if (creature) return creature;
    for (const t of this.things) if (t.isItem && t.type.isForceUse) return t;
    for (let i = 0; i < this.things.length; i++) {
      const t = this.things[i]!;
      if (this.isBase(t)) continue;
      if (i > 0 && t.isItem && t.type.isSplash) return this.things[i - 1];
      return t;
    }
    for (const t of this.things) if (!(t.isItem && (t.type.isGround || t.type.isOnTop))) return t;
    return this.things[0];
  }

  /** Tile::getTopMoveThing: o que sai do tile no arrasto */
  get topMoveThing(): Thing | undefined {
    if (this.isEmpty) return undefined;
    for (let i = 0; i < this.things.length; i++) {
      const t = this.things[i]!;
      if (!t.isCommon) continue;
      if (i > 0 && t.isItem && t.type.isNotMoveable) return this.things[i - 1];
      return t;
    }
    for (const t of this.things) if (t.isCreature) return t;
    return this.things[0];
  }

  /** stackPos -1/255 = posicao automatica por prioridade; -2 = no fim */
  addThing(thing: Thing, stackPos: number): void {
    const size = this.things.length;
    if (stackPos < 0 || stackPos === 255) {
      const priority = thing.stackPriority;
      let append: boolean;
      if (stackPos === -2) append = true;
      else {
        append = priority <= StackPriority.OnTop;
        // protocolos novos nao guardam criaturas em ordem inversa
        if (priority === StackPriority.Creature) append = !append;
      }
      for (stackPos = 0; stackPos < size; ++stackPos) {
        const other = this.things[stackPos]!.stackPriority;
        if ((append && other > priority) || (!append && other >= priority)) break;
      }
    } else if (stackPos > size) {
      stackPos = size;
    }
    this.things.splice(stackPos, 0, thing);
    if (size > TILE_MAX_THINGS) {
      const dropped = this.things[TILE_MAX_THINGS];
      if (dropped) this.removeThing(dropped);
    }
    this.updateStackPositions();
  }

  removeThing(thing: Thing): boolean {
    const idx = this.things.indexOf(thing);
    if (idx < 0) return false;
    this.things.splice(idx, 1);
    this.updateStackPositions();
    return true;
  }

  addEffect(effect: Effect): void {
    effect.position = this.position;
    if (effect.type.isTopEffect) this.effects.push(effect);
    else this.effects.unshift(effect);
  }

  clean(): Thing[] {
    const removed = this.things.splice(0, this.things.length);
    this.effects.length = 0;
    return removed;
  }

  private updateStackPositions(): void {
    for (let i = 0; i < this.things.length; i++) {
      const t = this.things[i]!;
      t.stackPos = i;
      t.position = this.position;
    }
  }
}

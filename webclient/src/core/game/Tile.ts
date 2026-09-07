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

  get creatures(): Creature[] {
    return this.things.filter((t): t is Creature => t.isCreature);
  }

  getThing(stackPos: number): Thing | undefined { return this.things[stackPos]; }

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

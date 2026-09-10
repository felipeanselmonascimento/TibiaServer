import type { Item } from "./Thing";
import type { Position } from "./Position";

export function containerSlotPosition(containerId: number, slot: number): Position {
  return { x: 0xffff, y: containerId | 0x40, z: slot };
}

export function inventorySlotPosition(slot: number): Position {
  return { x: 0xffff, y: slot, z: 0 };
}

/**
 * Paginas de um container paginado (loot pouch e store inbox do Canary: 32 itens
 * por vez, milhares no total). `page` e' a que esta' na tela, contada do zero;
 * `pages` e' 1 quando nao ha' paginacao — ai' a UI nao mostra nada.
 */
export function containerPages(c: { hasPages: boolean; capacity: number; size: number; firstIndex: number; items: unknown[] }): { page: number; pages: number; total: number } {
  const total = Math.max(c.size, c.items.length);
  if (!c.hasPages || c.capacity <= 0) return { page: 0, pages: 1, total };
  return { page: Math.floor(c.firstIndex / c.capacity), pages: Math.max(1, Math.ceil(total / c.capacity)), total };
}

/** posicao "virtual" (x = 0xffff): inventario (y < 64) ou container (y & 0x40) */
export function isVirtualPosition(p: Position): boolean { return p.x === 0xffff; }

/**
 * Container aberto (mochila, bau...). Espelho de client/src/client/container.cpp,
 * inclusive a paginacao (firstIndex/size) que o Canary usa para containers grandes.
 */
export class Container {
  readonly items: Item[] = [];
  closed = false;

  constructor(
    readonly id: number,
    readonly capacity: number,
    readonly name: string,
    readonly item: Item,
    readonly hasParent: boolean,
    readonly isUnlocked: boolean,
    readonly hasPages: boolean,
    public size: number,
    readonly firstIndex: number,
  ) {}

  getItem(slot: number): Item | undefined { return this.items[slot]; }

  addItems(items: Item[]): void {
    this.items.push(...items);
    this.updatePositions();
  }

  onAddItem(item: Item, slot: number): void {
    slot -= this.firstIndex;
    if (this.hasPages && slot > this.capacity) { ++this.size; return; }
    if (this.items.length === this.capacity) {
      this.onRemoveItem(this.firstIndex + this.capacity - 1, null);
      ++this.size;
    }
    this.items.splice(slot, 0, item);
    ++this.size;
    this.updatePositions();
  }

  onUpdateItem(slot: number, item: Item): void {
    slot -= this.firstIndex;
    if (slot < 0 || slot >= this.items.length) return;
    this.items[slot] = item;
    item.position = containerSlotPosition(this.id, slot);
  }

  onRemoveItem(slot: number, lastItem: Item | null): void {
    slot -= this.firstIndex;
    if (this.hasPages && slot >= this.items.length) { --this.size; return; }
    if (slot < 0 || slot >= this.items.length) return;
    this.items.splice(slot, 1);
    if (lastItem) {
      this.onAddItem(lastItem, this.firstIndex + this.capacity - 1);
      --this.size;
    }
    --this.size;
    this.updatePositions();
  }

  private updatePositions(): void {
    for (let slot = 0; slot < this.items.length; slot++) {
      const it = this.items[slot]!;
      it.position = containerSlotPosition(this.id, slot);
      it.stackPos = slot;
    }
  }
}

import type { DragEvent } from "react";
import type { Item } from "@/core/game/Thing";
import type { Position } from "@/core/game/Position";

/**
 * Arrastar-e-soltar de itens (HTML5 DnD). O dado transportado e' a posicao de
 * origem do item (mapa, inventario ou container) + id/stackpos/count; quem
 * recebe resolve o item de novo pelo modelo — nada de referencia viva no DataTransfer.
 */
export const ITEM_MIME = "application/x-elysera-item";

export interface DragPayload { position: Position; id: number; stackPos: number; count: number }

export function startItemDrag(e: DragEvent, item: Item): void {
  const payload: DragPayload = { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count };
  e.dataTransfer.setData(ITEM_MIME, JSON.stringify(payload));
  e.dataTransfer.effectAllowed = "move";
}

export function readItemDrag(e: DragEvent): DragPayload | null {
  const raw = e.dataTransfer.getData(ITEM_MIME);
  if (!raw) return null;
  try { return JSON.parse(raw) as DragPayload; } catch { return null; }
}

export function acceptItemDrag(e: DragEvent): void {
  if (e.dataTransfer.types.includes(ITEM_MIME)) { e.preventDefault(); e.dataTransfer.dropEffect = "move"; }
}

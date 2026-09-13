/**
 * Quantas unidades vao no arrasto de uma pilha — a regra do `moveStackableItem` do
 * gameinterface.lua do client de PC (com a opcao "Ctrl drag" ligada, que e' o padrao):
 *   Shift + arrastar  -> 1 unidade
 *   Ctrl + arrastar   -> pergunta a quantidade (janela com slider)
 *   arrastar simples  -> a pilha inteira
 * Pilha de 1 (ou item que nao empilha) nunca pergunta.
 */
export interface DropKeys { shift: boolean; ctrl: boolean }

export type DropCount = number | "ask";

export function dropCount(count: number, stackable: boolean, keys: DropKeys): DropCount {
  if (!stackable || count <= 1) return Math.max(1, count);
  if (keys.shift) return 1;
  if (keys.ctrl) return "ask";
  return count;
}

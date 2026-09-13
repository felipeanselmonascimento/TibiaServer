import type { Item } from "./Thing";
import type { Hotkey, HotkeyMode } from "./Hotkeys";
import type { SpellCatalog, SpellInfo } from "../helper/SpellCatalog";

/**
 * O que a janela de escolher hotkey (celular) oferece para um slot vazio: os itens que o
 * personagem CARREGA (inventario + containers abertos, sem repetir id) e as magias que ele
 * ja' sabe. Regras puras, sem DOM, para dar teste.
 */
export interface PickableItem { id: number; name: string; count: number; item: Item }

/** itens usaveis que o jogador carrega, um por id, somando as pilhas; ordenados pelo nome */
export function pickableItems(inventory: Array<Item | null | undefined>, containers: Iterable<{ items: Array<Item | null | undefined> }>): PickableItem[] {
  const byId = new Map<number, PickableItem>();
  const add = (it: Item | null | undefined) => {
    if (!it) return;
    const t = it.type;
    if (t.isContainer) return; // mochila/store inbox "usam" (abrem), mas ninguem poe isso numa hotkey
    if (!(t.isMultiUse || t.isUsable || t.isForceUse)) return; // pocao, runa, comida, corda...: o que "usa"
    const e = byId.get(it.id);
    if (e) e.count += it.count; else byId.set(it.id, { id: it.id, name: t.name || `#${it.id}`, count: it.count, item: it });
  };
  for (const it of inventory) add(it);
  for (const c of containers) for (const it of c.items) add(it);
  return [...byId.values()].sort((a, b) => a.name.localeCompare(b.name));
}

/**
 * Modo do item na hotkey: runa de ataque vai no ALVO, o resto do multiuso (pocao, runa de
 * cura) vai em si mesmo, e o que nao e' multiuso so' "usa" (comida, corda).
 */
export function hotkeyForItem(key: string, item: Item, catalog: Pick<SpellCatalog, "rune">): Hotkey {
  let mode: HotkeyMode = "use";
  if (item.type.isMultiUse) mode = catalog.rune(item.id) ? "useTarget" : "useSelf";
  return { key, mode, text: "", itemId: item.id };
}

/** magias da vocacao que o personagem ja' aprendeu (0x9F) e tem level; sem lista de aprendidas, vale o level */
export function pickableSpells(catalog: Pick<SpellCatalog, "forVocation">, vocation: number, level: number, known: number[]): SpellInfo[] {
  return catalog.forVocation(vocation)
    .filter((s) => s.words && (known.length === 0 ? s.level <= level : known.includes(s.id)))
    .sort((a, b) => a.level - b.level || a.name.localeCompare(b.name));
}

export function hotkeyForSpell(key: string, spell: SpellInfo): Hotkey {
  return { key, mode: "text", text: spell.words, itemId: 0 };
}

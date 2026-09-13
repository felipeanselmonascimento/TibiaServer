import { describe, it, expect } from "vitest";
import { Item } from "@/core/game/Thing";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import type { RawFlags } from "@/core/assets/AssetTypes";
import { hotkeyForItem, hotkeyForSpell, pickableItems, pickableSpells } from "@/core/game/HotkeyPick";
import type { SpellInfo } from "@/core/helper/SpellCatalog";

const type = (id: number, name: string, flags: RawFlags = {}) => new ThingType(id, ThingCategory.Item, flags, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], name);
const item = (id: number, name: string, flags: RawFlags = {}, count = 1) => { const it = new Item(type(id, name, flags)); it.count = count; return it; };

describe("escolha de hotkey no celular", () => {
  it("mochila: so' o que se usa, um por id somando as pilhas, em ordem de nome", () => {
    const potion = item(238, "mana potion", { mu: 1 }, 41);
    const potion2 = item(238, "mana potion", { mu: 1 }, 9);
    const rope = item(3003, "rope", { mu: 1 });
    const ham = item(3582, "ham", { us: 1 }, 3);
    const stone = item(1770, "stone", { um: 1 });
    const bag = item(2853, "backpack", { ct: 1, us: 1 });
    const list = pickableItems([null, potion, stone, bag], [{ items: [potion2, rope, null, ham] }]);
    expect(list.map((e) => `${e.name} x${e.count}`)).toEqual(["ham x3", "mana potion x50", "rope x1"]);
  });

  it("modo do item: pocao em si, runa de ataque no alvo, comida so' usa", () => {
    const catalog = { rune: (id: number) => (id === 3155 ? { itemId: 3155 } : undefined) } as never;
    expect(hotkeyForItem("F1", item(238, "mana potion", { mu: 1 }), catalog)).toEqual({ key: "F1", mode: "useSelf", text: "", itemId: 238 });
    expect(hotkeyForItem("F2", item(3155, "sudden death rune", { mu: 1 }), catalog).mode).toBe("useTarget");
    expect(hotkeyForItem("F3", item(3582, "ham", { us: 1 }), catalog).mode).toBe("use");
  });

  it("magias: so' as aprendidas (0x9F) quando a lista existe; sem lista, as que o level permite", () => {
    const sp = (id: number, name: string, words: string, level: number) => ({ id, name, words, level } as SpellInfo);
    const catalog = { forVocation: () => [sp(80, "Exura Vita", "exura vita", 20), sp(1, "Light Healing", "exura", 8), sp(56, "Ultimate Healing", "exura gran", 30)] } as never;
    expect(pickableSpells(catalog, 3, 25, [1, 56]).map((s) => s.id)).toEqual([1, 56]);
    expect(pickableSpells(catalog, 3, 25, []).map((s) => s.id)).toEqual([1, 80]);
    expect(hotkeyForSpell("F4", sp(1, "Light Healing", "exura", 8))).toEqual({ key: "F4", mode: "text", text: "exura", itemId: 0 });
  });
});

import { describe, it, expect } from "vitest";
import { Creature, Item } from "@/core/game/Thing";
import { Tile } from "@/core/game/Tile";
import { ThingType, ThingCategory } from "@/core/assets/ThingTypes";
import type { RawFlags } from "@/core/assets/AssetTypes";
import {
  MOUSE_PRESETS, mousePresetValue, resolveItemClick, resolveMapClick, targetsOf,
  type ClickTargets, type MapClick, type MousePreset,
} from "@/ui/input/mouseControls";

const type = (id: number, flags: RawFlags = {}) =>
  new ThingType(id, ThingCategory.Item, flags, [[2, 1, 1, 1, 1, 1, [1], 0, 0, 0, 0, 0]], `item${id}`);

const ME = 1000;
const pos = { x: 100, y: 100, z: 7 };

function item(id: number, flags: RawFlags = {}): Item {
  const it = new Item(type(id, flags));
  it.position = pos;
  return it;
}
function creature(id: number, creatureType: number): Creature {
  const c = new Creature();
  c.id = id;
  c.creatureType = creatureType;
  c.position = pos;
  return c;
}

/** tile de chao + o que se empilha por cima (stackPos crescente) */
function tile(...things: Array<Item | Creature>): Tile {
  const t = new Tile(pos);
  t.addThing(item(4526, { g: 100 }), 0);
  things.forEach((th, i) => t.addThing(th, i + 1));
  return t;
}

const click = (button: 0 | 2, mods: Partial<MapClick> = {}): MapClick =>
  ({ button, shift: false, ctrl: false, alt: false, otherHeld: false, ...mods });

const at = (t: Tile, distance = 1): ClickTargets => targetsOf(t, ME, distance);
const run = (preset: MousePreset, c: MapClick, t: ClickTargets) => resolveMapClick(preset, c, t);

const corpse = () => item(4240, { co: 1, ct: 1 });
const bag = () => item(2853, { ct: 1 });
const rope = () => item(3003, { mu: 1 });
const door = () => item(1209, { fu: 1 });
const stone = () => item(1770, { um: 1 });
const grass = () => tile();

describe("presets de mouse do client de PC (mouseControls)", () => {
  it("valor salvo estranho volta ao padrao do client de PC: Classic", () => {
    expect(mousePresetValue(null)).toBe("classic");
    expect(mousePresetValue("banana")).toBe("classic");
    expect(mousePresetValue("smart")).toBe("smart");
    expect(MOUSE_PRESETS.map((p) => p.label)).toEqual(["Classic Controls", "Regular Controls", "Left Smart-Click"]);
  });

  it("targetsOf: o jogador local nunca e' alvo; criatura ganha do item", () => {
    const me = creature(ME, 0);
    const t = at(tile(bag(), me));
    expect(t.creature).toBeUndefined();
    expect(t.useThing?.id).toBe(2853);
    const rat = creature(7, 1);
    expect(at(tile(bag(), rat)).creature).toBe(rat);
  });

  describe("Classic Controls", () => {
    it("esquerdo no chao anda; esquerdo em monstro TAMBEM anda (atacar e' no direito)", () => {
      expect(run("classic", click(0), at(grass())).kind).toBe("walk");
      expect(run("classic", click(0), at(tile(creature(7, 1)))).kind).toBe("walk");
    });
    it("direito: ataca monstro, fala com NPC, abre container (corpo inclusive), usa item, usa-com em multiuso", () => {
      const rat = creature(7, 1);
      expect(run("classic", click(2), at(tile(rat)))).toEqual({ kind: "attack", creature: rat });
      const npc = creature(8, 2);
      expect(run("classic", click(2), at(tile(npc)))).toEqual({ kind: "talk", creature: npc });
      expect(run("classic", click(2), at(tile(bag()))).kind).toBe("use");
      expect(run("classic", click(2), at(tile(corpse()))).kind).toBe("use");
      expect(run("classic", click(2), at(tile(rope()))).kind).toBe("use");
      expect(run("classic", click(2), at(tile(door()))).kind).toBe("use");
    });
    it("porta (force use) embaixo de criatura: com criatura a criatura vence, sem criatura a porta abre", () => {
      const rat = creature(7, 1);
      expect(run("classic", click(2), at(tile(door(), rat))).kind).toBe("attack");
      expect(run("classic", click(2), at(tile(door()))).kind).toBe("use");
    });
    it("Shift+esquerdo olha; os dois botoes juntos olham", () => {
      const s = stone();
      expect(run("classic", click(0, { shift: true }), at(tile(s)))).toEqual({ kind: "look", thing: s });
      expect(run("classic", click(2, { otherHeld: true }), at(tile(s)))).toEqual({ kind: "look", thing: s });
      expect(run("classic", click(0, { otherHeld: true }), at(tile(s)))).toEqual({ kind: "look", thing: s });
    });
    it("Ctrl + qualquer botao abre o menu; Alt + qualquer botao ataca", () => {
      expect(run("classic", click(0, { ctrl: true }), at(tile(stone()))).kind).toBe("menu");
      expect(run("classic", click(2, { ctrl: true }), at(tile(stone()))).kind).toBe("menu");
      const rat = creature(7, 1);
      expect(run("classic", click(0, { alt: true }), at(tile(rat))).kind).toBe("attack");
      expect(run("classic", click(2, { alt: true }), at(tile(rat))).kind).toBe("attack");
    });
    it("Shift+direito segue a criatura (e abre container / usa item quando nao ha' criatura)", () => {
      const rat = creature(7, 1);
      expect(run("classic", click(2, { shift: true }), at(tile(rat)))).toEqual({ kind: "follow", creature: rat });
      expect(run("classic", click(2, { shift: true }), at(tile(bag()))).kind).toBe("use");
    });
  });

  describe("Regular Controls", () => {
    it("direito abre o menu; esquerdo anda mesmo em cima de monstro", () => {
      expect(run("regular", click(2), at(tile(creature(7, 1)))).kind).toBe("menu");
      expect(run("regular", click(0), at(tile(creature(7, 1)))).kind).toBe("walk");
    });
    it("Ctrl + clique usa/abre; Alt + esquerdo ataca ou fala; Shift + esquerdo olha", () => {
      expect(run("regular", click(0, { ctrl: true }), at(tile(bag()))).kind).toBe("use");
      expect(run("regular", click(2, { ctrl: true }), at(tile(door()))).kind).toBe("use");
      const npc = creature(8, 2);
      expect(run("regular", click(0, { alt: true }), at(tile(npc)))).toEqual({ kind: "talk", creature: npc });
      expect(run("regular", click(2, { alt: true }), at(tile(npc))).kind).toBe("none"); // Alt so' vale no esquerdo
      const s = stone();
      expect(run("regular", click(0, { shift: true }), at(tile(s)))).toEqual({ kind: "look", thing: s });
    });
  });

  describe("Left Smart-Click", () => {
    it("esquerdo faz a acao esperta: ataca, fala com NPC perto, abre, usa, anda ou olha", () => {
      const rat = creature(7, 1);
      expect(run("smart", click(0), at(tile(rat)))).toEqual({ kind: "attack", creature: rat });
      const npc = creature(8, 2);
      expect(run("smart", click(0), at(tile(npc), 3))).toEqual({ kind: "talk", creature: npc });
      expect(run("smart", click(0), at(tile(npc), 4)).kind).toBe("none"); // NPC longe: nada
      expect(run("smart", click(0), at(tile(bag()))).kind).toBe("use");
      expect(run("smart", click(0), at(tile(corpse()))).kind).toBe("use");
      expect(run("smart", click(0), at(tile(rope()))).kind).toBe("use");
      expect(run("smart", click(0), at(grass())).kind).toBe("walk");
      const s = stone();
      expect(run("smart", click(0), at(tile(s)))).toEqual({ kind: "look", thing: s }); // objeto sem uso: olha
      expect(run("smart", click(0), at(tile(item(2016, { tk: 1 })))).kind).toBe("use"); // pegavel: usa
    });
    it("direito abre o menu; Ctrl abre container; Shift + esquerdo olha", () => {
      expect(run("smart", click(2), at(tile(stone()))).kind).toBe("menu");
      expect(run("smart", click(2, { ctrl: true }), at(tile(bag()))).kind).toBe("use");
      expect(run("smart", click(0, { shift: true }), at(tile(bag()))).kind).toBe("look");
    });
  });
});

describe("item de painel (inventario / mochila / locker)", () => {
  const market = item(12903, { us: 1 });
  it("Classic: direito USA (nao pergunta), Ctrl abre o menu, Shift+esquerdo olha, os dois botoes olham", () => {
    expect(resolveItemClick("classic", click(2), market)).toBe("use");
    expect(resolveItemClick("classic", click(2), bag())).toBe("use");
    expect(resolveItemClick("classic", click(0, { ctrl: true }), market)).toBe("menu");
    expect(resolveItemClick("classic", click(2, { ctrl: true }), market)).toBe("menu");
    expect(resolveItemClick("classic", click(0, { shift: true }), market)).toBe("look");
    expect(resolveItemClick("classic", click(2, { otherHeld: true }), market)).toBe("look");
    expect(resolveItemClick("classic", click(0), market)).toBe("none"); // esquerdo simples e' arrasto
  });
  it("Regular: direito abre o menu, Ctrl usa, Shift+esquerdo olha", () => {
    expect(resolveItemClick("regular", click(2), market)).toBe("menu");
    expect(resolveItemClick("regular", click(0, { ctrl: true }), market)).toBe("use");
    expect(resolveItemClick("regular", click(0, { shift: true }), market)).toBe("look");
    expect(resolveItemClick("regular", click(0), market)).toBe("none");
  });
  it("Smart-Click: esquerdo usa (objeto sem uso olha), direito abre o menu", () => {
    expect(resolveItemClick("smart", click(0), market)).toBe("use");
    expect(resolveItemClick("smart", click(0), stone())).toBe("look");
    expect(resolveItemClick("smart", click(2), market)).toBe("menu");
    expect(resolveItemClick("smart", click(0, { shift: true }), market)).toBe("look");
  });
});

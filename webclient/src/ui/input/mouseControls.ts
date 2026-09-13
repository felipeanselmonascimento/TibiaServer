import type { Creature, Item, Thing } from "@/core/game/Thing";
import type { Tile } from "@/core/game/Tile";

/**
 * Presets de mouse do client de PC ("Mouse Preset" da aba Controls: Classic Controls /
 * Regular Controls / Left Smart-Click). Porte do processClassicControl /
 * processRegularControl / processSmartControl do game_interface (gameinterface.lua
 * ~1627..1930), so' que puro: entra o clique + o tile e sai a ACAO. Quem executa (andar,
 * atacar, abrir menu...) e' a tela — assim cada combinacao e' testavel sem DOM, e o toque
 * do celular continua com a regra propria dele (processMobileMapClick), que nao passa aqui.
 * O quick loot por clique do client de PC ("Loot: Right...") ficou de fora de proposito:
 * todo mundo nasce com a loot pouch, o corpo e' um container como outro qualquer.
 */
export type MousePreset = "classic" | "regular" | "smart";

export const MOUSE_PRESETS: ReadonlyArray<{ id: MousePreset; label: string; hint: string[] }> = [
  { id: "classic", label: "Classic Controls", hint: [
    "andar: clique esquerdo no chao",
    "olhar: Shift + esquerdo (ou os dois botoes juntos)",
    "usar / abrir / atacar / falar com NPC: clique direito",
    "menu: Ctrl + clique (qualquer botao)",
    "seguir: Shift + direito na criatura",
  ] },
  { id: "regular", label: "Regular Controls", hint: [
    "andar: clique esquerdo no chao",
    "olhar: Shift + esquerdo",
    "usar / abrir: Ctrl + clique (qualquer botao)",
    "atacar / falar com NPC: Alt + esquerdo",
    "menu: clique direito",
  ] },
  { id: "smart", label: "Left Smart-Click", hint: [
    "andar: clique esquerdo no chao",
    "atacar / falar com NPC / usar / abrir: clique esquerdo no alvo",
    "olhar: Shift + esquerdo (ou esquerdo em objeto sem uso)",
    "menu: clique direito",
  ] },
];

/** valor salvo -> preset; qualquer coisa estranha volta ao padrao do client de PC (Classic) */
export function mousePresetValue(id: string | null): MousePreset {
  return MOUSE_PRESETS.some((p) => p.id === id) ? (id as MousePreset) : "classic";
}

export interface MapClick {
  /** 0 = esquerdo, 2 = direito */
  button: 0 | 2;
  shift: boolean;
  ctrl: boolean;
  alt: boolean;
  /** o OUTRO botao ja' estava apertado (esquerdo+direito juntos = olhar, no classico) */
  otherHeld: boolean;
}

export type MapAction =
  | { kind: "none" }
  | { kind: "walk" }
  | { kind: "menu" }
  | { kind: "look"; thing: Thing }
  | { kind: "use"; item: Item }
  | { kind: "attack"; creature: Creature }
  | { kind: "talk"; creature: Creature }
  | { kind: "follow"; creature: Creature };

/** alvos do clique como o UIGameMap monta: look/use/creature do tile (o jogador local nunca conta) */
export interface ClickTargets {
  lookThing?: Thing | undefined;
  useThing?: Item | undefined;
  creature?: Creature | undefined;
  /** distancia em SQMs ate' o jogador (o smart-click so' fala com NPC a <= 3) */
  distance: number;
}

export function targetsOf(tile: Tile | undefined, localPlayerId: number, distance: number): ClickTargets {
  if (!tile) return { distance };
  const use = tile.topUseThing;
  const creature = tile.topCreature(localPlayerId);
  return {
    lookThing: tile.topLookThing,
    useThing: use && use.isItem ? use : undefined,
    creature: creature && creature.id !== localPlayerId ? creature : undefined,
    distance,
  };
}

const creatureAction = (c: Creature): MapAction => (c.isNpc ? { kind: "talk", creature: c } : { kind: "attack", creature: c });

/** container abre, multiuso pede alvo — a tela decide pelo tipo do item */
const useAction = (item: Item): MapAction => ({ kind: "use", item });

const noMod = (c: MapClick) => !c.shift && !c.ctrl && !c.alt;

export function resolveMapClick(preset: MousePreset, click: MapClick, t: ClickTargets): MapAction {
  if (preset === "classic") return classic(click, t);
  if (preset === "regular") return regular(click, t);
  return smart(click, t);
}

export type ItemAction = "use" | "look" | "menu" | "none";

/**
 * Clique num item de painel (inventario, mochila, locker...): o UIItem do OTClient chama o
 * mesmo processMouseAction com look = use = o proprio item e sem criatura/chao. So' o que
 * muda de verdade entre os presets e' quem abre o menu e quem usa:
 * Classic direito usa / Ctrl abre o menu; Regular e Smart direito abre o menu / Ctrl usa.
 */
export function resolveItemClick(preset: MousePreset, c: MapClick, item: Item): ItemAction {
  const left = c.button === 0;
  const right = c.button === 2;
  if (preset === "classic") {
    if (right && c.shift && !c.ctrl) return "use";
    if (right && noMod(c) && !c.otherHeld) return "use";
    if (left && c.shift && !c.ctrl && !c.alt) return "look";
    if (c.otherHeld) return "look";
    if (c.ctrl && !c.shift && !c.alt) return "menu";
    return "none";
  }
  if (preset === "regular") {
    if (right && noMod(c)) return "menu";
    if (left && c.shift && !c.ctrl && !c.alt) return "look";
    if (c.ctrl && !c.shift && !c.alt) return "use";
    return "none";
  }
  if (noMod(c)) {
    if (right) return "menu";
    const ty = item.type;
    return ty.isContainer || ty.isMultiUse || ty.isUsable || ty.isForceUse || ty.isPickupable ? "use" : "look";
  }
  if (c.ctrl && !c.shift && !c.alt && item.type.isContainer) return "use";
  if (left && c.shift) return "look";
  return "none";
}

function classic(c: MapClick, t: ClickTargets): MapAction {
  const left = c.button === 0;
  const right = c.button === 2;
  if (right && c.shift && t.useThing) {
    if (t.useThing.type.isContainer) return useAction(t.useThing);
    if (t.creature && !t.useThing.type.isForceUse) return { kind: "follow", creature: t.creature };
    return useAction(t.useThing);
  }
  if (right && noMod(c) && !c.otherHeld && t.useThing) {
    if (!t.creature && t.useThing.type.isForceUse) return useAction(t.useThing);
    if (t.creature) return creatureAction(t.creature);
    return useAction(t.useThing);
  }
  if (left && c.shift && !c.ctrl && !c.alt && t.lookThing) return { kind: "look", thing: t.lookThing };
  if (c.otherHeld && t.lookThing) return { kind: "look", thing: t.lookThing };
  if (c.ctrl && !c.shift && !c.alt && t.useThing) return { kind: "menu" };
  if (c.alt && t.creature) return creatureAction(t.creature);
  if (left && noMod(c)) return { kind: "walk" };
  return { kind: "none" };
}

function regular(c: MapClick, t: ClickTargets): MapAction {
  const left = c.button === 0;
  const right = c.button === 2;
  if (right && noMod(c)) return { kind: "menu" };
  if (left && c.shift && !c.ctrl && !c.alt && t.lookThing) return { kind: "look", thing: t.lookThing };
  if (c.ctrl && !c.shift && !c.alt && t.useThing) return useAction(t.useThing);
  if (left && c.alt && t.creature) return creatureAction(t.creature);
  if (left && noMod(c)) return { kind: "walk" };
  return { kind: "none" };
}

function smart(c: MapClick, t: ClickTargets): MapAction {
  const left = c.button === 0;
  const right = c.button === 2;
  if (noMod(c)) {
    if (left && t.creature) {
      if (t.creature.isNpc) return t.distance <= 3 ? { kind: "talk", creature: t.creature } : { kind: "none" };
      return { kind: "attack", creature: t.creature };
    }
    if (left && t.useThing) {
      const ty = t.useThing.type;
      if (ty.isContainer || ty.isMultiUse || ty.isUsable || ty.isForceUse || ty.isPickupable) return useAction(t.useThing);
      if (ty.isGround || ty.isGroundBorder || ty.isFullGround || ty.isIgnoreLook || ty.isAvoid) return { kind: "walk" };
      if (t.lookThing) return { kind: "look", thing: t.lookThing };
      return { kind: "none" };
    }
    if (left) return { kind: "walk" };
    if (right) return { kind: "menu" };
  }
  if (c.ctrl && !c.shift && !c.alt && t.useThing?.type.isContainer) return useAction(t.useThing);
  if (left && c.shift && t.lookThing) return { kind: "look", thing: t.lookThing };
  return { kind: "none" };
}

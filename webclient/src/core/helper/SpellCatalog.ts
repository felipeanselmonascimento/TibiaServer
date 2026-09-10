import { Direction, positionEquals, type DirectionValue, type Position } from "../game/Position";
import data from "./spells_data.json";

/**
 * Catalogo de spells/runas do client (gamelib/spells.lua, gerado por
 * tools/webclient/dump_spells.lua). O helper guarda o CLIENT ID (`id`) da
 * spell — o mesmo que o helper.json do .exe.
 */
export interface SpellInfo {
  id: number;
  name: string;
  words: string;
  mana: number;
  level: number;
  soul: number;
  /** grupos do cooldown compartilhado: { [grupo]: ms } */
  group: Record<string, number>;
  vocations: number[];
  exhaustion: number;
  /** ms que a spell dura (haste, utamo...) */
  duration: number;
  range: number;
  needTarget: boolean;
  /** matriz da area (1 = atinge, 2/3 = origem) */
  area: number[][] | null;
  castOnPosition: boolean;
  chain: boolean;
  spender: boolean;
  /** item que a spell consome (soul + source: ex. exura gran mas res) */
  source: number;
  type: string;
  icon: string;
}

export interface RuneInfo { itemId: number; id: number; name: string; group: number; exhaustion: number; area: number[][] | null }

type RawSpell = Record<string, unknown>;
const raw = data as unknown as { spells: Record<string, RawSpell>; areas: Record<string, number[][]>; groups: string[]; runes: Record<string, RawSpell>; vocations: string[]; icons: Record<string, number[]> };

const n = (v: unknown, d = 0): number => (typeof v === "number" ? v : d);
const b = (v: unknown): boolean => v === true;
function toSpell(s: RawSpell): SpellInfo {
  const g = s.group;
  const group: Record<string, number> = {};
  if (typeof g === "number") group[String(g)] = 0;
  else if (g && typeof g === "object") for (const [k, v] of Object.entries(g as Record<string, unknown>)) group[k] = n(v);
  return {
    id: n(s.id), name: String(s.name ?? ""), words: String(s.words ?? ""), mana: n(s.mana), level: n(s.level), soul: n(s.soul),
    group, vocations: Array.isArray(s.vocations) ? (s.vocations as number[]) : [], exhaustion: n(s.exhaustion), duration: n(s.duration),
    range: n(s.range), needTarget: b(s.needTarget), area: Array.isArray(s.area) ? (s.area as number[][]) : null,
    castOnPosition: b(s.castOnPosition), chain: b(s.chain), spender: b(s.spender), source: n(s.source), type: String(s.type ?? ""), icon: String(s.icon ?? ""),
  };
}

/** helper.lua var_0_58: spells tratadas como "de alvo" mesmo sem range (Divine Grenade) */
const TARGET_LIKE = new Set([258]);

export class SpellCatalog {
  readonly spells: SpellInfo[];
  readonly runes: RuneInfo[];
  private readonly byId = new Map<number, SpellInfo>();
  private readonly byNameMap = new Map<string, SpellInfo>();
  private readonly runeByItem = new Map<number, RuneInfo>();

  constructor() {
    this.spells = Object.values(raw.spells).map(toSpell).sort((a, c) => a.name.localeCompare(c.name));
    for (const s of this.spells) if (s.id > 0) this.byId.set(s.id, s);
    for (const s of this.spells) this.byNameMap.set(s.name, s);
    this.runes = Object.entries(raw.runes).map(([itemId, r]) => ({ itemId: Number(itemId), id: n(r.id), name: String(r.name ?? ""), group: n(r.group), exhaustion: n(r.exhaustion), area: Array.isArray(r.area) ? (r.area as number[][]) : null })).sort((a, c) => a.name.localeCompare(c.name));
    for (const r of this.runes) this.runeByItem.set(r.itemId, r);
  }

  get(id: number): SpellInfo | undefined { return id > 0 ? this.byId.get(id) : undefined; }
  /** pelo nome de exibicao (SpellInfo.Default["Blood Rage"] do gamelib) */
  byName(name: string): SpellInfo | undefined { return this.byNameMap.get(name); }
  /** indice do icone na folha spell-icons-32x32 (20 colunas): SpellIcons[nome][1] ou o proprio numero */
  static iconIndex(s: SpellInfo): number {
    const n = Number(s.icon);
    if (Number.isFinite(n) && n > 0) return n;
    return raw.icons[s.icon]?.[0] ?? s.id;
  }
  /** posicao do recorte na folha (Spells.getImageClipNormal): 32 px por icone, 20 por linha */
  static iconClip(s: SpellInfo): { x: number; y: number } {
    const i = SpellCatalog.iconIndex(s) - 1;
    return { x: (i % 20) * 32, y: Math.floor(i / 20) * 32 };
  }
  rune(itemId: number): RuneInfo | undefined { return this.runeByItem.get(itemId); }
  area(name: string): number[][] | undefined { return raw.areas[name]; }
  static get vocationNames(): string[] { return raw.vocations; }

  /**
   * gamelib/util.lua translateVocation: o byte de vocacao do servidor (1 knight, 2 paladin,
   * 3 sorcerer, 4 druid, 5 monk; +10 = promovido) vira o indice PROMOVIDO da lista de
   * vocacoes das spells (8 EK, 7 RP, 5 MS, 6 ED, 9 EM).
   */
  static translateVocation(serverVocation: number): number {
    const v = serverVocation % 10;
    return v === 1 ? 8 : v === 2 ? 7 : v === 3 ? 5 : v === 4 ? 6 : v === 5 ? 9 : 0;
  }

  /** spells que a vocacao pode ter (lista para a UI) */
  forVocation(serverVocation: number): SpellInfo[] {
    const voc = SpellCatalog.translateVocation(serverVocation);
    return voc === 0 ? this.spells : this.spells.filter((s) => s.vocations.length === 0 || s.vocations.includes(voc));
  }

  /** helper.lua var_0_63: spell "de combate" (alvo, area, chain, posicao) — as unicas que o shooter roda */
  static isOffensive(s: SpellInfo): boolean { return s.range > 0 || s.area !== null || s.chain || s.castOnPosition || TARGET_LIKE.has(s.id); }
  /** precisa de alvo (range > 0 ou lista de alvo-like) */
  static needsTarget(s: SpellInfo): boolean { return s.range > 0 || TARGET_LIKE.has(s.id); }
  /** var_0_62: area "grande" (mais de 1 celula) e sem range — exori, mas, wave... */
  static isAreaSpell(s: SpellInfo): boolean { return s.area !== null && areaCells(s.area) > 1 && (s.range === 0 || s.castOnPosition); }

  /**
   * Spell "direcional": a area muda quando gira, entao para onde o personagem olha decide o que
   * ela pega — as waves (hur) e os beams (lux). As "mas" sao aneis simetricos e caem fora daqui.
   * E' o mesmo conjunto que o servidor marca com `spell:needDirection(true)`: 17 dos 18 saem por
   * este teste, e o 18o (Balanced Brawl) nao tem matriz no dump do client, por isso a lista extra.
   */
  static isDirectional(s: SpellInfo): boolean {
    if (DIRECTIONAL_EXTRA.has(s.id)) return true;
    if (!s.area || s.castOnPosition || s.chain) return false;
    const turned = rotateArea(s.area, Direction.East);
    if (turned.length !== s.area.length) return true;
    for (let y = 0; y < turned.length; y++) {
      const a = turned[y]!;
      const b = s.area[y]!;
      if (a.length !== b.length) return true;
      for (let x = 0; x < a.length; x++) if (a[x] !== b[x]) return true;
    }
    return false;
  }

  /** ids das direcionais, para o pacote 0xC8 de "aim at target" (calculado uma vez) */
  get directionalIds(): number[] {
    if (!this.directionalCache) this.directionalCache = this.spells.filter((s) => s.id > 0 && SpellCatalog.isDirectional(s)).map((s) => s.id);
    return this.directionalCache;
  }
  private directionalCache: number[] | null = null;
}

/** o servidor marca needDirection nela, mas o dump do client nao traz matriz de area (monge) */
const DIRECTIONAL_EXTRA = new Set<number>([280]);

/** quantas celulas "1" a area tem */
export function areaCells(area: number[][]): number {
  let c = 0;
  for (const row of area) for (const v of row) if (v === 1) c++;
  return c;
}

/** helper.lua var_0_76: gira a matriz (definida olhando para o norte) para a direcao */
export function rotateArea(area: number[][], dir: DirectionValue): number[][] {
  const rows = area.length;
  const cols = area[0]?.length ?? 0;
  if (dir === Direction.North) return area;
  const out: number[][] = [];
  if (dir === Direction.South) {
    for (let i = 0; i < rows; i++) { out[i] = []; for (let j = 0; j < cols; j++) out[i]![j] = area[rows - 1 - i]![cols - 1 - j]!; }
  } else if (dir === Direction.East) {
    for (let i = 0; i < cols; i++) { out[i] = []; for (let j = 0; j < rows; j++) out[i]![j] = area[rows - 1 - j]![i]!; }
  } else {
    for (let i = 0; i < cols; i++) { out[i] = []; for (let j = 0; j < rows; j++) out[i]![j] = area[j]![cols - 1 - i]!; }
  }
  return out;
}

/** var_0_77: coluna/linha da origem (celula 2 ou 3) */
function areaOrigin(area: number[][]): [number, number] | null {
  for (let y = 0; y < area.length; y++) for (let x = 0; x < area[y]!.length; x++) if (area[y]![x] === 2 || area[y]![x] === 3) return [x, y];
  return null;
}

export interface MonsterRef { position: Position; id: number }

/**
 * helper.lua var_0_78: quantas criaturas (com linha de visao a partir de `center`) caem na
 * area apontada para `dir`. Diagonais viram leste/oeste, como no original.
 */
export function countInArea(center: Position, dir: DirectionValue, area: number[][], monsters: MonsterRef[], includeOrigin: boolean, sightClear: (a: Position, b: Position) => boolean): number {
  let d = dir;
  if (d === Direction.SouthEast || d === Direction.NorthEast) d = Direction.East;
  else if (d === Direction.SouthWest || d === Direction.NorthWest) d = Direction.West;
  const rotated = rotateArea(area, d);
  const origin = areaOrigin(rotated);
  if (!origin) return 0;
  let count = 0;
  for (let y = 0; y < rotated.length; y++) {
    for (let x = 0; x < rotated[y]!.length; x++) {
      const v = rotated[y]![x];
      if (!(v === 1 || (includeOrigin && (v === 2 || v === 3)))) continue;
      const cell = { x: center.x + (x - origin[0]), y: center.y + (y - origin[1]), z: center.z };
      for (const m of monsters) {
        if (positionEquals(m.position, cell) && sightClear(center, m.position)) { count++; break; }
      }
    }
  }
  return count;
}

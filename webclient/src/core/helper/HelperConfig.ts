/**
 * Configuracao do Helper — MESMA forma do `helper.json` do client .exe
 * (mods/game_helper: helperConfig), para o jogador poder levar o preset de um
 * client ao outro. Tudo aqui e' dado puro; a regra mora no HelperEngine.
 */

/** cura por spell: abaixo de `percent` de vida, fala a spell `id` (client id do catalogo) */
export interface HealSpellSlot { percent: number; id: number }
/** potion: abaixo de `percent` usa o item `id`; priority 0/1 = vida (ordem), 2 = mana */
export interface PotionSlot { percent: number; priority: number; id: number }
export interface TrainingSlot { enabled: boolean; percent: number; id: number }
export interface HasteSlot { enabled: boolean; safecast: boolean; id: number }
export interface FriendHealSlot { enabled: boolean; name: string; percent: number }
/**
 * Exercise Training: a arma escolhida (id do item). So' o web guarda isso — no .exe o slot
 * e' de sessao. O "Enable" NAO persiste de proposito: e' arma com carga, ninguem quer o
 * personagem gastando exercise weapon sozinho ao logar.
 */
export interface ExerciseSlot { id: number }

/** spell do shooter (uma linha do preset) */
export interface ShooterSpell {
  id: number;
  /** 0 = normal, 1 = na posicao do mouse, 2 = na propria posicao (so' spells castOnPosition) */
  castMode: number;
  selfCast: boolean;
  /** solta mesmo com so' 1 criatura em volta (spells de area) */
  forceCast: boolean;
  /** fora da rotacao: solta sempre que puder, antes das outras */
  outOfCycle: boolean;
  /** repete a cada N voltas da rotacao (0 = toda volta) */
  repeatEvery: number;
  priority: number;
  /** minimo de criaturas na area */
  creatures: number;
  /** minimo de mana (%) para soltar */
  percent: number;
}
export interface ShooterRune { id: number; castMode: number; forceCast: boolean; creatures: number }
export interface ShooterProfile {
  aura: number;
  instance: number;
  autoTargetMode: number;
  spells: ShooterSpell[];
  runes: ShooterRune[];
}

import type { StanceRule, StanceSetting } from "./Stance";
import { DEFAULT_ROUTE_CONFIG, type RouteConfig } from "./Route";

export interface HelperConfig {
  terms: boolean;
  /** postura padrao com qualquer monstro (aba Postura) */
  stance: StanceSetting;
  /** excecoes por monstro */
  stanceRules: StanceRule[];
  /** rota por nodes (a do catalogo da hunt, mandada pelo servidor ao entrar na instancia) */
  route: RouteConfig;
  currentLockedTargetId: number;
  autoTargetEnabled: boolean;
  /** nomes que o alvo automatico NUNCA marca (ver ignoresMonster) */
  targetIgnore: string[];
  magicShooterOnHold: boolean;
  magicShooterHotkeyPriority: boolean;
  magicShooterStrictOrder: boolean;
  magicShooterEnabled: boolean;
  autoChangeGold: boolean;
  autoEatFood: boolean;
  selectedShooterProfile: string;
  spells: HealSpellSlot[];
  potions: PotionSlot[];
  training: TrainingSlot[];
  haste: HasteSlot[];
  friendhealing: FriendHealSlot[];
  gransiohealing: FriendHealSlot[];
  exercise: ExerciseSlot;
  shooterProfiles: Record<string, ShooterProfile>;
  autoTargetMode: number;
}

/**
 * Lista de "nunca atacar" do alvo automatico.
 *
 * O jogador digita o NOME do monstro. A comparacao ignora maiusculas e espaco em volta,
 * e uma entrada terminada em `*` casa por prefixo — "dragon*" pega Dragon, Dragon Lord e
 * Dragon Hatchling de uma vez, que e' como a familia aparece no jogo.
 */
export function normalizeIgnoreList(raw: unknown): string[] {
  const vistos = new Set<string>();
  const out: string[] = [];
  for (const x of Array.isArray(raw) ? raw : []) {
    if (typeof x !== "string") continue;
    const nome = x.trim().replace(/\s+/g, " ");
    const chave = nome.toLowerCase();
    if (!nome || vistos.has(chave)) continue;
    vistos.add(chave);
    out.push(nome);
    if (out.length >= 60) break;
  }
  return out;
}

/** o nome casa com alguma entrada da lista? (exato ou por prefixo com `*`) */
export function ignoresMonster(lista: readonly string[], nome: string): boolean {
  const alvo = nome.trim().toLowerCase();
  if (!alvo) return false;
  for (const entrada of lista) {
    const e = entrada.trim().toLowerCase();
    if (!e) continue;
    if (e.endsWith("*") ? alvo.startsWith(e.slice(0, -1)) : alvo === e) return true;
  }
  return false;
}

/** modos de auto target (helper.lua var_0_23) */
export const AUTO_TARGET_MODES: Array<{ value: number; label: string }> = [
  { value: 1, label: "Mais perto" },
  { value: 2, label: "Mais longe" },
  { value: 3, label: "Menos vida" },
  { value: 4, label: "Mais vida" },
  { value: 5, label: "Melhor area" },
  { value: 6, label: "Mais perto, menos vida" },
  { value: 7, label: "Mais perto, mais vida" },
  { value: 8, label: "Mais longe, menos vida" },
  { value: 9, label: "Mais longe, mais vida" },
];

export interface PotionInfo { type: "health" | "mana"; name: string; id: number }
/** catalogo de potions do helper.lua (var_0_67) */
export const POTIONS: PotionInfo[] = [
  { type: "mana", name: "Mana Potion", id: 268 },
  { type: "mana", name: "Strong Mana Potion", id: 237 },
  { type: "mana", name: "Great Mana Potion", id: 238 },
  { type: "mana", name: "Ultimate Mana Potion", id: 23373 },
  { type: "mana", name: "Superior Mana Potion", id: 53162 },
  { type: "mana", name: "Distilled Superior Mana Potion", id: 53163 },
  { type: "mana", name: "Distilled Ultimate Mana Potion", id: 53164 },
  { type: "health", name: "Health Potion", id: 266 },
  { type: "health", name: "Strong Health Potion", id: 236 },
  { type: "health", name: "Great Health Potion", id: 239 },
  { type: "health", name: "Ultimate Health Potion", id: 7643 },
  { type: "health", name: "Supreme Health Potion", id: 23375 },
  { type: "health", name: "Great Spirit Potion", id: 7642 },
  { type: "health", name: "Ultimate Spirit Potion", id: 23374 },
  { type: "health", name: "Small Health Potion", id: 7876 },
];
export const potionById = (id: number): PotionInfo | undefined => POTIONS.find((p) => p.id === id);
export const isHealthPotion = (id: number): boolean => potionById(id)?.type === "health";
export const isManaPotion = (id: number): boolean => potionById(id)?.type === "mana";

/** comidas (helper.lua var_0_54/55): custom do RubinOT primeiro, depois as oficiais */
export const FOOD_IDS: number[] = [
  61615, 61672, 61930, 62184, 62267, 62268, 63235, 63314, 63723, 64356, 64568, 65027, 65026, 65587, 65891, 65892,
  65893, 65894, 3577, 3578, 3579, 3581, 3582, 3583, 3585, 3586, 3587, 3588, 3589, 3592, 3595, 3597,
  3600, 3601, 3602, 3606, 3607, 3723, 3724, 3725, 3728, 3731, 3732, 8011, 8014, 8016, 8017, 12310,
  14085, 17457, 17820, 17821, 21143, 21144, 21146, 23535, 23545, 24382,
];

/** spells de cura que NAO entram na regra de "vida abaixo de X" (helper.lua var_0_65: sio/UH em outros, etc.) */
export const HEAL_SPELLS_EXCLUDED = new Set<number>([275, 274, 159, 147, 160, 242]);

export function defaultShooterProfile(): ShooterProfile {
  const spells: ShooterSpell[] = [];
  for (let i = 1; i <= 5; i++) spells.push({ id: 0, castMode: 0, selfCast: false, forceCast: false, outOfCycle: false, repeatEvery: 0, priority: i, creatures: 1, percent: 5 });
  const runes: ShooterRune[] = [];
  for (let i = 0; i < 3; i++) runes.push({ id: 0, castMode: 0, forceCast: false, creatures: 1 });
  return { aura: 0, instance: 0, autoTargetMode: 1, spells, runes };
}

function loadStance(o: Record<string, unknown>, d: StanceSetting): StanceSetting {
  const m = o.mode;
  const mode: StanceSetting["mode"] = m === "chase" || m === "distance" ? m : d.mode;
  const distance = Math.max(1, Math.min(6, num(o.distance, d.distance)));
  const fleeBelow = Math.max(0, Math.min(90, num(o.fleeBelow, d.fleeBelow)));
  const av = o.avoid;
  const avoid: StanceSetting["avoid"] = av === "wave" || av === "beam" ? av : "none";
  const danger = Math.max(0, Math.min(5, num(o.danger, d.danger)));
  return { mode, distance, fleeBelow, avoid, danger };
}

export function defaultHelperConfig(): HelperConfig {
  return {
    terms: false,
    stance: { mode: "chase", distance: 3, fleeBelow: 0, avoid: "none", danger: 1 },
    stanceRules: [],
    route: { ...DEFAULT_ROUTE_CONFIG },
    currentLockedTargetId: 0,
    autoTargetEnabled: false,
    targetIgnore: [],
    magicShooterOnHold: false,
    magicShooterHotkeyPriority: false,
    magicShooterStrictOrder: false,
    magicShooterEnabled: false,
    autoChangeGold: false,
    autoEatFood: false,
    selectedShooterProfile: "Default",
    spells: [{ percent: 80, id: 0 }, { percent: 80, id: 0 }, { percent: 80, id: 0 }],
    potions: [{ percent: 50, priority: 0, id: 0 }, { percent: 50, priority: 0, id: 0 }, { percent: 50, priority: 0, id: 0 }],
    training: [{ enabled: false, percent: 0, id: 0 }],
    haste: [{ enabled: false, safecast: false, id: 0 }],
    friendhealing: [{ enabled: false, name: "", percent: 0 }, { enabled: false, name: "", percent: 0 }],
    gransiohealing: [{ enabled: false, name: "", percent: 0 }, { enabled: false, name: "", percent: 0 }],
    exercise: { id: 0 },
    shooterProfiles: { Default: defaultShooterProfile() },
    autoTargetMode: 6,
  };
}

const num = (v: unknown, d: number): number => (typeof v === "number" && Number.isFinite(v) ? v : typeof v === "string" && v.trim() !== "" && Number.isFinite(Number(v)) ? Number(v) : d);
const bool = (v: unknown, d: boolean): boolean => (typeof v === "boolean" ? v : d);
const str = (v: unknown, d: string): string => (typeof v === "string" ? v : d);
const arr = (v: unknown): unknown[] => (Array.isArray(v) ? v : []);
const obj = (v: unknown): Record<string, unknown> => (v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : {});

/** le um helper.json (nosso ou do .exe) tolerando campo faltando/tipo errado — nunca joga fora o resto */
export function normalizeHelperConfig(raw: unknown): HelperConfig {
  const d = defaultHelperConfig();
  const r = obj(raw);
  const slot = <T>(list: unknown, defaults: T[], fill: (x: Record<string, unknown>, def: T) => T): T[] => {
    const src = arr(list);
    return defaults.map((def, i) => fill(obj(src[i]), def));
  };
  const profiles: Record<string, ShooterProfile> = {};
  for (const [name, p] of Object.entries(obj(r.shooterProfiles))) {
    const po = obj(p);
    const def = defaultShooterProfile();
    profiles[name] = {
      aura: num(po.aura, 0), instance: num(po.instance, 0), autoTargetMode: num(po.autoTargetMode, 1),
      spells: slot(po.spells, def.spells, (x, dd) => ({ id: num(x.id, 0), castMode: num(x.castMode, 0), selfCast: bool(x.selfCast, false), forceCast: bool(x.forceCast, false), outOfCycle: bool(x.outOfCycle, false), repeatEvery: num(x.repeatEvery, 0), priority: num(x.priority, dd.priority), creatures: num(x.creatures, 1), percent: num(x.percent, 5) })),
      runes: slot(po.runes, def.runes, (x) => ({ id: num(x.id, 0), castMode: num(x.castMode, 0), forceCast: bool(x.forceCast, false), creatures: num(x.creatures, 1) })),
    };
  }
  if (Object.keys(profiles).length === 0) profiles.Default = defaultShooterProfile();
  const selected = str(r.selectedShooterProfile, "Default");
  return {
    terms: bool(r.terms, false),
    stance: loadStance(obj(r.stance), d.stance),
    stanceRules: Array.isArray(r.stanceRules) ? (r.stanceRules as unknown[]).map((x) => { const o = obj(x); return { ...loadStance(o, d.stance), name: str(o.name, ""), priority: num(o.priority, 0), enabled: bool(o.enabled, true), minCount: Math.max(1, Math.min(8, num(o.minCount, 1))), hpMin: Math.max(0, Math.min(100, num(o.hpMin, 0))), hpMax: Math.max(0, Math.min(100, num(o.hpMax, 100))) }; }).filter((x) => x.name) : [],
    route: { follow: bool(obj(r.route).follow, d.route.follow), skipNearby: Math.max(1, Math.min(5, num(obj(r.route).skipNearby, d.route.skipNearby))) },
    currentLockedTargetId: 0,
    autoTargetEnabled: bool(r.autoTargetEnabled, false),
    targetIgnore: normalizeIgnoreList(r.targetIgnore),
    magicShooterOnHold: false,
    magicShooterHotkeyPriority: bool(r.magicShooterHotkeyPriority, false),
    magicShooterStrictOrder: bool(r.magicShooterStrictOrder, false),
    magicShooterEnabled: bool(r.magicShooterEnabled, false),
    autoChangeGold: bool(r.autoChangeGold, false),
    autoEatFood: bool(r.autoEatFood, false),
    selectedShooterProfile: profiles[selected] ? selected : Object.keys(profiles)[0]!,
    spells: slot(r.spells, d.spells, (x, dd) => ({ percent: num(x.percent, dd.percent), id: num(x.id, 0) })),
    potions: slot(r.potions, d.potions, (x, dd) => ({ percent: num(x.percent, dd.percent), priority: num(x.priority, 0), id: num(x.id, 0) })),
    training: slot(r.training, d.training, (x) => ({ enabled: bool(x.enabled, false), percent: num(x.percent, 0), id: num(x.id, 0) })),
    haste: slot(r.haste, d.haste, (x) => ({ enabled: bool(x.enabled, false), safecast: bool(x.safecast, false), id: num(x.id, 0) })),
    friendhealing: slot(r.friendhealing, d.friendhealing, (x) => ({ enabled: bool(x.enabled, false), name: str(x.name, ""), percent: num(x.percent, 0) })),
    gransiohealing: slot(r.gransiohealing, d.gransiohealing, (x) => ({ enabled: bool(x.enabled, false), name: str(x.name, ""), percent: num(x.percent, 0) })),
    exercise: { id: num(obj(r.exercise).id, 0) },
    shooterProfiles: profiles,
    autoTargetMode: num(r.autoTargetMode, d.autoTargetMode),
  };
}

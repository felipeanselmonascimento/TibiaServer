import type { LocalPlayer } from "../game/LocalPlayer";
import { chooseStep, fleeStep, stanceFor, chebyshev as cheb2, type StepContext } from "./Stance";
import { CostMap, tileInfoFrom, type DangerSource } from "./CostMap";
import { RouteEngine } from "./Route";
import type { GameMap } from "../game/GameMap";
import type { Container } from "../game/Container";
import type { Creature, Item, Thing } from "../game/Thing";
import { Direction, primaryDirectionTo, type DirectionValue, type Position } from "../game/Position";
import { SpellCatalog, countInArea, areaCells, type SpellInfo, type RuneInfo, type MonsterRef } from "./SpellCatalog";
import { defaultHelperConfig, normalizeHelperConfig, ignoresMonster, isHealthPotion, isManaPotion, potionById, FOOD_IDS, HEAL_SPELLS_EXCLUDED, type HelperConfig, type ShooterProfile, type ShooterSpell, type ShooterRune } from "./HelperConfig";
import { EXERCISE_DUMMIES, EXERCISE_WEAPONS, STANCE_NAMES, STANCES_ON_SERVER } from "./training_ids";

/** o que o motor precisa do jogo — GameSession implementa; testes passam um fake */
export interface HelperHost {
  now(): number;
  isOnline(): boolean;
  readonly player: LocalPlayer;
  readonly map: GameMap;
  readonly containers: Map<number, Container>;
  say(words: string): void;
  /** usa item (pelo id, o servidor acha) em cima do proprio jogador */
  useOnSelf(itemId: number): void;
  useItemById(itemId: number): void;
  useItemByIdWith(itemId: number, target: Thing): void;
  useItem(item: Item): void;
  attack(creatureId: number): void;
  cancelAttackAndFollow(): void;
  /** o modelo mudou (a UI redesenha) */
  changed(): void;
  /** hunt do autopilot em andamento (o servidor leva o char pela zona de protecao e traz de volta): PZ nao desliga nada */
  autopilotHunting?(): boolean;
  /** um passo (postura "manter distancia"/fuga) */
  walk?(direction: DirectionValue): void;
  /** chase on/off (postura melee x parado/distancia) */
  setChase?(on: boolean): void;
  /** andar ate' um tile pelo autowalk do servidor (rota por nodes); optimistic = tile nao visto conta como andavel */
  autoWalkTo?(pos: Position, opts?: { optimistic?: boolean; quiet?: boolean }): boolean;
  /** para o autowalk em andamento (a rota solta o passo quando aparece alvo) */
  stopWalking?(): void;
  /** nodes da rota da hunt em andamento (coordenadas da instancia) */
  autopilotRoute?(): Position[];
}

/** intervalos do helper.lua (var_0_34) — o ciclo roda a cada 50 ms */
const CYCLE_MS = 50;
const INTERVALS = { health: 250, mana: 100, routine: 1000, friend: 250, haste: 500, shooter: 100, target: 250, exercise: 10000, posture: 50, route: 500 } as const;
type CheckName = keyof typeof INTERVALS;
const POTION_EXHAUST = 1000;
/** bits do 0xA2 (PlayerIcon do Canary): Paralyze = 5, Haste = 6 */
const ICON_PARALYZE = 5;
const ICON_HASTE = 6;
const FOOD_EXHAUST = 1000;
/** raio (SQMs) em que o Auto Training procura o dummy (g_map.findItemsById(id, 5) do helper.lua) */
const EXERCISE_DUMMY_RANGE = 5;
const DUMMY_IDS = new Set(EXERCISE_DUMMIES);
/**
 * Quanto tempo cada stance fica ativa no NOSSO servidor (CONDITION_PARAM_TICKS dos scripts em
 * server/data/scripts/spells/support). Infinity = virtude do monk: alterna e fica ate' trocar
 * (setVirtue). O .exe nao sabe se a stance esta' ativa (LocalPlayer:isInstanceActive e' stub
 * "false" no rubinot_compat) e recasta a cada cooldown — aqui a renovacao espera a duracao.
 * Stance sem entrada aqui recasta pelo proprio cooldown (exhaustion), como o .exe.
 */
const STANCE_DURATION: Record<string, number> = {
  "Protector": 13000,
  "Blood Rage": 10000,
  "Sharpshooter": 10000,
  "Virtue of Harmony": Infinity,
  "Virtue of Justice": Infinity,
  "Virtue of Sustain": Infinity,
};
const STANCES_ON_SERVER_SET = new Set(STANCES_ON_SERVER);
/** rotulo do skill que a exercise weapon treina (constantes do exercise_training_weapons.lua) */
const EXERCISE_SKILL_LABEL: Record<string, string> = { SKILL_FIST: "punho", SKILL_SWORD: "espada", SKILL_AXE: "machado", SKILL_CLUB: "clava", SKILL_SHIELD: "escudo", SKILL_DISTANCE: "distancia", SKILL_MAGLEVEL: "magia" };
export interface ExerciseWeaponAvailable { id: number; count: number; skill: string; label: string }
/** spells fixas do sio em amigo (client ids): exura sio, exura gran sio, exura tio sio (monk) */
const SPELL_SIO = 84, SPELL_GRAN_SIO = 242, SPELL_TIO_SIO = 297;
const UH_RUNE = 3160;
/** helper.lua var_0_58 */
const TARGET_LIKE = new Set([258]);

const chebyshev = (a: Position, b: Position): number => Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y));
/** var_0_44: dentro da tela (7x5) e no mesmo andar */
const inView = (a: Position, b: Position): boolean => Math.abs(a.x - b.x) <= 7 && Math.abs(a.y - b.y) <= 5 && a.z === b.z;

interface ShooterEntry { kind: "spell"; spell: SpellInfo; config: ShooterSpell; slot: number }
interface RuneEntry { kind: "rune"; rune: RuneInfo; config: ShooterRune; slot: number }
type Entry = ShooterEntry | RuneEntry;
interface Planned { entry: Entry; seqStep?: number }

export type HelperLogKind = "heal" | "potion" | "shooter" | "rune" | "target" | "haste" | "tool" | "friend" | "exercise" | "stance" | "warn" | "error";
export interface HelperLogEntry { at: number; kind: HelperLogKind; text: string }
export interface HelperStatus {
  enabled: boolean;
  targetName: string;
  targetId: number;
  lastAction: string;
  lastActionAt: number;
  /** slot do shooter que esta' na vez (destaque na UI) */
  turnSlot: number;
  /** por que cada funcao esta' parada agora (vazio = agindo / nada a fazer) */
  reasons: { shooter: string; target: string; heal: string; mana: string; exercise: string; stance: string; posture: string; route: string };
  /** node da rota que ele esta' mirando (1-based; 0 = sem rota) */
  routeNode: number;
  /** motivo por slot do shooter (ultima passada) */
  slotReasons: string[];
  /** ultimas acoes, a mais nova por ultimo (max 40) */
  log: HelperLogEntry[];
}

/**
 * Port do mods/game_helper do client .exe: um ciclo de 50 ms dispara cada
 * checagem no proprio intervalo. Regras identicas ao Lua; o que o RubinOT fazia
 * com pacote proprio (cast em posicao) vira `say`, que no Canary e' o unico jeito.
 */
export class HelperEngine {
  config: HelperConfig = defaultHelperConfig();
  /** chave mestra (o .exe nasce ligado; as ferramentas nascem desligadas) */
  enabled = true;
  readonly catalog = new SpellCatalog();
  /** chamado depois de qualquer mudanca de config (a UI persiste) */
  onSave: ((json: string) => void) | null = null;
  readonly status: HelperStatus = { enabled: true, targetName: "", targetId: 0, lastAction: "", lastActionAt: 0, turnSlot: -1, reasons: { shooter: "", target: "", heal: "", mana: "", exercise: "", stance: "", posture: "", route: "" }, routeNode: 0, slotReasons: [], log: [] };
  /** Exercise Training ligado (estado de sessao, como o checkbox "Enable" do .exe — nao persiste) */
  exerciseEnabled = false;

  private timer: ReturnType<typeof setInterval> | null = null;
  private readonly elapsed: Record<CheckName, number> = { health: 0, mana: 0, routine: 0, friend: 0, haste: 0, shooter: 0, target: 0, exercise: 0, posture: 0, route: 0 };
  /** quando cada stance/aura foi solta (id da spell -> ms); vazio = nunca nesta sessao */
  private readonly stanceCastAt = new Map<number, number>();
  /** cooldowns locais (500 ms apos soltar, potion/food exhaust) por cima dos do servidor */
  private readonly localSpellUntil = new Map<number, number>();
  private readonly localGroupUntil = new Map<string, number>();
  private potionUntil = 0;
  private foodUntil = 0;
  private multiUseUntil = 0;
  private lastHasteAt = 0;
  private lastCastAt = 0;
  private lastManualAt = 0;
  private lastTargetId = 0;
  private rotationStep = 0;
  private lastShooterSpell: ShooterSpell | null = null;

  constructor(private readonly host: HelperHost) {}

  // ------------------------------------------------------------------ ciclo
  start(): void {
    if (this.timer) return;
    this.stanceCastAt.clear(); // sessao nova: o servidor nao carrega stance com o personagem
    this.timer = setInterval(() => this.cycle(), CYCLE_MS);
  }
  stop(): void {
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
  }
  get running(): boolean { return this.timer !== null; }

  /** o jogador fez algo na mao (hotkey/clique): com "hotkey priority" o shooter espera 1 s */
  noteManualAction(): void { this.lastManualAt = this.host.now(); }
  /** cooldown de uso multiplo (o servidor avisa "you are exhausted" — quem chama e' a UI/parsers) */
  noteMultiUseCooldown(ms: number): void { this.multiUseUntil = this.host.now() + ms; }

  setEnabled(v: boolean): void { this.enabled = v; this.status.enabled = v; this.host.changed(); }

  load(json: string | null): void {
    let raw: unknown = null;
    if (json) { try { raw = JSON.parse(json); } catch { raw = null; } }
    this.config = normalizeHelperConfig(raw);
    this.host.changed();
  }
  toJSON(): string { return JSON.stringify(this.config, null, 2); }
  /** muda a config e persiste */
  update(fn: (c: HelperConfig) => void): void {
    fn(this.config);
    this.onSave?.(this.toJSON());
    this.host.changed();
  }
  get profile(): ShooterProfile {
    const p = this.config.shooterProfiles[this.config.selectedShooterProfile];
    if (p) return p;
    const first = Object.keys(this.config.shooterProfiles)[0];
    if (first) { this.config.selectedShooterProfile = first; return this.config.shooterProfiles[first]!; }
    return (this.config.shooterProfiles.Default = { aura: 0, instance: 0, autoTargetMode: 1, spells: [], runes: [] });
  }

  private cycle(): void {
    if (!this.host.isOnline()) return;
    // PRIORIDADE 1: paralisado, a haste sai antes de qualquer outra checagem, em todo tick
    // (50 ms), nao so' a cada 500 ms — e' o que tira o personagem da paralisia
    if (this.hastePending()) {
      try { this.checkAutoHaste(); } catch (e) { this.note(`erro em haste: ${(e as Error).message}`); }
    }
    for (const name of Object.keys(INTERVALS) as CheckName[]) {
      this.elapsed[name] += CYCLE_MS;
      if (this.elapsed[name] < INTERVALS[name]) continue;
      this.elapsed[name] = 0;
      try { this.run(name); } catch (e) { this.note(`erro em ${name}: ${(e as Error).message}`); }
    }
  }

  private run(name: CheckName): void {
    switch (name) {
      case "health": return this.checkHealthHealing();
      case "mana": return this.checkMana();
      case "routine": return this.routineChecks();
      case "friend": return this.checkFriendHealing();
      case "haste": return this.checkAutoHaste();
      case "shooter": return this.checkMagicShooter();
      case "target": return this.checkAutoTarget();
      case "exercise": return this.checkExercise();
      case "posture": return this.checkPosture();
      case "route": return this.checkRoute();
    }
  }

  // ------------------------------------------------------------------ postura (aba Targeting do ElfBot)
  private postureTargetId = 0;
  private postureChase: boolean | null = null;
  /** ultimo passo da postura (momentum do kiting: seguir vale, inverter custa) */
  private postureLastDir: DirectionValue | null = null;
  private postureLastDirAt = 0;
  private checkPosture(): void {
    if (!this.enabled) { this.reason("posture", "helper desligado"); return; }
    const target = this.attacking();
    const p = this.player;
    if (!target || target.healthPercent <= 0) { this.postureTargetId = 0; this.reason("posture", "sem alvo"); return; }
    // com passo previsto na fila (New Walking) o proximo passo parte do tile previsto — calcular
    // dali, senao o mesmo passo e' repetido a partir de um tile que ja' nao e' o do personagem
    const me = p.visualPosition;
    const monsters = this.monstersAround().filter((m) => inView(me, m.position));
    const countOf = (name: string) => monsters.filter((m) => m.name === name).length;
    const rule = stanceFor(target.name, target.healthPercent, countOf(target.name), this.config.stanceRules, this.config.stance);
    // mapa de custos: campos, perigo de cada monstro (pela regra dele) e as linhas de wave/beam
    // no corpo a corpo o perigo de proximidade nao entra (senao o proprio alvo empurra o personagem para longe);
    // fica so' campo + wave/beam. Em "manter distancia" o perigo de todos conta.
    const melee = rule.mode !== "distance";
    const sources: DangerSource[] = monsters.map((m) => {
      const r = m.id === target.id ? rule : stanceFor(m.name, m.healthPercent, countOf(m.name), this.config.stanceRules, this.config.stance);
      return { position: m.position, direction: m.direction, danger: melee ? 0 : r.danger, avoid: r.avoid };
    });
    const costMap = new CostMap(me, 9, (pos) => tileInfoFrom(this.host.map.getTile(pos)));
    costMap.addSources(sources);
    const lastDir = this.host.now() - this.postureLastDirAt < 1500 ? this.postureLastDir : null;
    const ctx: StepContext = { me, monsters: monsters.map((m) => m.position), target: target.position, setting: rule, cost: (pos) => costMap.cost(pos), costHere: costMap.costHere(me), walkable: (pos) => costMap.walkable(pos), lastDir };
    // fugir: vida abaixo da marca -> larga o alvo e se afasta de tudo
    const hpPct = p.stats.maxHealth > 0 ? (p.stats.health * 100) / p.stats.maxHealth : 100;
    if (rule.fleeBelow > 0 && hpPct < rule.fleeBelow) {
      this.host.cancelAttackAndFollow();
      const dir = fleeStep(ctx);
      if (dir !== null) this.host.walk?.(dir);
      this.reason("posture", `fugindo: vida ${Math.round(hpPct)}% < ${rule.fleeBelow}%`);
      if (this.postureTargetId !== -1) { this.note(`fugindo de ${target.name} (vida ${Math.round(hpPct)}%)`, "warn"); this.postureTargetId = -1; }
      return;
    }
    // melee = chase do jogo ligado (ele aproxima); manter distancia = chase desligado, a postura anda
    const wantChase = rule.mode !== "distance";
    if (this.postureTargetId !== target.id || this.postureChase !== wantChase) {
      this.postureTargetId = target.id; this.postureChase = wantChase;
      if ((p.chaseMode === 1) !== wantChase) this.host.setChase?.(wantChase);
    }
    const dir = chooseStep(ctx);
    if (dir !== null) { this.host.walk?.(dir); this.postureLastDir = dir; this.postureLastDirAt = this.host.now(); }
    const label = rule.mode === "distance" ? `mantendo ${rule.distance} SQMs` : "melee";
    const bad = ctx.costHere >= 30 && rule.mode !== "distance" ? " (saindo do tile ruim)" : "";
    this.reason("posture", `${label} em ${target.name}${dir !== null ? " · andando" : ""}${bad}`);
  }

  // ------------------------------------------------------------------ rota por nodes (cavebot)
  private readonly route = new RouteEngine(() => this.host.now());
  private routeWaitAt = 0;
  private routeWalking = false;
  private checkRoute(): void {
    const nodes = this.host.autopilotRoute?.() ?? [];
    if (!this.enabled || !(this.host.autopilotHunting?.() ?? false) || nodes.length === 0) { this.route.reset(); this.routeWaitAt = 0; this.status.routeNode = 0; this.reason("route", nodes.length ? "hunt parada" : "sem rota"); return; }
    const p = this.player;
    const me = p.position;
    // pausa com alvo (o do jogo ou o que o Helper acabou de marcar); sem alvo mas com bicho a vista,
    // da' 600 ms para o auto target marcar
    const markedRaw = this.status.targetId ? this.host.map.getCreatureById(this.status.targetId) : undefined;
    const marked = markedRaw && this.host.map.isOnMap(markedRaw) ? markedRaw : undefined;
    let busy = !!this.attacking() || (!!marked && marked.healthPercent > 0 && inView(me, marked.position));
    if (busy && this.routeWalking) { this.host.stopWalking?.(); this.routeWalking = false; }
    if (!busy && this.monstersAround().some((m) => inView(me, m.position))) {
      if (!this.routeWaitAt) this.routeWaitAt = this.host.now();
      if (this.host.now() - this.routeWaitAt < 600) busy = true;
    } else this.routeWaitAt = 0;
    const r = this.route.tick(nodes, me, this.config.route, busy || p.isInPz);
    this.status.routeNode = r.index + 1;
    if (r.walkTo) this.routeWalking = true;
    if (r.walkTo && !this.host.autoWalkTo?.(r.walkTo, { optimistic: true, quiet: true })) {
      // node fora do mapa conhecido (o A* do client so' ve a tela): passo guloso na direcao dele
      const node = r.walkTo;
      let best: DirectionValue | null = null, bestD = cheb2(me, node);
      for (const [dx, dy, dir] of [[0, -1, Direction.North], [1, 0, Direction.East], [0, 1, Direction.South], [-1, 0, Direction.West], [1, -1, Direction.NorthEast], [1, 1, Direction.SouthEast], [-1, 1, Direction.SouthWest], [-1, -1, Direction.NorthWest]] as Array<[number, number, DirectionValue]>) {
        const pos = { x: me.x + dx, y: me.y + dy, z: me.z };
        const tile = this.host.map.getTile(pos);
        const info = tileInfoFrom(tile);
        if (!info || !info.walkable || info.creature) continue;
        const d = cheb2(pos, node) + (dx !== 0 && dy !== 0 ? 0.5 : 0);
        if (d < bestD) { best = dir; bestD = d; }
      }
      if (best !== null) this.host.walk?.(best);
    }
    this.reason("route", r.status);
  }

  private note(action: string, kind: HelperLogKind = "tool"): void {
    this.status.lastAction = action;
    this.status.lastActionAt = this.host.now();
    this.status.log.push({ at: this.host.now(), kind, text: action });
    if (this.status.log.length > 40) this.status.log.shift();
    this.host.changed();
  }
  private reason(key: keyof HelperStatus["reasons"], text: string): void {
    if (this.status.reasons[key] !== text) { this.status.reasons[key] = text; this.host.changed(); }
  }

  // ------------------------------------------------------------------ util
  private get player(): LocalPlayer { return this.host.player; }
  private healthPercent(): number { const s = this.player.stats; return s.maxHealth > 0 ? (s.health / s.maxHealth) * 100 : 100; }
  private manaPercent(): number { const s = this.player.stats; return s.maxMana > 0 ? (s.mana / s.maxMana) * 100 : 100; }

  /** LocalPlayer::getInventoryCount: equipado + containers ABERTOS */
  inventoryCount(itemId: number): number {
    let n = 0;
    for (const it of this.player.inventory) if (it && it.id === itemId) n += Math.max(1, it.count);
    for (const c of this.host.containers.values()) for (const it of c.items) if (it.id === itemId) n += Math.max(1, it.count);
    return n;
  }
  hasItem(itemId: number): boolean { return itemId > 0 && this.inventoryCount(itemId) > 0; }

  private isSpellOnCooldown(spell: { id: number; group: Record<string, number> | number }): boolean {
    const now = this.host.now();
    const p = this.player;
    if ((p.spellCooldowns.get(spell.id) ?? 0) > now || (this.localSpellUntil.get(spell.id) ?? 0) > now) return true;
    const groups = typeof spell.group === "number" ? [String(spell.group)] : Object.keys(spell.group);
    for (const g of groups) {
      if ((p.groupCooldowns.get(Number(g)) ?? 0) > now || (this.localGroupUntil.get(g) ?? 0) > now) return true;
    }
    return false;
  }
  /**
   * Trava local depois de falar a magia: o cooldown da propria spell e o do grupo, como o
   * servidor vai cobrar (0xA4/0xA5 chegam depois — e conta god nem recebe). Antes eram 500 ms
   * fixos e, com o servidor demorando a responder, a haste saia 5x seguidas em "exhausted".
   */
  private markCast(spell: { id: number; exhaustion?: number; group: Record<string, number> | number }, ms = 500): void {
    const now = this.host.now();
    this.localSpellUntil.set(spell.id, now + Math.max(ms, spell.exhaustion ?? 0));
    if (typeof spell.group === "number") this.localGroupUntil.set(String(spell.group), now + ms);
    else for (const [g, cd] of Object.entries(spell.group)) this.localGroupUntil.set(g, now + Math.max(ms, cd));
  }

  /** var_0_45: monstros vivos, nao-summon, conhecidos no mapa (mesmo andar do jogador) */
  private monstersAround(): Creature[] {
    const out: Creature[] = [];
    const z = this.player.position.z;
    for (const c of this.host.map.allCreatures()) {
      if (c === this.player || c.position.z !== z) continue;
      if (c.creatureType !== 1 || c.healthPercent <= 0) continue; // 1 = monstro; 3/4 = summons
      if (!this.host.map.isOnMap(c)) continue; // sumiu da tela (ou o tile saiu da janela conhecida)
      out.push(c);
    }
    return out;
  }
  /**
   * O alvo do jogo, se ele ainda ESTIVER la'. Criatura que sumiu (morreu, andou
   * para fora da tela, foi teleportada) continua no cache por id com a ultima
   * posicao e vida — um fantasma. Tratar fantasma como alvo travava tudo: o
   * quadrado vermelho ficava num tile vazio e a rota nunca seguia.
   */
  private attacking(): Creature | undefined {
    const id = this.player.attackingId;
    const c = id ? this.host.map.getCreatureById(id) : undefined;
    return c && this.host.map.isOnMap(c) ? c : undefined;
  }

  /** castHealingSpell: cooldown, soul e item-fonte; fala as palavras */
  private castSpell(id: number, what: string): boolean {
    const spell = this.catalog.get(id);
    if (!spell || spell.id === 0) return false;
    if (this.isSpellOnCooldown(spell)) return false;
    if (spell.soul > 0) {
      if (this.player.stats.soul < spell.soul) return false;
      if (spell.source && !this.hasItem(spell.source)) return false;
    }
    this.host.say(spell.words);
    this.markCast(spell);
    this.note(`${what}: ${spell.name} (${spell.words})`, what === "cura" ? "heal" : what.startsWith("haste") ? "haste" : "shooter");
    return true;
  }

  private usePotion(itemId: number): boolean {
    const now = this.host.now();
    if (this.potionUntil > now || this.multiUseUntil > now) return true;
    if (!this.hasItem(itemId)) return false;
    this.host.useOnSelf(itemId);
    this.potionUntil = now + POTION_EXHAUST;
    this.note(`${potionById(itemId)?.name ?? `potion ${itemId}`} (vida ${Math.round(this.healthPercent())}%, mana ${Math.round(this.manaPercent())}%)`, "potion");
    return true;
  }

  // ------------------------------------------------------------------ cura
  /** checkHealthHealing: potions de vida (menor % primeiro) e spells de cura (menor % primeiro) */
  private checkHealthHealing(): void {
    if (!this.enabled) return;
    const hp = this.healthPercent();
    const rules = [...this.config.spells.filter((s) => s.id !== 0).map((s) => s.percent), ...this.config.potions.filter((p) => p.id !== 0 && p.priority < 2).map((p) => p.percent)];
    if (rules.length === 0) this.reason("heal", "nada configurado");
    else this.reason("heal", hp > Math.max(...rules) ? `vida ${Math.round(hp)}% - cura abaixo de ${Math.max(...rules)}%` : `vida ${Math.round(hp)}% - curando`);
    const potions = this.config.potions.filter((p) => p.priority < 2).sort((a, b) => (a.percent === b.percent ? a.priority - b.priority : a.percent - b.percent));
    for (const p of potions) {
      if (this.hasItem(p.id) && isHealthPotion(p.id) && hp <= p.percent) this.usePotion(p.id);
    }
    const spells = [...this.config.spells].sort((a, b) => (a.percent === b.percent ? a.id - b.id : a.percent - b.percent));
    for (const s of spells) {
      if (s.id === 0 || HEAL_SPELLS_EXCLUDED.has(s.id)) continue;
      if (hp <= s.percent) this.castSpell(s.id, "cura");
    }
  }

  /** checkMana: potion de mana (vida em risco tem prioridade) + mana training */
  private checkMana(): void {
    if (!this.enabled) return;
    const s = this.player.stats;
    const mp = this.manaPercent();
    const hp = this.healthPercent();
    // se uma potion de vida esta' devida, a de mana espera
    const healthDue = this.config.potions.some((p) => this.hasItem(p.id) && isHealthPotion(p.id) && p.priority !== 2 && hp <= p.percent);
    if (!healthDue) {
      const manaPotions = this.config.potions.filter((p) => isManaPotion(p.id) || p.priority === 2).sort((a, b) => a.percent - b.percent);
      for (const p of manaPotions) {
        if (this.hasItem(p.id) && mp <= p.percent) { this.usePotion(p.id); break; }
      }
    }
    const manaRules = this.config.potions.filter((p) => p.id !== 0 && (isManaPotion(p.id) || p.priority === 2)).map((p) => p.percent);
    this.reason("mana", manaRules.length === 0 ? "sem potion de mana" : mp > Math.max(...manaRules) ? `mana ${Math.round(mp)}% - potion abaixo de ${Math.max(...manaRules)}%` : `mana ${Math.round(mp)}% - bebendo`);
    const t = this.config.training[0];
    if (t && t.enabled && t.id !== 0 && s.maxMana > 0 && mp >= t.percent) this.castSpell(t.id, "treino");
  }

  // ------------------------------------------------------------------ rotina (1 s)
  private routineChecks(): void {
    if (!this.enabled) return;
    this.renewStances();
    if (this.player.stats.regenerationTime <= 500) this.autoEatFood();
    this.autoChangeGold();
  }

  // ------------------------------------------------------------------ stance / aura (painel do shooter)
  /** spells de Stance/Aura da vocacao do jogador (helper.lua var_0_49), na ordem do painel */
  stancesFor(serverVocation = this.player.vocation): SpellInfo[] {
    const names = STANCE_NAMES[SpellCatalog.translateVocation(serverVocation)] ?? [];
    return names.map((n) => this.catalog.byName(n)).filter((s): s is SpellInfo => !!s);
  }
  /** "Aura ..." vai no slot de aura (so' MS); o resto e' stance */
  static isAura(s: SpellInfo): boolean { return s.name.startsWith("Aura "); }
  /** a stance existe no nosso datapack (as do RubinOT que faltam sao dispensadas em vez de gritar no chat) */
  static stanceOnServer(s: SpellInfo): boolean { return STANCES_ON_SERVER_SET.has(s.name); }
  /** ms que a stance ainda dura (0 = nao esta' ativa; Infinity = virtude, fica ate' trocar) */
  stanceRemaining(id: number): number {
    const at = this.stanceCastAt.get(id);
    const spell = this.catalog.get(id);
    if (at === undefined || !spell) return 0;
    const duration = STANCE_DURATION[spell.name] ?? spell.exhaustion;
    if (duration === Infinity) return Infinity;
    return Math.max(0, at + duration - this.host.now());
  }

  /**
   * renewSelectedInstances + processPendingInstance do helper.lua: com o shooter ligado, a stance e
   * a aura do preset ficam sempre no ar. Uma por segundo, so' com mana e fora do cooldown.
   */
  private renewStances(): void {
    if (!this.config.magicShooterEnabled) { this.reason("stance", ""); return; }
    // stance e' do grupo de suporte, o mesmo da haste: paralisado, a haste tem a vez
    if (this.hastePending()) { this.reason("stance", "esperando a haste (paralisado)"); return; }
    const profile = this.profile;
    const list = this.stancesFor();
    const p = this.player;
    let why = "";
    for (const id of [profile.instance, profile.aura]) {
      if (!id) continue;
      const spell = list.find((s) => s.id === id);
      if (!spell) continue; // stance de outra vocacao no preset: ignora
      if (!HelperEngine.stanceOnServer(spell)) { why = `${spell.name} ainda nao existe no servidor`; continue; }
      if (this.stanceRemaining(id) > 0) { why = why || `${spell.name} ativa`; continue; }
      if (p.stats.mana < spell.mana) { why = `${spell.name}: sem mana (${spell.mana})`; continue; }
      if (this.isSpellOnCooldown(spell)) { why = `${spell.name}: cooldown`; continue; }
      this.host.say(spell.words);
      this.markCast(spell);
      this.stanceCastAt.set(id, this.host.now());
      // a nova stance derruba a anterior do mesmo tipo (virtude troca virtude): a antiga volta a "nunca solta"
      for (const other of list) if (other.id !== id && HelperEngine.isAura(other) === HelperEngine.isAura(spell)) this.stanceCastAt.delete(other.id);
      this.note(`${spell.name} (${spell.words})`, "stance");
      this.reason("stance", `${spell.name} ativa`);
      return;
    }
    this.reason("stance", why);
  }

  // ------------------------------------------------------------------ exercise training (10 s)
  setExerciseEnabled(v: boolean): void {
    this.exerciseEnabled = v;
    this.reason("exercise", v ? "procurando dummy" : "");
    if (v) this.checkExercise(); // o checkbox do .exe chama checkExerciseEvent() na hora
    this.host.changed();
  }

  /** exercise weapons no equipamento/mochilas abertas (o picker so' oferece o que existe) */
  exerciseWeaponsAvailable(): ExerciseWeaponAvailable[] {
    const counts = new Map<number, number>();
    const add = (it: Item | null | undefined) => { if (it && EXERCISE_WEAPONS[it.id]) counts.set(it.id, (counts.get(it.id) ?? 0) + Math.max(1, it.count)); };
    for (const it of this.player.inventory) add(it);
    for (const c of this.host.containers.values()) for (const it of c.items) add(it);
    return [...counts].map(([id, count]) => { const skill = EXERCISE_WEAPONS[id] ?? ""; return { id, count, skill, label: `exercise weapon de ${EXERCISE_SKILL_LABEL[skill] ?? skill.toLowerCase()}` }; });
  }
  static exerciseLabel(id: number): string | undefined {
    const skill = EXERCISE_WEAPONS[id];
    return skill ? `exercise weapon de ${EXERCISE_SKILL_LABEL[skill] ?? skill.toLowerCase()}` : undefined;
  }

  /** getExerciseDummy: dummy mais perto (ate' 5 SQMs, mesmo andar) com linha de visao ate' o jogador */
  private findExerciseDummy(): Item | undefined {
    const me = this.player.position;
    const found: Array<{ item: Item; d: number }> = [];
    for (const tile of this.host.map.tilesInRange(me, EXERCISE_DUMMY_RANGE, EXERCISE_DUMMY_RANGE, me.z)) {
      for (const t of tile.things) if (t.isItem && DUMMY_IDS.has(t.id)) found.push({ item: t, d: chebyshev(me, tile.position) });
    }
    found.sort((a, b) => a.d - b.d);
    for (const f of found) if (this.host.map.isSightClear(f.item.position, me)) return f.item;
    return undefined;
  }

  /** checkExerciseEvent: usa a arma no dummy; sem arma ou sem dummy, desliga sozinho (como o .exe) */
  private checkExercise(): void {
    if (!this.enabled || !this.exerciseEnabled) return;
    const id = this.config.exercise.id;
    if (!id || this.inventoryCount(id) === 0) {
      this.exerciseEnabled = false;
      this.reason("exercise", "arma nao esta' no equipamento nem em mochila aberta");
      this.note("exercise desligado: arma nao encontrada", "warn");
      return;
    }
    const dummy = this.findExerciseDummy();
    if (!dummy) {
      this.exerciseEnabled = false;
      this.reason("exercise", `nenhum dummy a ate' ${EXERCISE_DUMMY_RANGE} SQMs`);
      this.note("exercise desligado: nenhum dummy por perto", "warn");
      return;
    }
    this.host.useItemByIdWith(id, dummy);
    this.reason("exercise", `treinando no dummy a ${chebyshev(this.player.position, dummy.position)} SQM`);
    this.note(`${HelperEngine.exerciseLabel(id) ?? `item ${id}`} no dummy`, "exercise");
  }

  private autoEatFood(): void {
    if (!this.config.autoEatFood) return;
    const now = this.host.now();
    if (this.foodUntil >= now) return;
    for (const id of FOOD_IDS) {
      if (this.inventoryCount(id) > 0) {
        this.host.useItemById(id);
        this.foodUntil = now + FOOD_EXHAUST;
        this.note("comeu", "tool");
        return;
      }
    }
  }

  /** Helper.changeGold do compat: uma pilha fechada de 100 gold/platinum por vez, nos containers abertos */
  private autoChangeGold(): void {
    if (!this.config.autoChangeGold) return;
    for (const c of this.host.containers.values()) {
      for (const it of c.items) {
        if ((it.id === 3031 || it.id === 3035) && it.count >= 100) { this.host.useItem(it); this.note("trocou 100 moedas", "tool"); return; }
      }
    }
  }

  // ------------------------------------------------------------------ haste
  /** paralisado com auto haste configurado e a haste ainda nao de volta: a haste e' prioridade 1 */
  private hastePending(): boolean {
    if (!this.enabled) return false;
    const h = this.config.haste[0];
    if (!h || !h.enabled || h.id === 0) return false;
    const paralyzed = (this.player.states & (1n << BigInt(ICON_PARALYZE))) !== 0n;
    const hasted = (this.player.states & (1n << BigInt(ICON_HASTE))) !== 0n;
    return paralyzed && !hasted;
  }

  private checkAutoHaste(): void {
    if (!this.enabled) return;
    const h = this.config.haste[0];
    if (!h || !h.enabled || h.id === 0) return;
    if (!h.safecast && this.player.isInPz) return;
    const spell = this.catalog.get(h.id);
    if (!spell) return;
    const now = this.host.now();
    // Os icones do 0xA2 mandam: paralisado = a haste ja' caiu (o Canary remove a haste ao
    // paralisar), relanca na hora — o helper.lua so' esperava a duracao acabar e o personagem
    // ficava parado ate' 30 s. Com o icone de haste aceso nao ha' o que fazer; sem os dois,
    // vale a regra antiga da duracao (icone pode ainda nao ter chegado).
    const paralyzed = (this.player.states & (1n << BigInt(ICON_PARALYZE))) !== 0n;
    const hasted = (this.player.states & (1n << BigInt(ICON_HASTE))) !== 0n;
    if (!paralyzed && hasted) return;
    if (!paralyzed && now < this.lastHasteAt + spell.duration) return;
    // vida abaixo de alguma regra de cura segura a haste (checkHealthPriority do .exe) — MENOS
    // paralisado: a cura e' de outro grupo de magia e nao atrasa, e parado se morre mais
    if (!paralyzed && !this.healthPriorityOk()) return;
    if (this.castSpell(h.id, paralyzed ? "haste (paralisado)" : "haste")) this.lastHasteAt = now;
  }

  /** checkHealthPriority: com a vida abaixo de alguma regra de cura, nada de haste/sio */
  private healthPriorityOk(): boolean {
    const hp = this.healthPercent();
    for (const s of this.config.spells) if (s.id !== 0 && hp <= s.percent) return false;
    return true;
  }

  // ------------------------------------------------------------------ amigos (party)
  private checkFriendHealing(): void {
    if (!this.enabled) return;
    if (this.player.shield < 3) return; // nao esta' em party
    const [f1, f2] = this.config.friendhealing;
    const [g1, g2] = this.config.gransiohealing;
    const me = this.player.position;
    const members = [...this.host.map.allCreatures()].filter((c) => c !== this.player && c.creatureType === 0 && c.shield >= 3);
    members.sort((a, b) => (a.name === f1?.name ? -1 : b.name === f1?.name ? 1 : a.name.localeCompare(b.name)));
    for (const m of members) {
      const hp = m.healthPercent;
      if (!this.host.map.isSightClear(me, m.position) || !inView(me, m.position)) continue;
      if (g1?.enabled && m.name === g1.name && hp <= g1.percent) this.healFriend(m, SPELL_GRAN_SIO);
      if (g2?.enabled && m.name === g2.name && hp <= g2.percent) this.healFriend(m, SPELL_GRAN_SIO);
      for (const f of [f1, f2]) {
        if (!f?.enabled || m.name !== f.name || hp > f.percent) continue;
        const voc = SpellCatalog.translateVocation(this.player.vocation);
        if (voc === 5) this.useUhOn(m);
        else if (voc === 9) this.healFriend(m, SPELL_TIO_SIO);
        else this.healFriend(m, SPELL_SIO);
      }
    }
  }
  private healFriend(friend: Creature, spellId: number): void {
    const spell = this.catalog.get(spellId);
    if (!spell) return;
    if (!this.healthPriorityOk() || this.isSpellOnCooldown(spell)) return;
    this.host.say(`${spell.words} "${friend.name}"`);
    this.markCast(spell);
    this.note(`${spell.words} em ${friend.name}`, "friend");
  }
  private useUhOn(friend: Creature): void {
    if (!this.healthPriorityOk() || !this.hasItem(UH_RUNE)) return;
    const now = this.host.now();
    if (this.multiUseUntil > now) return;
    this.host.useItemByIdWith(UH_RUNE, friend);
    this.multiUseUntil = now + 1000;
    this.note(`UH em ${friend.name}`, "friend");
  }

  // ------------------------------------------------------------------ auto target
  private disableAutoTarget(reason: string): void {
    this.update((c) => { c.autoTargetEnabled = false; });
    this.note(`auto target desligado: ${reason}`, "warn");
  }

  private checkAutoTarget(): void {
    const hunting = this.host.autopilotHunting?.() ?? false;
    const p = this.player;
    // na hunt do autopilot quem luta e' o Helper: o alvo religa sozinho ao sair da PZ (a loja/templo sao pulos)
    if (this.enabled && hunting && !p.isInPz && !this.config.autoTargetEnabled) {
      this.update((c) => { c.autoTargetEnabled = true; });
      this.note("auto target ligado pela hunt", "target");
    }
    if (!this.enabled || !this.config.autoTargetEnabled) { this.reason("target", this.enabled ? "desligado" : "helper desligado"); return; }
    if (p.isInPz) { if (hunting) { this.reason("target", "zona de protecao"); return; } this.disableAutoTarget("zona de protecao"); return; }
    const me = p.position;
    const mode = this.config.autoTargetMode;
    let current = this.attacking();
    // o bicho sumiu (morreu fora da vista, andou para fora da tela, foi teleportado):
    // larga o alvo na hora para o Helper escolher outro e a rota voltar a andar
    if (!current && p.attackingId) {
      this.host.cancelAttackAndFollow();
      this.config.currentLockedTargetId = 0;
      this.lastTargetId = 0;
      this.status.targetName = ""; this.status.targetId = 0;
      this.note("alvo sumiu: procurando outro", "target");
    }
    // monstro na lista de "nunca atacar": se for o alvo de agora, larga na hora (vale
    // tambem para o que o jogador marcou a mao — foi ele que pediu para ignorar) e o
    // ciclo segue procurando outro
    if (current && ignoresMonster(this.config.targetIgnore, current.name)) {
      this.host.cancelAttackAndFollow();
      this.config.currentLockedTargetId = 0;
      this.lastTargetId = 0;
      this.status.targetName = ""; this.status.targetId = 0;
      this.note(`ignorando ${current.name}`, "target");
      current = undefined;
    }
    // alvo atual valido e ainda a vista: mantem (a menos que a regra de troca abaixo mande)
    if (current && current.id !== this.lastTargetId && current.healthPercent > 0 && inView(me, current.position) && this.host.map.isSightClear(me, current.position)) {
      this.config.currentLockedTargetId = current.id;
      this.status.targetName = current.name; this.status.targetId = current.id;
      this.reason("target", `atacando ${current.name}`);
      return;
    }
    let monsters = this.monstersAround();
    // a lista de ignorados vale so' para ESCOLHER alvo; o monstro continua contando na
    // postura e no perigo (ele bate no jogador mesmo sem ser marcado)
    let sobrouIgnorado = false;
    if (this.config.targetIgnore.length > 0) {
      const antes = monsters.length;
      monsters = monsters.filter((m) => !ignoresMonster(this.config.targetIgnore, m.name));
      sobrouIgnorado = monsters.length === 0 && antes > 0;
    }
    if (this.config.stanceRules.length > 0) {
      const prio = (m: Creature) => stanceFor(m.name, m.healthPercent, 1, this.config.stanceRules, this.config.stance).priority;
      const top = Math.max(0, ...monsters.filter((m) => inView(me, m.position)).map(prio));
      if (top > 0) monsters = monsters.filter((m) => prio(m) === top);
    }
    if (monsters.length === 0) { this.reason("target", sobrouIgnorado ? "so' monstro da lista de ignorados a vista" : "nenhum monstro a vista"); if (!current) { this.status.targetName = ""; this.status.targetId = 0; } }
    const refs: MonsterRef[] = monsters.map((m) => ({ position: m.position, id: m.id }));
    const aoeArea = this.catalog.area(SpellCatalog.translateVocation(p.vocation) === 7 ? "AREA_CIRCLE2X2" : "AREA_CIRCLE3X3") ?? [[1, 1, 1], [1, 3, 1], [1, 1, 1]];
    type Cand = { id: number; distance: number; health: number };
    let closest: Cand | null = null, farthest: Cand | null = null, lowest: Cand | null = null, highest: Cand | null = null;
    let closestLow: Cand | null = null, closestHigh: Cand | null = null, farthestLow: Cand | null = null, farthestHigh: Cand | null = null;
    let bestAoe: { id: number; creatures: number } | null = null;
    let currentSeen = false, currentDist = Infinity, currentHp = Infinity;
    for (const m of monsters) {
      const hp = m.healthPercent;
      if (hp <= 0 || !inView(me, m.position) || !this.host.map.isSightClear(me, m.position)) continue;
      const d = chebyshev(me, m.position);
      if (current && m.id === current.id) { currentSeen = true; currentDist = d; currentHp = hp; }
      const c: Cand = { id: m.id, distance: d, health: hp };
      if (!closest || d < closest.distance) closest = c;
      if (!farthest || d > farthest.distance) farthest = c;
      if (!lowest || hp < lowest.health) lowest = c;
      if (!highest || hp > highest.health) highest = c;
      if (!closestLow || d < closestLow.distance || (d === closestLow.distance && hp < closestLow.health)) closestLow = c;
      if (!closestHigh || d < closestHigh.distance || (d === closestHigh.distance && hp > closestHigh.health)) closestHigh = c;
      if (!farthestLow || d > farthestLow.distance || (d === farthestLow.distance && hp < farthestLow.health)) farthestLow = c;
      if (!farthestHigh || d > farthestHigh.distance || (d === farthestHigh.distance && hp > farthestHigh.health)) farthestHigh = c;
      const n = countInArea(m.position, Direction.North, aoeArea, refs, true, (a, b) => this.host.map.isSightClear(a, b));
      if (!bestAoe || n > bestAoe.creatures) bestAoe = { id: m.id, creatures: n };
    }
    const pick: Cand | { id: number; creatures: number } | null = ([null, closest, farthest, lowest, highest, bestAoe, closestLow, closestHigh, farthestLow, farthestHigh] as const)[mode] ?? closestLow;
    const chosen = pick && pick.id ? this.host.map.getCreatureById(pick.id) : undefined;
    const hysteresisModes = mode === 3 || mode === 4 || mode >= 6;
    const HP_GAP = 15, DIST_GAP = 2;
    if (hysteresisModes && currentSeen && pick && pick.id && current && pick.id !== current.id) {
      // so' troca de alvo quando a vantagem e' clara (evita ping-pong)
      const c = pick as Cand;
      let switchOk = false;
      if (mode === 3) switchOk = HP_GAP <= currentHp - c.health;
      else if (mode === 4) switchOk = HP_GAP <= c.health - currentHp;
      else {
        const preferClose = mode === 6 || mode === 7;
        const preferLow = mode === 6 || mode === 8;
        if (preferClose && c.distance <= 1 && currentDist > 1) switchOk = true;
        else {
          const distGain = preferClose ? currentDist - c.distance : c.distance - currentDist;
          const hpGain = preferLow ? currentHp - c.health : c.health - currentHp;
          switchOk = DIST_GAP <= distGain || (Math.abs(c.distance - currentDist) <= 1 && HP_GAP <= hpGain);
        }
      }
      if (!switchOk) { this.config.currentLockedTargetId = current.id; this.lastTargetId = current.id; return; }
    } else if (hysteresisModes && currentSeen && pick && current && pick.id === current.id) {
      this.config.currentLockedTargetId = current.id; this.lastTargetId = current.id; return;
    }
    if (chosen && (!current || current.id !== chosen.id)) {
      if (p.followingId) this.host.cancelAttackAndFollow();
      this.host.attack(chosen.id);
      this.config.currentLockedTargetId = chosen.id;
      this.lastTargetId = chosen.id;
      this.status.targetName = chosen.name; this.status.targetId = chosen.id;
      this.reason("target", `atacando ${chosen.name}`);
      this.note(`alvo: ${chosen.name}`, "target");
    } else if (current) { this.status.targetName = current.name; this.status.targetId = current.id; this.reason("target", `atacando ${current.name}`); }
    else {
      // sem alvo novo e sem alvo velho: dizer POR QUE (antes o motivo antigo ficava na
      // tela — depois de largar um monstro ignorado ainda se lia "atacando X")
      this.status.targetName = ""; this.status.targetId = 0;
      this.reason("target", sobrouIgnorado ? "so' monstro da lista de ignorados a vista"
        : monsters.length === 0 ? "nenhum monstro a vista" : "nenhum monstro com linha de visao");
    }
  }

  // ------------------------------------------------------------------ shooter
  private disableShooter(reason: string): void {
    this.update((c) => { c.magicShooterEnabled = false; });
    this.note(`shooter desligado: ${reason}`, "warn");
  }

  /** var_0_47: ordem da rotacao com repeatEvery */
  private rotationOrder(entries: Entry[]): number[] {
    const items = entries.filter((e): e is ShooterEntry => e.kind === "spell" && !e.config.outOfCycle).map((e) => ({ priority: e.config.priority, repeatEvery: e.config.repeatEvery || 0 })).sort((a, b) => a.priority - b.priority);
    const repeatOf = new Map<number, number>();
    for (const it of items) repeatOf.set(it.priority, it.repeatEvery);
    const order: number[] = [];
    const counters = new Map<number, number>();
    for (const it of items) {
      order.push(it.priority);
      if (it.repeatEvery > 0) counters.set(it.priority, it.repeatEvery);
      for (const [prio, left] of counters) {
        if (prio === it.priority) continue;
        const next = left - 1;
        if (next <= 0) { order.push(prio); counters.set(prio, repeatOf.get(prio) ?? 0); } else counters.set(prio, next);
      }
    }
    return order;
  }

  private checkMagicShooter(): void {
    const p = this.player;
    // na hunt do autopilot o shooter religa sozinho ao sair da PZ, como o alvo (a loja/templo sao pulos)
    if (this.enabled && (this.host.autopilotHunting?.() ?? false) && !p.isInPz && !this.config.magicShooterEnabled) {
      this.update((c) => { c.magicShooterEnabled = true; });
      this.note("shooter ligado pela hunt", "shooter");
    }
    if (!this.enabled || !this.config.magicShooterEnabled) { this.reason("shooter", this.enabled ? "desligado" : "helper desligado"); return; }
    if (p.isInPz) { if (this.host.autopilotHunting?.()) { this.reason("shooter", "zona de protecao"); return; } this.disableShooter("zona de protecao"); return; }
    if (p.followingId) { this.disableShooter("seguindo alguem"); return; }
    const now = this.host.now();
    if (this.config.magicShooterHotkeyPriority && now - this.lastManualAt < 1000) { this.reason("shooter", "esperando: voce usou uma hotkey"); return; }
    const profile = this.profile;
    const me = p.position;
    const monsters = this.monstersAround();
    const refs: MonsterRef[] = monsters.map((m) => ({ position: m.position, id: m.id }));
    let nearby = 0;
    for (const m of monsters) if (chebyshev(me, m.position) <= 6) nearby++;
    const sight = (a: Position, b: Position) => this.host.map.isSightClear(a, b);

    const entries: Entry[] = [];
    profile.spells.forEach((cfg, i) => { const spell = cfg.id ? this.catalog.get(cfg.id) : undefined; if (spell) entries.push({ kind: "spell", spell, config: cfg, slot: i }); });
    profile.runes.forEach((cfg, i) => { const rune = cfg.id ? this.catalog.rune(cfg.id) : undefined; if (rune) entries.push({ kind: "rune", rune, config: cfg, slot: i }); });
    entries.sort((a, b) => (a.kind === "spell" && b.kind === "spell" ? a.config.priority - b.config.priority : 0));

    let planned: Planned[] = entries.map((e) => ({ entry: e }));
    let order: number[] = [];
    let turnSlot = -1;
    if (this.config.magicShooterStrictOrder && entries.length > 0) {
      planned = [];
      const outOfCycle = entries.filter((e): e is ShooterEntry => e.kind === "spell" && e.config.outOfCycle).sort((a, b) => a.config.priority - b.config.priority);
      for (const e of outOfCycle) planned.push({ entry: e });
      order = this.rotationOrder(entries);
      if (order.length > 0) {
        if (this.rotationStep < 1 || order.length < this.rotationStep) this.rotationStep = 1;
        const byPriority = new Map<number, ShooterEntry>();
        for (const e of entries) if (e.kind === "spell" && !e.config.outOfCycle) byPriority.set(e.config.priority, e);
        for (let i = 0; i < order.length; i++) {
          const e = byPriority.get(order[this.rotationStep - 1]!);
          if (e && SpellCatalog.isOffensive(e.spell) && !this.isSpellOnCooldown(e.spell)) break;
          this.rotationStep = (this.rotationStep % order.length) + 1;
        }
        const e = byPriority.get(order[this.rotationStep - 1]!);
        if (e) { planned.push({ entry: e, seqStep: this.rotationStep }); turnSlot = e.slot; }
      }
      for (const e of entries) if (e.kind === "rune") planned.push({ entry: e });
    } else {
      const spells = entries.filter((e): e is ShooterEntry => e.kind === "spell");
      if (spells.length > 0) {
        let idx = 0;
        if (this.lastShooterSpell) { const i = spells.findIndex((e) => e.config === this.lastShooterSpell); if (i >= 0) idx = i; }
        turnSlot = spells[(idx + 1) % spells.length]!.slot;
      }
    }
    this.status.turnSlot = turnSlot;

    const manaPct = this.manaPercent();
    const voc = SpellCatalog.translateVocation(p.vocation);
    const target = this.attacking();
    const targetPos = target?.position;
    const slotReasons: string[] = new Array<string>(profile.spells.length).fill("");
    const why = (slot: number, text: string) => { if (slot >= 0 && slot < slotReasons.length) slotReasons[slot] = text; };
    if (planned.length === 0) this.reason("shooter", "nenhuma spell no preset");
    else if (monsters.length === 0) this.reason("shooter", "nenhum monstro a vista");
    else this.reason("shooter", `${nearby} bicho${nearby === 1 ? "" : "s"} perto`);
    this.status.slotReasons = slotReasons;
    for (const { entry, seqStep } of planned) {
      if (entry.kind === "spell") {
        const { spell, config } = entry;
        const slot = entry.slot;
        const targetLike = SpellCatalog.needsTarget(spell);
        const castMode = spell.castOnPosition ? (config.castMode || 0) : 0;
        if (p.stats.mana < spell.mana) { why(slot, `sem mana (${spell.mana})`); continue; }
        if (targetLike && !target && castMode === 0) { why(slot, "precisa de alvo"); continue; }
        if (spell.vocations.length > 0 && !spell.vocations.includes(voc)) { why(slot, "nao e' da sua vocacao"); continue; }
        if (p.knownSpells.length > 0 && !p.knownSpells.includes(spell.id)) { why(slot, "spell nao aprendida"); continue; }
        if (spell.spender) { why(slot, "precisa de harmonia"); continue; } // harmonia (monk) nao chega ao web client ainda
        if (manaPct < config.percent) { why(slot, `mana abaixo de ${config.percent}%`); continue; }
        let count = 0;
        if (castMode === 1) {
          // sem mouse: "posicao apontada" = a do alvo atual
          if (!targetPos || !spell.area) continue;
          count = countInArea(targetPos, Direction.North, spell.area, refs, true, sight);
        } else if (castMode === 2) {
          if (!spell.area) continue;
          count = countInArea(me, Direction.North, spell.area, refs, true, sight);
        } else if (spell.chain) {
          if (target && targetPos) { if (inView(me, targetPos) && sight(me, targetPos)) count = Math.max(nearby, 1); }
          else if (nearby > 0) count = nearby;
        } else if (targetLike) {
          if (!targetPos || targetPos.z !== me.z) continue;
          const range = spell.range || 3;
          if (chebyshev(me, targetPos) <= range) count = spell.area ? countInArea(targetPos, Direction.North, spell.area, refs, true, sight) : 1;
        } else if (spell.area) {
          // com alvo marcado, a direcional sai na direcao DELE (aim at target, 0xC8 no login):
          // contar pela direcao do personagem faria o Helper prever tiles que o servidor nao atinge
          const dir = targetPos && SpellCatalog.isDirectional(spell) ? primaryDirectionTo(me, targetPos) : (p.direction as DirectionValue);
          count = countInArea(me, dir, spell.area, refs, false, sight);
        }
        const singleTargetHold = castMode === 0 && !SpellCatalog.isAreaSpell(spell) && !spell.chain && !TARGET_LIKE.has(spell.id) && !config.forceCast && nearby > 1;
        if (count < config.creatures) { why(slot, `esperando ${config.creatures} na area (tem ${count})`); continue; }
        if (singleTargetHold) { why(slot, "segurando: mais de 1 bicho perto"); continue; }
        if (this.isSpellOnCooldown(spell)) { why(slot, "cooldown"); continue; }
        this.lastCastAt = now;
        this.host.say(spell.words);
        this.markCast(spell);
        why(slot, "soltou agora");
        this.note(`${spell.name} (${spell.words}) - ${count} na area`, "shooter");
        if (this.config.magicShooterStrictOrder) { this.advanceRotation(seqStep, order.length); return; }
        this.lastShooterSpell = config;
      } else {
        const { rune, config } = entry;
        if (this.inventoryCount(config.id) <= 0) continue;
        let thing: Thing | undefined;
        const castMode = config.castMode || 0;
        if (castMode === 1 && rune.area) {
          if (targetPos && countInArea(targetPos, Direction.North, rune.area, refs, true, sight) >= config.creatures) thing = this.topThingAt(targetPos);
        } else if (castMode === 2 && rune.area) {
          if (countInArea(me, Direction.North, rune.area, refs, true, sight) >= config.creatures) thing = this.topThingAt(me);
        } else if (rune.area) {
          // var_0_80: a criatura cuja area pega mais bichos
          let best = 0;
          for (const m of monsters) {
            if (!inView(me, m.position) || !sight(me, m.position)) continue;
            const n = countInArea(m.position, p.direction as DirectionValue, rune.area, refs, true, sight);
            if (config.creatures <= n && best < n) { best = n; thing = m; }
          }
        } else if (target && targetPos && inView(me, targetPos) && sight(me, targetPos)) thing = target;
        if (!thing || (!config.forceCast && !rune.area && nearby > 1)) continue;
        if (this.isSpellOnCooldown(rune)) continue;
        if (this.multiUseUntil > now) continue;
        this.lastCastAt = now;
        this.host.useItemByIdWith(config.id, thing);
        this.localGroupUntil.set(String(rune.group), now + 500);
        this.note(`${rune.name} em ${thing.isCreature ? thing.name : "posicao"}`, "rune");
        if (this.config.magicShooterStrictOrder) { this.advanceRotation(seqStep, order.length); return; }
      }
    }
  }

  private advanceRotation(seqStep: number | undefined, steps: number): void {
    if (seqStep === undefined) return;
    this.rotationStep = steps < 1 ? 1 : (seqStep % steps) + 1;
  }

  private topThingAt(pos: Position): Thing | undefined {
    const tile = this.host.map.getTile(pos);
    if (!tile || tile.things.length === 0) return undefined;
    return tile.things[tile.things.length - 1];
  }

  /**
   * Preset no formato do autopilot.lua: "heal:<words>@<pct>;...|pot:<id>@<pct>;...|shoot:<words>@<bichos>@<mana%>;..."
   * So' o que o servidor sabe usar: spells por palavras, potions de vida, spells ofensivas por prioridade.
   */
  presetWire(): string {
    const heal = this.config.spells.map((s) => ({ s, spell: this.catalog.get(s.id) })).filter((x) => x.spell).map((x) => `${x.spell!.words}@${x.s.percent}`);
    const pot = this.config.potions.filter((p) => p.id && p.priority < 2 && isHealthPotion(p.id)).map((p) => `${p.id}@${p.percent}`);
    const shoot = [...this.profile.spells].filter((s) => s.id).sort((a, b) => a.priority - b.priority).map((s) => ({ s, spell: this.catalog.get(s.id) })).filter((x) => x.spell).map((x) => `${x.spell!.words}@${x.s.creatures}@${x.s.percent}`);
    return `heal:${heal.join(";")}|pot:${pot.join(";")}|shoot:${shoot.join(";")}`;
  }

  /** para a UI: spells que fazem sentido no shooter (ofensivas) e nas curas, ja' filtradas pela vocacao */
  offensiveSpells(): SpellInfo[] { return this.catalog.forVocation(this.player.vocation).filter((s) => SpellCatalog.isOffensive(s)); }
  healingSpells(): SpellInfo[] { return this.catalog.forVocation(this.player.vocation).filter((s) => s.type === "Instant" && !SpellCatalog.isOffensive(s)); }
  /** area de uma spell/rune para preview (celulas 1/2/3) */
  static cells(area: number[][] | null): number { return area ? areaCells(area) : 0; }
}

import type { RawAppearance, RawAppearanceIndex, RawFlags, RawFrameGroup } from "./AssetTypes";

export const ThingCategory = { Item: 0, Creature: 1, Effect: 2, Missile: 3 } as const;
export type ThingCategoryValue = (typeof ThingCategory)[keyof typeof ThingCategory];

export const FrameGroupType = { Idle: 0, Moving: 1, Initial: 2 } as const;

export interface FrameGroup {
  type: number;
  patternWidth: number;
  patternHeight: number;
  patternDepth: number;
  layers: number;
  phases: number;
  spriteIds: number[];
  /** [min,max] por fase, em ms; vazio quando nao anima */
  durations: Array<[number, number]>;
  startPhase: number;
  loopType: number;
  loopCount: number;
  synchronized: boolean;
}

/**
 * Tipo de "coisa" (item/outfit/efeito/missil) com o que o parser e o renderer
 * precisam: flags de empilhamento/andar e os grupos de sprites. Espelho enxuto
 * do ThingType do OTClient — so' leitura, sem textura.
 */
export class ThingType {
  readonly groups: FrameGroup[];
  /** tamanho em tiles (1 ou 2) — vem da folha do 1o sprite; preenchido pelo SheetIndex */
  width = 1;
  height = 1;

  constructor(
    readonly id: number,
    readonly category: ThingCategoryValue,
    readonly flags: RawFlags,
    rawGroups: RawFrameGroup[],
    readonly name: string,
  ) {
    this.groups = rawGroups.map((g) => ({
      type: g[0],
      patternWidth: g[1],
      patternHeight: g[2],
      patternDepth: g[3],
      layers: g[4],
      phases: g[5],
      spriteIds: g[6],
      durations: g[7] === 0 ? [] : g[7],
      startPhase: g[8],
      loopType: g[9],
      loopCount: g[10],
      synchronized: g[11] === 1,
    }));
  }

  get isNull(): boolean { return this.groups.length === 0; }
  get isGround(): boolean { return this.flags.g !== undefined; }
  get groundSpeed(): number { return this.flags.g ?? 0; }
  get isGroundBorder(): boolean { return this.flags.c === 1; }
  get isOnBottom(): boolean { return this.flags.b === 1; }
  get isOnTop(): boolean { return this.flags.t === 1; }
  get isContainer(): boolean { return this.flags.ct === 1; }
  get isStackable(): boolean { return this.flags.st === 1; }
  get isSplash(): boolean { return this.flags.sp === 1; }
  get isFluidContainer(): boolean { return this.flags.fl === 1; }
  get isNotWalkable(): boolean { return this.flags.up === 1; }
  get isUsable(): boolean { return this.flags.us === 1; }
  get isForceUse(): boolean { return this.flags.fu === 1; }
  get isMultiUse(): boolean { return this.flags.mu === 1; }
  get isIgnoreLook(): boolean { return this.flags.il === 1; }
  get isPickupable(): boolean { return this.flags.tk === 1; }
  /** "avoid" do appearances: campo de fogo/veneno/energia — pisa, mas o pathfinding evita */
  get isAvoid(): boolean { return this.flags.av === 1; }
  get blocksProjectile(): boolean { return this.flags.bp === 1; }
  get isNotMoveable(): boolean { return this.flags.um === 1; }
  get isHangable(): boolean { return this.flags.hg === 1; }
  get isLyingCorpse(): boolean { return this.flags.ly === 1; }
  get isAnimateAlways(): boolean { return this.flags.aa === 1; }
  get isFullGround(): boolean { return this.flags.fb === 1; }
  get isTopEffect(): boolean { return this.flags.te === 1; }
  get hasElevation(): boolean { return (this.flags.el ?? 0) > 0; }
  get elevation(): number { return this.flags.el ?? 0; }
  get displacementX(): number { return this.flags.dx ?? 0; }
  get displacementY(): number { return this.flags.dy ?? 0; }
  get hookSouth(): boolean { return this.flags.hk === 1; }
  get hookEast(): boolean { return this.flags.hk === 2; }
  get classification(): number { return this.flags.uc ?? 0; }
  /** maior preco que um NPC paga pelo item (npcsaledata do appearances); 0 = ninguem compra */
  get npcBuyValue(): number { return this.flags.pv ?? 0; }
  get hasWearOut(): boolean { return this.flags.wo === 1; }
  get hasClockExpire(): boolean { return this.flags.ce === 1; }
  get hasExpire(): boolean { return this.flags.ex === 1; }
  get hasExpireStop(): boolean { return this.flags.es === 1; }
  get isDecoKit(): boolean { return this.flags.wk === 1; }
  /** "chargeable" do OTClient (itens com carga usam o count no wire) */
  get isChargeable(): boolean { return false; }

  /** grupo de sprites: outfits tem idle(0)/moving(1); itens/efeitos tem so' o inicial */
  group(type: number): FrameGroup {
    return this.groups.find((g) => g.type === type) ?? this.groups[0]!;
  }

  /** soma das fases de todos os grupos (m_animationPhases do OTClient) */
  get animationPhases(): number {
    return this.groups.reduce((n, g) => n + g.phases, 0);
  }

  /** posicao do quadro em `spriteIds` (a mesma que o atlas das auras usa) */
  spriteIndex(g: FrameGroup, layer: number, x: number, y: number, z: number, phase: number): number {
    return ((((phase % g.phases) * g.patternDepth + z) * g.patternHeight + y) * g.patternWidth + x) * g.layers + layer;
  }

  /** sprite id de um quadro (protobuf: indice sem w/h, a imagem ja' e' do tamanho exato) */
  spriteId(g: FrameGroup, layer: number, x: number, y: number, z: number, phase: number): number {
    return g.spriteIds[this.spriteIndex(g, layer, x, y, z, phase)] ?? 0;
  }
}

function build(raw: RawAppearance[], category: ThingCategoryValue): Map<number, ThingType> {
  const map = new Map<number, ThingType>();
  for (const [id, flags, groups, name] of raw) map.set(id, new ThingType(id, category, flags, groups, name ?? ""));
  return map;
}

/** Registro de todos os tipos, por categoria. Puro; construido do index.json. */
export class ThingTypes {
  private readonly byCategory: Map<number, ThingType>[];
  readonly maxId: number[];

  constructor(index: RawAppearanceIndex) {
    this.byCategory = [
      build(index.objects, ThingCategory.Item),
      build(index.outfits, ThingCategory.Creature),
      build(index.effects, ThingCategory.Effect),
      build(index.missiles, ThingCategory.Missile),
    ];
    this.maxId = this.byCategory.map((m) => Math.max(0, ...m.keys()));
  }

  get(id: number, category: ThingCategoryValue): ThingType | undefined {
    return this.byCategory[category]!.get(id);
  }

  isValid(id: number, category: ThingCategoryValue): boolean {
    return this.byCategory[category]!.has(id);
  }

  *all(category: ThingCategoryValue): IterableIterator<ThingType> {
    yield* this.byCategory[category]!.values();
  }
}

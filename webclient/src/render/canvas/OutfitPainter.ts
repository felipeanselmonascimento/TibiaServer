import type { RawAuraAtlas } from "@/core/assets/AssetTypes";
import type { SheetIndex } from "@/core/assets/SheetIndex";
import { FrameGroupType, ThingCategory, type FrameGroup, type ThingType, type ThingTypes } from "@/core/assets/ThingTypes";
import type { Outfit } from "@/core/game/Outfit";
import { Direction } from "@/core/game/Position";
import { colorizeOutfit } from "../outfitColor";
import { auraArt, auraPhase, auraPlan } from "../auras";

/** tamanho logico padrao do preview: cabe um sprite 64x64 (montaria) ancorado no canto */
export const OUTFIT_PREVIEW_SIZE = 64;
/** quadro do editor: as auras sao sprites de 96 ou 128 e nao cabem nos 64 */
export const OUTFIT_STAGE_SIZE = 128;
/** teto de folhas vivas no cache do painter (cada uma e' um PNG 384x384 decodificado) */
const MAX_SHEETS_CACHE = 48;
/** lado do tile, em pixels (o `width`/`height` do ThingType vem em tiles) */
const TILE = 32;

export interface OutfitPose {
  /** direcao do personagem (N/E/S/W) */
  direction: number;
  /** anima a caminhada (grupo Moving) em vez do idle */
  walking: boolean;
  /** desenha a montaria (pose z=1) quando o outfit tem `mount` */
  mounted: boolean;
}

/**
 * Pinta um outfit (com cores, addons e montaria) num canvas 2D, sem Pixi — para a
 * janela de outfit e miniaturas. Carrega as folhas PNG por <img> e cacheia a camada
 * colorida por (sprites, cores). `paint` e' sincrono: devolve false enquanto alguma
 * folha ainda carrega (e dispara o load) — quem anima chama de novo no proximo frame.
 * Montaria e cavaleiro saem da MESMA origem (o renderer do mapa soma e subtrai o
 * displacement de cada um e chega no mesmo ponto).
 */
export class OutfitPainter {
  private readonly images = new Map<string, HTMLImageElement | null>();
  private readonly colored = new Map<string, HTMLCanvasElement>();
  private readonly listeners = new Set<() => void>();
  private readonly scratch = document.createElement("canvas");
  /** lado do quadro da vez (o editor usa um maior para caber a aura) */
  private size = OUTFIT_PREVIEW_SIZE;
  /**
   * Ancora do desenho: o canto inferior-direito da caixa do personagem, em pixels do
   * quadro. TODO sprite (montaria, cavaleiro, aura) se pendura nela — que e' o que o
   * jogo faz. Centrar cada sprite pela PROPRIA largura descolaria um cavaleiro de 32
   * de uma montaria de 64, e punha metade da aura de 128 para fora do quadro.
   */
  private anchorX = OUTFIT_PREVIEW_SIZE;
  private anchorY = OUTFIT_PREVIEW_SIZE;
  /** auras cujas folhas ja' foram pedidas, e o ultimo quadro pronto de cada uma */
  private readonly auraWarm = new Set<number>();
  private readonly auraLast = new Map<number, number>();

  /** x do canto esquerdo do sprite */
  private left(w: number): number { return this.anchorX - w; }

  constructor(
    private readonly things: ThingTypes,
    private readonly sheets: SheetIndex,
    private readonly urlOf: (file: string) => string,
    /** atlas recortado por aura (vazio em assets antigos: cai no plano B) */
    private readonly auras: Map<number, RawAuraAtlas> = new Map(),
  ) {}

  /** avisa quando uma folha termina de carregar (para redesenhar) */
  onLoad(fn: () => void): () => void { this.listeners.add(fn); return () => { this.listeners.delete(fn); }; }

  /**
   * `centered` desenha o boneco no MEIO do quadro em vez do canto inferior-direito.
   * A ancora do jogo e' o canto (assim o sprite de 32 e o de 64 casam no mesmo tile), e
   * num quadro grande isso joga a maioria dos outfits — que sao 32x32 — para a direita.
   * So' vale sem montaria: montado, os dois sprites precisam da ancora do jogo para
   * ficarem alinhados um sobre o outro.
   */
  paint(ctx: CanvasRenderingContext2D, outfit: Outfit, pose: OutfitPose, now: number, centered = false, size = OUTFIT_PREVIEW_SIZE): boolean {
    this.size = size;
    ctx.clearRect(0, 0, size, size);
    if (outfit.lookType === 0) {
      if (outfit.lookTypeEx === 0) return true;
      const type = this.things.get(outfit.lookTypeEx, ThingCategory.Item);
      if (!type) return true;
      this.setAnchor(type, undefined, centered, 0);
      const g = type.groups[0]!;
      return this.blit(ctx, type.spriteId(g, 0, 0, 0, 0, this.phaseOf(g, now)));
    }
    const type = this.things.get(outfit.lookType, ThingCategory.Creature);
    if (!type) return true;
    let ok = true;
    const xPattern = directionPattern(pose.direction);
    let zPattern = 0;
    const mountType = pose.mounted && outfit.mount ? this.things.get(outfit.mount, ThingCategory.Creature) : undefined;
    this.setAnchor(type, mountType, centered, outfit.aura);
    if (mountType) {
      const mg = pose.walking ? mountType.group(FrameGroupType.Moving) : mountType.group(FrameGroupType.Idle);
      const mountSprite = mountType.spriteId(mg, 0, xPattern % mg.patternWidth, 0, 0, this.phaseOf(mg, now, pose.walking));
      ok = this.blit(ctx, mountSprite) && ok;
      zPattern = 1;
    }
    const group = pose.walking ? type.group(FrameGroupType.Moving) : type.group(FrameGroupType.Idle);
    const phase = this.phaseOf(group, now, pose.walking);
    const zp = zPattern % group.patternDepth;
    for (let yPattern = 0; yPattern < group.patternHeight; yPattern++) {
      if (yPattern > 0 && !(outfit.addons & (1 << (yPattern - 1)))) continue;
      const baseId = type.spriteId(group, 0, xPattern % group.patternWidth, yPattern, zp, phase);
      if (group.layers > 1) {
        const maskId = type.spriteId(group, 1, xPattern % group.patternWidth, yPattern, zp, phase);
        const layer = this.colorize(baseId, maskId, outfit);
        if (layer === undefined) { ok = false; continue; }
        if (layer) { ctx.drawImage(layer, this.left(layer.width), this.anchorY - layer.height); continue; }
      }
      ok = this.blit(ctx, baseId) && ok;
    }
    if (outfit.aura > 0) ok = this.blitAura(ctx, outfit.aura, xPattern, now) && ok;
    return ok;
  }

  /**
   * Ancora do quadro. Sem `centered` e' a do jogo (canto inferior-direito). Com
   * `centered` a caixa do personagem (ou da montaria) vai para o meio — mas a ancora
   * ainda cede o quanto a AURA precisar para caber: a Frost Shards e' 128x128
   * deslocada 40, e centrando cada sprite pela propria largura ela nascia meio quadro
   * fora, cortada em baixo e a direita.
   */
  private setAnchor(type: ThingType, mountType: ThingType | undefined, centered: boolean, aura: number): void {
    const size = this.size;
    if (!centered) { this.anchorX = size; this.anchorY = size; return; }
    const base = (mountType ?? type).width * TILE;
    this.anchorX = Math.round((size - base) / 2) + base;
    this.anchorY = size;
    if (aura <= 0) return;
    const art = auraArt(aura);
    const auraType = this.things.get(art.thing, ThingCategory.Creature);
    if (!auraType) return;
    this.anchorX = fit(this.anchorX, auraType.width * TILE, -art.dx, size);
    this.anchorY = fit(this.anchorY, auraType.height * TILE, -art.dy, size);
  }

  /** aura por cima do personagem, com o deslocamento do registro (ver render/auras.ts) */
  private blitAura(ctx: CanvasRenderingContext2D, aura: number, xPattern: number, now: number): boolean {
    const { thing, dx, dy } = auraArt(aura);
    const type = this.things.get(thing, ThingCategory.Creature);
    if (!type) return true;
    const g = type.group(FrameGroupType.Idle);
    const plan = auraPlan(type, g, this.sheets, this.auras.get(thing));
    // a aura NAO segue a caminhada do personagem: anima pelas duracoes do grupo dela
    const phase = auraPhase(plan, now);
    const x = xPattern % g.patternWidth;
    if (plan.atlas) {
      // atlas recortado: UM png com a animacao inteira (tools/webclient/aura_atlas.py)
      const f = plan.atlas.frames[type.spriteIndex(g, 0, x, 0, 0, phase)];
      if (!f || f[2] === 0) return true; // quadro vazio
      const img = this.image(plan.atlas.file);
      if (!img) return false;
      const [cw, ch] = plan.atlas.cell;
      // f[4]/f[5] recolocam o recorte no lugar dele dentro da celula original
      ctx.drawImage(img, f[0], f[1], f[2], f[3], this.left(cw) - dx + f[4], this.anchorY - ch - dy + f[5], f[2], f[3]);
      return true;
    }
    // plano B (assets sem atlas): a aura troca de FOLHA a cada quadro, entao pede todas
    // de uma vez — uma por quadro chega sempre depois que o quadro dela ja' passou
    if (!this.auraWarm.has(thing)) {
      this.auraWarm.add(thing);
      for (const id of plan.spriteIds) { const ref = this.sheets.resolve(id); if (ref) this.image(ref.file); }
    }
    const id = type.spriteId(g, 0, x, 0, 0, phase);
    const ref = this.sheets.resolve(id);
    if (ref && this.images.get(ref.file)) { this.auraLast.set(thing, id); return this.blit(ctx, id, -dx, -dy); }
    // o LRU do cache pode ter despejado as folhas da aura: pedir de novo
    if (ref && !this.images.has(ref.file)) this.auraWarm.delete(thing);
    // folha em voo: segura o ultimo quadro pronto em vez de piscar
    const last = this.auraLast.get(thing);
    if (last !== undefined) this.blit(ctx, last, -dx, -dy);
    return this.blit(ctx, id, -dx, -dy) && last !== undefined;
  }

  /** fase da animacao: caminhando cicla 1..n-1 a cada 100 ms; parado segue as duracoes do grupo */
  private phaseOf(g: FrameGroup, now: number, walking = false): number {
    if (g.phases <= 1) return 0;
    if (walking) return 1 + (Math.floor(now / 100) % Math.max(1, g.phases - 1));
    if (g.durations.length === 0) return Math.floor(now / 75) % g.phases;
    let total = 0;
    for (const [min] of g.durations) total += Math.max(1, min);
    let t = now % total;
    for (let i = 0; i < g.durations.length; i++) {
      t -= Math.max(1, g.durations[i]![0]);
      if (t < 0) return i;
    }
    return 0;
  }

  private blit(ctx: CanvasRenderingContext2D, spriteId: number, dx = 0, dy = 0): boolean {
    if (spriteId === 0) return true;
    const ref = this.sheets.resolve(spriteId);
    if (!ref) return true;
    const img = this.image(ref.file);
    if (!img) return false;
    ctx.drawImage(img, ref.x, ref.y, ref.w, ref.h, this.left(ref.w) + dx, this.anchorY - ref.h + dy, ref.w, ref.h);
    return true;
  }

  /** camada colorida em cache; undefined = folha carregando; null = sprite inexistente */
  private colorize(baseId: number, maskId: number, o: Outfit): HTMLCanvasElement | null | undefined {
    const key = `${baseId}:${maskId}:${o.head}:${o.body}:${o.legs}:${o.feet}`;
    const cached = this.colored.get(key);
    if (cached) return cached;
    const base = this.pixels(baseId);
    const mask = this.pixels(maskId);
    if (base === undefined || mask === undefined) return undefined;
    if (!base) return null;
    const out = new ImageData(new Uint8ClampedArray(base.data), base.width, base.height);
    if (mask) colorizeOutfit(out.data, mask.data, o.head, o.body, o.legs, o.feet);
    const canvas = document.createElement("canvas");
    canvas.width = out.width;
    canvas.height = out.height;
    canvas.getContext("2d")!.putImageData(out, 0, 0);
    this.colored.set(key, canvas);
    return canvas;
  }

  private pixels(spriteId: number): ImageData | null | undefined {
    const ref = spriteId ? this.sheets.resolve(spriteId) : undefined;
    if (!ref) return null;
    const img = this.image(ref.file);
    if (!img) return undefined;
    this.scratch.width = ref.w;
    this.scratch.height = ref.h;
    const ctx = this.scratch.getContext("2d", { willReadFrequently: true })!;
    ctx.clearRect(0, 0, ref.w, ref.h);
    ctx.drawImage(img, ref.x, ref.y, ref.w, ref.h, 0, 0, ref.w, ref.h);
    return ctx.getImageData(0, 0, ref.w, ref.h);
  }

  private image(file: string): HTMLImageElement | null {
    const cached = this.images.get(file);
    if (cached !== undefined) {
      // recem-usada vai para o fim da fila (o Map guarda a ordem de insercao)
      if (cached) { this.images.delete(file); this.images.set(file, cached); }
      return cached;
    }
    while (this.images.size >= MAX_SHEETS_CACHE) {
      const oldest = this.images.keys().next().value;
      if (oldest === undefined) break;
      this.images.delete(oldest);
    }
    this.images.set(file, null);
    const img = new Image();
    img.onload = () => { this.images.set(file, img); for (const fn of this.listeners) fn(); };
    img.onerror = () => console.warn(`folha ${file}: falha ao carregar`);
    img.src = this.urlOf(file);
    return null;
  }
}

function directionPattern(d: number): number {
  switch (d) {
    case Direction.NorthEast: case Direction.SouthEast: return Direction.East;
    case Direction.NorthWest: case Direction.SouthWest: return Direction.West;
    default: return d;
  }
}

/**
 * Encaixa a ancora para que uma caixa de `side` px deslocada `off` px caiba em `size`:
 * a arte ocupa [a - side + off, a + off]. Arte maior que o quadro perde pelo lado de
 * baixo/direita, nunca pelo de cima/esquerda.
 */
function fit(a: number, side: number, off: number, size: number): number {
  return Math.max(side - off, Math.min(a, size - off));
}

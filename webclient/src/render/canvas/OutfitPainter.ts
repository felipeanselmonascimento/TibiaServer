import type { RawAuraAtlas } from "@/core/assets/AssetTypes";
import type { SheetIndex } from "@/core/assets/SheetIndex";
import { FrameGroupType, ThingCategory, type FrameGroup, type ThingType, type ThingTypes } from "@/core/assets/ThingTypes";
import type { Outfit } from "@/core/game/Outfit";
import { Direction } from "@/core/game/Position";
import { colorizeOutfit } from "../outfitColor";
import { auraArt, auraPhase, auraPlan } from "../auras";

/** tamanho logico padrao do preview: cabe um sprite 64x64 (montaria) ancorado no canto */
export const OUTFIT_PREVIEW_SIZE = 64;
/**
 * Quadro do editor: as auras sao sprites de 96 ou 128 e nao cabem nos 64. Com o boneco
 * CENTRADO no quadro (e nao mais empurrado pela aura), a maior delas — Frost Shards,
 * 128x128 deslocada 40 — so' cabe inteira a partir de 144; 176 deixa folga para uma
 * aura maior no futuro. O palco corta o que sobra, igual dos quatro lados.
 */
export const OUTFIT_STAGE_SIZE = 176;
/** teto de folhas vivas no cache do painter (cada uma e' um PNG 384x384 decodificado) */
const MAX_SHEETS_CACHE = 48;
/** lado do tile, em pixels (o `width`/`height` do ThingType vem em tiles) */
const TILE = 32;

/** caixa dos pixels opacos de um sprite, e o tamanho do sprite */
interface InkBox { x0: number; y0: number; x1: number; y1: number; w: number; h: number }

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
  /** caixa da TINTA de um sprite (ver inkBox): null = folha vazia/inexistente */
  private readonly ink = new Map<number, InkBox | null>();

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
   * `centered` desenha o boneco no MEIO do quadro (nos dois eixos) em vez do canto
   * inferior-direito. A ancora do jogo e' o canto (assim o sprite de 32 e o de 64 casam
   * no mesmo tile), e num quadro grande isso joga a maioria dos outfits — que sao
   * 32x32 — para a direita e para baixo.
   */
  paint(ctx: CanvasRenderingContext2D, outfit: Outfit, pose: OutfitPose, now: number, centered = false, size = OUTFIT_PREVIEW_SIZE): boolean {
    this.size = size;
    ctx.clearRect(0, 0, size, size);
    if (outfit.lookType === 0) {
      if (outfit.lookTypeEx === 0) return true;
      const type = this.things.get(outfit.lookTypeEx, ThingCategory.Item);
      if (!type) return true;
      const g = type.groups[0]!;
      this.setAnchor(type, undefined, centered, type.spriteId(g, 0, 0, 0, 0, 0));
      return this.blit(ctx, type.spriteId(g, 0, 0, 0, 0, this.phaseOf(g, now)));
    }
    const type = this.things.get(outfit.lookType, ThingCategory.Creature);
    if (!type) return true;
    let ok = true;
    const xPattern = directionPattern(pose.direction);
    let zPattern = 0;
    const mountType = pose.mounted && outfit.mount ? this.things.get(outfit.mount, ThingCategory.Creature) : undefined;
    this.setAnchor(type, mountType, centered, this.refSprite(type, mountType, pose));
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
   * Sprite que manda no enquadramento: o corpo do boneco (ou o da montaria, quando ele
   * esta' montado — e' a peca de baixo e a maior). Sempre na FASE 0: a caixa da tinta
   * muda de um quadro para o outro da animacao, e centrar pela fase da vez faria o
   * personagem tremer parado no palco.
   */
  private refSprite(type: ThingType, mountType: ThingType | undefined, pose: OutfitPose): number {
    const alvo = mountType ?? type;
    const g = pose.walking ? alvo.group(FrameGroupType.Moving) : alvo.group(FrameGroupType.Idle);
    return alvo.spriteId(g, 0, directionPattern(pose.direction) % g.patternWidth, 0, 0, 0);
  }

  /**
   * Ancora do quadro. Sem `centered` e' a do jogo (canto inferior-direito). Com
   * `centered` o que vai para o meio do quadro — nos DOIS eixos — e' a TINTA do sprite
   * de referencia, e so' ela manda: a aura se pendura na mesma ancora e pode passar da
   * borda.
   *
   * Pela tinta, e nao pela caixa, porque a caixa mente: as nossas folhas guardam o
   * outfit de 32x32 dentro de uma celula de 64x64 encostada no canto inferior-direito
   * (e' a ancora do jogo), entao centrar a celula deixava o boneco meio tile abaixo e a
   * direita do centro. Enquanto a folha nao chega, vale a caixa — e o desenho se acerta
   * sozinho no repaint do `onLoad`.
   *
   * Antes a ancora ainda cedia o quanto a aura precisasse para caber inteira (a Frost
   * Shards e' 128x128 deslocada 40), e o efeito era o boneco PULAR de lugar a cada aura
   * escolhida na lista. O preview e' do personagem: ele fica parado no centro e a aura,
   * quando e' maior que o quadro, perde as bordas.
   */
  private setAnchor(type: ThingType, mountType: ThingType | undefined, centered: boolean, ref: number): void {
    const size = this.size;
    if (!centered) { this.anchorX = size; this.anchorY = size; return; }
    const box = mountType ?? type;
    this.anchorX = Math.round((size - box.width * TILE) / 2) + box.width * TILE;
    this.anchorY = Math.round((size - box.height * TILE) / 2) + box.height * TILE;
    const tinta = this.inkBox(ref);
    if (!tinta) return;
    this.anchorX = Math.round(size / 2 + tinta.w - (tinta.x0 + tinta.x1 + 1) / 2);
    this.anchorY = Math.round(size / 2 + tinta.h - (tinta.y0 + tinta.y1 + 1) / 2);
  }

  /**
   * Caixa dos pixels opacos de um sprite, em coordenadas DELE. Memorizada por sprite id
   * (uma leitura de pixels por sprite, so' quando o outfit/pose muda). `undefined`
   * enquanto a folha nao carregou; `null` quando o sprite e' vazio.
   */
  private inkBox(spriteId: number): InkBox | null | undefined {
    if (!spriteId) return null;
    const hit = this.ink.get(spriteId);
    if (hit !== undefined) return hit;
    const px = this.pixels(spriteId);
    if (px === undefined) return undefined; // folha em voo
    if (!px) { this.ink.set(spriteId, null); return null; }
    let x0 = px.width, y0 = px.height, x1 = -1, y1 = -1;
    for (let y = 0; y < px.height; y++) {
      for (let x = 0; x < px.width; x++) {
        if (px.data[(y * px.width + x) * 4 + 3]! <= 8) continue;
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
    const box = x1 < 0 ? null : { x0, y0, x1, y1, w: px.width, h: px.height };
    this.ink.set(spriteId, box);
    return box;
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
    const ctx = this.scratch.getContext("2d", { willReadFrequently: true });
    if (!ctx) return null; // sem canvas 2D (ambiente de teste): trata como sprite vazio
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

import type { SheetIndex } from "@/core/assets/SheetIndex";
import { FrameGroupType, ThingCategory, type FrameGroup, type ThingTypes } from "@/core/assets/ThingTypes";
import type { Outfit } from "@/core/game/Outfit";
import { Direction } from "@/core/game/Position";
import { colorizeOutfit } from "../outfitColor";

/** tamanho logico do preview: cabe um sprite 64x64 (montaria) ancorado no canto inferior-direito */
export const OUTFIT_PREVIEW_SIZE = 64;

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

  constructor(private readonly things: ThingTypes, private readonly sheets: SheetIndex, private readonly urlOf: (file: string) => string) {}

  /** avisa quando uma folha termina de carregar (para redesenhar) */
  onLoad(fn: () => void): () => void { this.listeners.add(fn); return () => { this.listeners.delete(fn); }; }

  paint(ctx: CanvasRenderingContext2D, outfit: Outfit, pose: OutfitPose, now: number): boolean {
    ctx.clearRect(0, 0, OUTFIT_PREVIEW_SIZE, OUTFIT_PREVIEW_SIZE);
    if (outfit.lookType === 0) {
      if (outfit.lookTypeEx === 0) return true;
      const type = this.things.get(outfit.lookTypeEx, ThingCategory.Item);
      if (!type) return true;
      const g = type.groups[0]!;
      return this.blit(ctx, type.spriteId(g, 0, 0, 0, 0, this.phaseOf(g, now)));
    }
    const type = this.things.get(outfit.lookType, ThingCategory.Creature);
    if (!type) return true;
    let ok = true;
    const xPattern = directionPattern(pose.direction);
    let zPattern = 0;
    const mountType = pose.mounted && outfit.mount ? this.things.get(outfit.mount, ThingCategory.Creature) : undefined;
    if (mountType) {
      const mg = pose.walking ? mountType.group(FrameGroupType.Moving) : mountType.group(FrameGroupType.Idle);
      ok = this.blit(ctx, mountType.spriteId(mg, 0, xPattern % mg.patternWidth, 0, 0, this.phaseOf(mg, now, pose.walking))) && ok;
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
        if (layer) { ctx.drawImage(layer, OUTFIT_PREVIEW_SIZE - layer.width, OUTFIT_PREVIEW_SIZE - layer.height); continue; }
      }
      ok = this.blit(ctx, baseId) && ok;
    }
    return ok;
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

  private blit(ctx: CanvasRenderingContext2D, spriteId: number): boolean {
    if (spriteId === 0) return true;
    const ref = this.sheets.resolve(spriteId);
    if (!ref) return true;
    const img = this.image(ref.file);
    if (!img) return false;
    ctx.drawImage(img, ref.x, ref.y, ref.w, ref.h, OUTFIT_PREVIEW_SIZE - ref.w, OUTFIT_PREVIEW_SIZE - ref.h, ref.w, ref.h);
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
    if (cached !== undefined) return cached;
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

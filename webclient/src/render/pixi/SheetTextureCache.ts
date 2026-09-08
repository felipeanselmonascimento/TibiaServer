import { Rectangle, Texture, ImageSource } from "pixi.js";
import type { SheetIndex } from "@/core/assets/SheetIndex";

/**
 * Carrega folhas PNG sob demanda e recorta texturas por sprite id. Guarda o
 * ImageBitmap da folha tambem para leitura de pixels (colorir outfit).
 */
export class SheetTextureCache {
  private readonly loading = new Map<string, Promise<void>>();
  private readonly bitmaps = new Map<string, ImageBitmap>();
  private readonly baseTextures = new Map<string, Texture>();
  private readonly sprites = new Map<number, Texture | null>();
  private readonly missing = new Set<number>();
  /** contador de folhas prontas — o renderer redesenha quando muda */
  loaded = 0;
  /** folhas pedidas e ainda em voo (a tela de carregando espera zerar) */
  pending = 0;

  constructor(private readonly sheets: SheetIndex, private readonly urlOf: (file: string) => string) {}

  /** textura do sprite, ou null enquanto a folha carrega (dispara o load) */
  get(spriteId: number): Texture | null {
    if (spriteId === 0) return null;
    const cached = this.sprites.get(spriteId);
    if (cached !== undefined) return cached;
    const ref = this.sheets.resolve(spriteId);
    if (!ref) { this.missing.add(spriteId); this.sprites.set(spriteId, null); return null; }
    const base = this.baseTextures.get(ref.file);
    if (!base) { void this.load(ref.file); return null; }
    const tex = new Texture({ source: base.source, frame: new Rectangle(ref.x, ref.y, ref.w, ref.h) });
    this.sprites.set(spriteId, tex);
    return tex;
  }

  /** pixels RGBA do sprite (para o colorizador), ou null se a folha nao esta' carregada */
  pixels(spriteId: number): ImageData | null {
    const ref = this.sheets.resolve(spriteId);
    if (!ref) return null;
    const bitmap = this.bitmaps.get(ref.file);
    if (!bitmap) { void this.load(ref.file); return null; }
    const canvas = scratchCanvas(ref.w, ref.h);
    const ctx = canvas.getContext("2d", { willReadFrequently: true })!;
    ctx.clearRect(0, 0, ref.w, ref.h);
    ctx.drawImage(bitmap, ref.x, ref.y, ref.w, ref.h, 0, 0, ref.w, ref.h);
    return ctx.getImageData(0, 0, ref.w, ref.h);
  }

  isLoaded(spriteId: number): boolean {
    const ref = this.sheets.resolve(spriteId);
    return !!ref && this.baseTextures.has(ref.file);
  }

  private load(file: string): Promise<void> {
    let p = this.loading.get(file);
    if (p) return p;
    this.pending++;
    p = (async () => {
      try {
        const res = await fetch(this.urlOf(file));
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        // premultiplicado AQUI: com o blend premultiplicado do Pixi, pixel transparente
        // de RGB branco (ha' folhas assim) virava um quadrado branco na tela
        const bitmap = await createImageBitmap(await res.blob(), { premultiplyAlpha: "premultiply" });
        this.bitmaps.set(file, bitmap);
        const source = new ImageSource({ resource: bitmap, scaleMode: "nearest", alphaMode: "premultiplied-alpha" });
        this.baseTextures.set(file, new Texture({ source }));
        this.loaded++;
      } catch (e) {
        console.warn(`folha ${file}: ${(e as Error).message}`);
      } finally {
        this.pending--;
      }
    })();
    this.loading.set(file, p);
    return p;
  }

  destroy(): void {
    for (const t of this.sprites.values()) t?.destroy(false);
    for (const t of this.baseTextures.values()) t.destroy(true);
    for (const b of this.bitmaps.values()) b.close();
    this.sprites.clear();
    this.baseTextures.clear();
    this.bitmaps.clear();
  }
}

let scratch: HTMLCanvasElement | null = null;
function scratchCanvas(w: number, h: number): HTMLCanvasElement {
  if (!scratch) scratch = document.createElement("canvas");
  if (scratch.width < w) scratch.width = w;
  if (scratch.height < h) scratch.height = h;
  return scratch;
}

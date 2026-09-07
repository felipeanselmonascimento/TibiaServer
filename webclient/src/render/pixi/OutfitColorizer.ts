import { Texture, ImageSource } from "pixi.js";
import type { SheetTextureCache } from "./SheetTextureCache";
import { colorizeOutfit, outfitColor } from "../outfitColor";

export { outfitColor };

/**
 * Compoe base + mascara de cores de um outfit num canvas (o OTClient desenha a
 * camada 1 com MULTIPLY por canal: amarelo=cabeca, vermelho=corpo, verde=pernas,
 * azul=pes). Resultado vira Texture e fica em cache por (sprites, cores).
 */
export class OutfitColorizer {
  private readonly cache = new Map<string, Texture>();

  constructor(private readonly sheets: SheetTextureCache) {}

  get(baseId: number, maskId: number, head: number, body: number, legs: number, feet: number): Texture | null {
    const key = `${baseId}:${maskId}:${head}:${body}:${legs}:${feet}`;
    const cached = this.cache.get(key);
    if (cached) return cached;
    const base = this.sheets.pixels(baseId);
    const mask = this.sheets.pixels(maskId);
    if (!base || !mask) return null;
    const out = new ImageData(new Uint8ClampedArray(base.data), base.width, base.height);
    colorizeOutfit(out.data, mask.data, head, body, legs, feet);
    const canvas = document.createElement("canvas");
    canvas.width = out.width;
    canvas.height = out.height;
    canvas.getContext("2d")!.putImageData(out, 0, 0);
    const tex = new Texture({ source: new ImageSource({ resource: canvas, scaleMode: "nearest" }) });
    this.cache.set(key, tex);
    return tex;
  }

  destroy(): void {
    for (const t of this.cache.values()) t.destroy(true);
    this.cache.clear();
  }
}

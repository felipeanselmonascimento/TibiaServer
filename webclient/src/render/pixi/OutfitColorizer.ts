import { Texture, ImageSource } from "pixi.js";
import type { SheetTextureCache } from "./SheetTextureCache";

const HSI_H_STEPS = 19;
const HSI_SI_VALUES = 7;

/** Outfit::getColor do OTClient: indice 0..132 -> [r,g,b] */
export function outfitColor(color: number): [number, number, number] {
  if (color >= HSI_H_STEPS * HSI_SI_VALUES) color = 0;
  let h = 0;
  let s = 0;
  let i = 0;
  if (color % HSI_H_STEPS !== 0) {
    h = (color % HSI_H_STEPS) / 18;
    s = 1;
    i = 1;
    switch (Math.floor(color / HSI_H_STEPS)) {
      case 0: s = 0.25; i = 1.0; break;
      case 1: s = 0.25; i = 0.75; break;
      case 2: s = 0.5; i = 0.75; break;
      case 3: s = 0.667; i = 0.75; break;
      case 4: s = 1.0; i = 1.0; break;
      case 5: s = 1.0; i = 0.75; break;
      case 6: s = 1.0; i = 0.5; break;
    }
  } else {
    h = 0;
    s = 0;
    i = 1 - color / HSI_H_STEPS / HSI_SI_VALUES;
  }
  if (i === 0) return [0, 0, 0];
  if (s === 0) { const v = Math.floor(i * 255); return [v, v, v]; }
  let r = 0, g = 0, b = 0;
  if (h < 1 / 6) { r = i; b = i * (1 - s); g = b + (i - b) * 6 * h; }
  else if (h < 2 / 6) { g = i; b = i * (1 - s); r = g - (i - b) * (6 * h - 1); }
  else if (h < 3 / 6) { g = i; r = i * (1 - s); b = r + (i - r) * (6 * h - 2); }
  else if (h < 4 / 6) { b = i; r = i * (1 - s); g = b - (i - r) * (6 * h - 3); }
  else if (h < 5 / 6) { b = i; g = i * (1 - s); r = g + (i - g) * (6 * h - 4); }
  else { r = i; g = i * (1 - s); b = r - (i - g) * (6 * h - 5); }
  return [Math.floor(r * 255), Math.floor(g * 255), Math.floor(b * 255)];
}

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
    const colors = [outfitColor(head), outfitColor(body), outfitColor(legs), outfitColor(feet)];
    const d = out.data;
    const m = mask.data;
    for (let p = 0; p < d.length; p += 4) {
      if (m[p + 3]! === 0) continue;
      const r = m[p]!, g = m[p + 1]!, b = m[p + 2]!;
      let c: [number, number, number] | null = null;
      if (r === 255 && g === 255 && b === 0) c = colors[0]!;
      else if (r === 255 && g === 0 && b === 0) c = colors[1]!;
      else if (r === 0 && g === 255 && b === 0) c = colors[2]!;
      else if (r === 0 && g === 0 && b === 255) c = colors[3]!;
      if (!c) continue;
      d[p] = (d[p]! * c[0]) / 255;
      d[p + 1] = (d[p + 1]! * c[1]) / 255;
      d[p + 2] = (d[p + 2]! * c[2]) / 255;
    }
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

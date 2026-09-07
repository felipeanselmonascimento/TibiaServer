const HSI_H_STEPS = 19;
const HSI_SI_VALUES = 7;

/** Outfit::getColor do OTClient: indice 0..132 -> [r,g,b] (compartilhado por Pixi e canvas 2D) */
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

/** cor CSS `rgb(...)` de um indice de outfit (paleta da janela) */
export function outfitColorCss(color: number): string {
  const [r, g, b] = outfitColor(color);
  return `rgb(${r},${g},${b})`;
}

/**
 * Aplica a mascara de cores (amarelo=cabeca, vermelho=corpo, verde=pernas, azul=pes)
 * por MULTIPLY em `out`, como a camada 1 do OTClient. O casamento da cor do marcador
 * e' por igualdade exata — pixel interpolado nunca e' tingido.
 */
export function colorizeOutfit(out: Uint8ClampedArray, mask: Uint8ClampedArray, head: number, body: number, legs: number, feet: number): void {
  const colors = [outfitColor(head), outfitColor(body), outfitColor(legs), outfitColor(feet)];
  for (let p = 0; p < out.length; p += 4) {
    if (mask[p + 3]! === 0) continue;
    const r = mask[p]!, g = mask[p + 1]!, b = mask[p + 2]!;
    let c: [number, number, number] | null = null;
    if (r === 255 && g === 255 && b === 0) c = colors[0]!;
    else if (r === 255 && g === 0 && b === 0) c = colors[1]!;
    else if (r === 0 && g === 255 && b === 0) c = colors[2]!;
    else if (r === 0 && g === 0 && b === 255) c = colors[3]!;
    if (!c) continue;
    out[p] = (out[p]! * c[0]) / 255;
    out[p + 1] = (out[p + 1]! * c[1]) / 255;
    out[p + 2] = (out[p + 2]! * c[2]) / 255;
  }
}

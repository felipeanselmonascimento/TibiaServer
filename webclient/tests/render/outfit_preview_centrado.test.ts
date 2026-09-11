import { describe, it, expect } from "vitest";
import { SheetIndex } from "@/core/assets/SheetIndex";
import { ThingCategory, ThingTypes, type ThingType } from "@/core/assets/ThingTypes";
import type { RawAppearance, RawFrameGroup, RawSheet } from "@/core/assets/AssetTypes";
import { OutfitPainter, OUTFIT_STAGE_SIZE } from "@/render/canvas/OutfitPainter";
import { Direction } from "@/core/game/Position";
import type { Outfit } from "@/core/game/Outfit";

/**
 * O preview do editor de outfit: o personagem fica no CENTRO do palco, e escolher uma
 * aura na lista nao pode move-lo um pixel (era o que acontecia — a ancora cedia espaco
 * para a aura caber inteira e o boneco pulava de lugar a cada clique).
 *
 * O enquadramento e' pela TINTA porque as folhas guardam o outfit de 32x32 encostado no
 * canto inferior-direito de uma celula de 64x64 (a ancora do jogo): centrar a CELULA
 * deixa o que se ve meio tile abaixo e a direita do centro.
 */

const CENTRO = OUTFIT_STAGE_SIZE / 2;
/** grupo idle de 4 direcoes, 1 fase, 1 camada */
function grupo(ids: number[]): RawFrameGroup {
  return [0, 4, 1, 1, 1, 1, ids, 0, 0, 0, 0, 0] as unknown as RawFrameGroup;
}
const OUTFIT: RawAppearance = [128, {}, [grupo([1, 2, 3, 4])], "citizen"] as unknown as RawAppearance;
/** Frost Shards: aura de 128x128 deslocada 40 (a maior do acervo) */
const AURA: RawAppearance = [3007, {}, [grupo([101, 102, 103, 104])], "frost shards"] as unknown as RawAppearance;
const MONTARIA: RawAppearance = [900, {}, [grupo([201, 202, 203, 204])], "cavalo"] as unknown as RawAppearance;
const SHEETS: RawSheet[] = [[1, 99, 3, "a.png"], [100, 199, 21, "aura.png"], [200, 299, 3, "mount.png"]];
/** o boneco de 32x32 dentro da celula de 64x64, no canto de baixo/direita */
const TINTA_BONECO = { x0: 32, y0: 32, x1: 63, y1: 63, w: 64, h: 64 };
/** a montaria enche a celula inteira */
const TINTA_MONTARIA = { x0: 0, y0: 0, x1: 63, y1: 63, w: 64, h: 64 };

function cena(): OutfitPainter {
  const things = new ThingTypes({ version: "teste", objects: [], outfits: [OUTFIT, AURA, MONTARIA], effects: [], missiles: [] });
  medir(things.get(128, ThingCategory.Creature)!, 2);
  medir(things.get(3007, ThingCategory.Creature)!, 4);
  medir(things.get(900, ThingCategory.Creature)!, 2);
  const painter = new OutfitPainter(things, new SheetIndex(SHEETS), (f) => f);
  const interno = painter as unknown as { images: Map<string, unknown>; ink: Map<number, unknown> };
  // as folhas ja' "carregadas": o painter so' desenha o que esta' no cache de imagens
  for (const f of ["a.png", "aura.png", "mount.png"]) interno.images.set(f, {});
  // a tinta de cada sprite — em producao sai do getImageData, que o jsdom nao tem
  for (const id of [1, 2, 3, 4]) interno.ink.set(id, TINTA_BONECO);
  for (const id of [201, 202, 203, 204]) interno.ink.set(id, TINTA_MONTARIA);
  return painter;
}
/** width/height sao preenchidos pelo SheetIndex em producao; aqui, na mao */
function medir(t: ThingType, tiles: number): void {
  (t as { width: number }).width = tiles;
  (t as { height: number }).height = tiles;
}

interface Desenho { x: number; y: number; w: number; h: number }
/** canvas de mentira que so' anota onde cada sprite foi parar */
function ctxFalso(): { ctx: CanvasRenderingContext2D; desenhos: Desenho[] } {
  const desenhos: Desenho[] = [];
  const ctx = {
    imageSmoothingEnabled: false,
    clearRect() {},
    drawImage(_img: unknown, ...a: number[]) {
      // blit usa a forma de 9 argumentos (recorte da folha); o destino sao os 4 ultimos
      const [x, y, w, h] = a.length >= 8 ? a.slice(4) : a;
      desenhos.push({ x: x!, y: y!, w: w!, h: h! });
    },
  };
  return { ctx: ctx as unknown as CanvasRenderingContext2D, desenhos };
}

const POSE = { direction: Direction.South, walking: false, mounted: false };
function veste(aura: number, mount = 0): Outfit {
  return { lookType: 128, lookTypeEx: 0, head: 0, body: 0, legs: 0, feet: 0, addons: 0, mount, aura, wings: 0, effect: 0, shader: "" } as Outfit;
}
function pinta(aura: number, mount = 0): Desenho[] {
  const { ctx, desenhos } = ctxFalso();
  cena().paint(ctx, veste(aura, mount), { ...POSE, mounted: mount > 0 }, 0, true, OUTFIT_STAGE_SIZE);
  return desenhos;
}
/** onde a tinta do sprite foi parar no quadro (o desenho + o recorte opaco dentro dele) */
function tinta(d: Desenho, t: typeof TINTA_BONECO): { cx: number; cy: number } {
  return { cx: d.x + (t.x0 + t.x1 + 1) / 2, cy: d.y + (t.y0 + t.y1 + 1) / 2 };
}

describe("preview do editor de outfit", () => {
  it("o personagem nasce no centro do quadro, nos dois eixos", () => {
    expect(tinta(pinta(0)[0]!, TINTA_BONECO)).toEqual({ cx: CENTRO, cy: CENTRO });
  });

  it("escolher aura nao move o personagem", () => {
    const sem = pinta(0)[0]!;
    for (const aura of [1, 5, 6, 7, 8]) {
      expect({ aura, ...pinta(aura)[0]! }).toEqual({ aura, ...sem });
    }
  });

  it("a maior aura cabe inteira no quadro, a pe' e montado", () => {
    for (const mount of [0, 900]) {
      const arte = pinta(7, mount).at(-1)!; // a aura e' o ultimo desenho
      expect(arte.w).toBe(128);
      expect(arte.x).toBeGreaterThanOrEqual(0);
      expect(arte.y).toBeGreaterThanOrEqual(0);
      expect(arte.x + arte.w).toBeLessThanOrEqual(OUTFIT_STAGE_SIZE);
      expect(arte.y + arte.h).toBeLessThanOrEqual(OUTFIT_STAGE_SIZE);
    }
  });

  it("montado, quem fica no centro e' a montaria (o cavaleiro casa na mesma ancora)", () => {
    const [mont, cavaleiro] = pinta(0, 900);
    expect(tinta(mont!, TINTA_MONTARIA)).toEqual({ cx: CENTRO, cy: CENTRO });
    expect(cavaleiro!.x).toBe(mont!.x); // mesma ancora: o cavaleiro nao descola da sela
  });

  it("sem a tinta medida vale a caixa do sprite, e a folha que chega acerta o resto", () => {
    const { ctx, desenhos } = ctxFalso();
    const painter = cena();
    (painter as unknown as { ink: Map<number, unknown> }).ink.clear();
    painter.paint(ctx, veste(0), POSE, 0, true, OUTFIT_STAGE_SIZE);
    // celula de 64 centrada no quadro: o que se ve fica meio tile abaixo e a direita
    expect(desenhos[0]).toEqual({ x: (OUTFIT_STAGE_SIZE - 64) / 2, y: (OUTFIT_STAGE_SIZE - 64) / 2, w: 64, h: 64 });
    expect(tinta(desenhos[0]!, TINTA_BONECO)).toEqual({ cx: CENTRO + 16, cy: CENTRO + 16 });
    // com a tinta na mao (o repaint do onLoad), o personagem entra no centro
    expect(tinta(pinta(0)[0]!, TINTA_BONECO)).toEqual({ cx: CENTRO, cy: CENTRO });
  });
});

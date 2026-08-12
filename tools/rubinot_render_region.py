#!/usr/bin/env python3
"""Desenha uma regiao do mapa do RubinOT com a ARTE CUSTOM deles no lugar certo.

Responde "onde cada peca vai": a posicao nao e adivinhada — o cache OTDH guarda a pilha
de cada tile, entao cada id custom tem coordenada e ordem definidas. Este script pinta o
fundo com a cor de minimapa (contexto: chao, agua, mata) e por cima desenha, com os
sprites reais de Rubinot*.spr, todo item cujo id passa de 54.266.

    python tools/rubinot_render_region.py --center 32369 32241 --z 7 --radius 32 \\
        --out thais-paredes.png

Item de varios tiles ancora no canto inferior-direito (como o client desenha), por isso
ele e colado deslocado de (w-1, h-1) tiles para cima e para a esquerda.
"""

import argparse
import glob
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                          # noqa: E402
from otdh import MAX_APPEARANCE_ID, SIDE, from8bit, index_dir, read_block  # noqa: E402
from rubinot_item_sprites import CELL, montar                     # noqa: E402

CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--center", nargs=2, type=int, required=True, metavar=("X", "Y"))
    ap.add_argument("--z", type=int, default=7)
    ap.add_argument("--radius", type=int, default=32)
    ap.add_argument("--out", required=True)
    ap.add_argument("--only-custom", action="store_true",
                    help="fundo preto em vez da cor de minimapa")
    a = ap.parse_args()

    cx, cy = a.center
    x0, y0 = cx - a.radius, cy - a.radius
    x1, y1 = cx + a.radius, cy + a.radius
    w = (x1 - x0 + 1) * CELL
    h = (y1 - y0 + 1) * CELL

    print("lendo Rubinot.dat ...")
    _, tab, _ = RD.load()

    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    tiles = {}
    for bx, by, bz, path in index_dir(CACHE):
        if bz != a.z or bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0:
            continue
        b = read_block(path)
        for i in range(SIDE * SIDE):
            gx, gy = b.x + i % SIDE, b.y + i // SIDE
            if x0 <= gx <= x1 and y0 <= gy <= y1:
                tiles[(gx, gy)] = (b.color[i], list(b.items(i)))

    # fundo: cor de minimapa do tile
    if not a.only_custom:
        for (gx, gy), (cor, _) in tiles.items():
            rgb = from8bit(cor)
            if rgb:
                img.paste(rgb + (255,),
                          ((gx - x0) * CELL, (gy - y0) * CELL,
                           (gx - x0 + 1) * CELL, (gy - y0 + 1) * CELL))

    # frente: a arte custom deles, na ordem da pilha
    postos = faltando = 0
    usados = set()
    for (gx, gy), (_, pilha) in sorted(tiles.items()):
        for ident in pilha:
            if ident <= MAX_APPEARANCE_ID:
                continue
            it = tab.get(ident)
            if not it:
                faltando += 1
                continue
            peca = montar(it)
            if peca is None:
                faltando += 1
                continue
            iw, ih = it["wh"]
            px = (gx - x0 - (iw - 1)) * CELL
            py = (gy - y0 - (ih - 1)) * CELL
            img.alpha_composite(peca, (max(px, 0), max(py, 0)))
            postos += 1
            usados.add(ident)

    img.save(a.out)
    print(f"{len(tiles):,} tiles, {postos:,} pecas custom desenhadas "
          f"({len(usados)} ids distintos), {faltando} sem arte")
    print(f"-> {a.out}  ({w}x{h})")


if __name__ == "__main__":
    main()

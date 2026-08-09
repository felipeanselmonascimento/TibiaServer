#!/usr/bin/env python3
"""Compara dois renders de minimapa da MESMA regiao e destaca o que difere.

Serve para comparar o tracado de outro servidor com o seu sem refazer o que ja
esta igual: gere o render do outro com tools/otdh.py render (cache do client do
RubinOT) ou tools/otmm_render.py (minimapa .otmm do mehah) e o seu com
tools/otbm_minimap.py (direto do .otbm), ambos com --scale 1, e rode este para
ver so o delta.

Saida (por padrao):
    igual      -> cinza escuro, so para dar contexto
    diferente  -> cor do render B (o alvo), em cima
    so em A    -> magenta
    so em B    -> ciano

Uso:
    python tools/minimap_diff.py nosso.png deles.png --out diff.png --scale 4
"""

import argparse
import sys
from collections import Counter

from PIL import Image

BLACK = (0, 0, 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("a", help="render A (o seu mapa)")
    ap.add_argument("b", help="render B (o alvo, de onde copiar)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--scale", type=int, default=4)
    ap.add_argument("--dim", type=float, default=0.22,
                    help="brilho dos tiles iguais (0..1)")
    args = ap.parse_args()

    ia = Image.open(args.a).convert("RGB")
    ib = Image.open(args.b).convert("RGB")
    if ia.size != ib.size:
        print(f"erro: tamanhos diferentes ({ia.size} vs {ib.size}). "
              f"Gere os dois com o mesmo --radius e --scale 1.", file=sys.stderr)
        return 1

    w, h = ia.size
    pa, pb = ia.load(), ib.load()
    out = Image.new("RGB", (w, h), BLACK)
    po = out.load()

    stats = Counter()
    for y in range(h):
        for x in range(w):
            ca, cb = pa[x, y], pb[x, y]
            if ca == cb:
                stats["igual"] += 1
                po[x, y] = tuple(int(v * args.dim) for v in ca)
            elif cb == BLACK:
                stats["so no seu"] += 1
                po[x, y] = (255, 0, 255)
            elif ca == BLACK:
                stats["so no alvo"] += 1
                po[x, y] = (0, 255, 255)
            else:
                stats["divergente"] += 1
                po[x, y] = cb

    total = w * h
    for k in ("igual", "divergente", "so no seu", "so no alvo"):
        n = stats[k]
        print(f"  {k:>12}: {n:>8,}  ({n / total * 100:5.1f}%)")

    if args.scale != 1:
        out = out.resize((w * args.scale, h * args.scale), Image.NEAREST)
    out.save(args.out)
    print(f"  -> {args.out}  ({out.width}x{out.height})")
    return 0


if __name__ == "__main__":
    sys.exit(main())

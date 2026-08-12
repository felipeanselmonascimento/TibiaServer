#!/usr/bin/env python3
"""Despeja em PNG a arte de cada ITEM CUSTOM do RubinOT usado numa regiao do mapa.

Junta as tres pontas: cache OTDH (que tile usa que id) + Rubinot.dat (que sprite cada
id usa) + os PNGs ja extraidos de Rubinot*.spr. Cada arquivo sai como

    <saida>/<classe>/<id>_x<tiles>_<w>x<h>_ph<fases>[_<nome>].png

com `classe` de tools/rubinot_dat.py (ground/border/wall/bottom/top/comum), que e o que
decide onde a peca entra no tile — util para escolher o item oficial equivalente ou para
conferir a arte antes de importar.

    python tools/rubinot_dump_custom.py --bbox 32256 32000 32511 32511 \\
        --out "C:\\Users\\felip\\Desktop\\RubinOT-CustomItems"

Sem --bbox pega o mundo todo do cache (demora e da milhares de arquivos).
"""

import argparse
import os
import re
import sys
from collections import Counter

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                          # noqa: E402
from otdh import MAX_APPEARANCE_ID, SIDE, index_dir, read_block   # noqa: E402
from rubinot_item_sprites import CELL, montar, sprite             # noqa: E402

CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")


def contar(bbox, zs):
    """{id custom: tiles} varrendo os blocos da regiao."""
    conta = Counter()
    if bbox:
        x0, y0, x1, y1 = bbox
    for bx, by, bz, path in index_dir(CACHE):
        if zs and bz not in zs:
            continue
        if bbox and (bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0):
            continue
        b = read_block(path)
        for i in range(SIDE * SIDE):
            if bbox:
                gx, gy = b.x + i % SIDE, b.y + i // SIDE
                if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                    continue
            for v in b.items(i):
                if v > MAX_APPEARANCE_ID:
                    conta[v] += 1
    return conta


def tira(item, escala):
    """Todos os quadros lado a lado (util para ver animacao)."""
    w, h = item["wh"]
    fases = item["phases"]
    tira = Image.new("RGBA", (w * CELL * fases, h * CELL))
    algum = False
    for f in range(fases):
        img = montar(item, f)
        if img is None:
            continue
        algum = True
        tira.paste(img, (f * w * CELL, 0))
    if not algum:
        return None
    if escala != 1:
        tira = tira.resize((tira.width * escala, tira.height * escala), Image.NEAREST)
    return tira


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bbox", nargs=4, type=int, metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[0, 15], metavar=("Z0", "Z1"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--scale", type=int, default=3)
    ap.add_argument("--min-tiles", type=int, default=1,
                    help="ignora id que aparece em menos tiles que isso")
    a = ap.parse_args()

    print("lendo Rubinot.dat ...")
    h, tab, _ = RD.load()
    print(f"  {len(tab):,} itens")

    zs = set(range(a.z[0], a.z[1] + 1))
    print("varrendo o cache ...")
    conta = contar(tuple(a.bbox) if a.bbox else None, zs)
    conta = {k: v for k, v in conta.items() if v >= a.min_tiles}
    print(f"  {len(conta):,} ids custom, {sum(conta.values()):,} tiles")

    os.makedirs(a.out, exist_ok=True)
    salvos = Counter()
    sem_arte, sem_tabela = [], []
    linhas = ["id;classe;tiles;w;h;fases;cor;nome;sprites"]

    for ident, n in sorted(conta.items(), key=lambda kv: -kv[1]):
        it = tab.get(ident)
        if not it:
            sem_tabela.append(ident)
            continue
        classe = RD.classify(it)
        img = tira(it, a.scale)
        if img is None:
            sem_arte.append(ident)
            continue
        pasta = os.path.join(a.out, classe)
        os.makedirs(pasta, exist_ok=True)
        w, hh = it["wh"]
        nome = it["name"] or ""
        nome = "_" + re.sub(r"[^A-Za-z0-9 _-]", "", nome).strip().replace(" ", "-") if nome else ""
        img.save(os.path.join(pasta, f"{ident}_x{n}_{w}x{hh}_ph{it['phases']}{nome}.png"))
        salvos[classe] += 1
        linhas.append(f"{ident};{classe};{n};{w};{hh};{it['phases']};{it['color']};"
                      f"{it['name'] or ''};{' '.join(map(str, it['spr'][:8]))}")

    with open(os.path.join(a.out, "index.csv"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(linhas))

    print(f"\nsalvos {sum(salvos.values()):,} PNGs em {a.out}")
    for c, n in salvos.most_common():
        print(f"  {c:8} {n:5}")
    if sem_arte:
        print(f"  sem arte (sprite nao extraido): {len(sem_arte)} -> {sem_arte[:10]}")
    if sem_tabela:
        print(f"  fora da tabela lida do dat: {len(sem_tabela)} -> {sem_tabela[:10]}")
    print("  index.csv com id;classe;tiles;w;h;fases;cor;nome;sprites")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Remove TILES INTEIROS de um .otbm, por lista de posicoes.

Par do otbm_remove_items.py (que tira itens de um tile): aqui o NO do tile inteiro
(ground + itens + atributos) e recortado do arquivo — nenhum outro byte muda. Serve
para "apagar" uma regiao antes de pintar por cima com um donor do otbm_merge.py
(caso Adventurers' Guild do RubinOT, 2026-09-02: a ilha deles tem outro formato, e o
merge sozinho nao remove tile nosso onde o donor nao tem tile).

    python tools/otbm_remove_tiles.py --map <mapa> --lista tiles.txt --aplicar

`tiles.txt`: uma posicao "x y z" por linha. Grava `<mapa>.novo`; com --aplicar troca
(o original vira `.bak-tiles`).
"""
import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from otbm_remove_items import (  # noqa: E402
    Reader, NODE_START, NODE_END, OTBM_TILE, OTBM_HOUSETILE, OTBM_TILE_AREA, AREA,
)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--lista", required=True, help="arquivo com 'x y z' por linha")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    alvos = set()
    for line in open(a.lista, encoding="utf-8"):
        parts = line.split()
        if len(parts) >= 3:
            alvos.add((int(parts[0]), int(parts[1]), int(parts[2])))
    print(f"{len(alvos)} tile(s) na lista")

    d = open(a.map, "rb").read()
    r = Reader(d)
    cortes = []
    i = 4 + 1
    i = r.node_props_end(i + 1)
    i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == NODE_START:
        area_start = i
        i += 1
        if d[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)
            continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if not any(bx <= x < bx + AREA and by <= y < by + AREA and z == bz
                   for (x, y, z) in alvos):
            i = r.skip_node(area_start + 1)
            continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            tile_start = i
            i += 1
            if d[i] not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(tile_start + 1)
                continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            fim = r.skip_node(tile_start + 1)
            if (gx, gy, bz) in alvos:
                cortes.append((tile_start, fim))
            i = fim
        if i < len(d) and d[i] == NODE_END:
            i += 1

    print(f"{len(cortes)} tile(s) encontrados para excisao")
    if not cortes:
        return

    saida = a.map + ".novo"
    with open(saida, "wb") as f:
        pos = 0
        for ini, fim in sorted(cortes):
            f.write(d[pos:ini])
            pos = fim
        f.write(d[pos:])
    removido = sum(fim - ini for ini, fim in cortes)
    print(f"-> {saida} ({removido} bytes excisados)")
    if a.aplicar:
        shutil.move(a.map, a.map + ".bak-tiles")
        shutil.move(saida, a.map)
        print("aplicado (original em .bak-tiles)")


if __name__ == "__main__":
    main()

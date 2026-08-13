#!/usr/bin/env python3
"""Remove itens especificos de tiles especificos num .otbm, sem abrir o editor.

Serve para destravar SQM: a Thais do RubinOT poe peca bloqueante em cima de spawn de
NPC do nosso datapack, e o servidor entao empurra o NPC para o lado. Tirar o item
naquele tile resolve sem mexer no spawn nem no resto do mapa.

    python tools/otbm_remove_items.py --map <mapa> --alvo 32342,32229,7,2187 \\
        --alvo 32349,32219,7,2187

Grava `<mapa>.novo`; troca com --aplicar (o original vira `.bak`). O no do item inteiro
e recortado do arquivo — nenhum outro byte muda.
"""

import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from otbm_minimap import Reader                          # noqa: E402

NODE_START, NODE_END = 0xFE, 0xFF
OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 4, 5, 6, 14
AREA = 256


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--alvo", action="append", required=True,
                    metavar="X,Y,Z,ID", help="pode repetir")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    alvos = {}
    for t in a.alvo:
        x, y, z, i = (int(v) for v in t.split(","))
        alvos.setdefault((x, y, z), set()).add(i)
    xs = [p[0] for p in alvos]
    ys = [p[1] for p in alvos]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    print(f"{sum(len(v) for v in alvos.values())} item(ns) em {len(alvos)} tile(s)")

    d = open(a.map, "rb").read()
    r = Reader(d)
    cortes = []
    i = 4 + 1
    i = r.node_props_end(i + 1)
    i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == NODE_START:
        i += 1
        if d[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)
            continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if not any(bx <= x < bx + AREA and by <= y < by + AREA and z == bz
                   for x, y, z in alvos):
            i = r.skip_node(i + 1)
            continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            i += 1
            if d[i] not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1)
                continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            quero = alvos.get((gx, gy, bz), set())
            i = tp
            while i < len(d) and d[i] == NODE_START:
                ini = i
                i += 1
                if d[i] == OTBM_ITEM and quero:
                    ip = r.node_props_end(i + 1)
                    b = r.unescape(i + 1, ip)
                    ident = struct.unpack_from("<H", b, 0)[0]
                    if ident in quero:
                        fim = r.skip_node(ini + 1)
                        cortes.append((ini, fim, gx, gy, bz, ident))
                i = r.skip_node(ini + 1)
            if i < len(d) and d[i] == NODE_END:
                i += 1
        if i < len(d) and d[i] == NODE_END:
            i += 1

    for ini, fim, gx, gy, gz, ident in cortes:
        print(f"  removendo {ident} de ({gx},{gy},{gz})  [{fim - ini} bytes]")
    if not cortes:
        print("nada encontrado")
        return

    saida = a.map + ".novo"
    with open(saida, "wb") as f:
        pos = 0
        for ini, fim, *_ in sorted(cortes):
            f.write(d[pos:ini])
            pos = fim
        f.write(d[pos:])
    print(f"-> {saida} ({os.path.getsize(saida) / 1e6:.0f} MB)")
    if a.aplicar:
        shutil.move(a.map, a.map + ".bak")
        shutil.move(saida, a.map)
        print("aplicado")


if __name__ == "__main__":
    main()

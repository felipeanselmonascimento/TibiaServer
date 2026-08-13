#!/usr/bin/env python3
"""Acrescenta um item ao topo da pilha de tiles especificos num .otbm.

Par do `otbm_remove_items.py`. Serve para repor peca que foi tirada na mao ou para
plantar o gemeo andavel do `walkable_twin.py` num tile que ficou sem a decoracao.

    python tools/otbm_add_items.py --map <mapa> --alvo 32342,32229,7,60000 --aplicar

O no do item (0xFE 0x06 <u16 id> 0xFF) entra imediatamente antes do 0xFF que fecha o
tile — ou seja, no TOPO da pilha, que e onde o editor tambem poe item novo. Grava
`<mapa>.novo`; `--aplicar` troca (o original vira `.bak4`).
"""

import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from otbm_minimap import Reader                          # noqa: E402

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 4, 5, 6, 14
AREA = 256


def no_de_item(ident):
    b = struct.pack("<H", ident)
    corpo = bytearray()
    for x in b:
        if x in (NODE_START, NODE_END, ESCAPE):
            corpo.append(ESCAPE)
        corpo.append(x)
    return bytes([NODE_START, OTBM_ITEM]) + bytes(corpo) + bytes([NODE_END])


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--alvo", action="append", required=True, metavar="X,Y,Z,ID")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    alvos = {}
    for t in a.alvo:
        x, y, z, i = (int(v) for v in t.split(","))
        alvos.setdefault((x, y, z), []).append(i)

    d = open(a.map, "rb").read()
    r = Reader(d)
    insercoes = []
    i = 4 + 1
    i = r.node_props_end(i + 1); i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == NODE_START:
        i += 1
        if d[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1); continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if not any(bx <= x < bx + AREA and by <= y < by + AREA and z == bz
                   for x, y, z in alvos):
            i = r.skip_node(i + 1); continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            i += 1
            if d[i] not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1); continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            i = tp
            while i < len(d) and d[i] == NODE_START:
                i = r.skip_node(i + 2)
            quero = alvos.get((gx, gy, bz))
            if quero and i < len(d) and d[i] == NODE_END:
                insercoes.append((i, gx, gy, bz, list(quero)))
            if i < len(d) and d[i] == NODE_END:
                i += 1
        if i < len(d) and d[i] == NODE_END:
            i += 1

    for pos, gx, gy, gz, ids in insercoes:
        print(f"  ({gx},{gy},{gz}): + {ids}")
    faltou = set(alvos) - {(p[1], p[2], p[3]) for p in insercoes}
    for t in sorted(faltou):
        print(f"  ATENCAO: tile {t} nao existe no mapa")
    if not insercoes:
        print("nada a fazer")
        return

    saida = a.map + ".novo"
    with open(saida, "wb") as f:
        pos = 0
        for p, _gx, _gy, _gz, ids in sorted(insercoes):
            f.write(d[pos:p])
            for ident in ids:
                f.write(no_de_item(ident))
            pos = p
        f.write(d[pos:])
    print(f"-> {saida} ({os.path.getsize(saida) / 1e6:.0f} MB)")
    if a.aplicar:
        shutil.move(a.map, a.map + ".bak4")
        shutil.move(saida, a.map)
        print("aplicado")


if __name__ == "__main__":
    main()

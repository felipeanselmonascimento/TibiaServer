#!/usr/bin/env python3
"""Troca o ID das portas de casa num .otbm PRESERVANDO os atributos (o doorId).

Por que existe: a porta de casa so funciona com o `doorId` (OTBM_ATTR_HOUSEDOORID), que
amarra a porta a casa — e ele nao pode ser escrito pela ponte do editor (a API Lua expoe
o id do item so para leitura, e o `reform()` do editor, que atribuiria no save, esta
comentado). Entao a pintura preserva a porta ORIGINAL, com a arte oficial, e este script
troca so o id dela pela porta do RubinOT. O no do item continua o mesmo: muda o u16 do
id, ficam os atributos.

    python tools/otbm_patch_doors.py --map <mapa salvo> --rubinot <export v4> \\
        --bbox 32256 32135 32485 32330

Grava `<mapa>.novo` e so troca por cima com --aplicar (o original vira `.bak`).
"""

import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from otbm_render import le_regiao                       # noqa: E402

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_MAP_DATA, OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM = 2, 4, 5, 6
OTBM_HOUSETILE = 14
AREA = 256


def ids_de_porta():
    import re
    xml = open(os.path.join(HERE, "..", "server", "data", "items", "items.xml"),
               encoding="utf-8", errors="ignore").read()
    return {int(m.group(1)) for m in
            re.finditer(r'<item id="(\d+)"[^>]*>(?:(?!</item>).)*?key="type" value="door"',
                        xml, re.S)}


def escapa(b):
    out = bytearray()
    for x in b:
        if x in (NODE_START, NODE_END, ESCAPE):
            out.append(ESCAPE)
        out.append(x)
    return bytes(out)


def le_u16_escapado(d, i):
    """(valor, indice apos) lendo 2 bytes que podem vir escapados."""
    bs = bytearray()
    while len(bs) < 2:
        if d[i] == ESCAPE:
            i += 1
        bs.append(d[i])
        i += 1
    return struct.unpack("<H", bytes(bs))[0], i


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True, help=".otbm salvo pelo editor")
    ap.add_argument("--rubinot", required=True, help="export do RubinOT (de onde sai o id novo)")
    ap.add_argument("--bbox", nargs=4, type=int, required=True,
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[0, 15])
    ap.add_argument("--aplicar", action="store_true", help="troca o arquivo original")
    a = ap.parse_args()

    x0, y0, x1, y1 = a.bbox
    portas = ids_de_porta()
    print(f"ids de porta: {len(portas)}")

    # de onde vem o id novo: a porta que o RubinOT tem naquele tile
    alvo = {}
    for z in range(a.z[0], a.z[1] + 1):
        for (x, y), ids in le_regiao(a.rubinot, x0, y0, x1, y1, z).items():
            nova = [i for i in ids if i in portas]
            if nova:
                alvo[(x, y, z)] = nova[0]
    print(f"portas no export do RubinOT dentro da bbox: {len(alvo):,}")

    d = open(a.map, "rb").read()
    print(f"mapa: {len(d) / 1e6:.0f} MB")

    # Caminhamento igual ao do otbm_render.le_regiao (que ja e confiavel), so que
    # guardando o offset do u16 de id de cada item para poder trocar no lugar.
    from otbm_minimap import Reader                      # noqa: E402
    r = Reader(d)
    patches = []                    # (inicio, fim, bytes novos)
    achadas = trocadas = 0

    i = 4 + 1
    i = r.node_props_end(i + 1)     # root
    i += 1
    i = r.node_props_end(i + 1)     # OTBM_MAP_DATA
    while i < len(d) and d[i] == NODE_START:
        i += 1
        if d[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)
            continue
        pe = r.node_props_end(i + 1)
        props = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", props, 0)
        bz = props[4]
        if (bz < a.z[0] or bz > a.z[1] or bx > x1 or bx + AREA <= x0
                or by > y1 or by + AREA <= y0):
            i = r.skip_node(i + 1)
            continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            i += 1
            tipo = d[i]
            if tipo not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1)
                continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            casa = tipo == OTBM_HOUSETILE
            i = tp
            while i < len(d) and d[i] == NODE_START:
                inicio = i
                i += 1
                if d[i] == OTBM_ITEM:
                    ini = i + 1
                    ident, fim_id = le_u16_escapado(d, ini)
                    if casa and ident in portas:
                        achadas += 1
                        nova = alvo.get((gx, gy, bz))
                        if nova and nova != ident:
                            patches.append((ini, fim_id,
                                            escapa(struct.pack("<H", nova))))
                            trocadas += 1
                i = r.skip_node(inicio + 1)
            if i < len(d) and d[i] == NODE_END:
                i += 1
        if i < len(d) and d[i] == NODE_END:
            i += 1

    print(f"portas de casa no mapa: {achadas:,} | a trocar: {trocadas:,}")
    if not patches:
        print("nada a fazer")
        return

    saida = a.map + ".novo"
    with open(saida, "wb") as f:
        pos = 0
        for ini, fim, novo in patches:
            f.write(d[pos:ini])
            f.write(novo)
            pos = fim
        f.write(d[pos:])
    print(f"-> {saida} ({os.path.getsize(saida) / 1e6:.0f} MB)")

    if a.aplicar:
        shutil.move(a.map, a.map + ".bak")
        shutil.move(saida, a.map)
        print(f"aplicado (original em {os.path.basename(a.map)}.bak)")


if __name__ == "__main__":
    main()

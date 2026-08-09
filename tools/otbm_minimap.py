#!/usr/bin/env python3
"""Renderiza a planta baixa de uma regiao do .otbm como PNG (cores de minimapa).

Faz do lado do MAPA o que o tools/otdh.py (cache do RubinOT) e o
tools/otmm_render.py (minimapa do mehah) fazem do lado do CLIENT: produz a mesma
imagem, com a mesma paleta, para que as duas possam ser comparadas tile a tile
com tools/minimap_diff.py.

A cor de um tile segue a regra do proprio client (Tile::getMinimapColorByte em
src/client/tile.cpp): percorre as coisas de CIMA para BAIXO, ignora criatura e
item "comum" (nem chao, nem borda, nem bottom, nem top) e devolve a primeira cor
de automapa nao-zero; 255 se nenhuma.

Formato OTBM: arvore binaria com 0xFE inicio de no, 0xFF fim, 0xFD escape.
Enums conferidos em server/src/io/io_definitions.hpp e server/src/io/iomap.cpp.

Uso:
    python tools/otbm_minimap.py --map server/data-otservbr-global/world/otservbr.otbm \\
        --appearances client/data/things/1525/appearances-*.dat \\
        --center 32369 32241 --z 7 --radius 160 --scale 4 --out thais-nosso.png
"""

import argparse
import glob
import os
import re
import struct
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from automap_colors import fields, from8bit  # noqa: E402  (mesmo diretorio)

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD

OTBM_MAP_DATA = 2
OTBM_TILE_AREA = 4
OTBM_TILE = 5
OTBM_ITEM = 6
OTBM_HOUSETILE = 14

OTBM_ATTR_TILE_FLAGS = 3
OTBM_ATTR_ITEM = 9

AREA = 256                              # um TILE_AREA cobre 256x256 tiles


# ------------------------------------------------------------ appearances
def load_appearances(path):
    """{id: (color, is_common)} — is_common replica Thing::isCommon()."""
    with open(path, "rb") as f:
        data = f.read()

    info = {}
    for num, val in fields(data):
        if num != 1:                    # Appearances.object
            continue
        oid = color = None
        ground = border = on_top = on_bottom = False
        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 3:             # AppearanceFlags
                for gnum, gval in fields(fval):
                    if gnum == 30:      # automap
                        for hnum, hval in fields(gval):
                            if hnum == 1:
                                color = hval
                    elif gnum == 1:     # bank -> chao
                        ground = True
                    elif gnum == 2:     # clip -> borda de chao
                        border = True
                    elif gnum == 3:     # bottom
                        on_bottom = True
                    elif gnum == 4:     # top
                        on_top = True
        if oid is not None:
            common = not (ground or border or on_top or on_bottom)
            info[oid] = (color or 0, common)
    return info


# ------------------------------------------------------------ leitor OTBM
class Reader:
    """Percorre a arvore OTBM sem desescapar o arquivo inteiro."""

    def __init__(self, data):
        self.d = data
        self.i = 0

    def unescape(self, start, end):
        chunk = self.d[start:end]
        return chunk.replace(b"\xfd\xfe", b"\xfe").replace(b"\xfd\xff", b"\xff") \
                    .replace(b"\xfd\xfd", b"\xfd") if b"\xfd" in chunk else chunk

    def node_props_end(self, i):
        """Do inicio das props ate o proximo marcador nao-escapado."""
        d = self.d
        while i < len(d):
            b = d[i]
            if b == ESCAPE:
                i += 2
                continue
            if b in (NODE_START, NODE_END):
                return i
            i += 1
        return len(d)

    def skip_node(self, i):
        """i aponta logo apos um 0xFE; devolve o indice apos o 0xFF casado."""
        d = self.d
        depth = 1
        while i < len(d):
            b = d[i]
            if b == ESCAPE:
                i += 2
                continue
            if b == NODE_START:
                depth += 1
            elif b == NODE_END:
                depth -= 1
                if depth == 0:
                    return i + 1
            i += 1
        return len(d)


def parse_props(buf):
    """Le atributos de um no de tile: devolve lista de item ids do proprio tile."""
    ids = []
    i = 0
    while i < len(buf):
        attr = buf[i]
        i += 1
        if attr == OTBM_ATTR_TILE_FLAGS:
            i += 4
        elif attr == OTBM_ATTR_ITEM:
            if i + 2 > len(buf):
                break
            ids.append(struct.unpack_from("<H", buf, i)[0])
            i += 2
        else:
            break                       # atributo inesperado: para com seguranca
    return ids


def scan(path, x0, y0, x1, y1, z, appearances, verbose=True):
    """Devolve {(x, y): cor} da regiao pedida."""
    with open(path, "rb") as f:
        data = f.read()
    if verbose:
        print(f"  {len(data) / 1024 / 1024:.0f} MB lidos")

    r = Reader(data)
    out = {}
    areas_hit = 0

    # 4 bytes de identificador + arvore
    i = 4
    if data[i] != NODE_START:
        raise ValueError("no raiz nao encontrado")
    i += 1
    i = r.node_props_end(i + 1)         # pula tipo do root + props

    # dentro do root: OTBM_MAP_DATA
    if data[i] != NODE_START:
        raise ValueError("MAP_DATA nao encontrado")
    i += 1
    if data[i] != OTBM_MAP_DATA:
        raise ValueError(f"esperava MAP_DATA, veio {data[i]}")
    i = r.node_props_end(i + 1)

    # filhos de MAP_DATA: varios TILE_AREA
    while i < len(data) and data[i] == NODE_START:
        i += 1
        node_type = data[i]
        if node_type != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)      # TOWNS, WAYPOINTS...
            continue

        # As props precisam ser DESESCAPADAS antes de lidas: qualquer byte de
        # valor 0xFD/0xFE/0xFF dentro delas vem precedido de 0xFD. Ler o byte
        # cru desalinha o arquivo inteiro a partir dali.
        props_end = r.node_props_end(i + 1)
        props = r.unescape(i + 1, props_end)
        base_x, base_y = struct.unpack_from("<HH", props, 0)
        base_z = props[4]

        # a area cobre [base, base+256) — descarta cedo o que nao interessa
        if (base_z != z or base_x > x1 or base_x + AREA <= x0
                or base_y > y1 or base_y + AREA <= y0):
            i = r.skip_node(i + 1)
            continue

        areas_hit += 1
        i = props_end

        while i < len(data) and data[i] == NODE_START:
            i += 1
            tile_type = data[i]
            if tile_type not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1)
                continue

            # idem: tx/ty valem ate 255, entao 253..255 chegam escapados
            tprops_end = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tprops_end)
            tx, ty = tprops[0], tprops[1]
            off = 2 + (4 if tile_type == OTBM_HOUSETILE else 0)   # houseId
            ids = parse_props(tprops[off:])
            i = tprops_end

            # filhos do tile: um no OTBM_ITEM por item
            while i < len(data) and data[i] == NODE_START:
                i += 1
                if data[i] == OTBM_ITEM:
                    iprops_end = r.node_props_end(i + 1)
                    iprops = r.unescape(i + 1, iprops_end)
                    if len(iprops) >= 2:
                        ids.append(struct.unpack_from("<H", iprops, 0)[0])
                i = r.skip_node(i + 1)

            if i < len(data) and data[i] == NODE_END:
                i += 1

            gx, gy = base_x + tx, base_y + ty
            if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                continue

            # regra do Tile::getMinimapColorByte: de cima para baixo
            for item_id in reversed(ids):
                color, common = appearances.get(item_id, (0, True))
                if common or color == 0:
                    continue
                out[(gx, gy)] = color
                break

        if i < len(data) and data[i] == NODE_END:
            i += 1

    if verbose:
        print(f"  {areas_hit} tile-area(s) no andar z={z}, {len(out):,} tiles com cor")
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--appearances", required=True, help="aceita glob")
    ap.add_argument("--center", nargs=2, type=int, metavar=("X", "Y"), required=True)
    ap.add_argument("--z", type=int, default=7)
    ap.add_argument("--radius", type=int, default=160)
    ap.add_argument("--scale", type=int, default=4)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    matches = glob.glob(args.appearances)
    if not matches:
        print(f"erro: nenhum appearances em {args.appearances}", file=sys.stderr)
        return 1

    print(f"indexando {os.path.basename(matches[0])} ...")
    appearances = load_appearances(matches[0])
    print(f"  {len(appearances):,} objetos")

    cx, cy = args.center
    x0, y0 = cx - args.radius, cy - args.radius
    x1, y1 = x0 + args.radius * 2 - 1, y0 + args.radius * 2 - 1

    print(f"varrendo {os.path.basename(args.map)} ...")
    tiles = scan(args.map, x0, y0, x1, y1, args.z, appearances)

    w = h = args.radius * 2
    img = Image.new("RGB", (w, h), (0, 0, 0))
    px = img.load()
    for (gx, gy), color in tiles.items():
        rgb = from8bit(color)
        if rgb:
            px[gx - x0, gy - y0] = rgb
    if args.scale != 1:
        img = img.resize((w * args.scale, h * args.scale), Image.NEAREST)
    img.save(args.out)

    print(f"  -> {args.out}  ({img.width}x{img.height})")
    print(f"  regiao: x {x0}..{x1}   y {y0}..{y1}   z {args.z}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

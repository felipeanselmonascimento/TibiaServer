#!/usr/bin/env python3
"""Renderiza uma regiao de um .otbm com os sprites REAIS dos nossos assets.

Serve para conferir um mapa sem depender do editor: le o OTBM, e para cada item pega o
sprite do `appearances.dat` + folhas do catalog (os mesmos arquivos que o client e o
editor usam), desenhando na ordem da pilha com a ancora do client — canto
inferior-direito, isto e, um sprite 64x64 cobre o tile e os vizinhos de cima/esquerda.

    python tools/otbm_render.py --map mapa.otbm --center 32369 32241 --z 7 --radius 20

Foi escrito para responder "o mapa esta errado ou o editor esta desenhando errado?":
se este render bate com o que o editor mostra, o problema esta no dado; se nao bate,
esta no editor.
"""

import argparse
import glob
import json
import os
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

from add_outfit import decompress_sheet          # noqa: E402
from automap_colors import fields                # noqa: E402
from otbm_minimap import (AREA, NODE_END, NODE_START, OTBM_TILE,  # noqa: E402
                          OTBM_TILE_AREA, Reader, parse_props)

THINGS = os.path.join(HERE, "..", "client", "data", "things", "1525")
OTBM_HOUSETILE, OTBM_ITEM = 14, 6
CELL = 32
TAM = {0: (32, 32), 1: (32, 64), 2: (64, 32), 3: (64, 64)}


class Assets:
    """appearances + folhas: id de objeto -> sprite -> imagem."""

    def __init__(self, things=THINGS):
        self.things = things
        cat = json.load(open(os.path.join(things, "catalog-content.json"),
                             encoding="utf-8"))
        self.faixas = sorted([e for e in cat if e.get("type") == "sprite"],
                             key=lambda e: e["firstspriteid"])
        self.folhas = {}
        self.obj = {}
        data = open(glob.glob(os.path.join(things, "appearances-*.dat"))[0], "rb").read()
        for num, val in fields(data):
            if num != 1:
                continue
            oid, sids, pat = None, [], [1, 1, 1]
            for fnum, fval in fields(val):
                if fnum == 1:
                    oid = fval
                elif fnum == 2:
                    for gnum, gval in fields(fval):
                        if gnum != 3:
                            continue
                        for snum, sval in fields(gval):
                            if snum == 5:
                                sids.append(sval)
                            elif snum in (1, 2, 3):
                                pat[snum - 1] = sval
            if oid and sids:
                self.obj[oid] = (sids, pat)

    def _entrada(self, sid):
        for e in self.faixas:
            if e["firstspriteid"] <= sid <= e["lastspriteid"]:
                return e
        return None

    def sprite(self, sid):
        e = self._entrada(sid)
        if not e:
            return None
        if e["file"] not in self.folhas:
            p = os.path.join(self.things, e["file"])
            if not os.path.exists(p):
                return None
            bmp = decompress_sheet(open(p, "rb").read())
            off = struct.unpack_from("<I", bmp, 10)[0]
            larg, alt = struct.unpack_from("<ii", bmp, 18)
            img = Image.frombytes("RGBA", (larg, abs(alt)),
                                  bmp[off:off + larg * abs(alt) * 4])
            b, g, r, a = img.split()
            self.folhas[e["file"]] = Image.merge("RGBA", (r, g, b, a)).transpose(
                Image.FLIP_TOP_BOTTOM)
        img = self.folhas[e["file"]]
        cw, ch = TAM[e["spritetype"]]
        colunas = img.width // cw
        slot = sid - e["firstspriteid"]
        x, y = (slot % colunas) * cw, (slot // colunas) * ch
        cel = img.crop((x, y, x + cw, y + ch))
        # magenta = vazio na convencao dos sheets
        px = cel.load()
        for yy in range(cel.height):
            for xx in range(cel.width):
                r, g, b, a = px[xx, yy]
                if a == 0 or (r, g, b) == (255, 0, 255):
                    px[xx, yy] = (0, 0, 0, 0)
        return cel

    def item(self, oid, x, y, z):
        """Sprite do item na posicao (o padrao depende da posicao, como no client)."""
        if oid not in self.obj:
            return None
        sids, (px, py, pz) = self.obj[oid]
        i = (((0 * pz + z % pz) * py + y % py) * px + x % px)
        if i >= len(sids):
            i = 0
        return self.sprite(sids[i])


def le_regiao(path, x0, y0, x1, y1, z):
    data = open(path, "rb").read()
    r = Reader(data)
    out = {}
    i = 4 + 1
    i = r.node_props_end(i + 1)
    i += 1
    i = r.node_props_end(i + 1)
    while i < len(data) and data[i] == NODE_START:
        i += 1
        if data[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)
            continue
        pe = r.node_props_end(i + 1)
        props = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", props, 0)
        bz = props[4]
        if (bz != z or bx > x1 or bx + AREA <= x0 or by > y1 or by + AREA <= y0):
            i = r.skip_node(i + 1)
            continue
        i = pe
        while i < len(data) and data[i] == NODE_START:
            i += 1
            t = data[i]
            if t not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1)
                continue
            tp_end = r.node_props_end(i + 1)
            tp = r.unescape(i + 1, tp_end)
            tx, ty = tp[0], tp[1]
            off = 2 + (4 if t == OTBM_HOUSETILE else 0)
            ids = parse_props(tp[off:])
            i = tp_end
            while i < len(data) and data[i] == NODE_START:
                i += 1
                if data[i] == OTBM_ITEM:
                    ip_end = r.node_props_end(i + 1)
                    ip = r.unescape(i + 1, ip_end)
                    if len(ip) >= 2:
                        ids.append(struct.unpack_from("<H", ip, 0)[0])
                i = r.skip_node(i + 1)
            if i < len(data) and data[i] == NODE_END:
                i += 1
            gx, gy = bx + tx, by + ty
            if x0 <= gx <= x1 and y0 <= gy <= y1:
                out[(gx, gy)] = ids
        if i < len(data) and data[i] == NODE_END:
            i += 1
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--center", nargs=2, type=int, required=True)
    ap.add_argument("--z", type=int, default=7)
    ap.add_argument("--radius", type=int, default=20)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    cx, cy = a.center
    x0, y0, x1, y1 = cx - a.radius, cy - a.radius, cx + a.radius, cy + a.radius
    print("lendo assets ...")
    ass = Assets()
    print(f"  {len(ass.obj):,} objetos")
    print("lendo o mapa ...")
    tiles = le_regiao(a.map, x0, y0, x1, y1, a.z)
    print(f"  {len(tiles):,} tiles")

    w = (x1 - x0 + 1) * CELL
    h = (y1 - y0 + 1) * CELL
    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    desenhados = faltando = 0
    # ORDEM DO CLIENT: linha por linha (y externo, x interno). Com sprite de 2x2 a
    # ordem importa — peca desenhada depois cobre a anterior, e e isso que fecha a
    # parede. Varrer por coluna deixa o muro "picotado".
    for (gy, gx), pilha in sorted(((k[1], k[0]), v) for k, v in tiles.items()):
        for oid in pilha:
            s = ass.item(oid, gx, gy, a.z)
            if s is None:
                faltando += 1
                continue
            px = (gx - x0) * CELL - (s.width - CELL)
            py = (gy - y0) * CELL - (s.height - CELL)
            img.alpha_composite(s, (max(px, 0), max(py, 0)))
            desenhados += 1
    img.save(a.out)
    print(f"{desenhados:,} sprites desenhados, {faltando} sem arte -> {a.out}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Renderiza o minimapa .otmm do OTClient (mehah) como PNG.

E o formato do NOSSO client: assinatura "OTMM", blocos de 64x64 comprimidos com
zlib, tres bytes por tile (flags, cor, velocidade). Guarda a planta baixa de
cada andar — parede, chao, agua, escada — e nao guarda item id.

O arquivo do RubinOT tem a mesma extensao mas NAO e este formato: e "OTDH" v4,
sem compressao, e guarda ate a pilha de itens do tile. Para aquele, tools/otdh.py.

Uso:
    python tools/otmm_render.py --dir "client/minimap" --center 32369 32241 --z 7 \\
        --radius 160 --scale 4 --out thais.png
"""

import argparse
import glob
import os
import re
import struct
import sys
import zlib

from PIL import Image

BLOCK = 64                 # MMBLOCK_SIZE do minimap.h
TILE_BYTES = 3             # struct MinimapTile { u8 flags; u8 color; u8 speed; }

# Flags do MinimapTileFlags (minimap.h)
FLAG_WAS_SEEN = 1
FLAG_NOT_PATHABLE = 2
FLAG_NOT_WALKABLE = 4
FLAG_EMPTY = 8


def from8bit(c):
    """Color::from8bit do framework/util/color.h — paleta de 216 cores."""
    if c >= 216 or c <= 0:
        return None                     # alpha (vazio)
    return (c // 36 % 6 * 51, c // 6 % 6 * 51, c % 6 * 51)


def read_otmm(path):
    """Devolve {(bx, by, bz): bytes(64*64*3)} do arquivo."""
    with open(path, "rb") as f:
        data = f.read()

    if data[:4] != b"OTMM":
        raise ValueError(f"{path}: assinatura invalida")

    start, version = struct.unpack_from("<HH", data, 4)
    if version != 1:
        raise ValueError(f"{path}: versao OTMM {version} nao suportada")

    blocks = {}
    off = start
    size = BLOCK * BLOCK * TILE_BYTES
    while off + 7 <= len(data):
        x, y, z = struct.unpack_from("<HHB", data, off)
        off += 5
        (length,) = struct.unpack_from("<H", data, off)
        off += 2
        if length == 0 or off + length > len(data):
            break
        try:
            raw = zlib.decompress(data[off:off + length], bufsize=size)
        except zlib.error:
            break
        off += length
        if len(raw) != size:
            break
        blocks[(x, y, z)] = raw
    return blocks


def collect(directory, z):
    """Le todos os blocos do andar z na pasta (arquivo por bloco ou monolitico)."""
    blocks = {}
    pat = re.compile(r"_(\d+)_(\d+)_(\d+)\.otmm$")
    files = sorted(glob.glob(os.path.join(directory, "*.otmm")))
    for path in files:
        m = pat.search(os.path.basename(path))
        if m and int(m.group(3)) != z:
            continue                    # pula andar errado sem abrir o arquivo
        try:
            for key, raw in read_otmm(path).items():
                if key[2] == z:
                    blocks[key] = raw
        except (ValueError, OSError) as e:
            print(f"  aviso: {os.path.basename(path)}: {e}", file=sys.stderr)
    return blocks


def render(blocks, x0, y0, w, h, scale, walls):
    img = Image.new("RGB", (w, h), (0, 0, 0))
    px = img.load()
    painted = 0

    for (bx, by, bz), raw in blocks.items():
        for ty in range(BLOCK):
            gy = by + ty
            if not (y0 <= gy < y0 + h):
                continue
            row = (gy - y0)
            base = ty * BLOCK * TILE_BYTES
            for tx in range(BLOCK):
                gx = bx + tx
                if not (x0 <= gx < x0 + w):
                    continue
                i = base + tx * TILE_BYTES
                flags, color, _speed = raw[i], raw[i + 1], raw[i + 2]
                if flags & FLAG_EMPTY:
                    continue
                rgb = from8bit(color)
                if rgb is None:
                    continue
                # destaca o que bloqueia passagem: e o que define a planta
                if walls and (flags & FLAG_NOT_WALKABLE):
                    rgb = tuple(min(255, int(v * 0.45) + 40) for v in rgb)
                px[gx - x0, row] = rgb
                painted += 1

    if scale != 1:
        img = img.resize((w * scale, h * scale), Image.NEAREST)
    return img, painted


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dir", required=True, help="pasta com os .otmm")
    ap.add_argument("--center", nargs=2, type=int, metavar=("X", "Y"), required=True)
    ap.add_argument("--z", type=int, default=7, help="andar (7 = superficie)")
    ap.add_argument("--radius", type=int, default=160, help="tiles a partir do centro")
    ap.add_argument("--scale", type=int, default=4, help="zoom de pixel (NEAREST)")
    ap.add_argument("--walls", action="store_true",
                    help="escurece tiles nao-caminhaveis (destaca paredes)")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    cx, cy = args.center
    x0, y0 = cx - args.radius, cy - args.radius
    w = h = args.radius * 2

    print(f"lendo blocos do andar z={args.z} em {args.dir} ...")
    blocks = collect(args.dir, args.z)
    print(f"  {len(blocks)} bloco(s) de 64x64 no andar")

    img, painted = render(blocks, x0, y0, w, h, args.scale, args.walls)
    img.save(args.out)
    print(f"  {painted:,} tiles pintados em {w}x{h}")
    print(f"  -> {args.out}  ({img.width}x{img.height})")
    print(f"  regiao: x {x0}..{x0 + w - 1}   y {y0}..{y0 + h - 1}   z {args.z}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

# -*- coding: utf-8 -*-
"""Gera os chunks HD do minimapa (sprites reais) a partir do otservbr.otbm.

Formato de saida: o mesmo dos chunks CIP que o satellitemap.cpp ja le —
  minimap-{lod}-{posX}-{posY}-{floor}-{hash}.bmp.lzma
  - imagem 512x512, BMP 32bpp com alfa (0 = sem tile), bottom-up
  - 32 bytes de cabecalho (ignorado pelo loader) + stream LZMA-alone
  - posX/posY em blocos de 32 tiles; chunk cobre 512*(lod/32) tiles
LODs SALVOS: 8 (4 px/tile), 16 (2 px/tile) e 32 (1 px/tile) — derivados por
mosaico/downscale do render base de 8 px/tile, que nao e mais gravado: zoom >= 3
e coberto pelo hdmap.bin (make_hd_tiles.py + UIMinimap::drawHD, sprites em
resolucao nativa), entao o LOD-4 (550 MB) ficou redundante. Grades alinhadas a
256 tiles. Render tile a tile vem do tools/otbm_render.py (Assets/le_regiao).

Uso (teste Thais+Rookgaard, andar 7):
  python tools/minimap/make_hd_chunks.py --floors 7 --bbox 31744,31744,32767,32511
Sem --bbox: cobre todos os tiles do andar (LENTO no mapa inteiro).
"""
import argparse
import hashlib
import lzma
import os
import struct
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "outfits"))

from PIL import Image
from otbm_render import Assets, le_regiao, CELL  # noqa: E402

MAPA = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr.otbm")
THINGS = os.path.join(ROOT, "client", "data", "things", "1525")

CHUNK_PX = 512
BASE_LOD = 4                 # 8 px/tile
BASE_TILES = 512 * BASE_LOD // 32   # 64 tiles por chunk no LOD-4
ALIGN = 256                  # origem das grades (LOD-16 cobre 256 tiles)
MARGEM = 2                   # tiles de folga p/ sprite 64px ancorado no vizinho


def bmp32(img):
    """PIL RGBA -> BMP 32bpp bottom-up com alfa (BI_RGB)."""
    w, h = img.size
    raw = img.transpose(Image.FLIP_TOP_BOTTOM).tobytes()  # RGBA
    # RGBA -> BGRA
    px = bytearray(len(raw))
    px[0::4] = raw[2::4]
    px[1::4] = raw[1::4]
    px[2::4] = raw[0::4]
    px[3::4] = raw[3::4]
    header = struct.pack(
        "<2sIHHIIiiHHIIiiII",
        b"BM", 54 + len(px), 0, 0, 54,
        40, w, h, 1, 32, 0, len(px), 2835, 2835, 0, 0,
    )
    return header + bytes(px)


def salvar_chunk(img, lod, tile_x, tile_y, floor, outdir):
    bmp = bmp32(img)
    payload = b"\x00" * 32 + lzma.compress(bmp, format=lzma.FORMAT_ALONE, preset=6)
    h = hashlib.sha256(payload).hexdigest()[:16]
    nome = "minimap-%d-%04d-%04d-%02d-%s.bmp.lzma" % (lod, tile_x // 32, tile_y // 32, floor, h)
    # remover versao anterior do mesmo chunk (hash antigo)
    pref = "minimap-%d-%04d-%04d-%02d-" % (lod, tile_x // 32, tile_y // 32, floor)
    for f in os.listdir(outdir):
        if f.startswith(pref):
            os.remove(os.path.join(outdir, f))
    with open(os.path.join(outdir, nome), "wb") as f:
        f.write(payload)
    return nome


def render_base(tiles, ass, ox, oy, z):
    """Renderiza o chunk LOD-4 (64x64 tiles, origem ox,oy) em 512x512.

    Canvas com MARGEM de tiles em toda volta (sprite ancora no canto
    inferior-direito do proprio tile e se estende p/ cima/esquerda; item de
    tile vizinho a leste/sul do chunk vaza para dentro dele)."""
    span = BASE_TILES + 2 * MARGEM
    canvas = Image.new("RGBA", (span * CELL, span * CELL), (0, 0, 0, 0))
    vazio = True
    for ty in range(oy - MARGEM, oy + BASE_TILES + MARGEM):
        for tx in range(ox - MARGEM, ox + BASE_TILES + MARGEM):
            pilha = tiles.get((tx, ty))
            if not pilha:
                continue
            if ox <= tx < ox + BASE_TILES and oy <= ty < oy + BASE_TILES:
                vazio = False
            for oid in pilha:
                s = ass.item(oid, tx, ty, z)
                if s is None:
                    continue
                px = (tx - (ox - MARGEM)) * CELL - (s.width - CELL)
                py = (ty - (oy - MARGEM)) * CELL - (s.height - CELL)
                if px < -s.width or py < -s.height:
                    continue
                # alpha_composite exige dest >= 0: recorta o que sai do canvas
                sx = s
                if px < 0 or py < 0:
                    cx0, cy0 = max(0, -px), max(0, -py)
                    sx = s.crop((cx0, cy0, s.width, s.height))
                    px, py = max(0, px), max(0, py)
                canvas.alpha_composite(sx, (px, py))
    if vazio:
        return None
    corte = canvas.crop((MARGEM * CELL, MARGEM * CELL,
                         (MARGEM + BASE_TILES) * CELL, (MARGEM + BASE_TILES) * CELL))
    return corte.resize((CHUNK_PX, CHUNK_PX), Image.LANCZOS)


def mosaico(prev, cx, cy):
    """Chunk do LOD n a partir de 2x2 chunks do LOD n/2 (dict {(cx,cy): img})."""
    pecas = [(prev.get((cx * 2 + dx, cy * 2 + dy)), dx, dy)
             for dy in (0, 1) for dx in (0, 1)]
    if not any(p for p, _, _ in pecas):
        return None
    grande = Image.new("RGBA", (CHUNK_PX * 2, CHUNK_PX * 2), (0, 0, 0, 0))
    for p, dx, dy in pecas:
        if p:
            grande.paste(p, (dx * CHUNK_PX, dy * CHUNK_PX))
    return grande.resize((CHUNK_PX, CHUNK_PX), Image.LANCZOS)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--things", default=THINGS)
    ap.add_argument("--out", default=THINGS)
    ap.add_argument("--floors", default="7")
    ap.add_argument("--bbox", help="x0,y0,x1,y1 em tiles (sem = mapa inteiro)")
    args = ap.parse_args()

    ass = Assets(things=args.things)
    # cache de sprite por (oid,x,y,z-pattern) — o Assets nao cacheia o recorte
    _item = ass.item
    cache = {}

    def item_cached(oid, x, y, z):
        k = (oid, x % 4, y % 4, z)
        if k not in cache:
            cache[k] = _item(oid, x, y, z)
        return cache[k]
    ass.item = item_cached

    floors = [int(f) for f in args.floors.split(",")]
    for z in floors:
        t0 = time.time()
        if args.bbox:
            x0, y0, x1, y1 = [int(v) for v in args.bbox.split(",")]
        else:
            x0, y0, x1, y1 = 0, 0, 65535, 65535
        tiles = le_regiao(args.map, x0, y0, x1, y1, z)
        if not tiles:
            print("andar %d: sem tiles" % z)
            continue
        xs = [k[0] for k in tiles]
        ys = [k[1] for k in tiles]
        bx0, bx1 = max(min(xs), x0), min(max(xs), x1)
        by0, by1 = max(min(ys), y0), min(max(ys), y1)
        # grade alinhada a ALIGN
        gx0, gy0 = bx0 // ALIGN * ALIGN, by0 // ALIGN * ALIGN
        print("andar %d: %d tiles, bbox (%d,%d)-(%d,%d), parse %.1fs"
              % (z, len(tiles), bx0, by0, bx1, by1, time.time() - t0))

        lod4 = {}
        n = 0
        for oy in range(gy0, by1 + 1, BASE_TILES):
            for ox in range(gx0, bx1 + 1, BASE_TILES):
                img = render_base(tiles, ass, ox, oy, z)
                if img is None:
                    continue
                lod4[(ox // BASE_TILES, oy // BASE_TILES)] = img
                # o LOD-4 nao e mais SALVO (550 MB): com o hdmap.bin
                # (make_hd_tiles.py) o drawHD cobre zoom >= 3 com sprites em
                # resolucao nativa — o render base segue existindo so como
                # fonte do mosaico dos LODs 8/16/32 (zoom baixo)
                n += 1
                if n % 10 == 0:
                    print("  LOD-4: %d chunks..." % n)
        print("  LOD-4: %d chunks" % n)

        # ate LOD-32 (1 px/tile): e' o que o zoom minimo do minimapa usa —
        # sem ele o zoom-out maximo caia de volta no raster de cores
        prev, lod, tiles_por_chunk = lod4, 8, BASE_TILES * 2
        while lod <= 32:
            atual = {}
            cxs = set()
            for (cx, cy) in prev:
                cxs.add((cx // 2, cy // 2))
            for (cx, cy) in sorted(cxs):
                img = mosaico(prev, cx, cy)
                if img is None:
                    continue
                atual[(cx, cy)] = img
                salvar_chunk(img, lod, cx * tiles_por_chunk, cy * tiles_por_chunk, z, args.out)
            print("  LOD-%d: %d chunks" % (lod, len(atual)))
            prev, lod, tiles_por_chunk = atual, lod * 2, tiles_por_chunk * 2

        print("andar %d pronto em %.1fs" % (z, time.time() - t0))


if __name__ == "__main__":
    main()

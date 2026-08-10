"""Gera o pacote de minimapa do mundo INTEIRO a partir do nosso .otbm.

E o que o RubinOT distribui pelo botao "Download Map" do Map View: em vez de o
jogador revelar o mapa andando, o client baixa a planta baixa pronta e ja abre
com tudo. Aqui a fonte da verdade e o nosso mapa (`otservbr.otbm`), nao a arte
do cliente oficial -- otservbr-global e um clone do mapa real, mas com edicoes,
e minimapa que nao bate com o chao confunde mais do que ajuda.

Saida: um `minimap.otmm` no formato do NOSSO client (`Minimap::saveOtmm`,
client/src/client/minimap.cpp) -- assinatura "OTMM", blocos de 64x64 comprimidos
com zlib, tres bytes por tile. O client ja sabe carregar isso
(`g_minimap.loadOtmm`), entao o botao so precisa baixar o arquivo por cima do
`/minimap.otmm` da pasta do jogador e mandar carregar. Nada de zip.

Cada tile sai exatamente como o `Minimap::updateTile` gravaria se o jogador
tivesse passado por ali:

    color  = flag `automap` do item mais alto que nao seja "comum" (a mesma
             regra do Tile::getMinimapColorByte)
    flags  = WAS_SEEN, mais NOT_WALKABLE se algum item e `unpass` ou se o tile
             nao tem chao, mais NOT_PATHABLE se algum item e `avoid`
    speed  = ceil(velocidade do chao / 10)

E gerado tambem um `meta.json` com o etag (sha256 do arquivo), que e o que o
modulo consulta para saber se ha versao nova.

    python tools/minimap/make_minimap_pack.py

Leva alguns minutos: sao ~185 MB de OTBM percorridos no Python.
"""

import argparse
import glob
import hashlib
import json
import os
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from automap_colors import fields  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

DEFAULT_MAP = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr.otbm")
DEFAULT_APPEARANCES = os.path.join(ROOT, "client", "data", "things", "1525", "appearances*.dat")
DEFAULT_OUT = os.path.join(ROOT, "client", "minimap-pack")

# --------------------------------------------------------------- formato OTBM
NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_MAP_DATA = 2
OTBM_TILE_AREA = 4
OTBM_TILE = 5
OTBM_ITEM = 6
OTBM_HOUSETILE = 14
OTBM_ATTR_TILE_FLAGS = 3
OTBM_ATTR_ITEM = 9

# --------------------------------------------------------------- formato OTMM
OTMM_SIGNATURE = 0x4D4D544F
OTMM_VERSION = 1
BLOCK = 64
TILE_BYTES = 3

FLAG_WAS_SEEN = 1
FLAG_NOT_PATHABLE = 2
FLAG_NOT_WALKABLE = 4

DEFAULT_COLOR = 255      # MinimapTile{} do C++: color 255, speed 10, flags 0
DEFAULT_SPEED = 10
NULL_TILE = bytes((0, DEFAULT_COLOR, DEFAULT_SPEED))


# ------------------------------------------------------------- appearances
def load_appearances(pattern):
    """{id: (color, is_common, unpass, avoid, ground_speed_or_None)}."""
    matches = sorted(glob.glob(pattern))
    if not matches:
        raise SystemExit("appearances nao encontrado: %s" % pattern)

    with open(matches[0], "rb") as f:
        data = f.read()

    info = {}
    for num, val in fields(data):
        if num != 1:                        # Appearances.object
            continue

        oid = color = ground_speed = None
        ground = border = on_top = on_bottom = False
        unpass = avoid = False

        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 3:                 # AppearanceFlags
                for gnum, gval in fields(fval):
                    if gnum == 30:          # automap { color }
                        for hnum, hval in fields(gval):
                            if hnum == 1:
                                color = hval
                    elif gnum == 1:         # bank { waypoints } -> chao
                        ground = True
                        for hnum, hval in fields(gval):
                            if hnum == 1:
                                ground_speed = hval
                    elif gnum == 2:         # clip -> borda de chao
                        border = True
                    elif gnum == 3:         # bottom
                        on_bottom = True
                    elif gnum == 4:         # top
                        on_top = True
                    elif gnum == 13:        # unpass -> nao andavel
                        unpass = True
                    elif gnum == 16:        # avoid -> fora de rota
                        avoid = True

        if oid is not None:
            common = not (ground or border or on_top or on_bottom)
            info[oid] = (color or 0, common, unpass, avoid, ground_speed)

    return info


# ------------------------------------------------------------- leitor OTBM
class Reader:
    """Percorre a arvore OTBM sem desescapar o arquivo inteiro."""

    def __init__(self, data):
        self.d = data

    def node_props_end(self, i):
        d = self.d
        n = len(d)
        while i < n:
            b = d[i]
            if b == ESCAPE:
                i += 2
                continue
            if b == NODE_START or b == NODE_END:
                return i
            i += 1
        return n

    def skip_node(self, i):
        """i aponta logo apos um 0xFE; devolve o indice apos o 0xFF casado."""
        d = self.d
        n = len(d)
        depth = 1
        while i < n:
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
        return n


def unescape(chunk):
    if 0xFD in chunk:
        return chunk.replace(b"\xfd\xfe", b"\xfe").replace(b"\xfd\xff", b"\xff") \
                    .replace(b"\xfd\xfd", b"\xfd")
    return chunk


def tile_item_ids(buf):
    """Item ids gravados como atributo do proprio tile."""
    ids = []
    i = 0
    n = len(buf)
    while i < n:
        attr = buf[i]
        i += 1
        if attr == OTBM_ATTR_TILE_FLAGS:
            i += 4
        elif attr == OTBM_ATTR_ITEM:
            if i + 2 > n:
                break
            ids.append(buf[i] | (buf[i + 1] << 8))
            i += 2
        else:
            break                           # atributo inesperado: para com seguranca
    return ids


# ------------------------------------------------------------------ blocos
class Blocks:
    """Blocos 64x64 por andar, alocados sob demanda."""

    def __init__(self):
        self.data = {}                      # (z, bx, by) -> bytearray

    def tile(self, x, y, z, flags, color, speed):
        key = (z, x - x % BLOCK, y - y % BLOCK)
        block = self.data.get(key)
        if block is None:
            block = bytearray(NULL_TILE * (BLOCK * BLOCK))
            self.data[key] = block
        off = ((y % BLOCK) * BLOCK + (x % BLOCK)) * TILE_BYTES
        block[off] = flags
        block[off + 1] = color
        block[off + 2] = speed


def scan(path, appearances, verbose=True):
    with open(path, "rb") as f:
        data = f.read()
    if verbose:
        print("  %.0f MB lidos" % (len(data) / 1024 / 1024))

    r = Reader(data)
    blocks = Blocks()
    n = len(data)
    tiles = 0

    i = 4                                   # identificador + arvore
    if data[i] != NODE_START:
        raise SystemExit("no raiz nao encontrado")
    i = r.node_props_end(i + 2)             # pula tipo do root + props

    if data[i] != NODE_START:
        raise SystemExit("MAP_DATA nao encontrado")
    i += 1
    if data[i] != OTBM_MAP_DATA:
        raise SystemExit("esperava MAP_DATA, veio %d" % data[i])
    i = r.node_props_end(i + 1)

    while i < n and data[i] == NODE_START:
        i += 1
        if data[i] != OTBM_TILE_AREA:       # TOWNS, WAYPOINTS...
            i = r.skip_node(i + 1)
            continue

        props_end = r.node_props_end(i + 1)
        props = unescape(data[i + 1:props_end])
        base_x, base_y = struct.unpack_from("<HH", props, 0)
        base_z = props[4]
        i = props_end

        while i < n and data[i] == NODE_START:
            i += 1
            tile_type = data[i]
            if tile_type != OTBM_TILE and tile_type != OTBM_HOUSETILE:
                i = r.skip_node(i + 1)
                continue

            tprops_end = r.node_props_end(i + 1)
            tprops = unescape(data[i + 1:tprops_end])
            tx, ty = tprops[0], tprops[1]
            off = 2 + (4 if tile_type == OTBM_HOUSETILE else 0)     # houseId
            ids = tile_item_ids(tprops[off:])
            i = tprops_end

            while i < n and data[i] == NODE_START:                  # filhos: itens
                i += 1
                if data[i] == OTBM_ITEM:
                    iprops_end = r.node_props_end(i + 1)
                    iprops = unescape(data[i + 1:iprops_end])
                    if len(iprops) >= 2:
                        ids.append(iprops[0] | (iprops[1] << 8))
                i = r.skip_node(i + 1)

            if i < n and data[i] == NODE_END:
                i += 1

            # mesma conta do Minimap::updateTile
            color = DEFAULT_COLOR
            speed = DEFAULT_SPEED
            flags = FLAG_WAS_SEEN
            has_ground = False
            picked = False

            for item_id in reversed(ids):
                entry = appearances.get(item_id)
                if entry is None:
                    continue
                item_color, common, unpass, avoid, ground_speed = entry
                if not picked and not common and item_color:
                    color = item_color
                    picked = True
                if unpass:
                    flags |= FLAG_NOT_WALKABLE
                if avoid:
                    flags |= FLAG_NOT_PATHABLE
                if ground_speed is not None:
                    has_ground = True
                    speed = min(255, -(-ground_speed // 10))        # ceil(v/10)

            if not has_ground:
                flags |= FLAG_NOT_WALKABLE

            blocks.tile(base_x + tx, base_y + ty, base_z, flags, color, speed)
            tiles += 1

            if verbose and tiles % 500000 == 0:
                print("    %s mil tiles..." % (tiles // 1000))

        if i < n and data[i] == NODE_END:
            i += 1

    if verbose:
        print("  %s tiles em %s blocos" % (format(tiles, ","), format(len(blocks.data), ",")))
    return blocks


# -------------------------------------------------------------------- saida
def write_otmm(blocks, path):
    """Espelha o Minimap::saveOtmm byte a byte."""
    description = b"OTMM 1.0"
    header = struct.pack("<IHHI", OTMM_SIGNATURE, 0, OTMM_VERSION, 0)
    header += struct.pack("<H", len(description)) + description
    start = len(header)
    header = struct.pack("<IHHI", OTMM_SIGNATURE, start, OTMM_VERSION, 0)
    header += struct.pack("<H", len(description)) + description

    with open(path, "wb") as f:
        f.write(header)
        for (z, bx, by) in sorted(blocks.data):
            raw = zlib.compress(bytes(blocks.data[(z, bx, by)]), 3)
            f.write(struct.pack("<HHB", bx, by, z))
            f.write(struct.pack("<H", len(raw)))
            f.write(raw)
        # posicao invalida = fim do arquivo (Position{} do C++)
        f.write(struct.pack("<HHB", 0xFFFF, 0xFFFF, 0xFF))

    return os.path.getsize(path)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", default=DEFAULT_MAP)
    ap.add_argument("--appearances", default=DEFAULT_APPEARANCES)
    ap.add_argument("--out", default=DEFAULT_OUT)
    args = ap.parse_args()

    print("appearances...")
    appearances = load_appearances(args.appearances)
    print("  %s itens" % format(len(appearances), ","))

    print("mapa %s" % args.map)
    blocks = scan(args.map, appearances)

    os.makedirs(args.out, exist_ok=True)
    otmm = os.path.join(args.out, "minimap.otmm")
    size = write_otmm(blocks, otmm)

    with open(otmm, "rb") as f:
        etag = hashlib.sha256(f.read()).hexdigest()[:32]

    with open(os.path.join(args.out, "meta.json"), "w", encoding="utf-8") as f:
        json.dump({"etag": etag, "size": size, "file": "minimap.otmm"}, f, indent=2)

    print("%s  (%.1f MB)  etag %s" % (otmm, size / 1024 / 1024, etag))


if __name__ == "__main__":
    main()

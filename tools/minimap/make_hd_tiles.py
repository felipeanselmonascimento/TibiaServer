#!/usr/bin/env python3
"""Gera o hdmap.bin: a pilha de itens de cada tile do .otbm, para o HD do minimapa.

E o equivalente do cache OTDH do RubinOT, so que estatico e gerado do mapa: em vez
de distribuir chunks de PIXELS pre-renderizados (LOD maximo de 8 px/tile — embacado
no full zoom), o client baixa este dataset de ITEM-IDS (dezenas de MB) e renderiza
os tiles com os proprios sprites, em resolucao nativa, em qualquer lugar do mapa.
Quem consome e o StaticHdMap (client/src/client/statichdmap.cpp), chamado pelo
UIMinimap::drawHD quando o g_map nao tem o tile vivo.

    python tools/minimap/make_hd_tiles.py                 # mapa e saida padrao
    python tools/minimap/make_hd_tiles.py --map x.otbm --out hdmap.bin

Formato (little-endian), versao 1:

    "EHDM"  u16 version  u16 chunkTiles(=64)  u32 chunkCount
    chunkCount x { u16 cx, u16 cy, u8 z, u8 rsv, u32 offset, u32 compSize, u32 rawSize }
    ... blobs zlib ...          (entrada do indice = 18 bytes; offsets do inicio do arquivo)

Chunk (cx, cy, z) cobre os tiles [cx*64, cx*64+63] x [cy*64, cy*64+63] do andar z.
Blob descomprimido: sequencia de tiles { u8 dx, u8 dy, u8 n, n x { u16 id, u8 count } },
itens na ordem da pilha do OTBM (chao primeiro). Ids ausentes do appearances sao
descartados na geracao (o client nem precisa validar, mas valida mesmo assim).

Os ids do OTBM do Canary 13+ JA sao ids de appearance (sem items.otb no meio) — o
mesmo pressuposto do otbm_render.py, validado quando ele rendeu a Thais correta.
"""

import argparse
import glob
import os
import re
import struct
import sys
import time
import zlib
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "outfits"))

from automap_colors import fields                   # noqa: E402

REPO = os.path.dirname(TOOLS)
MAPA = os.path.join(REPO, "server", "data-otservbr-global", "world", "otservbr.otbm")
THINGS = os.path.join(REPO, "client", "data", "things", "1525")

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_MAP_DATA, OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 2, 4, 5, 6, 14
OTBM_ATTR_TILE_FLAGS, OTBM_ATTR_ITEM, OTBM_ATTR_COUNT = 3, 9, 15

CHUNK = 64

# Atributos de item que aparecem em mapa (RME/Canary) e seus tamanhos fixos;
# None = string com u16 de comprimento. Atributo fora da tabela para o parse do
# item (o id ja foi lido; count fica no padrao 1).
ITEM_ATTR_SIZE = {
    3: 4,       # TILE_FLAGS (nao deveria aparecer em item, mas por via das duvidas)
    4: 2,       # ACTION_ID
    5: 2,       # UNIQUE_ID
    6: None,    # TEXT
    7: None,    # DESC
    8: 5,       # TELE_DEST
    10: 2,      # DEPOT_ID
    12: 1,      # RUNE_CHARGES
    14: 1,      # HOUSEDOORID
    15: 1,      # COUNT
    16: 4,      # DURATION
    17: 1,      # DECAYING_STATE
    18: 4,      # WRITTENDATE
    19: None,   # WRITTENBY
    20: 4,      # SLEEPERGUID
    21: 4,      # SLEEPSTART
    22: 2,      # CHARGES
}


def unescape(chunk):
    if b"\xfd" not in chunk:
        return chunk
    return chunk.replace(b"\xfd\xfe", b"\xfe").replace(b"\xfd\xff", b"\xff") \
                .replace(b"\xfd\xfd", b"\xfd")


def valid_ids(things):
    """Conjunto de object ids do appearances (grupo 1 = objetos)."""
    path = glob.glob(os.path.join(things, "appearances-*.dat"))[0]
    data = open(path, "rb").read()
    ids = set()
    for num, val in fields(data):
        if num != 1:
            continue
        for fnum, fval in fields(val):
            if fnum == 1:
                ids.add(fval)
                break
    return ids


def parse_tile_props(buf):
    """Props de um no de tile: devolve os item ids inline (chao old-style)."""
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
            break
    return ids


def parse_item_props(buf):
    """Props de um no de item: (id, count). Para em atributo desconhecido."""
    if len(buf) < 2:
        return None, 1
    iid = struct.unpack_from("<H", buf, 0)[0]
    count = 1
    i = 2
    while i < len(buf):
        attr = buf[i]
        i += 1
        size = ITEM_ATTR_SIZE.get(attr)
        if size is None:
            if attr in ITEM_ATTR_SIZE:      # string: u16 len + bytes
                if i + 2 > len(buf):
                    break
                slen = struct.unpack_from("<H", buf, i)[0]
                i += 2 + slen
                continue
            break                           # desconhecido: id ja esta seguro
        if attr == OTBM_ATTR_COUNT and i < len(buf):
            count = buf[i]
        i += size
    return iid, count


def gerar(map_path, out_path, known_ids):
    data = open(map_path, "rb").read()
    print(f"{len(data) / 1024 / 1024:.0f} MB de OTBM")

    # Chunks acumulados como bytearray ja no formato final (memoria contida).
    chunks = defaultdict(bytearray)

    # Walker plano da arvore: os marcadores efetivos saem de um unico finditer
    # (a varredura fica em C); a profundidade diz o contexto de cada no:
    # root=1, MAP_DATA=2, TILE_AREA=3, TILE=4, ITEM=5 (conteudo de container: 6+).
    depth = 0
    area = None                     # (bx, by, bz) do TILE_AREA corrente
    tile = None                     # [gx, gy, itens] do tile corrente
    pending = None                  # (tipo, posDasProps) aguardando o fim das props

    n_tiles = 0
    n_items = 0
    n_unknown = 0
    unknown_ids = defaultdict(int)
    t0 = time.time()

    skip_until = -1
    for m in re.finditer(rb"[\xfd\xfe\xff]", data):
        p = m.start()
        if p <= skip_until:
            continue
        b = data[p]
        if b == ESCAPE:
            skip_until = p + 1
            continue

        # marcador efetivo fecha as props pendentes do no aberto por ultimo
        if pending is not None:
            ptype, pstart = pending
            props = unescape(data[pstart:p])
            pending = None
            if ptype == OTBM_TILE_AREA:
                area = struct.unpack_from("<HHB", props, 0) if len(props) >= 5 else None
            elif ptype in (OTBM_TILE, OTBM_HOUSETILE) and area is not None:
                off = 2 + (4 if ptype == OTBM_HOUSETILE else 0)
                if len(props) >= 2:
                    gx, gy = area[0] + props[0], area[1] + props[1]
                    itens = [(iid, 1) for iid in parse_tile_props(props[off:])]
                    tile = [gx, gy, itens]
            elif ptype == OTBM_ITEM and tile is not None and depth == 5:
                iid, count = parse_item_props(props)
                if iid is not None:
                    tile[2].append((iid, count))

        if b == NODE_START:
            depth += 1
            ntype = data[p + 1]
            interesting = (
                (depth == 3 and ntype == OTBM_TILE_AREA)
                or (depth == 4 and ntype in (OTBM_TILE, OTBM_HOUSETILE))
                or (depth == 5 and ntype == OTBM_ITEM)
            )
            if interesting:
                pending = (ntype, p + 2)
            skip_until = p + 1          # o byte de tipo nunca e marcador, mas por clareza
        else:                           # NODE_END
            if depth == 4 and tile is not None:
                gx, gy, itens = tile
                filtrados = []
                for iid, count in itens:
                    if iid in known_ids:
                        filtrados.append((iid, count))
                    else:
                        n_unknown += 1
                        unknown_ids[iid] += 1
                if filtrados:
                    z = area[2]
                    key = (gx // CHUNK, gy // CHUNK, z)
                    buf = chunks[key]
                    n = min(len(filtrados), 255)
                    buf.append(gx % CHUNK)
                    buf.append(gy % CHUNK)
                    buf.append(n)
                    for iid, count in filtrados[:n]:
                        buf += struct.pack("<HB", iid, min(max(count, 1), 255))
                    n_tiles += 1
                    n_items += n
                tile = None
            elif depth == 3:
                area = None
            depth -= 1

    dt = time.time() - t0
    print(f"{n_tiles:,} tiles, {n_items:,} itens, {len(chunks):,} chunks em {dt:.0f}s")
    if n_unknown:
        top = sorted(unknown_ids.items(), key=lambda kv: -kv[1])[:10]
        print(f"AVISO: {n_unknown:,} itens com id fora do appearances, descartados. "
              f"Top: {top}")

    # ---- escrita ----
    keys = sorted(chunks.keys())
    index_size = 12 + len(keys) * 18        # header 12 + entradas de 18 bytes
    offset = index_size
    entries = []
    blobs = []
    raw_total = 0
    for key in keys:
        raw = bytes(chunks[key])
        comp = zlib.compress(raw, 6)
        entries.append((key, offset, len(comp), len(raw)))
        blobs.append(comp)
        offset += len(comp)
        raw_total += len(raw)

    with open(out_path, "wb") as f:
        f.write(b"EHDM")
        f.write(struct.pack("<HHI", 1, CHUNK, len(keys)))
        for (cx, cy, z), off, csize, rsize in entries:
            f.write(struct.pack("<HHBBIII", cx, cy, z, 0, off, csize, rsize))
        for blob in blobs:
            f.write(blob)

    total = os.path.getsize(out_path)
    print(f"{out_path}: {total / 1024 / 1024:.1f} MB "
          f"(raw {raw_total / 1024 / 1024:.1f} MB)")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--out", default=os.path.join(THINGS, "hdmap.bin"))
    ap.add_argument("--things", default=THINGS,
                    help="pasta do appearances para validar os ids")
    args = ap.parse_args()

    known = valid_ids(args.things)
    print(f"{len(known):,} object ids no appearances")
    gerar(args.map, args.out, known)


if __name__ == "__main__":
    main()

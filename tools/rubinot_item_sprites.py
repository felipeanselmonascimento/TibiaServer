#!/usr/bin/env python3
"""Monta a arte dos ITENS CUSTOM do RubinOT que aparecem no cache de mapa deles.

Fecha a cadeia do port de mapa:

    cache OTDH (tools/otdh.py)  ->  id de item  ->  Rubinot.dat (tools/rubinot_dat.py)
    ->  sprite ids  ->  PNGs ja extraidos de Rubinot*.spr

Os ids <= 54.266 sao aparencias oficiais (ja resolvem no nosso appearances); os acima
disso so existem no par DatSpr deles e sao os que precisam de arte para entrar no mapa.

    python tools/rubinot_item_sprites.py --bbox 32300 32180 32440 32300 --z 7
    python tools/rubinot_item_sprites.py --id 62865 62880 --out parede.png

Os PNGs por sprite id vivem em RubinOT-Sprites/<bucket de 2000>/sprite_%06d.png
(1,17 milhao de arquivos; faltam as faixas das partes .spr ainda nao decifradas).
"""

import argparse
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                        # noqa: E402
from otdh import MAX_APPEARANCE_ID, SIDE, index_dir, read_block  # noqa: E402

SPRITES = os.environ.get("RUBINOT_SPRITES", r"C:\Users\felip\Desktop\RubinOT-Sprites")
CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")
CELL = 32


def sprite_path(sid):
    return os.path.join(SPRITES, f"{sid // 2000 * 2000:06d}", f"sprite_{sid:06d}.png")


def sprite(sid):
    if not sid:
        return None
    p = sprite_path(sid)
    if not os.path.exists(p):
        return None
    try:
        return Image.open(p).convert("RGBA")
    except OSError:
        return None


def montar(item, frame=0):
    """Primeiro quadro do item (w x h celulas de 32 px). None se faltar sprite."""
    w, h = item["wh"]
    layers = item["layers"]
    px, py, pz = item["pat"]
    img = Image.new("RGBA", (w * CELL, h * CELL))
    achou = False
    # indice do otclient: ((((((f * pz + z) * py + y) * px + x) * layers + l) * h + dy) * w + dx)
    for dy in range(h):
        for dx in range(w):
            i = ((((((frame * pz) * py) * px) * layers) * h + dy) * w + dx)
            if i >= len(item["spr"]):
                continue
            s = sprite(item["spr"][i])
            if s is None:
                continue
            achou = True
            img.paste(s, ((w - 1 - dx) * CELL, (h - 1 - dy) * CELL), s)
    return img if achou else None


def ids_do_cache(bbox, z):
    """{id custom: quantas vezes aparece} na regiao pedida."""
    x0, y0, x1, y1 = bbox
    conta = {}
    for bx, by, bz, path in index_dir(CACHE):
        if bz != z or bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0:
            continue
        b = read_block(path)
        for i in range(SIDE * SIDE):
            gx, gy = b.x + i % SIDE, b.y + i // SIDE
            if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                continue
            for v in b.stack(i):
                if v > MAX_APPEARANCE_ID:
                    conta[v] = conta.get(v, 0) + 1
    return conta


def folha(itens, tab, out, colunas=10):
    """Contact sheet com um quadro de cada id."""
    cel = 40
    alt = 56
    linhas = (len(itens) + colunas - 1) // colunas
    sheet = Image.new("RGBA", (colunas * cel, linhas * alt), (24, 24, 28, 255))
    dr = ImageDraw.Draw(sheet)
    faltando = []
    for k, (ident, n) in enumerate(itens):
        cx, cy = (k % colunas) * cel, (k // colunas) * alt
        it = tab.get(ident)
        img = montar(it) if it else None
        if img is None:
            faltando.append(ident)
            dr.rectangle([cx + 4, cy + 4, cx + 36, cy + 36], outline=(120, 40, 40, 255))
        else:
            img.thumbnail((32, 32))
            sheet.alpha_composite(img, (cx + 4, cy + 4))
        dr.text((cx + 2, cy + 38), str(ident), fill=(200, 200, 210, 255))
        dr.text((cx + 2, cy + 46), f"x{n}", fill=(120, 160, 120, 255))
    sheet.save(out)
    return faltando


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bbox", nargs=4, type=int, metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", type=int, default=7)
    ap.add_argument("--id", nargs="+", type=int, help="ids especificos")
    ap.add_argument("--top", type=int, default=60, help="quantos ids na folha")
    ap.add_argument("--out", default="rubinot-custom.png")
    a = ap.parse_args()

    print("lendo Rubinot.dat ...")
    h, tab, fim = RD.load()
    print(f"  {len(tab):,} itens (declarados {h['items']:,})")

    if a.id:
        alvos = [(i, 0) for i in a.id]
    elif a.bbox:
        print("lendo o cache ...")
        conta = ids_do_cache(a.bbox, a.z)
        print(f"  {len(conta):,} ids custom distintos, {sum(conta.values()):,} ocorrencias")
        alvos = sorted(conta.items(), key=lambda kv: -kv[1])[:a.top]
    else:
        ap.error("informe --bbox ou --id")

    for ident, n in alvos[:12]:
        it = tab.get(ident)
        if not it:
            print(f"  id {ident}: FORA da tabela lida")
            continue
        w, hh = it["wh"]
        tem = sum(1 for s in it["spr"] if sprite(s) is not None)
        print(f"  id {ident} (x{n}): {w}x{hh} fases={it['phases']} "
              f"sprites={len(it['spr'])} com PNG={tem} nome={it['name']!r} spr={it['spr'][:4]}")

    faltando = folha(alvos, tab, a.out)
    print(f"\n-> {a.out}  ({len(alvos)} ids, {len(faltando)} sem arte: {faltando[:12]})")


if __name__ == "__main__":
    main()

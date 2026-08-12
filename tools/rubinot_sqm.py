#!/usr/bin/env python3
"""Despeja TUDO de um SQM: o que o minimap do RubinOT tem ali, item por item.

    python tools/rubinot_sqm.py --pos 32366 32223 7 --out "C:\\Users\\felip\\Desktop\\sqm"

Grava na pasta de saida:
    pilha.txt      a pilha do tile: id deles, tamanho, classe, nome, cor de minimapa
    NN_<id>.png    a arte de cada item da pilha, na ordem (00 = mais embaixo)
    tile.png       a pilha desenhada empilhada, como o client desenharia

E, quando informados, compara com o `.otbm` exportado e com o mapa oficial.
"""

import argparse
import glob
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                              # noqa: E402
from otdh import MAX_APPEARANCE_ID, SIDE, from8bit, index_dir, read_block  # noqa: E402
from rubinot_item_sprites import montar                               # noqa: E402

CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")


def tile_do_cache(x, y, z):
    """(pilha, cor, flags) do SQM, direto dos arquivos do minimapa deles."""
    for bx, by, bz, path in index_dir(CACHE):
        if bz != z or not (bx <= x < bx + SIDE and by <= y < by + SIDE):
            continue
        b = read_block(path)
        i = (y - b.y) * SIDE + (x - b.x)
        return ([v for v in b.items(i) if v], b.color[i], b.flags[i],
                b.ground[i], b.top[i], os.path.basename(path))
    return None, None, None, None, None, None


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--pos", nargs=3, type=int, required=True, metavar=("X", "Y", "Z"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--otbm", help="mapa exportado, para comparar")
    ap.add_argument("--oficial", help="otservbr.otbm, para comparar")
    a = ap.parse_args()

    x, y, z = a.pos
    os.makedirs(a.out, exist_ok=True)
    pilha, cor, flags, ground, top, arquivo = tile_do_cache(x, y, z)
    if pilha is None:
        sys.exit(f"o cache nao cobre ({x}, {y}, {z})")

    print("lendo Rubinot.dat ...")
    _, tab, _ = RD.load()

    linhas = [f"SQM ({x}, {y}, {z})  bloco {arquivo}",
              f"cor de minimapa: {cor} {from8bit(cor)}   flags: {flags}",
              f"campo ground: {ground}   campo top: {top}",
              "",
              "pilha (de baixo para cima):"]
    print("\n".join(linhas))

    imgs = []
    for n, ident in enumerate(pilha):
        if ident <= MAX_APPEARANCE_ID:
            linha = f"  {n:02d}  id {ident:6}  OFICIAL (existe no nosso appearances)"
            imgs.append((n, ident, None))
        else:
            it = tab.get(ident)
            if not it:
                linha = f"  {n:02d}  id {ident:6}  CUSTOM — fora da tabela lida do dat"
                imgs.append((n, ident, None))
            else:
                w, h = it["wh"]
                linha = (f"  {n:02d}  id {ident:6}  CUSTOM  {w}x{h}  "
                         f"classe={RD.classify(it):6}  fases={it['phases']:3}  "
                         f"cor={it['color']:3}  nome={it['name']!r}")
                img = montar(it)
                imgs.append((n, ident, img))
                if img:
                    p = os.path.join(a.out, f"{n:02d}_{ident}.png")
                    img.resize((img.width * 4, img.height * 4), Image.NEAREST).save(p)
        linhas.append(linha)
        print(linha)

    # a pilha desenhada, como o client faria (ancora no canto inferior-direito)
    alt = max((i.height for _, _, i in imgs if i), default=32)
    larg = max((i.width for _, _, i in imgs if i), default=32)
    tile = Image.new("RGBA", (larg, alt), (0, 0, 0, 0))
    for _, _, i in imgs:
        if i:
            tile.alpha_composite(i, (larg - i.width, alt - i.height))
    tile.resize((tile.width * 4, tile.height * 4), Image.NEAREST).save(
        os.path.join(a.out, "tile.png"))

    if a.otbm:
        sys.path.insert(0, HERE)
        from otbm_render import le_regiao
        nosso = le_regiao(a.otbm, x, y, x, y, z).get((x, y), [])
        linhas += ["", f"no OTBM exportado: {nosso}"]
        print(linhas[-1])
    if a.oficial:
        from otbm_render import le_regiao as le2
        of = le2(a.oficial, x, y, x, y, z).get((x, y), [])
        linhas += [f"no mapa oficial  : {of}"]
        print(linhas[-1])

    with open(os.path.join(a.out, "pilha.txt"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(linhas))
    print(f"\n-> {a.out}")


if __name__ == "__main__":
    main()

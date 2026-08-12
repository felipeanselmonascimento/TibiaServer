#!/usr/bin/env python3
"""Mapeia cada item custom do RubinOT para o item OFICIAL mais parecido.

Serve de ponte enquanto a arte deles nao esta no nosso appearances: o mapa abre no
editor com a peca no lugar CERTO e do tipo certo (parede blocando, telhado por cima,
borda de chao como borda), em vez do carimbo cego de um id unico — que enche loja e
gramado de parede de pedra.

O casamento e por **classe + cor de minimapa**, os dois dados que existem dos dois
lados: a classe vem das flags (bank/clip/bottom+unpass/top) e a cor do atributo
MinimapColor (indice na paleta de 216).

    python tools/rubinot_item_map.py --out mapa.json
    python tools/otdh_to_otbm.py ... --custom-map mapa.json

Sem isso, ver `--custom-item` no otdh_to_otbm.py (carimbo unico) — que foi o que
produziu parede no meio das lojas de Thais.
"""

import argparse
import glob
import json
import os
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                        # noqa: E402
from automap_colors import fields               # noqa: E402
from otdh import MAX_APPEARANCE_ID              # noqa: E402

APPEARANCES = os.path.join(HERE, "..", "client", "data", "things", "1525",
                           "appearances-*.dat")

# AppearanceFlags do protobuf oficial
F_BANK, F_CLIP, F_BOTTOM, F_TOP = 1, 2, 3, 4
F_UNPASS = 13
F_AUTOMAP = 30


def official_index(pattern):
    """{id: (classe, cor)} do nosso appearances."""
    path = sorted(glob.glob(pattern))[0]
    data = open(path, "rb").read()
    out = {}
    for num, val in fields(data):
        if num != 1:                            # Appearances.object
            continue
        oid = None
        cor = 0
        flags = set()
        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 3:
                for gnum, gval in fields(fval):
                    flags.add(gnum)
                    if gnum == F_AUTOMAP:
                        for hnum, hval in fields(gval):
                            if hnum == 1:
                                cor = hval
        if oid is None:
            continue
        if F_BANK in flags:
            classe = "ground"
        elif F_CLIP in flags:
            classe = "border"
        elif F_BOTTOM in flags:
            classe = "wall" if F_UNPASS in flags else "bottom"
        elif F_TOP in flags:
            classe = "top"
        else:
            classe = "comum"
        out[oid] = (classe, cor)
    return out, path


def build(dat_tab, oficial):
    """{id custom: id oficial}, mais um relatorio."""
    por_classe_cor = defaultdict(list)
    for oid, (classe, cor) in oficial.items():
        por_classe_cor[(classe, cor)].append(oid)
    por_classe = defaultdict(list)
    for (classe, cor), ids in por_classe_cor.items():
        por_classe[classe].extend(ids)

    mapa = {}
    motivo = Counter()
    for ident, it in dat_tab.items():
        if ident <= MAX_APPEARANCE_ID:
            continue
        classe = RD.classify(it)
        cor = it["color"]
        exatos = por_classe_cor.get((classe, cor))
        if exatos:
            mapa[ident] = min(exatos)
            motivo["classe+cor"] += 1
            continue
        # mesma classe, cor mais proxima na paleta
        cands = por_classe.get(classe)
        if cands:
            melhor = min(cands, key=lambda o: (abs(oficial[o][1] - cor), o))
            mapa[ident] = melhor
            motivo["classe, cor aproximada"] += 1
            continue
        motivo["sem candidato"] += 1
    return mapa, motivo


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--appearances", default=APPEARANCES)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    oficial, path = official_index(a.appearances)
    print(f"appearances: {len(oficial):,} objetos ({os.path.basename(path)})")
    h, tab, _ = RD.load()
    print(f"Rubinot.dat: {len(tab):,} itens")

    mapa, motivo = build(tab, oficial)
    print(f"mapeados {len(mapa):,} itens custom: {dict(motivo)}")

    classes = Counter(RD.classify(tab[i]) for i in mapa)
    print("por classe:", dict(classes))
    print("\namostra:")
    for ident in sorted(mapa)[:12]:
        it = tab[ident]
        oid = mapa[ident]
        print(f"  {ident} ({RD.classify(it)}, cor {it['color']}) -> {oid} "
              f"({oficial[oid][0]}, cor {oficial[oid][1]})")

    json.dump({str(k): v for k, v in mapa.items()}, open(a.out, "w"))
    print(f"\n-> {a.out}")


if __name__ == "__main__":
    main()

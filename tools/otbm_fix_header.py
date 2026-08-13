#!/usr/bin/env python3
"""Corrige os nomes dos arquivos companheiros no cabecalho de um .otbm.

O OTBM guarda no no MAP_DATA o nome dos XML de monstro, npc, casa e zona. O editor
grava esses nomes a partir do nome do arquivo ABERTO — entao um "Save As" para outro
nome deixa o mapa apontando para arquivos que nao existem, e o servidor sobe sem NPC,
sem monstro e sem casa (o log diz "Failed to load ...-npc.xml: File was not found").

    python tools/otbm_fix_header.py --map <mapa> --base otservbr

Grava `<mapa>.novo` e troca com --aplicar (o original vira `.bak`).
"""

import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from otbm_minimap import Reader                          # noqa: E402

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
SUFIXO = {11: "-monster.xml", 13: "-house.xml", 23: "-npc.xml", 24: "-zones.xml"}


def escapa(b):
    out = bytearray()
    for x in b:
        if x in (NODE_START, NODE_END, ESCAPE):
            out.append(ESCAPE)
        out.append(x)
    return bytes(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--base", required=True, help="nome base, ex: otservbr")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    d = open(a.map, "rb").read()
    r = Reader(d)
    i = 4 + 1
    i = r.node_props_end(i + 1)          # root
    i += 1                               # entra no MAP_DATA
    ini = i + 1                          # props comecam depois do tipo
    fim = r.node_props_end(ini)
    props = r.unescape(ini, fim)

    novo = bytearray()
    k = 0
    trocas = []
    while k < len(props):
        attr = props[k]; k += 1
        n = struct.unpack_from("<H", props, k)[0]; k += 2
        valor = props[k:k + n]; k += n
        if attr in SUFIXO:
            alvo = (a.base + SUFIXO[attr]).encode("latin1")
            if alvo != valor:
                trocas.append((valor.decode("latin1"), alvo.decode("latin1")))
            valor = alvo
        novo.append(attr)
        novo += struct.pack("<H", len(valor)) + valor

    if not trocas:
        print("cabecalho ja esta correto")
        return
    for velho, atual in trocas:
        print(f"  {velho}  ->  {atual}")

    saida = a.map + ".novo"
    with open(saida, "wb") as f:
        f.write(d[:ini])
        f.write(escapa(bytes(novo)))
        f.write(d[fim:])
    print(f"-> {saida} ({os.path.getsize(saida) / 1e6:.0f} MB)")
    if a.aplicar:
        shutil.move(a.map, a.map + ".bak2")
        shutil.move(saida, a.map)
        print("aplicado")


if __name__ == "__main__":
    main()

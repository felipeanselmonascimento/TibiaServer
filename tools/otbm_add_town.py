#!/usr/bin/env python3
"""Acrescenta (ou lista) TOWNS de um .otbm.

Town so existe dentro do mapa — nao ha XML nem tabela no banco — e a API Lua do
Remere's nao expoe town nenhum (`source/lua/` tem tile, item, brush, selection e
mais nada). Sobra a UI do editor, que faz o mesmo que este script mas sem deixar
registro do que foi feito. Como cada ilha de iniciante nova precisa de um town,
vale a ferramenta:

    python tools/otbm_add_town.py --map <mapa> --listar
    python tools/otbm_add_town.py --map <mapa> --id 33 --nome Newhaven \\
        --templo 32544,32515,7 --aplicar

FECHE O MAPA NO EDITOR ANTES. O Remere's carrega o .otbm inteiro na memoria e
reescreve o arquivo todo ao salvar: se ele estiver aberto com a versao velha, o
proximo save apaga o town recem-injetado sem avisar.

O no vai no fim do OTBM_TOWNS (tipo 12), que e irmao dos TILE_AREA dentro do
MAP_DATA. Formato de um OTBM_TOWN (tipo 13), tudo little-endian:

    u32 id ; u16 tamanho do nome ; nome ; u16 x ; u16 y ; u8 z

Escapamento: dentro das props, byte 0xFD/0xFE/0xFF vem precedido de 0xFD, senao
o leitor confunde com marcador de no. Id 253..255 e coordenada como 32509
(0xFD 0x7E) caem nessa faixa, entao o escape nao e teorico.

Grava `<mapa>.novo`; `--aplicar` troca de verdade (o original vira `.bak-town`).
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
OTBM_MAP_DATA, OTBM_TOWNS, OTBM_TOWN = 2, 12, 13


def escapar(b):
    out = bytearray()
    for x in b:
        if x in (NODE_START, NODE_END, ESCAPE):
            out.append(ESCAPE)
        out.append(x)
    return bytes(out)


def no_de_town(ident, nome, x, y, z):
    nome_b = nome.encode("latin1")
    corpo = (struct.pack("<I", ident) + struct.pack("<H", len(nome_b)) + nome_b
             + struct.pack("<HHB", x, y, z))
    return bytes([NODE_START, OTBM_TOWN]) + escapar(corpo) + bytes([NODE_END])


def achar_towns(data):
    """(inicio_das_props, indice_do_0xFF_que_fecha) do no OTBM_TOWNS."""
    r = Reader(data)
    i = 4
    if data[i] != NODE_START:
        raise ValueError("no raiz nao encontrado")
    i = r.node_props_end(i + 2)                 # pula tipo do root + props
    if data[i] != NODE_START or data[i + 1] != OTBM_MAP_DATA:
        raise ValueError("MAP_DATA nao encontrado")
    i = r.node_props_end(i + 2)
    while i < len(data) and data[i] == NODE_START:
        tipo = data[i + 1]
        fim = r.skip_node(i + 2)                # indice APOS o 0xFF que fecha
        if tipo == OTBM_TOWNS:
            return r.node_props_end(i + 2), fim - 1
        i = fim
    raise ValueError("no OTBM_TOWNS nao encontrado no mapa")


def ler_towns(data):
    """[(id, nome, x, y, z)] na ordem do arquivo."""
    r = Reader(data)
    inicio, fim = achar_towns(data)
    out = []
    i = inicio
    while i < fim and data[i] == NODE_START:
        if data[i + 1] != OTBM_TOWN:
            i = r.skip_node(i + 2)
            continue
        pe = r.node_props_end(i + 2)
        p = r.unescape(i + 2, pe)
        ident = struct.unpack_from("<I", p, 0)[0]
        n = struct.unpack_from("<H", p, 4)[0]
        nome = p[6:6 + n].decode("latin1")
        x, y, z = struct.unpack_from("<HHB", p, 6 + n)
        out.append((ident, nome, x, y, z))
        i = r.skip_node(i + 2)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True)
    ap.add_argument("--listar", action="store_true")
    ap.add_argument("--id", type=int)
    ap.add_argument("--nome")
    ap.add_argument("--templo", help="X,Y,Z do templo")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    with open(a.map, "rb") as f:
        data = f.read()
    towns = ler_towns(data)

    if a.listar or not (a.id and a.nome and a.templo):
        print(f"{len(towns)} towns em {os.path.basename(a.map)}:")
        for t in towns:
            print(f"  {t[0]:>3}  {t[1]:<20} templo {t[2]},{t[3]},{t[4]}")
        if not a.listar:
            print("\nfaltou --id/--nome/--templo para acrescentar")
        return

    x, y, z = (int(v) for v in a.templo.split(","))
    for t in towns:
        if t[0] == a.id:
            raise SystemExit(f"id {a.id} ja existe: {t[1]} (templo {t[2]},{t[3]},{t[4]})")
        if t[1].lower() == a.nome.lower():
            raise SystemExit(f"ja existe town chamado {t[1]} (id {t[0]})")

    _, fim = achar_towns(data)
    novo = no_de_town(a.id, a.nome, x, y, z)
    saida = data[:fim] + novo + data[fim:]

    conferido = ler_towns(saida)
    if len(conferido) != len(towns) + 1:
        raise SystemExit("releitura falhou: o arquivo novo nao tem 1 town a mais")
    if (a.id, a.nome, x, y, z) not in conferido:
        raise SystemExit("releitura falhou: o town novo nao voltou igual")

    destino = a.map if a.aplicar else a.map + ".novo"
    if a.aplicar:
        bak = a.map + ".bak-town"
        shutil.copyfile(a.map, bak)
        print(f"backup: {os.path.basename(bak)}")
    with open(destino, "wb") as f:
        f.write(saida)
    print(f"town {a.id} '{a.nome}' templo {x},{y},{z} -> {destino}")
    print(f"{len(conferido)} towns no arquivo, +{len(saida) - len(data)} bytes")


if __name__ == "__main__":
    main()

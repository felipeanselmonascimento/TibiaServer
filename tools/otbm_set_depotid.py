#!/usr/bin/env python3
"""Grava o OTBM_ATTR_DEPOT_ID nos lockers de deposito de um .otbm.

Sem esse atributo o locker vira depotId 0 e o Market **nunca abre**:
`Player::sendMarketEnter` (server/src/creatures/players/player.cpp) sai de
fininho no `if (!client || getLastDepotId() == -1 || !depotId) return;`. O
deposito em si abre normalmente (o bau, a stash, a inbox aparecem), so' o icone
de Market dentro dele nao faz nada e nao explica por que — foi assim que os 6
bau's do templo de Targuna chegaram: a pintura veio do cache do RubinOT e nao
trouxe o campo.

Convencao do nosso mapa (conferida nos 662 lockers que ja' tinham o campo):
**depot id = id do town**. Svargrond (town 16) usa 16, e por ai' vai.

    python tools/otbm_set_depotid.py --listar
    python tools/otbm_set_depotid.py --depot 34 \
        --pos 31940,31898,7 31940,31900,7 --aplicar

Grava `<mapa>.novo`; `--aplicar` troca de verdade (o original vira `.bak-depot`).
FECHE O MAPA NO EDITOR ANTES (o Remere's reescreve o arquivo inteiro ao salvar e
apaga o que foi injetado por fora).

O atributo entra logo apos o u16 do id do item, dentro das props do no OTBM_ITEM:
`0x0A` + u16 little-endian, com o escape 0xFD dos marcadores de no'.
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
OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 4, 5, 6, 14
ATTR_TILE_FLAGS, ATTR_ITEM, ATTR_DEPOT_ID = 3, 9, 10

LOCKERS = {3497, 3498, 3499, 3500}

MAPA = os.path.join(HERE, "..", "server", "data-otservbr-global", "world",
                    "otservbr.otbm")


def escapar(bs):
    out = bytearray()
    for x in bs:
        if x in (NODE_START, NODE_END, ESCAPE):
            out.append(ESCAPE)
        out.append(x)
    return bytes(out)


def pular_escapado(d, i, n):
    """Avanca n bytes LOGICOS a partir de i (que esta' no fluxo escapado)."""
    for _ in range(n):
        i += 2 if d[i] == ESCAPE else 1
    return i


def varrer(data, alvos=None):
    """Devolve [(pos, item_id, depot_id, offset_para_inserir)] de cada locker.

    `alvos` = set de (x, y, z) ou None para todos. `offset_para_inserir` e' o
    indice no arquivo logo apos o u16 do id do item.
    """
    r = Reader(data)
    achados = []

    def no(i, area=None, tile=None):
        nt = data[i]
        ps = i + 1
        pe = r.node_props_end(ps)
        props = r.unescape(ps, pe)
        j = pe
        meu = None

        if nt == OTBM_TILE_AREA:
            area = struct.unpack_from("<HHB", props, 0)
        elif nt in (OTBM_TILE, OTBM_HOUSETILE):
            k = 2 + (4 if nt == OTBM_HOUSETILE else 0)
            meu = (area[0] + props[0], area[1] + props[1], area[2])
            while k < len(props):                    # so' para andar nas props
                a = props[k]
                k += 1
                if a == ATTR_TILE_FLAGS:
                    k += 4
                elif a == ATTR_ITEM:
                    k += 2
                else:
                    break
        elif nt == OTBM_ITEM and tile is not None:
            iid = struct.unpack_from("<H", props, 0)[0]
            if iid in LOCKERS and (alvos is None or tile in alvos):
                depot = None
                k = 2
                while k < len(props):
                    a = props[k]
                    k += 1
                    if a == ATTR_DEPOT_ID and k + 2 <= len(props):
                        depot = struct.unpack_from("<H", props, k)[0]
                        k += 2
                    else:
                        break
                achados.append((tile, iid, depot, pular_escapado(data, ps, 2)))

        while j < len(data) and data[j] == NODE_START:
            j = no(j + 1, area, meu if meu else tile)
        return j + 1

    no(data.index(b"\xfe") + 1)
    return achados


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--pos", nargs="*", default=[],
                    help="x,y,z de cada locker a marcar")
    ap.add_argument("--depot", type=int, help="id do deposito (= id do town)")
    ap.add_argument("--listar", action="store_true",
                    help="so' mostra os lockers e o depot id de cada um")
    ap.add_argument("--aplicar", action="store_true")
    args = ap.parse_args()

    with open(args.map, "rb") as f:
        data = f.read()

    if args.listar:
        sem = 0
        for pos, iid, depot, _ in sorted(varrer(data)):
            if depot is None:
                sem += 1
            print(f"{pos}  item {iid}  depot {depot if depot is not None else '-- (Market nao abre)'}")
        print(f"\n{sem} locker(s) sem depot id")
        return

    if args.depot is None or not args.pos:
        ap.error("--depot e --pos sao obrigatorios (ou use --listar)")

    alvos = set()
    for p in args.pos:
        x, y, z = (int(v) for v in p.split(","))
        alvos.add((x, y, z))

    achados = varrer(data, alvos)
    vistos = {a[0] for a in achados}
    if vistos != alvos:
        faltam = alvos - vistos
        sys.exit(f"nao achei locker em: {sorted(faltam)}")

    novo = bytearray()
    anterior = 0
    for pos, iid, depot, off in sorted(achados, key=lambda a: a[3]):
        if depot is not None:
            print(f"{pos}: ja' tem depot {depot}, pulando")
            continue
        novo += data[anterior:off]
        novo += escapar(bytes([ATTR_DEPOT_ID]) + struct.pack("<H", args.depot))
        anterior = off
        print(f"{pos}: item {iid} -> depot {args.depot}")
    novo += data[anterior:]

    destino = args.map + ".novo"
    with open(destino, "wb") as f:
        f.write(novo)

    if args.aplicar:
        shutil.copy2(args.map, args.map + ".bak-depot")
        os.replace(destino, args.map)
        print(f"aplicado em {args.map} (backup em {args.map}.bak-depot)")
    else:
        print(f"gravado em {destino} (use --aplicar para trocar)")


if __name__ == "__main__":
    main()

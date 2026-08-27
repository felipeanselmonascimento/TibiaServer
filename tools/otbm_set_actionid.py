#!/usr/bin/env python3
"""Grava o OTBM_ATTR_ACTION_ID num item de um .otbm.

Por que existe: em Canary a porta de quest so' abre pelo action id. O
`data/scripts/actions/doors/quest_door.lua` exige
`item.actionid > 0 and player:getStorageValue(item.actionid) ~= -1`, e o
`data/scripts/movements/closing_door.lua` refaz a mesma checagem no stepIn da
porta ABERTA — sem o campo a porta responde "The door seems to be sealed
against unwanted intruders." para todo mundo, inclusive para quem ja' pegou a
missao. A pintura vinda do cache do RubinOT nao traz action id nenhum (mesma
familia do depot id ausente nos lockers — ver `otbm_set_depotid.py`).

    python tools/otbm_set_actionid.py --listar --pos 31961,31898,5
    python tools/otbm_set_actionid.py --aid 49165 --pos 31961,31898,5 \
        --id 7721 --aplicar

Grava `<mapa>.novo`; `--aplicar` troca de verdade (o original vira
`.bak-actionid`). FECHE O MAPA NO EDITOR ANTES (o Remere's reescreve o arquivo
inteiro ao salvar e apaga o que foi injetado por fora).

O atributo entra logo apos o u16 do id do item, dentro das props do no'
OTBM_ITEM: `0x04` + u16 little-endian, com o escape 0xFD dos marcadores de no'.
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
ATTR_TILE_FLAGS, ATTR_ITEM, ATTR_ACTION_ID = 3, 9, 4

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


def varrer(data, alvos, item_id=None):
    """[(pos, item_id, action_id, offset_para_inserir)] dos itens dos tiles alvo.

    `alvos` = set de (x, y, z). `offset_para_inserir` e' o indice no arquivo
    logo apos o u16 do id do item.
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
            meu = (area[0] + props[0], area[1] + props[1], area[2])
        elif nt == OTBM_ITEM and tile in alvos:
            iid = struct.unpack_from("<H", props, 0)[0]
            if item_id is None or iid == item_id:
                aid = None
                k = 2
                while k < len(props):
                    a = props[k]
                    k += 1
                    if a == ATTR_ACTION_ID and k + 2 <= len(props):
                        aid = struct.unpack_from("<H", props, k)[0]
                        k += 2
                    else:
                        break
                achados.append((tile, iid, aid, pular_escapado(data, ps, 2)))

        while j < len(data) and data[j] == NODE_START:
            j = no(j + 1, area, meu if meu else tile)
        return j + 1

    no(data.index(b"\xfe") + 1)
    return achados


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--pos", nargs="+", required=True, metavar="X,Y,Z")
    ap.add_argument("--id", type=int, help="so' o item com esse id no tile")
    ap.add_argument("--aid", type=int, help="action id a gravar")
    ap.add_argument("--listar", action="store_true",
                    help="so' mostra os itens dos tiles e o action id de cada um")
    ap.add_argument("--aplicar", action="store_true")
    args = ap.parse_args()

    with open(args.map, "rb") as f:
        data = f.read()

    alvos = set()
    for p in args.pos:
        x, y, z = (int(v) for v in p.split(","))
        alvos.add((x, y, z))

    achados = varrer(data, alvos, args.id)

    if args.listar:
        for pos, iid, aid, _ in sorted(achados):
            print(f"{pos}  item {iid}  action id {aid if aid is not None else '--'}")
        if not achados:
            print("nenhum item nos tiles pedidos")
        return

    if args.aid is None:
        ap.error("--aid e' obrigatorio (ou use --listar)")

    vistos = {a[0] for a in achados}
    if vistos != alvos:
        sys.exit(f"nao achei item em: {sorted(alvos - vistos)}")

    novo = bytearray()
    anterior = 0
    for pos, iid, aid, off in sorted(achados, key=lambda a: a[3]):
        if aid is not None:
            print(f"{pos}: item {iid} ja' tem action id {aid}, pulando")
            continue
        novo += data[anterior:off]
        novo += escapar(bytes([ATTR_ACTION_ID]) + struct.pack("<H", args.aid))
        anterior = off
        print(f"{pos}: item {iid} -> action id {args.aid}")
    novo += data[anterior:]

    destino = args.map + ".novo"
    with open(destino, "wb") as f:
        f.write(novo)

    if args.aplicar:
        shutil.copy2(args.map, args.map + ".bak-actionid")
        os.replace(destino, args.map)
        print(f"aplicado em {args.map} (backup em {args.map}.bak-actionid)")
    else:
        print(f"gravado em {destino} (use --aplicar para trocar)")


if __name__ == "__main__":
    main()

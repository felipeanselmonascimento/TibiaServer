#!/usr/bin/env python3
"""Gera o catalogo estatico de casas da aba Houses da Cyclopedia.

O house.lua do RubinOT le um catalogo client-side (g_things.getHouseList) com os
dados fixos de cada casa -- nome, aluguel, camas, sqm, guildhall -- indexado pelo
MESMO id que o servidor manda na lista do leilao (0xC7), que no Canary e' o
`clientid` do otservbr-house.xml. O servidor so' manda o estado do leilao; sem o
catalogo a lista renderia vazia (o onRecvHousesData descarta casa sem entrada).

Fontes:
  - server/data-otservbr-global/world/otservbr-house.xml  (dados das casas)
  - server/data-otservbr-global/world/otservbr.otbm       (nomes das towns, node 12)

Saida: client/data/rubinot_houses.lua com
  RubinotHouses     [clientid] = { nome, rent, beds, sqm, guildhall,
                                   x=, y=, z= (entry), town= }
                    (posicionais 1..5 = o que o house.lua le; o resto e' nosso,
                     usado pelo setupHouse do minimap)
  RubinotHouseTowns lista ordenada das cidades que tem casa (combobox da aba)

Rodar apos qualquer mudanca de casa no mapa/XML:
  python tools/gen_house_catalog.py
"""

import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOUSE_XML = ROOT / "server/data-otservbr-global/world/otservbr-house.xml"
OTBM = ROOT / "server/data-otservbr-global/world/otservbr.otbm"
OUT = ROOT / "client/data/rubinot_houses.lua"

NODE_START = 0xFE
NODE_END = 0xFF
ESCAPE = 0xFD

OTBM_TOWNS = 12
OTBM_TOWN = 13


def parse_towns(path):
    """Anda a arvore de nodes do OTBM e devolve {townId: nome}.

    So' interessa o node OTBM_TOWNS (12) e seus filhos OTBM_TOWN (13), cujas
    props sao u32 id, string (u16 len) nome, u16 x, u16 y, u8 z. Props usam
    0xFD como escape de 0xFD/0xFE/0xFF.
    """
    data = path.read_bytes()
    towns = {}

    i = 4  # 4 bytes de versao antes do primeiro node
    stack = []  # tipos dos nodes abertos
    props = bytearray()

    def flush(node_type, parent):
        if node_type != OTBM_TOWN or parent != OTBM_TOWNS:
            return
        town_id = int.from_bytes(props[0:4], "little")
        name_len = int.from_bytes(props[4:6], "little")
        towns[town_id] = props[6 : 6 + name_len].decode("latin-1")

    while i < len(data):
        b = data[i]
        if b == NODE_START:
            if stack:
                # props do pai terminam quando o primeiro filho abre
                flush(stack[-1], stack[-2] if len(stack) >= 2 else None)
            props = bytearray()
            i += 1
            stack.append(data[i])
        elif b == NODE_END:
            if stack:
                node_type = stack.pop()
                flush(node_type, stack[-1] if stack else None)
            props = bytearray()
        elif b == ESCAPE:
            i += 1
            props.append(data[i])
        else:
            props.append(b)
        i += 1

    return towns


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    towns = parse_towns(OTBM)
    print(f"{len(towns)} towns no OTBM")

    houses = {}
    town_names = set()
    for node in ET.parse(HOUSE_XML).getroot().iter("house"):
        client_id = int(node.get("clientid", "0"))
        if client_id == 0:
            print(f"AVISO: casa sem clientid: {node.get('name')}", file=sys.stderr)
            continue
        if client_id in houses:
            print(f"AVISO: clientid duplicado {client_id}: {node.get('name')}", file=sys.stderr)
            continue

        town_id = int(node.get("townid", "0"))
        town = towns.get(town_id)
        if town is None:
            print(f"AVISO: townid {town_id} nao esta no OTBM ({node.get('name')})", file=sys.stderr)
            town = "Unknown"
        town_names.add(town)

        houses[client_id] = {
            "name": node.get("name", ""),
            "rent": int(node.get("rent", "0")),
            "beds": max(0, int(node.get("beds", "0"))),
            "sqm": int(node.get("size", "0")),
            "guildhall": node.get("guildhall", "false").lower() == "true",
            "x": int(node.get("entryx", "0")),
            "y": int(node.get("entryy", "0")),
            "z": int(node.get("entryz", "0")),
            "town": town,
            "id": int(node.get("houseid", "0")),
        }

    print(f"{len(houses)} casas, cidades: {', '.join(sorted(town_names))}")

    lines = [
        "-- GERADO por tools/gen_house_catalog.py -- NAO EDITAR NA MAO.",
        "-- Catalogo estatico da aba Houses da Cyclopedia, indexado pelo clientid",
        "-- do otservbr-house.xml (o id que o servidor usa na lista do leilao).",
        "-- [1] nome  [2] aluguel  [3] camas  [4] sqm  [5] guildhall (posicionais",
        "-- do house.lua); x/y/z = entry (minimap), town = cidade, id = houseid.",
        "",
        "RubinotHouses = {",
    ]
    for client_id in sorted(houses):
        h = houses[client_id]
        lines.append(
            "\t[%d] = {%s, %d, %d, %d, %s, x = %d, y = %d, z = %d, town = %s, id = %d},"
            % (
                client_id,
                lua_str(h["name"]),
                h["rent"],
                h["beds"],
                h["sqm"],
                "true" if h["guildhall"] else "false",
                h["x"],
                h["y"],
                h["z"],
                lua_str(h["town"]),
                h["id"],
            )
        )
    lines.append("}")
    lines.append("")
    lines.append("RubinotHouseTowns = {")
    for town in sorted(town_names):
        lines.append("\t%s," % lua_str(town))
    lines.append("}")
    lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"escrito {OUT}")


if __name__ == "__main__":
    main()

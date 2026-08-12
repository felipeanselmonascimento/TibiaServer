#!/usr/bin/env python3
"""Gera a tabela de portas custom do RubinOT para o Canary abrir/fechar.

O Canary nao decide porta pelo appearances: `data/scripts/actions/doors/custom_door.lua`
registra uma Action para cada id que aparece em `CustomDoorTable` e faz
`item:transform(par)`. Como os itens custom entram com id NOSSO (54.267+), sem entrada
nessa tabela a porta simplesmente nao abre.

    python tools/rubinot_doors.py            # escreve data/libs/tables/doors_rubinot.lua

Como o par e descoberto: no dat deles a porta FECHADA tem `usable` + `unpass` e a ABERTA
e o **id seguinte**, com `usable` + `top` (atravessavel) — a mesma convencao do Tibia.
Sao 158 pares no dat; aqui saem so os que o mapa usa e que foram importados.

Depois de gerar: `docker restart otbr-server-1` (data/ e bind mount).
"""

import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                   # noqa: E402

MAPA = os.path.join(HERE, "rubinot_items", "map.json")
SAIDA = os.path.join(REPO, "server", "data", "libs", "tables", "doors_rubinot.lua")
LOADER = os.path.join(REPO, "server", "data", "libs", "tables", "load.lua")

USAVEL, UNPASS, TOP = 0xFE, 0x0C, 0x03


def pares(tab):
    """[(fechada, aberta)] pelo padrao do dat deles."""
    out = []
    for ident, it in tab.items():
        a = it["attrs"]
        if USAVEL in a and UNPASS in a and TOP not in a:
            viz = tab.get(ident + 1)
            if viz and USAVEL in viz["attrs"] and TOP in viz["attrs"]:
                out.append((ident, ident + 1))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--out", default=SAIDA)
    a = ap.parse_args()

    mapa = {int(k): v for k, v in json.load(open(a.map, encoding="utf-8")).items()}
    _, tab, _ = RD.load()
    todos = pares(tab)
    print(f"pares de porta no dat: {len(todos):,}")

    linhas, faltando = [], []
    for fechada, aberta in sorted(todos):
        if fechada not in mapa:
            continue
        if aberta not in mapa:
            faltando.append((fechada, aberta))
            continue
        linhas.append(f"\t{{ closedDoor = {mapa[fechada]}, openDoor = {mapa[aberta]} }},"
                      f"  -- RubinOT {fechada}/{aberta}")

    with open(a.out, "w", encoding="utf-8") as f:
        f.write("-- GERADO por tools/rubinot_doors.py — nao editar a mao.\n"
                "-- Portas custom do RubinOT importadas em tools/add_rubinot_items.py.\n"
                "-- O par sai do proprio dat deles: fechada tem `usable`+`unpass`, aberta\n"
                "-- e o id seguinte com `usable`+`top`.\n"
                "for _, porta in ipairs({\n"
                + "\n".join(linhas) + "\n"
                "}) do\n"
                "\ttable.insert(CustomDoorTable, porta)\n"
                "end\n")
    print(f"{len(linhas)} portas -> {a.out}")
    if faltando:
        print(f"  {len(faltando)} sem a aberta importada: {faltando[:6]}")
        print("  (rode o add_rubinot_items.py, que agora importa o par)")

    # garante que o loader carrega o arquivo
    nome = os.path.basename(a.out)
    with open(LOADER, encoding="utf-8") as f:
        loader = f.read()
    linha = f'dofile(CORE_DIRECTORY .. "/libs/tables/{nome}")'
    if linha not in loader:
        # tem de vir DEPOIS de doors.lua, que e quem cria CustomDoorTable
        with open(LOADER, "a", encoding="utf-8") as f:
            f.write("\n" + linha + "\n")
        print(f"loader atualizado: {LOADER}")


if __name__ == "__main__":
    main()

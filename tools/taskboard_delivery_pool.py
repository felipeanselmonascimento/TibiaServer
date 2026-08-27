#!/usr/bin/env python3
"""Gera o pool de Delivery Tasks do Task Board a partir do TibiaWiki.

A pagina Delivery_Task (api.php — WebFetch da 402, urllib/curl funcionam)
lista os ~486 itens oficiais com a faixa min/max pedida por task; as faixas
sao discretas (10-20, 25-50, 50-100, 100-200, 250-500) e explicam o "145"
visto no board do RubinOT (Necromantic Rust, 100-200). Nenhum dos creature
products classicos (wolf paw etc.) esta no pool oficial.

Escreve server/data/scripts/creaturescripts/custom/taskboard_delivery_pool.lua
com a global TASKBOARD_DELIVERY_POOL = { {name=..., min=..., max=...}, ... }.
O taskboard.lua resolve cada nome via ItemType() no primeiro uso e descarta o
que nao existir no items.xml (itens 15.30+ como os da Bashmu caem fora), entao
regerar apos update de itens e inofensivo. Uso:

    python tools/taskboard_delivery_pool.py
"""

import json
import re
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://tibia.fandom.com/api.php?action=parse&page=Delivery_Task&prop=wikitext&format=json"
OUT = Path(__file__).resolve().parent.parent / "server/data/scripts/creaturescripts/custom/taskboard_delivery_pool.lua"


def main():
    req = urllib.request.Request(API, headers={"User-Agent": "TibiaServer taskboard pool generator"})
    with urllib.request.urlopen(req) as resp:
        wikitext = json.load(resp)["parse"]["wikitext"]["*"]

    # linhas do tipo: | {{ilink|Nome}} || [[Nome]] || min || max || preco
    rows = re.findall(r"\{\{ilink\|([^}]+)\}\} \|\| \[\[[^\]]+\]\] \|\| (\d+) \|\| (\d+) \|\|", wikitext)
    if len(rows) < 400:
        raise SystemExit(f"so {len(rows)} itens extraidos — formato da pagina mudou?")

    seen = {}
    for name, mn, mx in rows:
        seen[name.strip()] = (int(mn), int(mx))

    lines = [
        "-- GERADO por tools/taskboard_delivery_pool.py — nao editar na mao.",
        "-- Pool oficial de Delivery Tasks (TibiaWiki, pagina Delivery Task):",
        "-- nome + faixa min/max pedida por task. O taskboard.lua resolve os",
        "-- nomes via ItemType() e ignora o que nao existir no items.xml.",
        "TASKBOARD_DELIVERY_POOL = {",
    ]
    for name in sorted(seen):
        mn, mx = seen[name]
        safe = name.replace('"', '\\"')
        lines.append(f'\t{{ name = "{safe}", min = {mn}, max = {mx} }},')
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(seen)} itens -> {OUT}")


if __name__ == "__main__":
    main()

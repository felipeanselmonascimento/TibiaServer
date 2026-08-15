#!/usr/bin/env python3
"""Gera as ofertas de casa que faltam vs a loja do RubinOT (Decorations/Furniture/Beds).

A lista-alvo veio do diff contra o pack de imagens da loja deles
(Imagens404/seekanddestroy): conjuntos oficiais que o catalogo do Canary nao
traz, os tapetes enrolados, shrines, pinturas/lampadas e os BUNDLES de mobilia.
Bundles usam o suporte NATIVO do processHouseRelatedPurchase a `itemtype` em
tabela (entrega todas as pecas de uma vez).

Para cada familia sonda as pecas possiveis no items.xml; oferta individual para
o que nao esta no catalogo e bundle quando >= 3 pecas resolvem. Egyptian/
Baroque/Natural/TortureChamber/Kina/Zaoan do pack deles nao existem nem no
items.xml nem no Rubinot.dat (icones orfaos) - fora.

PRECOS: padrao das ofertas equivalentes do Canary (placeholder ate prints).

    python tools/store/gen_house_offers.py
"""

import re
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
ITEMS_XML = REPO / "server" / "data" / "items" / "items.xml"
CATALOG = REPO / "server" / "data" / "modules" / "scripts" / "gamestore" / "catalog"

PRICE = {
    "chair": 50, "table": 80, "cabinet": 100, "cupboard": 100, "chest": 90,
    "trunk": 90, "lamp": 70, "tapestry": 90, "painting": 150, "carpet": 60,
    "bed": 250, "shrine": 150, "mailbox": 150, "dummy": 900, "statue": 150,
    "bookstand": 100, "shelf": 100, "rack": 90, "sofa": 90, "dresser": 100,
    "chandelier": 90, "default": 100,
}

# familia -> (nome de exibicao, prefixo no items.xml)
FAMILIES = {
    "Alchemistic": "alchemistic", "Artist": "artist", "Comfy": "comfy",
    "Dwarven Stone": "dwarven stone", "Ferocious": "ferocious",
    "Grandiose": "grandiose", "Heart": "heart", "Hrodmir": "hrodmiran",
    "Ice": "ice", "Kitchen": "kitchen", "Kraken": "kraken",
    "Magnificent": "magnificent", "Ornate": "ornate", "Rustic": "rustic",
    "Sculptor": "sculptor", "Skeletal": "skeletal", "Smithy": "smithy",
    "Vengothic": "vengothic", "Verdant": "verdant",
}
PIECE_WORDS = ["cabinet", "chair", "chest", "cupboard", "table", "trunk",
               "shelf", "bookstand", "sofa", "dresser", "weapons rack",
               "chandelier"]

# avulsos (nome exato no items.xml em minusculas -> nome de exibicao ou None = title())
SINGLES = [
    "carved table", "all-seeing tapestry", "chest of abundance",
    "anglerfish lamp", "curly hortensis lamp", "barrel and anchor lamp",
    "skull lamp", "vengothic lamp", "goddess statue",
    "painting of tibiasula", "arrival at thais",
    "imbuing shrine", "gilded imbuing shrine", "abandoned imbuing shrine",
    "reward shrine", "shiny reward shrine", "depot chest",
    "demon exercise dummy", "ferumbras exercise dummy", "monk exercise dummy",
    "mailbox", "ornate mailbox",
    "bone bed",
]

CARPETS = [
    "azure", "colourful", "crested", "crimson", "decorated", "diamond",
    "emerald", "flowery", "fur", "mystic", "night sky", "patterned",
    "shaggy", "star", "striped", "verdant", "wheat", "white fur",
    "yalaharian", "tournament", "sublime tournament",
]


def carregar_items():
    nomes = {}
    texto = ITEMS_XML.read_text(encoding="utf-8", errors="replace")
    # <item id="X" ...> e tambem <item fromid="X" toid="Y" ...> (usa o fromid)
    for m in re.finditer(r'<item (?:id|fromid)="(\d+)"[^>]*name="([^"]+)"', texto):
        nomes.setdefault(m.group(2).lower(), int(m.group(1)))
    return nomes


def catalogo_atual():
    ours = set()
    for f in CATALOG.glob("*.lua"):
        for m in re.finditer(r'name = "([^"]+)"', f.read_text(encoding="utf-8", errors="replace")):
            ours.add(m.group(1).lower())
    return ours


def preco(nome):
    for chave, valor in PRICE.items():
        if chave != "default" and chave in nome:
            return valor
    return PRICE["default"]


def bloco(nome_exibicao, itemtype, valor, extra=""):
    item = str(itemtype) if isinstance(itemtype, int) else "{ " + ", ".join(map(str, itemtype)) + " }"
    return (
        "\t\t{\n"
        f'\t\t\ticons = {{ "{nome_exibicao.replace(" ", "_")}.png" }},\n'
        f'\t\t\tname = "{nome_exibicao}",\n'
        f"\t\t\tprice = {valor},\n"
        f"\t\t\titemtype = {item},\n"
        "\t\t\tcount = 1,\n"
        f'\t\t\tdescription = "{{house}}\\n{{box}}\\n{{storeinbox}}{extra}\\n{{backtoinbox}}",\n'
        "\t\t\ttype = GameStore.OfferTypes.OFFER_TYPE_HOUSE,\n"
        "\t\t},\n"
    )


def main():
    nomes = carregar_items()
    ours = catalogo_atual()
    furniture, deco, beds, report = [], [], [], []

    # familias: pecas + bundle
    for exib, prefixo in sorted(FAMILIES.items()):
        pecas = {}
        for w in PIECE_WORDS:
            alvo = f"{prefixo} {w}"
            if alvo in nomes:
                pecas[w] = (alvo, nomes[alvo])
        if not pecas:
            report.append(f"familia sem pecas no items.xml: {exib}")
            continue

        for w, (alvo, i) in sorted(pecas.items()):
            titulo = f"{exib} {w.title()}"
            if titulo.lower() in ours:
                continue
            furniture.append(bloco(titulo, i, preco(alvo)))
            report.append(f"peca nova: {titulo} ({i})")

        bundle_nome = f"{exib} Furniture Bundle"
        if len(pecas) >= 3 and bundle_nome.lower() not in ours:
            ids = [i for _, i in pecas.values()]
            valor = round(sum(preco(a) for a, _ in pecas.values()) * 0.85 / 10) * 10
            furniture.append(bloco(bundle_nome, ids, valor, "\\n{info} contains the whole set"))
            report.append(f"bundle: {bundle_nome} ({len(ids)} pecas, {valor})")

    # avulsos
    for alvo in SINGLES:
        if alvo not in nomes:
            report.append(f"SEM ID: {alvo}")
            continue
        titulo = alvo.title().replace("Of", "of").replace("At", "at") \
            if alvo.startswith(("painting", "arrival")) else alvo.title()
        if alvo == "arrival at thais":
            titulo = "Arrival at Thais Painting"
        if titulo.lower() in ours or alvo in ours:
            continue
        destino = beds if alvo.endswith("bed") else deco
        destino.append(bloco(titulo, nomes[alvo], preco(alvo)))
        report.append(f"avulso: {titulo} ({nomes[alvo]})")

    # tapetes (versao enrolada; o nome de exibicao e o do tapete)
    for cor in CARPETS:
        alvo = f"rolled-up {cor} carpet"
        exib = f"{cor.title()} Carpet"
        if alvo not in nomes:
            report.append(f"SEM ID: {alvo}")
            continue
        if exib.lower() in ours:
            continue
        deco.append(bloco(exib, nomes[alvo], PRICE["carpet"]))
        report.append(f"tapete: {exib} ({nomes[alvo]})")

    base = Path(__file__).parent
    (base / "gen_furniture.lua.txt").write_text("".join(furniture), encoding="utf-8")
    (base / "gen_decorations.lua.txt").write_text("".join(deco), encoding="utf-8")
    (base / "gen_beds.lua.txt").write_text("".join(beds), encoding="utf-8")
    print(f"furniture: {len(furniture)} | decorations: {len(deco)} | beds: {len(beds)}")
    for r in report:
        print("  " + r)


if __name__ == "__main__":
    main()

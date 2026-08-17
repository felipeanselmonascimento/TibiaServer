#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera os spawns da Newhaven no otservbr-monster.xml.

Conjunto da ilha copiado 1:1 do crystalserver (github.com/zimbadev/crystalserver,
world-monster.xml) + fauna das masmorras de Bounac sob a ilha, tambem deles.
Roda de novo com --aplicar para reinserir (remove o bloco anterior pela tag de
comentario antes). Historico: uma versao anterior tinha acampamento Muglex no NW,
Corrupted Mines em z9/z12 e filler classico (Rat/Snake/...) posicionados por
leitura de terreno — ver git log deste arquivo se quiser resgatar.
"""

import argparse
import re
import shutil
from pathlib import Path

XML = Path(__file__).resolve().parent.parent / "server" / "data-otservbr-global" / "world" / "otservbr-monster.xml"
TAG_INI = "\t<!-- newhaven:inicio -->\n"
TAG_FIM = "\t<!-- newhaven:fim -->\n"

# Spawns da ilha IDENTICOS ao crystalserver (world-monster.xml deles, caixa da
# Newhaven, 2026-08-17) — decisao do Felipe. Todos os 18 pontos validados como
# tile andavel no nosso mapa pela ponte do RME (os dois ports batem, ate o z6).
# Observacoes: eles NAO spawnam Muglex Clan Chief (deve ser via quest), o
# The Corruptor fica na SUPERFICIE com st=60, e nao ha filler classico.
CRYSTAL_ISLAND = [
    ("Corrupted Ghost", 32595, 32427, 6),
    ("Corrupted Ghost", 32607, 32427, 7),
    ("Corrupted Ghost", 32623, 32433, 7),
    ("Corrupted Ghost", 32610, 32451, 7),
    ("Corrupted Skeleton", 32610, 32423, 7),
    ("Corrupted Skeleton", 32611, 32424, 7),
    ("Corrupted Skeleton", 32599, 32426, 7),
    ("Corrupted Skeleton", 32608, 32427, 7),
    ("Corrupted Skeleton", 32620, 32457, 7),
    ("Muglex Clan Assassin", 32625, 32450, 7),
    ("Muglex Clan Assassin", 32620, 32457, 7),
    ("Muglex Clan Footman", 32621, 32457, 7),
    ("Muglex Clan Footman", 32620, 32458, 7),
    ("Muglex Clan Footman", 32614, 32467, 7),
    ("Muglex Clan Footman", 32616, 32467, 7),
    ("Muglex Clan Footman", 32572, 32474, 7),
    ("Muglex Clan Footman", 32560, 32480, 7),
    ("Muglex Clan Footman", 32561, 32481, 7),
    ("The Corruptor", 32614, 32422, 7),
]

# Reforco no NW da ilha (pedido do Felipe 2026-08-17): a area das palicadas e a
# parte cinza da mina ficaram vazias no conjunto do crystal. Pontos ja validados
# como andaveis (colhidos pela ponte do RME na v1). Mesma fauna do update.
NW_EXTRA = [
    ("Muglex Clan Footman", 32543, 32410, 7),
    ("Muglex Clan Footman", 32530, 32414, 7),
    ("Muglex Clan Footman", 32561, 32416, 7),
    ("Muglex Clan Footman", 32526, 32420, 7),
    ("Muglex Clan Footman", 32548, 32424, 7),
    ("Muglex Clan Footman", 32516, 32430, 7),
    ("Muglex Clan Footman", 32538, 32438, 7),
    ("Muglex Clan Footman", 32551, 32440, 7),
    ("Muglex Clan Assassin", 32536, 32418, 7),
    ("Muglex Clan Assassin", 32524, 32426, 7),
    ("Muglex Clan Assassin", 32548, 32432, 7),
    ("Corrupted Skeleton", 32587, 32410, 7),
    ("Corrupted Skeleton", 32598, 32412, 7),
    ("Corrupted Skeleton", 32586, 32418, 7),
    ("Corrupted Skeleton", 32596, 32424, 7),
    ("Corrupted Ghost", 32581, 32416, 7),
    ("Corrupted Ghost", 32591, 32422, 7),
    ("Corrupted Ghost", 32602, 32426, 7),
]

# Fauna oficial das masmorras de Bounac sob a ilha, importada do spawn do
# crystalserver (github.com/zimbadev/crystalserver, world-monster.xml) em
# 2026-08-17 — o dataset do otservbr 3.6.1 nao tinha. Coordenadas exatas deles;
# 32624,32511,11 cai em tile bloqueado no nosso mapa, o radius=2 acomoda.
BOUNAC_EXTRA = [
    ("Bluebeak", 32584, 32511, 10), ("Bluebeak", 32585, 32516, 10),
    ("Bluebeak", 32591, 32510, 10), ("Bluebeak", 32587, 32511, 10),
    ("Bluebeak", 32592, 32511, 10), ("Bluebeak", 32586, 32514, 10),
    ("Bramble Wyrmling", 32539, 32519, 9), ("Bramble Wyrmling", 32538, 32520, 9),
    ("Bramble Wyrmling", 32526, 32516, 9), ("Bramble Wyrmling", 32524, 32516, 9),
    ("Bramble Wyrmling", 32538, 32521, 9), ("Bramble Wyrmling", 32528, 32517, 9),
    ("Bramble Wyrmling", 32542, 32514, 9), ("Bramble Wyrmling", 32541, 32521, 9),
    ("Bramble Wyrmling", 32525, 32518, 9), ("Bramble Wyrmling", 32539, 32516, 9),
    ("Bramble Wyrmling", 32529, 32519, 9),
    ("Crusader", 32581, 32521, 11), ("Crusader", 32622, 32513, 11),
    ("Crusader", 32589, 32514, 11), ("Crusader", 32579, 32511, 11),
    ("Crusader", 32567, 32520, 11), ("Crusader", 32581, 32519, 11),
    ("Crusader", 32599, 32516, 11), ("Crusader", 32581, 32507, 11),
    ("Hawk Hopper", 32528, 32518, 9), ("Hawk Hopper", 32526, 32521, 9),
    ("Hawk Hopper", 32521, 32516, 9),
    ("Headwalker", 32598, 32518, 11), ("Headwalker", 32620, 32513, 11),
    ("Headwalker", 32590, 32507, 11), ("Headwalker", 32620, 32520, 11),
    ("Headwalker", 32615, 32517, 11), ("Headwalker", 32600, 32518, 11),
    ("Headwalker", 32586, 32510, 11), ("Headwalker", 32595, 32513, 11),
    ("Headwalker", 32578, 32518, 11), ("Headwalker", 32618, 32512, 11),
    ("Headwalker", 32622, 32518, 11), ("Headwalker", 32624, 32511, 11),
    ("Lion Hydra", 32586, 32511, 10), ("Lion Hydra", 32611, 32519, 10),
    ("Lion Hydra", 32592, 32520, 10), ("Lion Hydra", 32589, 32509, 10),
]


def pts(s):
    return [tuple(int(v) for v in p.split(",")) for p in s.split(";") if p]


def blocos():
    # (lista de pontos, z, [(monstro, quantos)], spawntime)
    plano = [([(x, y)], z, [(nome, 1)], 60) for nome, x, y, z in CRYSTAL_ISLAND]
    plano.extend(([(x, y)], z, [(nome, 1)], 60) for nome, x, y, z in NW_EXTRA)
    plano.extend(([(x, y)], z, [(nome, 1)], 90) for nome, x, y, z in BOUNAC_EXTRA)
    linhas = [TAG_INI]
    total = 0
    for pontos_, z, monstros, st in plano:
        fila = [nome for nome, n in monstros for _ in range(n)]
        for (x, y), nome in zip(pontos_, fila):
            linhas.append(f'\t<monster centerx="{x}" centery="{y}" centerz="{z}" radius="2">\n')
            linhas.append(f'\t\t<monster name="{nome}" x="0" y="0" z="{z}" spawntime="{st}" />\n')
            linhas.append("\t</monster>\n")
            total += 1
        sobra = len(fila) - len(pontos_)
        if sobra > 0:
            print(f"AVISO: faltaram {sobra} pontos para {monstros} em z{z}")
    linhas.append(TAG_FIM)
    return "".join(linhas), total


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    corpo, total = blocos()
    txt = XML.read_text(encoding="utf-8")

    # remove insercao anterior, se houver
    padrao = re.escape(TAG_INI) + r".*?" + re.escape(TAG_FIM)
    txt, n = re.subn(padrao, "", txt, flags=re.S)
    if n:
        print(f"bloco anterior removido ({n})")

    novo = txt.replace("</monsters>", corpo + "</monsters>")
    if novo == txt:
        raise SystemExit("nao achei </monsters> no XML")

    print(f"{total} spawns novos da Newhaven")
    if a.aplicar:
        bak = XML.with_suffix(".xml.bak-newhaven")
        if not bak.exists():
            shutil.copy2(XML, bak)
            print(f"backup: {bak.name}")
        XML.write_text(novo, encoding="utf-8")
        print("XML atualizado")
    else:
        print("(dry-run; use --aplicar)")


if __name__ == "__main__":
    main()

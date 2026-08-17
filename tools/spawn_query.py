#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Consulta os spawns do otservbr-monster.xml (espelho dos spawns do Tibia oficial).

Responde "quais bichos nascem nesta área?" de três jeitos:

  # caixa de coordenadas (x1,y1,x2,y2), todos os andares
  python tools/spawn_query.py --area 32512,32407,32633,32521

  # raio em volta de um ponto (Chebyshev, como o jogo)
  python tools/spawn_query.py --near 32369,32241 --radius 120

  # cidade por nome (centros aproximados, raio padrão 150)
  python tools/spawn_query.py --city thais

  # inverso: onde nasce tal monstro (agrupa em clusters)
  python tools/spawn_query.py --monster "Crystal Spider"

Filtros extras: --z 7 ou --z 8,15 restringe andares; --npcs consulta o
otservbr-npc.xml (mesmo formato) em vez dos monstros; --detalhe lista os
pontos de spawn um a um em vez do resumo agregado.
"""

import argparse
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
MONSTER_XML = REPO / "server" / "data-otservbr-global" / "world" / "otservbr-monster.xml"
NPC_XML = REPO / "server" / "data-otservbr-global" / "world" / "otservbr-npc.xml"

# Centros APROXIMADOS (referência: templo/centro da cidade no Tibia real).
# Consulta por cidade usa --radius (padrão 150) em volta destes pontos.
CITIES = {
    "thais": (32369, 32241),
    "carlin": (32360, 31782),
    "venore": (32955, 32076),
    "kazordoon": (32629, 31925),
    "abdendriel": (32732, 31634),
    "edron": (33217, 31814),
    "darashia": (33213, 32454),
    "ankrahmun": (33194, 32853),
    "porthope": (32623, 32753),
    "libertybay": (32317, 32826),
    "svargrond": (32212, 31150),
    "yalahar": (32787, 31276),
    "farmine": (33023, 31521),
    "rathleton": (33594, 31899),
    "roshamuul": (33513, 32363),
    "issavi": (33921, 31477),
    "krailos": (33655, 31752),
    "graybeach": (33447, 31323),
    "marapur": (33842, 32853),
    # ilha do projeto (caixa da Newhaven vira --area, mas o centro ajuda no --city)
    "newhaven": (32572, 32464),
}


def parse_spawns(path):
    """Gera (nome, x, y, z, spawntime) com posições absolutas."""
    root = ET.parse(path).getroot()
    for center in root:
        cx = int(center.get("centerx", 0))
        cy = int(center.get("centery", 0))
        cz = int(center.get("centerz", 0))
        for mon in center:
            name = mon.get("name")
            if not name:
                continue
            yield (
                name,
                cx + int(mon.get("x", 0)),
                cy + int(mon.get("y", 0)),
                cz,
                int(mon.get("spawntime", 0)),
            )


def norm(s):
    return "".join(ch for ch in s.lower() if ch.isalnum())


def parse_z(arg):
    if not arg:
        return None
    parts = [int(p) for p in arg.split(",")]
    return (parts[0], parts[0]) if len(parts) == 1 else (min(parts), max(parts))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    modo = ap.add_mutually_exclusive_group(required=True)
    modo.add_argument("--area", help="x1,y1,x2,y2 (caixa inclusiva)")
    modo.add_argument("--near", help="x,y — usar com --radius")
    modo.add_argument("--city", help="nome da cidade (ver lista no script)")
    modo.add_argument("--monster", help="inverso: onde nasce este monstro")
    ap.add_argument("--radius", type=int, default=150, help="raio p/ --near/--city (padrão 150)")
    ap.add_argument("--z", help="andar ou faixa: 7 ou 8,15 (padrão: todos)")
    ap.add_argument("--npcs", action="store_true", help="consulta o XML de NPCs")
    ap.add_argument("--detalhe", action="store_true", help="lista cada ponto de spawn")
    args = ap.parse_args()

    xml_path = NPC_XML if args.npcs else MONSTER_XML
    if not xml_path.exists():
        sys.exit(f"não achei {xml_path}")

    zrange = parse_z(args.z)

    box = None
    if args.area:
        x1, y1, x2, y2 = (int(v) for v in args.area.split(","))
        box = (min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2))
    elif args.near or args.city:
        if args.city:
            key = norm(args.city)
            if key not in CITIES:
                sys.exit(f"cidade desconhecida: {args.city}\nopções: {', '.join(sorted(CITIES))}")
            cx, cy = CITIES[key]
        else:
            cx, cy = (int(v) for v in args.near.split(",")[:2])
        r = args.radius
        box = (cx - r, cy - r, cx + r, cy + r)

    hits = []
    alvo = norm(args.monster) if args.monster else None
    for name, x, y, z, st in parse_spawns(xml_path):
        if zrange and not (zrange[0] <= z <= zrange[1]):
            continue
        if box and not (box[0] <= x <= box[2] and box[1] <= y <= box[3]):
            continue
        if alvo and norm(name) != alvo:
            continue
        hits.append((name, x, y, z, st))

    if not hits:
        print("nenhum spawn encontrado nesse recorte.")
        return

    if args.monster:
        # agrupa em clusters por célula de 128 sqm para dar noção de "regiões"
        cells = defaultdict(list)
        for name, x, y, z, st in hits:
            cells[(x // 128, y // 128, z)].append((x, y))
        print(f"{hits[0][0]}: {len(hits)} spawns em {len(cells)} regiões (células de 128 sqm)\n")
        linhas = []
        for (cxc, cyc, z), pts in cells.items():
            mx = sum(p[0] for p in pts) // len(pts)
            my = sum(p[1] for p in pts) // len(pts)
            linhas.append((len(pts), mx, my, z))
        for n, mx, my, z in sorted(linhas, reverse=True):
            print(f"  {n:4d}x  perto de {mx},{my},{z}")
        return

    contagem = Counter(h[0] for h in hits)
    andares = Counter(h[3] for h in hits)
    print(f"{len(hits)} spawns, {len(contagem)} espécies  |  caixa {box}  "
          f"|  andares: {', '.join(f'z{z}:{n}' for z, n in sorted(andares.items()))}\n")
    for name, n in contagem.most_common():
        print(f"  {n:4d}x  {name}")

    if args.detalhe:
        print()
        for name, x, y, z, st in sorted(hits, key=lambda h: (h[3], h[0])):
            print(f"  {name:30s} {x},{y},{z}  (respawn {st}s)")


if __name__ == "__main__":
    main()

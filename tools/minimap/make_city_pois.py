#!/usr/bin/env python3
"""Gera o cities_data.lua do Map View: nome de cada cidade + marcas de guia.

Decisao do Felipe (2026-08-27, terceira iteracao do visual): no mapa ficam SO
o NOME da cidade e AS MARCAS QUE OS NPCs GUIAS DAO ("would you like me to mark
the depot, bank and shops on your map?") — ja aplicadas de fabrica, sem
precisar pedir ao NPC. Nada de balao por NPC/casa/passage (a leva anterior,
25 mil marcadores, foi descartada por poluir).

De onde saem as marcas:

  guias reais    -> as tabelas configMarks/marks dos npc/*.lua do datapack
                    (guide_elena, dallheim, zalamon...): posicao, markId
                    (enum MAPMARK_*, 0..19 = os mesmos flags do client) e
                    descricao. Sao ~12 cidades com guia.
  sintetizadas   -> cidade SEM guia (Thais, Targuna, Newhaven...) ganha
                    Temple/Depot/Bank no mesmo padrao: templo = town do otbm
                    (MAPMARK_TEMPLE), depot = cluster de lockers no mapa
                    (MAPMARK_LOCK, como a guia de Venore usa), bank = NPC com
                    parseBank (MAPMARK_DOLLAR).

Saida: client/modules/game_minimap/cities_data.lua (versionado). Rodar de novo
quando mapa/NPCs mudarem.

    python tools/minimap/make_city_pois.py
"""
import os
import re
import struct
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAPA = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr.otbm")
NPC_XML = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr-npc.xml")
NPC_DIR = os.path.join(ROOT, "server", "data-otservbr-global", "npc")
SAIDA = os.path.join(ROOT, "client", "modules", "game_minimap", "cities_data.lua")

# ids de item (= ids de appearance no Canary; o client usa os mesmos)
LOCKERS = {2449, 2450, 2451, 2452, 3497, 3498, 3499, 3500}

RAIO_CLUSTER = 8        # tiles (chebyshev) para juntar lockers do mesmo predio
MIN_LOCKERS = 3         # cluster menor que isso nao e depot
RAIO_CIDADE = 250       # depot/bank mais longe que isso de toda cidade cai fora
RAIO_DEDUP = 10         # marca sintetica colada numa de guia nao entra

TOWNS_IGNORADAS = {"Dawnport Tutorial", "Island of Destiny"}

# enum MapMark_t do server (lua_definitions.hpp) — markId = indice do flag
MAPMARK = {
    "MAPMARK_TICK": 0, "MAPMARK_QUESTION": 1, "MAPMARK_EXCLAMATION": 2,
    "MAPMARK_STAR": 3, "MAPMARK_CROSS": 4, "MAPMARK_TEMPLE": 5,
    "MAPMARK_KISS": 6, "MAPMARK_SHOVEL": 7, "MAPMARK_SWORD": 8,
    "MAPMARK_FLAG": 9, "MAPMARK_LOCK": 10, "MAPMARK_BAG": 11,
    "MAPMARK_SKULL": 12, "MAPMARK_DOLLAR": 13, "MAPMARK_REDNORTH": 14,
    "MAPMARK_REDSOUTH": 15, "MAPMARK_REDEAST": 16, "MAPMARK_REDWEST": 17,
    "MAPMARK_GREENNORTH": 18, "MAPMARK_GREENSOUTH": 19,
}

# --- parser OTBM (mesmo walker do make_hd_tiles.py, so que colhendo ids alvo) ---
NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 4, 5, 6, 14
OTBM_ATTR_TILE_FLAGS, OTBM_ATTR_ITEM = 3, 9


def unescape(chunk):
    if b"\xfd" not in chunk:
        return chunk
    return chunk.replace(b"\xfd\xfe", b"\xfe").replace(b"\xfd\xff", b"\xff") \
                .replace(b"\xfd\xfd", b"\xfd")


def tile_inline_ids(buf):
    ids = []
    i = 0
    while i < len(buf):
        attr = buf[i]
        i += 1
        if attr == OTBM_ATTR_TILE_FLAGS:
            i += 4
        elif attr == OTBM_ATTR_ITEM:
            if i + 2 > len(buf):
                break
            ids.append(struct.unpack_from("<H", buf, i)[0])
            i += 2
        else:
            break
    return ids


def achar_itens(map_path, alvo):
    """Posicoes {id_alvo: set((x,y,z))} de todos os itens `alvo` no mapa."""
    data = open(map_path, "rb").read()
    achados = defaultdict(set)
    depth = 0
    area = None
    tilepos = None
    pending = None
    skip_until = -1
    for m in re.finditer(rb"[\xfd\xfe\xff]", data):
        p = m.start()
        if p <= skip_until:
            continue
        b = data[p]
        if b == ESCAPE:
            skip_until = p + 1
            continue
        if pending is not None:
            ptype, pstart = pending
            props = unescape(data[pstart:p])
            pending = None
            if ptype == OTBM_TILE_AREA:
                area = struct.unpack_from("<HHB", props, 0) if len(props) >= 5 else None
            elif ptype in (OTBM_TILE, OTBM_HOUSETILE) and area is not None:
                off = 2 + (4 if ptype == OTBM_HOUSETILE else 0)
                tilepos = None
                if len(props) >= 2:
                    tilepos = (area[0] + props[0], area[1] + props[1], area[2])
                    for iid in tile_inline_ids(props[off:]):
                        if iid in alvo:
                            achados[iid].add(tilepos)
            elif ptype == OTBM_ITEM and tilepos is not None and depth == 5:
                if len(props) >= 2:
                    iid = struct.unpack_from("<H", props, 0)[0]
                    if iid in alvo:
                        achados[iid].add(tilepos)
        if b == NODE_START:
            depth += 1
            ntype = data[p + 1]
            if ((depth == 3 and ntype == OTBM_TILE_AREA)
                    or (depth == 4 and ntype in (OTBM_TILE, OTBM_HOUSETILE))
                    or (depth == 5 and ntype == OTBM_ITEM)):
                pending = (ntype, p + 2)
            skip_until = p + 1
        elif b == NODE_END:
            depth -= 1
            if depth < 4:
                tilepos = None
            if depth < 3:
                area = None
    return achados


def clusterizar(posicoes, raio):
    """Floodfill por vizinhanca (chebyshev <= raio, mesmo z); janela no set = O(n*raio^2)."""
    restantes = set(posicoes)
    clusters = []
    while restantes:
        seed = restantes.pop()
        grupo = [seed]
        fila = [seed]
        while fila:
            cx, cy, cz = fila.pop()
            for dx in range(-raio, raio + 1):
                for dy in range(-raio, raio + 1):
                    p = (cx + dx, cy + dy, cz)
                    if p in restantes:
                        restantes.remove(p)
                        grupo.append(p)
                        fila.append(p)
        clusters.append(grupo)
    return clusters


def centro(grupo):
    xs = [p[0] for p in grupo]
    ys = [p[1] for p in grupo]
    zs = [p[2] for p in grupo]
    return (round(sum(xs) / len(xs)), round(sum(ys) / len(ys)),
            max(set(zs), key=zs.count))


def cidade_mais_proxima(towns, x, y):
    melhor, dist = None, None
    for t in towns:
        d = max(abs(t["x"] - x), abs(t["y"] - y))
        if dist is None or d < dist:
            melhor, dist = t, d
    return melhor if dist is not None and dist <= RAIO_CIDADE else None


def esc(s):
    return s.replace("\\", "\\\\").replace("'", "\\'")


def marcas_dos_guias():
    """(x, y, z, markId, descricao) de toda tabela de marks dos npc/*.lua."""
    padrao = re.compile(
        r"position\s*=\s*Position\((\d+),\s*(\d+),\s*(\d+)\)\s*,\s*"
        r"(?:markId|type)\s*=\s*(MAPMARK_[A-Z]+)\s*,\s*"
        r'description\s*=\s*"([^"]*)"')
    marcas = []
    for f in sorted(os.listdir(NPC_DIR)):
        if not f.endswith(".lua"):
            continue
        src = open(os.path.join(NPC_DIR, f), encoding="utf-8", errors="replace").read()
        for m in padrao.finditer(src):
            x, y, z, mk, desc = m.groups()
            if mk in MAPMARK:
                marcas.append((int(x), int(y), int(z), MAPMARK[mk], desc))
    return marcas


def bankers():
    """Posicao dos NPCs com parseBank (spawn do otservbr-npc.xml; z = centerz)."""
    nomes = set()
    for f in os.listdir(NPC_DIR):
        if not f.endswith(".lua"):
            continue
        src = open(os.path.join(NPC_DIR, f), encoding="utf-8", errors="replace").read()
        if "parseBank(" in src:
            m = re.search(r'internalNpcName\s*=\s*"([^"]+)"', src)
            if m:
                nomes.add(m.group(1))
    pos = []
    for grupo in ET.parse(NPC_XML).getroot():
        cx = int(grupo.get("centerx")); cy = int(grupo.get("centery")); cz = int(grupo.get("centerz"))
        for npc in grupo:
            if npc.get("name") in nomes:
                pos.append((cx + int(npc.get("x")), cy + int(npc.get("y")), cz))
    return pos


def main():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "otbm_add_town", os.path.join(ROOT, "tools", "otbm_add_town.py"))
    oat = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(oat)

    data = open(MAPA, "rb").read()
    towns = [{"id": i, "name": n, "x": x, "y": y, "z": z}
             for (i, n, x, y, z) in oat.ler_towns(data)
             if n not in TOWNS_IGNORADAS]
    print(f"{len(towns)} cidades")

    marcas = marcas_dos_guias()
    print(f"{len(marcas)} marcas de guia nos NPCs")

    # cidade que ja tem marca de guia por perto nao ganha sintetica nenhuma
    com_guia = set()
    for x, y, z, mk, d in marcas:
        t = cidade_mais_proxima(towns, x, y)
        if t:
            com_guia.add(t["name"])
    print(f"cidades com guia: {sorted(com_guia)}")

    print("varrendo o mapa por lockers (depots)...")
    achados = achar_itens(MAPA, LOCKERS)
    lockers = set().union(*(achados.get(i, set()) for i in LOCKERS))

    sinteticas = []

    def perto_de_marca(x, y, lista):
        return any(max(abs(mx - x), abs(my - y)) <= RAIO_DEDUP for mx, my, *_ in lista)

    # templo de toda cidade sem guia
    for t in towns:
        if t["name"] not in com_guia:
            sinteticas.append((t["x"], t["y"], t["z"], MAPMARK["MAPMARK_TEMPLE"], "Temple"))

    # depots: clusters de locker mesclados na vertical (1 marca por predio)
    candidatos = [centro(g) for g in clusterizar(lockers, RAIO_CLUSTER)
                  if len(g) >= MIN_LOCKERS]
    for t in towns:
        if t["name"] in com_guia:
            continue
        meus = [c for c in candidatos if cidade_mais_proxima(towns, c[0], c[1]) is t]
        while meus:
            x0, y0, _ = meus[0]
            pilha = [c for c in meus
                     if abs(c[0] - x0) <= RAIO_CLUSTER and abs(c[1] - y0) <= RAIO_CLUSTER]
            meus = [c for c in meus if c not in pilha]
            x, y, z = min(pilha, key=lambda c: abs(c[2] - t["z"]))
            sinteticas.append((x, y, z, MAPMARK["MAPMARK_LOCK"], "Depot"))

    # bancos (1 por predio; banker duplo no mesmo balcao vira uma marca so)
    bpos = bankers()
    for grupo in clusterizar(set(bpos), RAIO_CLUSTER):
        x, y, z = centro(grupo)
        t = cidade_mais_proxima(towns, x, y)
        if t and t["name"] not in com_guia:
            sinteticas.append((x, y, z, MAPMARK["MAPMARK_DOLLAR"], "Bank"))

    todas = list(marcas)
    for x, y, z, mk, d in sinteticas:
        if not perto_de_marca(x, y, marcas):
            todas.append((x, y, z, mk, d))
    print(f"{len(sinteticas)} sinteticas -> {len(todas)} marcas no total")

    linhas = ["-- GERADO por tools/minimap/make_city_pois.py — nao editar a mao.",
              "-- Fonte: towns do otservbr.otbm + tabelas de marks dos NPCs guias",
              "-- (cidade sem guia ganha Temple/Depot/Bank sinteticos no mesmo padrao).",
              "MapCitiesData = {",
              "\tcities = {"]
    for t in sorted(towns, key=lambda t: t["name"]):
        linhas.append(f"\t\t{{ name = '{esc(t['name'])}', x = {t['x']}, y = {t['y']}, z = {t['z']} }},")
    linhas.append("\t},")
    linhas.append("\tmarks = {")
    for x, y, z, mk, d in sorted(todas):
        linhas.append(f"\t\t{{ x = {x}, y = {y}, z = {z}, id = {mk}, d = '{esc(d)}' }},")
    linhas.append("\t},")
    linhas.append("}")
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(linhas) + "\n")
    print(f"{SAIDA}: {len(towns)} cidades, {len(todas)} marcas")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Gera o cities_data.lua do Map View: nome de cada cidade + POIs de servico.

A ideia (pedido do Felipe, 2026-08-27): o Map View mostra o NOME da cidade e os
icones dos servicos que ela oferece, cada icone NO LUGAR REAL do servico, usando
sprites de item do proprio jogo (UIItem no client — nenhuma arte nova).

De onde sai cada coisa (nada e chutado, tudo vem do datapack):

  cidade/templo  -> no OTBM_TOWNS do otservbr.otbm (id, nome, posicao do templo)
  depot          -> lockers (2449-2452, 3497-3500) no mapa, clusterizados
  mailbox        -> 3501/3508/23399/23400 no mapa (descartada a que esta colada
                    no depot: e o mesmo predio, um icone basta)
  barco/travel   -> NPCs cujo .lua usa StdModule.travel (barco, carpet, trem…),
                    posicao do otservbr-npc.xml
  banco          -> NPCs cujo .lua chama parseBank, mesma fonte de posicao

Cluster e por floodfill de vizinhanca (chebyshev <= RAIO_CLUSTER, mesmo z) e o
POI e atribuido a cidade mais proxima em 2D (ate RAIO_CIDADE tiles) — POI sem
cidade por perto (posto avancado no meio do nada) fica de fora de proposito.

Saida: client/modules/game_minimap/cities_data.lua (versionado). Rodar de novo
sempre que o mapa/NPCs mudarem (ex.: quando Salgadora ganhar NPCs, os POIs dela
entram sozinhos).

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
MAILBOXES = {3501, 3508, 23399, 23400}

RAIO_CLUSTER = 8        # tiles (chebyshev) para juntar itens no mesmo predio
RAIO_CLUSTER_NPC = 15   # NPCs do mesmo barco/posto ficam mais espalhados
MIN_LOCKERS = 3         # cluster de locker menor que isso nao e depot
RAIO_CIDADE = 250       # POI mais longe que isso de toda cidade e descartado
RAIO_MAILBOX_DEPOT = 6  # mailbox colada no depot nao ganha icone proprio
MAX_MAILBOX = 2         # por cidade

# towns que nao sao cidade de jogador
TOWNS_IGNORADAS = {"Dawnport Tutorial", "Island of Destiny"}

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
    """Floodfill por vizinhanca (chebyshev <= raio, mesmo z) -> lista de clusters."""
    restantes = set(posicoes)
    clusters = []
    while restantes:
        seed = restantes.pop()
        grupo = [seed]
        fila = [seed]
        while fila:
            cx, cy, cz = fila.pop()
            perto = [p for p in restantes
                     if p[2] == cz and abs(p[0] - cx) <= raio and abs(p[1] - cy) <= raio]
            for p in perto:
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
    return (melhor, dist) if dist is not None and dist <= RAIO_CIDADE else (None, None)


def ler_npcs_por_tipo():
    """{'travel': {nomes}, 'bank': {nomes}} varrendo os .lua dos NPCs."""
    tipos = {"travel": set(), "bank": set()}
    for f in os.listdir(NPC_DIR):
        if not f.endswith(".lua"):
            continue
        try:
            src = open(os.path.join(NPC_DIR, f), encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        m = re.search(r'internalNpcName\s*=\s*"([^"]+)"', src)
        if not m:
            continue
        nome = m.group(1)
        if "StdModule.travel" in src:
            tipos["travel"].add(nome)
        if "parseBank(" in src:
            tipos["bank"].add(nome)
    return tipos


def posicoes_dos_npcs():
    """{nome: [(x,y,z)]} do otservbr-npc.xml.

    x/y sao offsets do center; o z do npc e IGNORADO pelo Canary (spawn_npc.cpp
    usa centerPos.z) — somar os dois dobrava o andar dos NPCs de Targuna/Newhaven."""
    tree = ET.parse(NPC_XML)
    out = defaultdict(list)
    for grupo in tree.getroot():
        cx = int(grupo.get("centerx")); cy = int(grupo.get("centery")); cz = int(grupo.get("centerz"))
        for npc in grupo:
            out[npc.get("name")].append((cx + int(npc.get("x")), cy + int(npc.get("y")), cz))
    return out


def main():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "otbm_add_town", os.path.join(ROOT, "tools", "otbm_add_town.py"))
    oat = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(oat)

    data = open(MAPA, "rb").read()
    towns = [{"id": i, "name": n, "x": x, "y": y, "z": z, "pois": []}
             for (i, n, x, y, z) in oat.ler_towns(data)
             if n not in TOWNS_IGNORADAS]
    print(f"{len(towns)} cidades")

    # templo = a propria posicao da town
    for t in towns:
        t["pois"].append(("temple", t["x"], t["y"], t["z"]))

    print("varrendo o mapa por lockers/mailboxes...")
    achados = achar_itens(MAPA, LOCKERS | MAILBOXES)
    lockers = set().union(*(achados.get(i, set()) for i in LOCKERS))
    mailboxes = set().union(*(achados.get(i, set()) for i in MAILBOXES))
    print(f"  {len(lockers)} lockers, {len(mailboxes)} mailboxes no mapa")

    # depot com varios andares gera um cluster por z (o de Thais tem 7) — mesclar
    # verticalmente pelo footprint 2D e ficar com UM icone, no andar mais perto
    # do andar da cidade (o da entrada)
    depots_por_cidade = defaultdict(list)
    candidatos = []
    for grupo in clusterizar(lockers, RAIO_CLUSTER):
        if len(grupo) >= MIN_LOCKERS:
            candidatos.append(centro(grupo))
    for t in towns:
        meus = [c for c in candidatos
                if cidade_mais_proxima(towns, c[0], c[1])[0] is t]
        while meus:
            x0, y0, _ = meus[0]
            pilha = [c for c in meus
                     if abs(c[0] - x0) <= RAIO_CLUSTER and abs(c[1] - y0) <= RAIO_CLUSTER]
            meus = [c for c in meus if c not in pilha]
            x, y, z = min(pilha, key=lambda c: abs(c[2] - t["z"]))
            t["pois"].append(("depot", x, y, z))
            depots_por_cidade[t["name"]].append((x, y, z))

    mail_por_cidade = defaultdict(list)
    for grupo in clusterizar(mailboxes, RAIO_CLUSTER):
        x, y, z = centro(grupo)
        t, dist = cidade_mais_proxima(towns, x, y)
        if not t:
            continue
        if any(max(abs(dx - x), abs(dy - y)) <= RAIO_MAILBOX_DEPOT
               for (dx, dy, _) in depots_por_cidade[t["name"]]):
            continue                        # mailbox do predio do depot
        mail_por_cidade[t["name"]].append((dist, x, y, z))
    for t in towns:
        for _, x, y, z in sorted(mail_por_cidade[t["name"]])[:MAX_MAILBOX]:
            t["pois"].append(("mailbox", x, y, z))

    print("varrendo NPCs...")
    tipos = ler_npcs_por_tipo()
    spawns = posicoes_dos_npcs()
    print(f"  {len(tipos['travel'])} NPCs de travel, {len(tipos['bank'])} bankers")

    for tipo, chave, raio in (("boat", "travel", RAIO_CLUSTER_NPC),
                              ("bank", "bank", RAIO_CLUSTER)):
        pontos = {}
        for nome in tipos[chave]:
            for pos in spawns.get(nome, []):
                pontos[pos] = nome
        for grupo in clusterizar(set(pontos), raio):
            x, y, z = centro(grupo)
            t, _ = cidade_mais_proxima(towns, x, y)
            if t:
                nomes = sorted({pontos[p] for p in grupo})
                t["pois"].append((tipo, x, y, z, ", ".join(nomes)))

    # escrever o lua
    linhas = ["-- GERADO por tools/minimap/make_city_pois.py — nao editar a mao.",
              "-- Fonte: otservbr.otbm (towns + itens) e NPCs do datapack.",
              "MapCitiesData = {"]
    total = 0
    for t in sorted(towns, key=lambda t: t["name"]):
        nome = t["name"].replace("\\", "\\\\").replace("'", "\\'")
        linhas.append(f"\t{{ name = '{nome}', x = {t['x']}, y = {t['y']}, z = {t['z']}, pois = {{")
        for poi in t["pois"]:
            total += 1
            if len(poi) == 5:
                tt, x, y, z, extra = poi
                extra = extra.replace("\\", "\\\\").replace("'", "\\'")
                linhas.append(f"\t\t{{ t = '{tt}', x = {x}, y = {y}, z = {z}, npc = '{extra}' }},")
            else:
                tt, x, y, z = poi
                linhas.append(f"\t\t{{ t = '{tt}', x = {x}, y = {y}, z = {z} }},")
        linhas.append("\t} },")
    linhas.append("}")
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(linhas) + "\n")
    print(f"{SAIDA}: {len(towns)} cidades, {total} POIs")


if __name__ == "__main__":
    main()

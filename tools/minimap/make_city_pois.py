#!/usr/bin/env python3
"""Gera o cities_data.lua do Map View: nomes de cidade + marcadores estilo Global.

A ideia (pedido do Felipe, 2026-08-27; visual refeito no mesmo dia): o Map View
mostra o NOME da cidade e o mapa "todo marcado" como no cliente oficial da
CipSoft — que usa exatamente 3 marcadores no mundo (conferido no QML compilado
do client.exe, unidade 0x151d330): o balao branco `icon-map-npc` em CADA NPC
(tooltip = nome), o pingo `icon-map-house` em cada casa e a arte de passage.
A arte foi copiada do acervo extraido (Tibia-Global-UI) para
client/data/images/game/minimap/. Templo/depot/mailbox — que o oficial nao
distingue — usam o check `icon-map-pointofinterest` com tooltip.

De onde sai cada coisa (nada e chutado, tudo vem do datapack):

  cidade/templo  -> no OTBM_TOWNS do otservbr.otbm (id, nome, posicao do templo)
  depot          -> lockers (2449-2452, 3497-3500) no mapa, clusterizados e
                    mesclados na vertical (o depot de Thais tem 7 andares)
  mailbox        -> 3501/3508/23399/23400 no mapa (descartada a colada no depot)
  NPCs           -> TODOS os spawns do otservbr-npc.xml (x/y = center+offset;
                    o z do npc e IGNORADO pelo Canary — spawn_npc.cpp usa
                    centerPos.z; somar dobrava o andar)
  casas          -> otservbr-house.xml (name + entryx/y/z)

Saida: client/modules/game_minimap/cities_data.lua (versionado). Rodar de novo
sempre que mapa/NPCs/casas mudarem (ex.: quando Salgadora ganhar NPCs, os
marcadores dela entram sozinhos).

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
HOUSE_XML = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr-house.xml")
ITEMS_XML = os.path.join(ROOT, "server", "data", "items", "items.xml")
GLOBAL_LUA = os.path.join(ROOT, "server", "data", "global.lua")
SAIDA = os.path.join(ROOT, "client", "modules", "game_minimap", "cities_data.lua")

# ids de item (= ids de appearance no Canary; o client usa os mesmos)
LOCKERS = {2449, 2450, 2451, 2452, 3497, 3498, 3499, 3500}
MAILBOXES = {3501, 3508, 23399, 23400}

RAIO_CLUSTER = 8        # tiles (chebyshev) para juntar itens no mesmo predio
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
    """Floodfill por vizinhanca (chebyshev <= raio, mesmo z) -> lista de clusters.

    Consulta de vizinho por varredura da janela (2*raio+1)^2 no set — O(n*raio^2)
    em vez do O(n^2) da versao antiga, que travava nos ~30 mil tiles de passage."""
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
    return (melhor, dist) if dist is not None and dist <= RAIO_CIDADE else (None, None)


def esc(s):
    return s.replace("\\", "\\\\").replace("'", "\\'")


def ids_de_passage():
    """Ids de item que mudam de andar — o que o oficial marca como 'passage'.

    Tres fontes do datapack: floorchange do items.xml (escada/rampa/buraco),
    name="ladder" (escada de mao, que sobe por action e nao por floorchange) e
    a lista ropeSpots do global.lua."""
    ids = set()
    for m in re.finditer(r'<item (?:id="(\d+)"|fromid="(\d+)" toid="(\d+)")[^>]*>(.*?)</item>|'
                         r'<item (?:id="(\d+)"|fromid="(\d+)" toid="(\d+)")[^>]*/>',
                         open(ITEMS_XML, encoding="utf-8").read(), re.S):
        one, lo, hi, body = m.group(1), m.group(2), m.group(3), m.group(4) or ""
        one = one or m.group(5)
        lo, hi = lo or m.group(6), hi or m.group(7)
        cabeca = m.group(0)[:200]
        eh = 'key="floorchange"' in body or 'name="ladder"' in cabeca
        if not eh:
            continue
        if one:
            ids.add(int(one))
        else:
            ids.update(range(int(lo), int(hi) + 1))
    m = re.search(r"ropeSpots\s*=\s*\{([^}]*)\}", open(GLOBAL_LUA, encoding="utf-8").read())
    if m:
        ids.update(int(v) for v in re.findall(r"\d+", m.group(1)))
    return ids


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

    passage_ids = ids_de_passage()
    print(f"varrendo o mapa por lockers/mailboxes/passages ({len(passage_ids)} ids de passage)...")
    achados = achar_itens(MAPA, LOCKERS | MAILBOXES | passage_ids)
    lockers = set().union(*(achados.get(i, set()) for i in LOCKERS))
    mailboxes = set().union(*(achados.get(i, set()) for i in MAILBOXES))
    passage_pos = set().union(*(achados.get(i, set()) for i in passage_ids)) if passage_ids else set()
    print(f"  {len(lockers)} lockers, {len(mailboxes)} mailboxes, {len(passage_pos)} tiles de passage")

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

    # TODOS os NPCs, como no mapa do Global (um balao por NPC, tooltip = nome)
    npcs = []
    tree = ET.parse(NPC_XML)
    for grupo in tree.getroot():
        cx = int(grupo.get("centerx")); cy = int(grupo.get("centery")); cz = int(grupo.get("centerz"))
        for npc in grupo:
            npcs.append((npc.get("name"), cx + int(npc.get("x")), cy + int(npc.get("y")), cz))
    print(f"{len(npcs)} NPCs")

    # casas (pingo vermelho na entrada, tooltip = nome)
    houses = []
    for h in ET.parse(HOUSE_XML).getroot():
        houses.append((h.get("name"), int(h.get("entryx")), int(h.get("entryy")),
                       int(h.get("entryz"))))
    print(f"{len(houses)} casas")

    # passages (escada de 2 tiles = 1 marcador; raio 1 junta so o mesmo vao)
    passages = [centro(g) for g in clusterizar(passage_pos, 1)]
    print(f"{len(passages)} passages")

    # escrever o lua
    linhas = ["-- GERADO por tools/minimap/make_city_pois.py — nao editar a mao.",
              "-- Fonte: otservbr.otbm (towns + itens), otservbr-npc.xml e otservbr-house.xml.",
              "MapCitiesData = {",
              "\tcities = {"]
    total = 0
    for t in sorted(towns, key=lambda t: t["name"]):
        linhas.append(f"\t\t{{ name = '{esc(t['name'])}', x = {t['x']}, y = {t['y']}, z = {t['z']}, pois = {{")
        for tt, x, y, z in t["pois"]:
            total += 1
            linhas.append(f"\t\t\t{{ t = '{tt}', x = {x}, y = {y}, z = {z} }},")
        linhas.append("\t\t} },")
    linhas.append("\t},")
    linhas.append("\tnpcs = {")
    for n, x, y, z in sorted(npcs):
        linhas.append(f"\t\t{{ n = '{esc(n)}', x = {x}, y = {y}, z = {z} }},")
    linhas.append("\t},")
    linhas.append("\thouses = {")
    for n, x, y, z in sorted(houses):
        linhas.append(f"\t\t{{ n = '{esc(n)}', x = {x}, y = {y}, z = {z} }},")
    linhas.append("\t},")
    linhas.append("\tpassages = {")
    for x, y, z in sorted(passages):
        linhas.append(f"\t\t{{ x = {x}, y = {y}, z = {z} }},")
    linhas.append("\t},")
    linhas.append("}")
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(linhas) + "\n")
    print(f"{SAIDA}: {len(towns)} cidades, {total} POIs, {len(npcs)} NPCs, "
          f"{len(houses)} casas, {len(passages)} passages")


if __name__ == "__main__":
    main()

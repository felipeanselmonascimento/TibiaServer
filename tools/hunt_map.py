"""Le o .otbm e responde as perguntas que uma rota de hunt precisa fazer ao MAPA.

O gerador de hunts do autopilot (tools/gen_autopilot_hunts.py) so' sabia ordenar
centros de spawn por vizinho mais proximo — bom para uma ilha plana como a de
Newhaven, inutil onde a hunt tem ESCADA. Aqui esta a parte que olha o mapa de
verdade:

* andabilidade por tile (flag `unpass` do appearances, a mesma que o Canary copia
  para `blockSolid`);
* transicoes de andar, com a regra exata do servidor (`Tile::queryDestination` em
  src/items/tile.cpp): tile com floorchange `down` desce e o tile de BAIXO ajusta
  o deslocamento; tile com floorchange norte/sul/leste/oeste sobe deslocando;
* componente conexo a partir de um ponto, JA' ATRAVESSANDO as escadas — e' com ele
  que se sabe se um spawn e' alcancavel ou se ficou do outro lado da parede;
* rota: vizinho mais proximo por DISTANCIA DE CAMINHADA (BFS no andar), andar por
  andar, com o tile da escada entrando na sequencia no lugar certo.

Nao e' um modulo de uso geral: e' o que o gerador precisa, escrito para ser lido.
O .otbm e' gitignored, entao quem regerar precisa do mapa em maos.
"""

from __future__ import annotations

import os
import re
import struct
import sys
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from automap_colors import fields  # noqa: E402
from otbm_minimap import (AREA, NODE_END, NODE_START, OTBM_HOUSETILE,  # noqa: E402
                          OTBM_ITEM, OTBM_MAP_DATA, OTBM_TILE, OTBM_TILE_AREA,
                          Reader, parse_props)

F_BANK = 1     # AppearanceFlags.bank  -> e' chao
F_UNPASS = 13  # AppearanceFlags.unpass -> bloqueia

# floorchange que SOBE (o valor "down" desce; estes sobem deslocando)
UP = {"north": (0, -1), "south": (0, 1), "east": (1, 0), "west": (-1, 0),
      "southalt": (0, 2), "eastalt": (2, 0)}


# ------------------------------------------------------------------ leitura
def load_unpass(appearances_path):
    """ids que bloqueiam passagem, direto do appearances.dat do client."""
    data = open(appearances_path, "rb").read()
    unpass = set()
    for num, val in fields(data):
        if num != 1:
            continue
        oid, blocked = None, False
        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 3:
                for gnum, _ in fields(fval):
                    if gnum == F_UNPASS:
                        blocked = True
        if oid is not None and blocked:
            unpass.add(oid)
    return unpass


def load_floorchange(items_xml):
    """{id: "down"|"north"|...} do items.xml (o servidor le' daqui).

    ARMADILHA: 2.522 dos 17.552 itens do arquivo sao `<item ... />` (sem corpo). Um
    `re.finditer(r"<item[^>]*>(.*?)</item>")` casa a abertura de um desses com o `</item>`
    de OUTRO item la' na frente: o atributo cai no id errado e, pior, o dono de verdade
    some do mapa (a regex nao volta atras). Foi assim que "wall lamp" apareceu com
    floorchange=down e uma escada de verdade ficou de fora — e o personagem da sonda subiu
    de andar num tile que, para mim, era chao comum. Aqui o corpo de cada item vai ate' a
    proxima ABERTURA, nunca ate' um fechamento perdido.
    """
    s = open(items_xml, encoding="utf-8", errors="ignore").read()
    starts = [m.start() for m in re.finditer(r"<item\s", s)]
    out = {}
    for i, p0 in enumerate(starts):
        p1 = starts[i + 1] if i + 1 < len(starts) else len(s)
        block = s[p0:p1]
        head_end = block.find(">")
        head = block[:head_end]
        v = re.search(r'key="floorchange"\s+value="([a-z]+)"', block[head_end:])
        if not v:
            continue
        one = re.search(r'\bid="(\d+)"', head)
        lo = re.search(r'fromid="(\d+)"', head)
        hi = re.search(r'toid="(\d+)"', head)
        ids = [int(one.group(1))] if one else (
            list(range(int(lo.group(1)), int(hi.group(1)) + 1)) if lo and hi else [])
        for j in ids:
            out[j] = v.group(1)
    return out


OTBM_TOWNS, OTBM_TOWN = 12, 13
CACHE_DIR = os.path.join(HERE, ".cache")


def area_index(otbm):
    """{(bx, by, bz): [(inicio, fim), ...]} das TILE_AREAs do .otbm + offset do no' de towns.

    ARMADILHA: o mesmo bloco 256x256/andar aparece VARIAS vezes no arquivo (o editor
    abre um TILE_AREA novo a cada troca de bloco ao salvar — 150 bytes cada), por isso
    lista, nao um par so'. Na primeira versao o dicionario guardava so' a ultima e o
    read_region devolvia zero tiles.

    Percorrer o arquivo inteiro (193 MB) leva ~18 s em Python — e o gerador precisa de
    um retangulo por hunt. Com 300 hunts do TibiaWiki isso virava hora e meia so' de
    leitura, entao a passada e' feita UMA vez e o mapa de offsets fica em
    tools/.cache/ (gitignored), chaveado por tamanho+mtime do .otbm: mapa novo, indice
    novo. `inicio` aponta para o primeiro filho (tile) da area, `fim` para o byte apos o
    0xFF dela.
    """
    import pickle
    st = os.stat(otbm)
    os.makedirs(CACHE_DIR, exist_ok=True)
    cache = os.path.join(CACHE_DIR, f"otbm_areas_{st.st_size}_{int(st.st_mtime)}.pickle")
    if os.path.exists(cache):
        with open(cache, "rb") as f:
            return pickle.load(f)
    data = open(otbm, "rb").read()
    r = Reader(data)
    i = 4
    if data[i] != NODE_START:
        raise ValueError("no raiz nao encontrado")
    i = r.node_props_end(i + 2)
    if data[i] != NODE_START or data[i + 1] != OTBM_MAP_DATA:
        raise ValueError("MAP_DATA nao encontrado")
    i = r.node_props_end(i + 2)
    index = {"areas": {}, "towns": None}
    while i < len(data) and data[i] == NODE_START:
        i += 1
        kind = data[i]
        if kind == OTBM_TOWNS:
            index["towns"] = i - 1
        if kind != OTBM_TILE_AREA:
            i = r.skip_node(i + 1)
            continue
        props_end = r.node_props_end(i + 1)
        props = r.unescape(i + 1, props_end)
        bx, by = struct.unpack_from("<HH", props, 0)
        bz = props[4]
        end = r.skip_node(i + 1)
        index["areas"].setdefault((bx, by, bz), []).append((props_end, end))
        i = end
    with open(cache, "wb") as f:
        pickle.dump(index, f)
    return index


def read_towns(otbm):
    """[(id, nome, (x, y, z))] do no' OTBM_TOWNS — os templos que o gerador usa."""
    data = open(otbm, "rb").read()
    r = Reader(data)
    at = area_index(otbm)["towns"]
    if at is None:
        return []
    i = r.node_props_end(at + 2)
    out = []
    while i < len(data) and data[i] == NODE_START:
        i += 1
        if data[i] != OTBM_TOWN:
            i = r.skip_node(i + 1)
            continue
        pend = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pend)
        tid = struct.unpack_from("<I", p, 0)[0]
        n = struct.unpack_from("<H", p, 4)[0]
        name = p[6:6 + n].decode("latin-1")
        x, y = struct.unpack_from("<HH", p, 6 + n)
        z = p[10 + n]
        out.append((tid, name, (x, y, z)))
        i = r.skip_node(pend + 1) if data[pend] == NODE_START else pend + 1
    return out


def read_region(otbm, x0, y0, x1, y1, floors=None):
    """{(x, y, z): [ids]} de um retangulo, todos os andares (ou so' `floors`), numa passada.

    Le' so' as TILE_AREAs que cruzam o retangulo, achadas pelo indice (area_index).
    """
    data = open(otbm, "rb").read()
    r = Reader(data)
    out = {}
    for (bx, by, bz), spans in area_index(otbm)["areas"].items():
        if bx > x1 or bx + AREA <= x0 or by > y1 or by + AREA <= y0:
            continue
        if floors is not None and bz not in floors:
            continue
        for start, end in spans:
            read_area(data, r, bx, by, bz, start, end, x0, y0, x1, y1, out)
    return out


def read_area(data, r, bx, by, bz, start, end, x0, y0, x1, y1, out):
    """tiles de UM no' TILE_AREA (bytes start..end) que caem no retangulo -> out"""
    if True:
        i = start
        while i < end and data[i] == NODE_START:
            i += 1
            tile_type = data[i]
            if tile_type not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1)
                continue
            tprops_end = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tprops_end)
            tx, ty = tprops[0], tprops[1]
            off = 2 + (4 if tile_type == OTBM_HOUSETILE else 0)
            ids = parse_props(tprops[off:])
            i = tprops_end
            while i < len(data) and data[i] == NODE_START:
                i += 1
                if data[i] == OTBM_ITEM:
                    iprops_end = r.node_props_end(i + 1)
                    iprops = r.unescape(i + 1, iprops_end)
                    if len(iprops) >= 2:
                        ids.append(struct.unpack_from("<H", iprops, 0)[0])
                i = r.skip_node(i + 1)
            if i < len(data) and data[i] == NODE_END:
                i += 1
            gx, gy = bx + tx, by + ty
            if x0 <= gx <= x1 and y0 <= gy <= y1:
                out[(gx, gy, bz)] = ids


# ------------------------------------------------------------------ regiao
class Region:
    """Um pedaco de mapa com andabilidade e escadas resolvidas."""

    def __init__(self, tiles, unpass, floorchange):
        self.tiles = dict(tiles)
        self.unpass = unpass
        self.flags = {}
        self.walk = set()
        for k, ids in self.tiles.items():
            f = {floorchange[i] for i in ids if i in floorchange}
            if f:
                self.flags[k] = f
            if ids and not any(i in unpass for i in ids):
                self.walk.add(k)

    def dest(self, k):
        """para onde o servidor manda quem pisa em k, ou None se fica no lugar"""
        x, y, z = k
        f = self.flags.get(k, set())
        if "down" in f:
            dz = z + 1
            if "southalt" in self.flags.get((x, y - 1, dz), set()):
                return (x, y - 2, dz)
            if "eastalt" in self.flags.get((x - 1, y, dz), set()):
                return (x - 2, y, dz)
            if (x, y, dz) not in self.tiles:
                return None
            d = self.flags.get((x, y, dz), set())
            dx, dy = x, y
            if "north" in d:
                dy += 1
            if "south" in d:
                dy -= 1
            if "southalt" in d:
                dy -= 2
            if "east" in d:
                dx -= 1
            if "eastalt" in d:
                dx -= 2
            if "west" in d:
                dx += 1
            return (dx, dy, dz)
        up = UP.keys() & f
        if up:
            dx, dy = x, y
            for name in up:
                ox, oy = UP[name]
                dx += ox
                dy += oy
            return (dx, dy, z - 1)
        return None

    def is_stair(self, k):
        return k in self.flags and self.dest(k) is not None

    def component(self, start):
        """tudo que da' para alcancar a pe' a partir de start, escadas incluidas"""
        seen = {start}
        q = deque([start])
        while q:
            k = q.popleft()
            x, y, z = k
            d = self.dest(k)
            if d is not None:
                # pisar aqui muda de andar: o tile nao serve de passagem no proprio andar
                if d in self.walk and d not in seen:
                    seen.add(d)
                    q.append(d)
                continue
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy, z)
                    if n != k and n in self.walk and n not in seen:
                        seen.add(n)
                        q.append(n)
        return seen

    def dists(self, start, area):
        """distancia de CAMINHADA (passos) de start ate cada tile de `area`, no mesmo andar"""
        seen = {start: 0}
        q = deque([start])
        while q:
            k = q.popleft()
            x, y, z = k
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy, z)
                    if n == k or n not in area or n in seen:
                        continue
                    # escada no meio do caminho nao serve de atalho: quem pisa, muda de andar
                    if self.is_stair(n) and n != start:
                        seen[n] = seen[k] + 1
                        continue
                    seen[n] = seen[k] + 1
                    q.append(n)
        return seen

    def nearest_walkable(self, k, radius=3):
        """encosta um ponto (spawn) no tile andavel mais proximo; None se nao achar"""
        if k in self.walk and not self.is_stair(k):
            return k
        best, bestd = None, 99
        for dx in range(-radius, radius + 1):
            for dy in range(-radius, radius + 1):
                n = (k[0] + dx, k[1] + dy, k[2])
                if n in self.walk and not self.is_stair(n):
                    d = max(abs(dx), abs(dy))
                    if d < bestd:
                        best, bestd = n, d
        return best


# ------------------------------------------------------------------ rota
def order_by_walk(region, area, points, start):
    """vizinho mais proximo por distancia de caminhada, a partir de `start`"""
    left = [p for p in points if p != start]
    cur = start
    out = []
    while left:
        d = region.dists(cur, area)
        reachable = [p for p in left if p in d]
        if not reachable:  # ilhado: pega o mais perto em linha reta e segue
            reachable = left
            nxt = min(reachable, key=lambda p: max(abs(p[0] - cur[0]), abs(p[1] - cur[1])))
        else:
            nxt = min(reachable, key=lambda p: d[p])
        left.remove(nxt)
        out.append(nxt)
        cur = nxt
    return out


def component_within(region, start, floors, box):
    """componente conexo a pe' (escadas incluidas) SO' pelos andares `floors` e dentro de `box`
    (x0, y0, x1, y1) — e' o que o personagem alcanca DENTRO da instancia copiada; o
    region.component() solto atravessa buraco para andar que nao foi copiado e volta por
    outra escada, contando como alcancavel o que na copia e' inalcancavel."""
    floors = set(floors)

    def ok(k):
        return box[0] <= k[0] <= box[2] and box[1] <= k[1] <= box[3] and k[2] in floors

    seen = {start}
    q = deque([start])
    while q:
        k = q.popleft()
        x, y, z = k
        d = region.dest(k)
        if d is not None:
            if d in region.walk and d not in seen and ok(d):
                seen.add(d)
                q.append(d)
            continue
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                n = (x + dx, y + dy, z)
                if n != k and n in region.walk and n not in seen and ok(n):
                    seen.add(n)
                    q.append(n)
    return seen


def dead_stairs(region, comp, box, floors, floorchange):
    """escadas do componente cujo destino nao esta' na copia (fora de box/floors ou nao andavel):
    [{x, y, z, ids: [ids de escada do tile], ground: chao substituto ou None}] — o copiador da
    instancia tira esses itens (ou troca o chao-escada), senao fica escada que nao sobe nem desce"""
    floors = set(floors)
    out = []
    for k in sorted(comp):
        if k not in region.flags:
            continue
        d = region.dest(k)
        if d is not None and d in region.walk and box[0] <= d[0] <= box[2] and box[1] <= d[1] <= box[3] and d[2] in floors:
            continue
        ids = region.tiles[k]
        fc = [i for i in ids if i in floorchange]
        ground = None
        if ids and ids[0] in floorchange:
            near = {}
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (k[0] + dx, k[1] + dy, k[2])
                    t = region.tiles.get(n)
                    if n != k and n in region.walk and n not in region.flags and t:
                        near[t[0]] = near.get(t[0], 0) + 1
            ground = max(near, key=near.get) if near else None
        out.append({"x": k[0], "y": k[1], "z": k[2], "ids": fc, "ground": ground})
    return out


def floor_route(region, spawns, entry, floors, box=None):
    """Rota fechada (ida e volta) passando por todos os andares.

    Com `box` = (x0, y0, x1, y1), o componente e' limitado a ele e aos `floors` (a instancia).

    `floors` vem na ordem da DESCIDA. A rota faz: spawns do andar 1 -> escada -> spawns do
    andar 2 -> escada -> ... -> spawns do ultimo e, do fundo, SOBE pelas mesmas escadas ate'
    o primeiro andar, so' com os tiles de escada como nodes (os spawns do caminho de volta
    ja' foram visitados na ida). Assim o circuito fecha sem inventar nada no mapa: escada de
    Tibia e' de mao dupla, o tile de cima desce e o de baixo sobe.

    Devolve (waypoints, relatorio).
    """
    comp = component_within(region, entry, floors, box) if box else region.component(entry)
    report = {"component": len(comp), "dropped": [], "stairs": [], "keep": set()}
    by_floor = {z: [] for z in floors}
    for p in spawns:
        snapped = region.nearest_walkable(p)
        if snapped is None or snapped not in comp:
            report["dropped"].append(p)
            continue
        report["keep"].add(p)
        if snapped[2] in by_floor and snapped not in by_floor[snapped[2]]:
            by_floor[snapped[2]].append(snapped)

    # escadas do componente: (de, para) por par de andares (a primeira de cada par serve)
    links = {}
    for k in sorted(comp):
        d = region.dest(k)
        if d is not None and d in comp and d[2] != k[2]:
            report["stairs"].append((k, d))
            links.setdefault((k[2], d[2]), (k, d))

    waypoints = []
    cur = entry
    for i, z in enumerate(floors):
        area = {k for k in comp if k[2] == z}
        if not area:
            # andar da faixa que o componente nem toca (torre da Amazon: a escada para o 5 nao
            # esta' no retangulo): fica de fora da rota, o circuito segue nos andares que existem
            report.setdefault("empty_floors", []).append(z)
            continue
        if cur[2] != z:
            cur = next(iter(area))
        pts = order_by_walk(region, area, by_floor.get(z, []), cur)
        waypoints.extend(pts)
        if pts:
            cur = pts[-1]
        if i + 1 < len(floors):
            link = links.get((z, floors[i + 1]))
            if link:
                waypoints.append(link[0])  # o proprio tile da escada e' um node
                cur = link[1]
            else:
                report.setdefault("missing_links", []).append((z, floors[i + 1]))
    # volta: so' as escadas, do fundo ate' o andar de entrada
    for i in range(len(floors) - 1, 0, -1):
        link = links.get((floors[i], floors[i - 1]))
        if link:
            waypoints.append(link[0])
            cur = link[1]
        else:
            report.setdefault("missing_links", []).append((floors[i], floors[i - 1]))
    return waypoints, report

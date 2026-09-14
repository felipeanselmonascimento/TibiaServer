"""Hunts do TibiaWiki -> areas do NOSSO mapa, prontas para o gerador do autopilot.

Pedido do Felipe (2026-09-13): todas as hunts de level 15 a 300 no hunt finder do
webclient. A lista vem da tabela "Hunting Places" do TibiaWiki (445 hunts, level
recomendado por vocacao) + a pagina de cada uma (coordenadas do "here" = Mapper
Coords, e a lista de criaturas). NENHUMA area e' copiada do guia: cada hunt e'
ACHADA no otservbr-monster.xml — a janela de 64x64 com mais spawns dos bichos da
hunt, no melhor andar, a ate' 130 SQMs do ponto que a wiki aponta (qualquer andar:
o "here" costuma ser a entrada na superficie). Sem coordenada, procura em volta do
templo da cidade da wiki; sem nada por perto, no mundo inteiro. Depois o mapa diz
se a area e' andavel: entrada = tile andavel cujo componente conexo alcanca mais
spawns (tools/hunt_map.py), como as seis hunts do commit 956102dc.

    python tools/wiki_hunts.py --fetch    # baixa tabela + 445 paginas (api.php) -> tools/.cache/
    python tools/wiki_hunts.py            # catalogo -> tools/autopilot_hunts/wiki_hunts.json + relatorio

O gerador (tools/gen_autopilot_hunts.py) le' o wiki_hunts.json e anexa as hunts
as feitas a mao. Dedupe: hunt cuja janela cobre >= 30% de uma ja' existente (a mao
ou da propria wiki, no mesmo andar) fica de fora — "so' as que ainda nao temos".
"""
from __future__ import annotations

import argparse
import glob
import html
import json
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hunt_map  # noqa: E402

REPO = HERE.parent
DATA = REPO / "server" / "data-otservbr-global"
SPAWNS = DATA / "world" / "otservbr-monster.xml"
OTBM = DATA / "world" / "otservbr.otbm"
ITEMS_XML = REPO / "server" / "data" / "items" / "items.xml"
APPEARANCES = str(REPO / "client" / "data" / "things" / "1525" / "appearances-*.dat")
RAW = HERE / ".cache" / "wiki_hunts_raw.json"
CATALOG = HERE / "autopilot_hunts" / "wiki_catalog.json"
OUT = HERE / "autopilot_hunts" / "wiki_hunts.json"
REPORT = HERE / "autopilot_hunts" / "wiki_report.txt"

API = "https://tibia.fandom.com/api.php"
LEVEL_RANGE = (15, 300)
WINDOW = 64        # janela de busca (a instancia leva +3 de folga de cada lado = 70x70)
MARGIN = 3
NEAR = 130         # raio em volta do "here" da wiki
NEAR_TOWN = 450    # raio em volta do templo quando a wiki nao da' coordenada
MIN_SPAWNS = 10    # menos que isso nao e' hunt
MIN_PURITY = 0.4   # bichos da hunt / todos os bichos da janela
MIN_COMPONENT = 150
OVERLAP = 0.30
# cidades da wiki -> town do .otbm (o resto casa pelo nome)
CITY_ALIAS = {"darama": "Darashia", "ab'dendriel": "Ab'Dendriel", "oramond": "Rathleton"}
# towns que nao servem de templo para hunt (tutorial, ilhas de comeco)
SKIP_TOWNS = {"Dawnport Tutorial", "Dawnport", "Rookgaard", "Island of Destiny"}


# ------------------------------------------------------------------ wiki
def api(params):
    url = API + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": "elysera-hunts/1.0"})
    err = None
    for i in range(4):
        try:
            return json.load(urllib.request.urlopen(req, timeout=30))
        except Exception as e:  # noqa: BLE001
            err = e
            time.sleep(1 + i)
    raise err


def fetch():
    """tabela Hunting_Places (renderizada: e' DPL, o wikitext nao tem as linhas) + wikitext de cada hunt"""
    import concurrent.futures as cf
    t = api({"action": "parse", "page": "Hunting_Places", "prop": "text", "format": "json"})["parse"]["text"]["*"]
    table = []
    for row in re.findall(r"<tr[^>]*>(.*?)</tr>", t, re.S)[1:]:
        cells = re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", row, re.S)
        txt = [html.unescape(re.sub(r"<[^>]+>", "", c)).strip() for c in cells]
        m = re.search(r'href="/wiki/([^"]+)"', cells[0])
        if not m or len(txt) < 12:
            continue
        table.append({"page": urllib.parse.unquote(m.group(1)), "name": txt[0], "city": txt[1],
                      "lvlk": txt[2], "lvlp": txt[5], "lvlm": txt[8], "location": txt[9]})
    print(f"{len(table)} hunts na tabela")

    def page(p):
        try:
            return p, api({"action": "parse", "page": p, "prop": "wikitext", "format": "json"})["parse"]["wikitext"]["*"]
        except Exception:  # noqa: BLE001
            return p, None

    with cf.ThreadPoolExecutor(8) as ex:
        wikitext = dict(ex.map(page, [h["page"] for h in table]))
    RAW.parent.mkdir(exist_ok=True)
    RAW.write_text(json.dumps({"table": table, "wikitext": wikitext}, ensure_ascii=False), encoding="utf-8")
    print("->", RAW)


def level(s):
    m = re.search(r"\d+", s or "")
    return int(m.group()) if m else None


def catalog():
    """RAW -> CATALOG (o que o repo guarda: coordenadas, criaturas e levels de cada hunt)"""
    raw = json.loads(RAW.read_text(encoding="utf-8"))
    out = []
    for h in raw["table"]:
        w = raw["wikitext"].get(h["page"]) or ""
        coords = None
        mc = re.search(r"\{\{Mapper Coords\|([\d.]+)\|([\d.]+)\|(\d+)", w)
        if mc:
            a, b = mc.group(1).split("."), mc.group(2).split(".")
            coords = [int(a[0]) * 256 + int(a[1]), int(b[0]) * 256 + int(b[1]), int(mc.group(3))]
        creatures = []
        for blk in re.findall(r"\{\{CreatureList\|type=[^\n]*\n(.*?)\}\}", w, re.S):
            creatures += [c.strip() for c in re.findall(r"\|\s*([^|\n]+)", blk)]
        creatures = [c for c in dict.fromkeys(creatures) if c]
        out.append({"page": h["page"], "name": h["name"], "city": h["city"],
                    "levels": {"knight": level(h["lvlk"]), "paladin": level(h["lvlp"]), "mage": level(h["lvlm"])},
                    "coords": coords, "creatures": creatures})
    CATALOG.parent.mkdir(exist_ok=True)
    CATALOG.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"-> {CATALOG} ({len(out)} hunts)")
    return out


# ------------------------------------------------------------------ spawns
def load_spawns():
    """[(nome, x, y, z, spawntime, cx, cy, raio)] de todo monstro do XML"""
    s = SPAWNS.read_text(encoding="utf-8", errors="ignore")
    pts = []
    for m in re.finditer(r'<monster centerx="(\d+)" centery="(\d+)" centerz="(\d+)" radius="(\d+)"\s*>(.*?)</monster>', s, re.S):
        cx, cy, cz, r = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
        for mm in re.finditer(r'<monster\s+name="([^"]+)"\s+x="(-?\d+)"\s+y="(-?\d+)"\s+z="\d+"\s+spawntime="(\d+)"', m.group(5)):
            pts.append((mm.group(1), cx + int(mm.group(2)), cy + int(mm.group(3)), cz, int(mm.group(4)), cx, cy, r))
    return pts


def xml_names(creatures, known):
    """nome da wiki -> nome do XML: igual (sem caixa), ou sem o sufixo entre parenteses"""
    out = []
    for c in creatures:
        for cand in (c, re.sub(r"\s*\(.*\)$", "", c)):
            k = cand.strip().lower()
            if k in known:
                out.append(known[k])
                break
    return list(dict.fromkeys(out))


# palavras do nome da hunt que nao sao bicho
STOP = {"cave", "caves", "camp", "lair", "lairs", "hill", "hills", "tomb", "quarter", "the", "and", "of", "mountain",
        "mountains", "dungeon", "dungeons", "island", "isle", "isles", "tower", "grounds", "forest", "mine", "mines",
        "north", "south", "east", "west", "upper", "lower", "middle", "deeper", "surface", "underground", "outer",
        "inner", "area", "areas", "room", "temple", "castle", "city", "cult", "valley", "plains", "swamp", "sewers",
        "ruins", "fortress", "fort", "settlement", "settlements", "gardens", "garden", "crypt", "crypts", "hole",
        "pass", "cellar", "catacombs", "pit", "pits", "trench", "rock", "rocks", "beach", "coast", "coasts", "keep"}


def focus_names(hunt_name, names):
    """os bichos que dao NOME a hunt ("Kazordoon Minotaurs" -> Minotaur, Minotaur Guard...), quando
    o nome cita algum. Sem isso a janela era escolhida contando TUDO que a pagina lista — e a
    pagina lista ate' o deer e o wolf do caminho: a hunt dos minotauros de Kazordoon caiu numa
    clareira de lobo e aranha na superficie, sem um minotauro sequer."""
    words = {w.rstrip("s") for w in re.findall(r"[a-z]+", hunt_name.lower()) if len(w) >= 4 and w not in STOP}
    focus = [n for n in names if any(w in n.lower() for w in words)]
    return focus or names


MONSTERS = DATA / "monster"
# bicho vale a hunt se da' pelo menos LEVEL_EXP_FACTOR x level de experiencia (level 40: ghoul 85 fica, skeleton 35 sai)
LEVEL_EXP_FACTOR = 2


def load_monster_exp():
    """{nome em minusculas: experience} dos monster/**/*.lua do datapack"""
    out = {}
    for f in MONSTERS.rglob("*.lua"):
        t = f.read_text(encoding="utf-8", errors="ignore")
        m = re.search(r'createMonsterType\("([^"]+)"\)', t)
        e = re.search(r"monster\.experience\s*=\s*(\d+)", t)
        if m and e:
            out[m.group(1).lower()] = int(e.group(1))
    return out


def strong_names(names, min_level, exp):
    """tira os bichos de passagem: quem da' menos experiencia do que o level minimo da hunt
    (Maze of Lost Souls, level 40, lista da wiki com rat, snake, goblin... ate' dragon lord —
    a janela caiu numa sala de goblins). Bicho sem ficha no datapack fica."""
    keep = [n for n in names if exp.get(n.lower(), 10 ** 9) >= LEVEL_EXP_FACTOR * min_level]
    return keep or names


def slug(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")


MAX_FLOORS = 4     # andares contiguos da JANELA de busca (torre da Amazon = 7 andares, fica com 4)
MAX_FLOORS_INST = 6  # andares que a instancia copia, no maximo
REACH = 96         # quanto o mapa e' lido em volta da janela para achar a caverna inteira
MAX_SIZE = 128     # teto do retangulo da instancia (acima disso a caverna e' recortada e `cut` conta)


class SpawnIndex:
    """spawns por andar em arrays numpy — a busca de janela em Python puro levava ~30 s por hunt
    (313 hunts = horas); vetorizada e' de milissegundos"""

    def __init__(self, everyone):
        import numpy as np
        self.np = np
        self.by_floor = {}
        for z in {p[3] for p in everyone}:
            pts = [(p[1], p[2]) for p in everyone if p[3] == z]
            self.by_floor[z] = np.array(pts, dtype=np.int32).reshape(-1, 2)

    def points(self, zs):
        np = self.np
        arrs = [self.by_floor[z] for z in zs if z in self.by_floor]
        return np.concatenate(arrs) if arrs else np.zeros((0, 2), dtype=np.int32)

    @staticmethod
    def count(pts, ax, ay):
        """quantos pontos caem em cada janela [ax, ax+WINDOW) x [ay, ay+WINDOW) — ax/ay vetores"""
        if len(pts) == 0:
            return ax * 0
        inx = (pts[None, :, 0] >= ax[:, None]) & (pts[None, :, 0] < ax[:, None] + WINDOW)
        iny = (pts[None, :, 1] >= ay[:, None]) & (pts[None, :, 1] < ay[:, None] + WINDOW)
        return (inx & iny).sum(axis=1)


def best_window(mine, index, zs):
    """janela WINDOW x WINDOW nos andares `zs` com mais bichos da hunt; (x0, y0, n_hunt, n_todos) ou None.

    Candidatas = janelas ancoradas em cada spawn da hunt (9 posicoes por spawn), ordenadas
    por n_hunt; fica a primeira com pureza >= MIN_PURITY. Com mais de um andar a janela e' a
    mesma em todos (a instancia copia o retangulo empilhado).
    """
    np = index.np
    zset = set(zs)
    pts = np.array([(x, y) for (_, x, y, zz, *_r) in mine if zz in zset], dtype=np.int32).reshape(-1, 2)
    if len(pts) < MIN_SPAWNS:
        return None
    offs = np.array([-WINDOW + 1, -WINDOW // 2, 0], dtype=np.int32)
    ax = (pts[:, 0][:, None] + offs[None, :]).reshape(-1)
    ay = (pts[:, 1][:, None] + offs[None, :]).reshape(-1)
    ax = np.repeat(ax.reshape(-1, 3), 3, axis=0).reshape(-1)
    ay = np.tile(ay.reshape(-1, 3), (1, 3)).reshape(-1)
    anchors = np.unique(np.stack([ax, ay], axis=1), axis=0)
    n = SpawnIndex.count(pts, anchors[:, 0], anchors[:, 1])
    order = np.argsort(-n, kind="stable")
    order = order[n[order] >= MIN_SPAWNS][:60]
    if len(order) == 0:
        return None
    allpts = index.points(zs)
    total = SpawnIndex.count(allpts, anchors[order, 0], anchors[order, 1])
    for k, i in enumerate(order):
        if n[i] / total[k] >= MIN_PURITY:
            return int(anchors[i, 0]), int(anchors[i, 1]), int(n[i]), int(total[k])
    return None


def floor_spans(zs_present):
    """faixas contiguas de ate' MAX_FLOORS andares, sem cruzar a superficie (z=7 so' na ponta):
    a rota e' linear (entra por um andar e vai afastando), entao [6,7,8] nao tem como fechar."""
    out = []
    for z0 in zs_present:
        for k in range(1, MAX_FLOORS + 1):
            span = list(range(z0, z0 + k))
            if 7 in span and span[0] != 7 and span[-1] != 7:
                continue
            if span[-1] > 15:
                continue
            out.append(span)
    return out


def entry_floor(span):
    """por onde se entra: superficie se estiver na faixa; senao o andar mais raso (subsolo) ou
    o terreo mais baixo (torre). A rota vai deste andar para os outros, em ordem."""
    if 7 in span:
        return 7
    return span[0] if span[0] > 7 else span[-1]


def overlap(a, b):
    """fracao da janela `a` coberta por `b` (retangulos x0,y0,x1,y1 inclusivos)"""
    w = min(a[2], b[2]) - max(a[0], b[0]) + 1
    h = min(a[3], b[3]) - max(a[1], b[1]) + 1
    if w <= 0 or h <= 0:
        return 0.0
    return w * h / ((a[2] - a[0] + 1) * (a[3] - a[1] + 1))


# ------------------------------------------------------------------ mapa
class MapCheck:
    def __init__(self):
        self.unpass = hunt_map.load_unpass(glob.glob(APPEARANCES)[0])
        self.floorchange = hunt_map.load_floorchange(str(ITEMS_XML))

    def carve(self, wbox, spawns):
        """Talha a instancia em volta da janela: a CAVERNA inteira, nao o retangulo de 64x64.

        O Felipe viu hunt com o mapa cortado ao meio e escada que nao subia nem descia
        (2026-09-13): o retangulo fixo partia a caverna e a escada levava a andar/posicao que
        nao entrou na copia. Agora: le' o mapa em volta da janela (REACH de cada lado, todos
        os andares), pega o componente conexo semeado nos spawns (escadas incluidas), fica com
        a faixa de andares ligada nos DOIS sentidos por escada andavel (o cavebot nao usa corda
        nem escada de mao) e a instancia vira o retangulo desse componente + folga. Teto de
        MAX_SIZE x MAX_SIZE e MAX_FLOORS_INST andares: acima disso a caverna e' recortada em
        volta do centro dos spawns e o recorte e' contado em `cut` (tiles do componente
        encostados em chao que ficou de fora). Escada do componente cujo destino nao entrou na
        copia vai em `dead` para o copiador tirar (ou trocar o chao-escada por chao comum).

        spawns = [(x, y, z, nome)]. Devolve dict ou None.
        """
        cx0, cy0 = (wbox[0] + wbox[2]) // 2, (wbox[1] + wbox[3]) // 2
        rbox = (cx0 - REACH, cy0 - REACH, cx0 + REACH, cy0 + REACH)
        tiles = hunt_map.read_region(str(OTBM), *rbox)
        region = hunt_map.Region(tiles, self.unpass, self.floorchange)
        snapped = []
        for x, y, sz, name in spawns:
            k = region.nearest_walkable((x, y, sz))
            if k is not None:
                snapped.append((k, name))
        if not snapped:
            return None
        covered, best = set(), None
        for seed, _ in snapped:
            if seed in covered:
                continue
            comp = region.component(seed)
            covered |= comp
            reached = [(k, n) for k, n in snapped if k in comp]
            if best is None or len(reached) > len(best[1]):
                best = (comp, reached)
        comp, reached = best
        floors_in = Counter(k[2] for k, _ in reached)
        links = set()
        for k in comp:
            d = region.dest(k)
            if d is not None and d[2] != k[2] and d in region.walk:
                links.add((k[2], d[2]))
        present = sorted({k[2] for k in comp})
        subs = []
        for a in present:
            for b in present:
                if b < a or b - a + 1 > MAX_FLOORS_INST:
                    continue
                if all((z, z + 1) in links and (z + 1, z) in links for z in range(a, b)):
                    n = sum(floors_in.get(z, 0) for z in range(a, b + 1))
                    if n:
                        subs.append((n, -(b - a), list(range(a, b + 1))))
        if not subs:
            return None
        subs.sort(reverse=True)
        used = subs[0][2]
        if 7 in used and used[0] != 7 and used[-1] != 7:
            below = [z for z in used if z >= 7]
            above = [z for z in used if z <= 7]
            used = below if sum(floors_in.get(z, 0) for z in below) >= sum(floors_in.get(z, 0) for z in above) else above
        ez = entry_floor(used)
        reached = [(k, n) for k, n in reached if k[2] in used]
        if not reached:
            return None
        cx = sum(k[0] for k, _ in reached) / len(reached)
        cy = sum(k[1] for k, _ in reached) / len(reached)

        def pick_entry(box):
            cands = [k for k in comp if k[2] == ez and not region.is_stair(k) and inside(k, box, used)]
            return min(cands, key=lambda k: max(abs(k[0] - cx), abs(k[1] - cy))) if cands else None

        entry = pick_entry(rbox)
        if entry is None:
            return None
        clip = rbox
        comp2 = component_within(region, entry, used, rbox)
        xs = [k[0] for k in comp2]; ys = [k[1] for k in comp2]
        if max(xs) - min(xs) + 1 > MAX_SIZE or max(ys) - min(ys) + 1 > MAX_SIZE:
            half = MAX_SIZE // 2
            box = (int(cx) - half, int(cy) - half, int(cx) - half + MAX_SIZE - 1, int(cy) - half + MAX_SIZE - 1)
            entry = pick_entry(box)
            if entry is None:
                return None
            clip = box
            comp2 = component_within(region, entry, used, box)
            xs = [k[0] for k in comp2]; ys = [k[1] for k in comp2]
        # o circuito tem que fechar DENTRO do componente final: o elo de volta que existia no
        # componente solto pode ter ficado fora do recorte (Trapwood e Hive Outpost sairam
        # "ABERTA" no verificador). Andar sem ida E volta a partir da entrada cai fora.
        zs = sorted({k[2] for k in comp2})
        order = zs if ez == zs[0] else list(reversed(zs))
        links2 = set()
        for k in comp2:
            d = region.dest(k)
            if d is not None and d in comp2 and d[2] != k[2]:
                links2.add((k[2], d[2]))
        keep = [order[0]]
        for z in order[1:]:
            if (keep[-1], z) in links2 and (z, keep[-1]) in links2:
                keep.append(z)
            else:
                break
        if len(keep) < len(zs):
            used = sorted(keep)
            comp2 = component_within(region, entry, used, clip)
            xs = [k[0] for k in comp2]; ys = [k[1] for k in comp2]
            zs = sorted({k[2] for k in comp2})
        reached = [(k, n) for k, n in reached if k in comp2]
        bbox = (min(xs) - MARGIN, min(ys) - MARGIN, max(xs) + MARGIN, max(ys) + MARGIN)
        floors = list(range(zs[0], zs[-1] + 1))
        route_floors = floors if ez == floors[0] else list(reversed(floors))
        # recorte: tile do componente com vizinho andavel (mesmo andar) do lado de fora do
        # recorte (a caverna continua alem do teto MAX_SIZE ou do alcance REACH da leitura)
        cut = 0
        for k in comp2:
            x, y, z = k
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy, z)
                    if n in region.walk and n not in comp2 and not inside(n, clip, floors):
                        cut += 1
                        break
                else:
                    continue
                break
        # escadas do componente sem destino dentro da copia
        dead = []
        for k in sorted(comp2):
            if k not in region.flags:
                continue
            d = region.dest(k)
            if d is not None and inside(d, bbox, floors) and d in region.walk:
                continue
            ids = region.tiles[k]
            fc = [i for i in ids if i in self.floorchange]
            ground = None
            if ids and ids[0] in self.floorchange:
                near = Counter()
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        n = (k[0] + dx, k[1] + dy, k[2])
                        t = region.tiles.get(n)
                        if n != k and n in region.walk and n not in region.flags and t:
                            near[t[0]] += 1
                ground = near.most_common(1)[0][0] if near else None
            dead.append({"x": k[0], "y": k[1], "z": k[2], "ids": fc, "ground": ground})
        return {
            "bbox": bbox, "floors": floors, "entry": entry, "route_floors": route_floors,
            "reached": len(reached), "counts": Counter(n for _, n in reached), "comp": len(comp2),
            "cut": cut, "dead": dead,
        }


def inside(k, box, floors):
    return box[0] <= k[0] <= box[2] and box[1] <= k[1] <= box[3] and k[2] in floors


def component_within(region, start, floors, box):
    """componente conexo a pe' (escadas incluidas) SO' pelos andares `floors` e dentro de `box`"""
    from collections import deque
    seen = {start}
    q = deque([start])
    while q:
        k = q.popleft()
        x, y, z = k
        d = region.dest(k)
        if d is not None:
            if d in region.walk and d not in seen and inside(d, box, floors):
                seen.add(d)
                q.append(d)
            continue
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                n = (x + dx, y + dy, z)
                if n != k and n in region.walk and n not in seen and inside(n, box, floors):
                    seen.add(n)
                    q.append(n)
    return seen


# ------------------------------------------------------------------ principal
def build(cat, existing):
    spawns = load_spawns()
    known = {n.lower(): n for n in {p[0] for p in spawns}}
    by_name = {}
    for p in spawns:
        by_name.setdefault(p[0], []).append(p)
    index = SpawnIndex(spawns)
    exp = load_monster_exp()
    towns = [(n, pos) for _, n, pos in hunt_map.read_towns(str(OTBM)) if n not in SKIP_TOWNS]
    town_by_name = {n.lower(): (n, pos) for n, pos in towns}
    mapchk = MapCheck()
    lo, hi = LEVEL_RANGE
    rows = []
    taken = [dict(bbox=tuple(e["instance"]["bbox"]), name=e["name"],
                  floors=set(range(e["instance"]["floor"], e["instance"]["floor"] + e["instance"].get("floors", 1)))) for e in existing]
    report = []
    found = []
    todo = [h for h in cat if (lv := [v for v in h["levels"].values() if v]) and lo <= min(lv) <= hi]
    print(f"{len(todo)} hunts na faixa {lo}..{hi}; procurando janelas...", flush=True)
    for h in cat:
        lv = [v for v in h["levels"].values() if v]
        mn = min(lv) if lv else None
        if mn is None or not (lo <= mn <= hi):
            continue
        names = xml_names(h["creatures"], known)
        if not names:
            report.append(f"SKIP  {h['name']}: nenhuma criatura da wiki existe no XML ({', '.join(h['creatures'][:5])})")
            continue
        city = CITY_ALIAS.get(h["city"].lower(), h["city"])
        town = town_by_name.get(city.lower())
        if h["coords"]:
            ax, ay, radius = h["coords"][0], h["coords"][1], NEAR
        elif town:
            ax, ay, radius = town[1][0], town[1][1], NEAR_TOWN
        else:
            ax, ay, radius = None, None, None
        # 1a tentativa: so' os bichos que dao nome a hunt; se eles sao esparsos demais para uma
        # janela (Hero Cave: 18 heroes espalhados por 4 andares), volta a contar todos os da pagina
        # ordem: bichos citados no nome da hunt -> bichos a altura do level -> todos da pagina
        focus = focus_names(h["name"], names)
        strong = strong_names(names, mn, exp)
        # (focus == names quando o nome nao cita bicho — ai' NAO pode entrar na frente do strong,
        # senao a lista inteira, com o rat e o skeleton, e' tentada primeiro: foi o que pos a
        # Mad Mage Room nos ghouls/skeletons rasos do Mount Sternum)
        tries = [t for t in (focus, strong) if t != names] + [names]
        tries = [t for i, t in enumerate(tries) if t not in tries[:i]]
        cands, scope, mine_sel = [], "world", []
        for use in tries:
            mine = [p for n in use for p in by_name[n]]
            near = [p for p in mine if ax is not None and max(abs(p[1] - ax), abs(p[2] - ay)) <= radius]
            if len(near) >= MIN_SPAWNS:
                mine_sel, scope = near, ("here" if h["coords"] else "cidade")
            else:
                mine_sel, scope = mine, "world"
            for span in floor_spans(sorted({p[3] for p in mine_sel})):
                w = best_window(mine_sel, index, span)
                if not w:
                    continue
                # andar a mais custa: copia maior e escada no meio da rota — so' compensa com bem mais spawns
                score = w[2] / (1 + 0.25 * (len(span) - 1))
                cands.append((score, span, w))
            if cands:
                focus = use
                break
        if not cands:
            report.append(f"SKIP  {h['name']}: sem janela com {MIN_SPAWNS}+ spawns de {', '.join(names[:4])} ({scope}, {len(mine_sel)} spawns)")
            continue
        # as melhores janelas, em ordem: se o mapa nao fechar na primeira, tenta a seguinte
        cands.sort(key=lambda c: -c[0])
        found.append((h, focus, cands[:5], scope, mn, town))
    # dedupe: mais spawns primeiro; quem cobre >= OVERLAP de uma ja' aceita (mesmo andar) sai
    found.sort(key=lambda f: -f[2][0][0])
    print(f"{len(found)} com janela; conferindo o mapa...", flush=True)
    for h, names, cands, scope, mn, town in found:
        nameset = set(names)
        why = []
        picked = None
        for _, span, (wx, wy, n_hunt, n_all) in cands:
            bbox = (wx - MARGIN, wy - MARGIN, wx + WINDOW - 1 + MARGIN, wy + WINDOW - 1 + MARGIN)
            zset = set(span)
            dup = next((t for t in taken if zset & t["floors"] and overlap(bbox, t["bbox"]) >= OVERLAP), None)
            if dup:
                why.append(f"z{span} {wx},{wy}: mesma area de '{dup['name']}'")
                continue
            inwin = [p for p in spawns if p[3] in zset and p[0] in nameset and wx <= p[1] < wx + WINDOW and wy <= p[2] < wy + WINDOW]
            my = [(p[1], p[2], p[3], p[0]) for p in inwin]
            cv = mapchk.carve((wx, wy, wx + WINDOW - 1, wy + WINDOW - 1), my)
            if not cv or cv["reached"] < MIN_SPAWNS or cv["comp"] < MIN_COMPONENT:
                why.append(f"z{span} {wx},{wy}: mapa nao fecha ({cv['reached'] if cv else 0}/{len(my)} alcancaveis, componente {cv['comp'] if cv else 0})")
                continue
            # a caverna talhada pode ser bem maior que a janela: dedupe de novo com o retangulo real
            dup = next((t for t in taken if set(cv["floors"]) & t["floors"] and overlap(cv["bbox"], t["bbox"]) >= OVERLAP), None)
            if dup:
                why.append(f"z{cv['floors']} {cv['bbox'][:2]}: mesma area de '{dup['name']}'")
                continue
            picked = (cv, wx, wy, n_hunt, n_all)
            break
        if not picked:
            tag = "DUP  " if why and all("mesma area" in w for w in why) else "SKIP "
            report.append(f"{tag} {h['name']}: " + " | ".join(why))
            continue
        cv, wx, wy, n_hunt, n_all = picked
        bbox, span, entry, route_floors, reached, comp = cv["bbox"], cv["floors"], cv["entry"], cv["route_floors"], cv["reached"], cv["comp"]
        zset = set(span)
        z = span[0]
        # cidade = a da wiki quando ela e' town do mapa (Hero Cave e' de Edron mesmo que o templo
        # de Farmine fique mais perto em linha reta); senao a town mais proxima do retangulo
        # Achada longe da cidade da wiki ("world"): a cidade da wiki nao vale — o nome e o templo
        # passam a ser os da town mais proxima do retangulo (Minotaur Cult Cave nao e' de Thais aqui).
        cx, cy = (bbox[0] + bbox[2]) // 2, (bbox[1] + bbox[3]) // 2
        nearest = min(towns, key=lambda t: max(abs(t[1][0] - cx), abs(t[1][1] - cy)))
        tname, tpos = (town if scope != "world" else None) or nearest
        city = h["city"] if scope != "world" else tname
        key = slug(h["name"])
        base, i = key, 2
        while any(r["key"] == key for r in rows) or any(e.get("key") == key for e in existing):
            key, i = f"{base}_{i}", i + 1
        wname = h["name"].replace("/", " - ")
        name = wname if scope == "world" or wname.lower().startswith(city.lower()) else f"{city} - {wname}"
        lv = h["levels"]
        desc = ", ".join(f"{k} {v}+" for k, v in (("knight", lv["knight"]), ("paladin", lv["paladin"]), ("mago", lv["mage"])) if v)
        top = ", ".join(f"{n} {c}" for n, c in cv["counts"].most_common(5))
        rows.append({
            "key": key, "name": name,
            "description": f"{wname} ({city}), {'andar ' + str(z) if len(span) == 1 else 'andares ' + '-'.join(str(f) for f in route_floors)}. Level do TibiaWiki: {desc}.",
            "town": tname.upper(), "temple": list(tpos),
            "levels": [mn, mn + max(30, round(mn * 0.4))],
            "instance": {"bbox": list(bbox), "floor": z, "floors": len(span), "entry": list(entry), "route_floors": route_floors,
                         "dead_stairs": cv["dead"], "cut": cv["cut"]},
            "route_from_map": True,
            "wiki": {"page": h["page"], "city": h["city"], "levels": lv, "scope": scope,
                     "creatures": names, "spawns": reached, "window_total": n_all, "component": comp},
        })
        taken.append(dict(bbox=bbox, floors=zset, name=h["name"]))
        size = f"{bbox[2] - bbox[0] + 1}x{bbox[3] - bbox[1] + 1}"
        report.append(f"OK    {h['name']}: z{route_floors} {bbox} {size} entrada {entry} — {reached}/{n_hunt} alcancaveis de {n_all} na janela ({scope}); "
                      f"{top}; {len(cv['dead'])} escada(s) morta(s), recorte {cv['cut']}; templo {tname}")
        print(report[-1], flush=True)
    rows.sort(key=lambda r: (r["levels"][0], r["key"]))
    return rows, report


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fetch", action="store_true", help="baixa a tabela e as paginas da wiki de novo")
    ap.add_argument("--only", help="so' as hunts cujo nome contem este texto (debug)")
    a = ap.parse_args()
    if a.fetch or not RAW.exists():
        fetch()
    cat = catalog()
    if a.only:
        cat = [h for h in cat if a.only.lower() in h["name"].lower()]
    import gen_autopilot_hunts
    existing = gen_autopilot_hunts.HAND_HUNTS
    rows, report = build(cat, existing)
    if not a.only:
        OUT.write_text(json.dumps(rows, ensure_ascii=False, indent=1), encoding="utf-8")
        REPORT.write_text("\n".join(report) + "\n", encoding="utf-8")
    ok = sum(1 for r in report if r.startswith("OK"))
    print(f"\n{ok} hunts OK, {sum(1 for r in report if r.startswith('DUP'))} duplicadas, {sum(1 for r in report if r.startswith('SKIP'))} sem area")
    for r in report:
        if not r.startswith("OK"):
            print(r)
    print("->", OUT, "e", REPORT)


if __name__ == "__main__":
    main()

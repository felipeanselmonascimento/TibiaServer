"""Gera server/data-otservbr-global/lib/core/autopilot_hunts.lua a partir do datapack.

Uma "hunt" do autopilot = uma AREA do mapa (copiada em instancia privada por
jogador), os spawns do otservbr-monster.xml que caem dentro dela e uma rota de
waypoints para o cavebot do webclient seguir.

Duas familias de hunt:

* PLANA (Newhaven): um andar so'. Os waypoints sao os centros de spawn ordenados
  por vizinho mais proximo em linha reta — nao precisa abrir o mapa.
* COM ESCADA (Yalahar Cults): mais de um andar. Ai' os waypoints saem do MAPA
  (tools/hunt_map.py): andabilidade tile a tile, escadas resolvidas com a regra do
  servidor e rota por distancia de caminhada, andar por andar, com o tile da
  escada entrando na sequencia. Precisa do otservbr.otbm em maos (gitignored).

    python tools/gen_autopilot_hunts.py
"""
from __future__ import annotations

import glob
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "server" / "data-otservbr-global"
SPAWNS = ROOT / "world" / "otservbr-monster.xml"
OTBM = ROOT / "world" / "otservbr.otbm"
ITEMS_XML = ROOT.parent / "data" / "items" / "items.xml"
APPEARANCES = str(ROOT.parents[1] / "client" / "data" / "things" / "1525" / "appearances-*.dat")
OUT = ROOT / "lib" / "core" / "autopilot_hunts.lua"

HUNTS = [
    {
        "key": "newhaven",
        # a instancia copia o retangulo inteiro: o personagem caca em TODA a superficie de
        # Newhaven, nao so' no acampamento muglex — o nome nao pode prometer menos
        "name": "Newhaven",
        "description": "A superficie de Newhaven. Para quem acabou de nascer.",
        "town": "NEWHAVEN",
        "temple": (32544, 32515, 7),
        "levels": (1, 30),
        "bbox": (32500, 32400, 32640, 32530),
        "floor": 7,
        "monsters": ["Muglex Clan Footman", "Muglex Clan Assassin"],
        "shop": {"npc": "Avriel", "file": "avriel.lua", "pos": (32554, 32505, 7)},
        "supplies": [
            # item, quantidade alvo, minimo para sair de novo
            {"id": 266, "name": "health potion", "want": 5, "min": 1},
        ],
        "hpPotionPercent": 50,
        # instancia: so' o acampamento (a vila com templo/loja/barco fica de fora, e' comum a todos)
        # instancia = retangulo copiado; TODOS os spawns do XML dentro dele nascem la' com o proprio
        # spawntime (identico ao mapa real — decisao do Felipe, 2026-09-08)
        "instance": {"bbox": (32504, 32398, 32637, 32488), "floor": 7},
    },
    {
        # "Magician Quarter (Cults)" dos sites de hunt = o TEMPLO DOS CULTISTAS enterrado sob o
        # bairro dos magos de Yalahar: TRES andares (z=9, 10 e 11) ligados por escadas de mao
        # dupla, com Acolyte -> Adept -> Enlightened of the Cult quanto mais fundo, mais tres
        # Serpent Spawns no ultimo. O bairro na superficie e' cidade (casas, depot, NPC) e os
        # vizinhos de subsolo sao Grim Reaper e Plaguesmith, fora da faixa de level — por isso
        # a hunt e' so' o templo. O retangulo cobre o componente conexo inteiro (conferido tile
        # a tile em tools/hunt_map.py) com folga de 3 SQMs para as paredes entrarem na copia.
        "key": "yalahar_cults",
        "name": "Yalahar - Cults",
        "description": "O templo dos cultistas sob o bairro dos magos. Tres andares, ligados por escadas.",
        "town": "YALAHAR",
        "temple": (32787, 31276, 7),
        "levels": (45, 90),
        "supplies": [
            {"id": 266, "name": "health potion", "want": 10, "min": 2},
        ],
        "hpPotionPercent": 50,
        "instance": {
            "bbox": (32770, 31060, 32827, 31135),
            "floor": 9,
            "floors": 3,           # z=9, z=10 e z=11
            "entry": (32801, 31086, 9),
            # O andar de cima do templo (z=8) tem uma escada para a caverna de Hellspawn, que
            # NAO entra na copia: sem tile do outro lado, o servidor simplesmente nao move
            # ninguem (queryDestination sem destTile) — a saida vira chao comum.
        },
        "route_from_map": True,
    },
]


def spawn_centers(bbox, floors, monsters=None):
    """centros de spawn: (x, y, z, raio, [(nome, dx, dy, spawntime)]) — com `monsters` filtra por nome;
    sem filtro (instancia) traz TODO spawn do XML dentro do retangulo, como no mapa real"""
    x0, y0, x1, y1 = bbox
    want = set(monsters) if monsters else None
    floors = {floors} if isinstance(floors, int) else set(floors)
    s = SPAWNS.read_text(encoding="utf-8", errors="ignore")
    pts = []
    for m in re.finditer(r'<monster centerx="(\d+)" centery="(\d+)" centerz="(\d+)" radius="(\d+)"\s*>(.*?)</monster>', s, re.S):
        cx, cy, cz, r = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
        if cz not in floors or not (x0 <= cx <= x1 and y0 <= cy <= y1):
            continue
        entries = []
        for mm in re.finditer(r'<monster\s+name="([^"]+)"\s+x="(-?\d+)"\s+y="(-?\d+)"\s+z="\d+"\s+spawntime="(\d+)"', m.group(5)):
            name = mm.group(1)
            if want is None or name in want:
                entries.append((name, int(mm.group(2)), int(mm.group(3)), int(mm.group(4))))
        if entries:
            pts.append((cx, cy, cz, r, entries))
    return pts


def route(start, pts):
    """vizinho mais proximo a partir do templo (bom o bastante para uma ilha plana)"""
    left = list(pts)
    cur = start
    out = []
    while left:
        nxt = min(left, key=lambda p: max(abs(p[0] - cur[0]), abs(p[1] - cur[1])))
        left.remove(nxt)
        out.append(nxt)
        cur = nxt
    return out


def map_route(hunt, centers):
    """rota tirada do mapa, para hunt com escada. Devolve (waypoints, entry, spawns aceitos)."""
    import hunt_map

    inst = hunt["instance"]
    x0, y0, x1, y1 = inst["bbox"]
    floors = list(range(inst["floor"], inst["floor"] + inst.get("floors", 1)))
    print(f"  lendo o mapa em x {x0}..{x1} y {y0}..{y1} z {floors[0]}..{floors[-1]} ...")
    tiles = hunt_map.read_region(str(OTBM), x0, y0, x1, y1)
    region = hunt_map.Region(tiles, hunt_map.load_unpass(glob.glob(APPEARANCES)[0]),
                             hunt_map.load_floorchange(str(ITEMS_XML)))
    entry = tuple(inst["entry"])
    # um waypoint por MONSTRO do XML (nao por centro de spawn): e' o que faz a rota passar
    # onde o bicho nasce
    spawns = [(cx + dx, cy + dy, cz) for cx, cy, cz, _, entries in centers for _, dx, dy, _ in entries]
    wps, rep = hunt_map.floor_route(region, spawns, entry, floors)
    print(f"  componente conexo: {rep['component']} tiles;"
          f" {len(rep['stairs'])} escada(s) dentro dele")
    for a, b in rep["stairs"]:
        print(f"    escada {a[0]},{a[1]},{a[2]} -> {b[0]},{b[1]},{b[2]}")
    for miss in rep.get("missing_links", []):
        print(f"    ATENCAO: sem escada de z={miss[0]} para z={miss[1]} — a rota nao fecha o circuito")
    if rep["dropped"]:
        print(f"    {len(rep['dropped'])} spawn(s) fora do componente (ignorados): {rep['dropped'][:6]}")
    # conferencia final: todo waypoint andavel e dentro do retangulo copiado
    for w in wps:
        assert w in region.walk, f"waypoint {w} nao e' andavel"
        assert x0 <= w[0] <= x1 and y0 <= w[1] <= y1 and w[2] in floors, f"waypoint {w} fora da instancia"
    per_floor = {z: sum(1 for w in wps if w[2] == z) for z in floors}
    print(f"  rota: {len(wps)} waypoints {per_floor}")
    return wps, entry, rep["keep"]


def shop_table(file):
    """itens do npcConfig.shop: o que ele vende (buy) e o que compra do jogador (sell)"""
    s = (ROOT / "npc" / file).read_text(encoding="utf-8", errors="ignore")
    sells, buys = [], []
    for m in re.finditer(r'\{\s*itemName = "([^"]+)",\s*clientId = (\d+)((?:,\s*(?:buy|sell) = \d+)+)\s*\}', s):
        name, cid, rest = m.group(1), int(m.group(2)), m.group(3)
        b = re.search(r"buy = (\d+)", rest)
        v = re.search(r"sell = (\d+)", rest)
        if b:
            sells.append((cid, name, int(b.group(1))))
        if v:
            buys.append((cid, name, int(v.group(1))))
    return sells, buys


def lua_pos(p):
    return f"Position({p[0]}, {p[1]}, {p[2]})"


def main():
    out = ["-- GERADO por tools/gen_autopilot_hunts.py — nao editar a mao (regerar depois de mudar spawns/NPCs)",
           "AutopilotHunts = AutopilotHunts or {}", ""]
    for h in HUNTS:
        print(f"{h['key']}:")
        inst = h.get("instance")
        floors = list(range(inst["floor"], inst["floor"] + inst.get("floors", 1))) if inst else [h["floor"]]
        # com instancia: a rota e os spawns cobrem TODO monstro do retangulo (o Helper ataca qualquer um)
        centers = spawn_centers(inst["bbox"], floors) if inst else spawn_centers(h["bbox"], h["floor"], h["monsters"])
        if h.get("route_from_map"):
            pts, entry, keep = map_route(h, centers)
            # so' nasce o que o jogador PODE encontrar: o retangulo pega de raspao corredores
            # vizinhos fechados (Grim Reaper, Ghoul, Skeleton — outra faixa de level). O ponto
            # e o spawntime continuam sendo os do XML, como no mapa; o que muda e' o recorte.
            trimmed = []
            for cx, cy, cz, r, entries in centers:
                keptEntries = [e for e in entries if (cx + e[1], cy + e[2], cz) in keep]
                if keptEntries:
                    trimmed.append((cx, cy, cz, r, keptEntries))
            fora = sum(len(e[4]) for e in centers) - sum(len(e[4]) for e in trimmed)
            print(f"  spawns: {sum(len(e[4]) for e in trimmed)} dentro do templo, {fora} de fora descartados")
            centers = trimmed
        else:
            pts, entry = route(h["temple"], [c[:3] for c in centers]), None
        all_names = sorted({e[0] for c in centers for e in c[4]})
        out.append(f'AutopilotHunts["{h["key"]}"] = {{')
        out.append(f'\tname = "{h["name"]}",')
        out.append(f'\tdescription = "{h["description"]}",')
        out.append(f'\ttown = "{h["town"]}",')
        out.append(f'\ttemple = {lua_pos(h["temple"])},')
        out.append(f'\tminLevel = {h["levels"][0]}, maxLevel = {h["levels"][1]},')
        out.append(f'\thpPotionPercent = {h["hpPotionPercent"]},')
        out.append("\t-- monstros que nascem na hunt (com instancia: todos os do retangulo, como no mapa)")
        out.append("\tmonsters = { " + ", ".join(f'["{m}"] = true' for m in (all_names if inst else h["monsters"])) + " },")
        out.append("\tsupplies = {")
        for sup in h["supplies"]:
            out.append(f'\t\t{{ id = {sup["id"]}, name = "{sup["name"]}", want = {sup["want"]}, min = {sup["min"]} }},')
        out.append("\t},")
        if h.get("shop"):
            sells, buys = shop_table(h["shop"]["file"])
            out.append(f'\tshop = {{ npc = "{h["shop"]["npc"]}", position = {lua_pos(h["shop"]["pos"])},')
            out.append("\t\t-- o que o NPC vende (id -> preco)")
            out.append("\t\tsells = { " + ", ".join(f"[{cid}] = {price}" for cid, _, price in sells) + " },")
            out.append("\t\t-- o que o NPC compra do jogador (id -> preco)")
            out.append("\t\tbuys = { " + ", ".join(f"[{cid}] = {price}" for cid, _, price in buys) + " },")
            out.append("\t},")
            print(f"  loja: vende {len(sells)} e compra {len(buys)} itens")
        if entry:
            out.append(f"\t-- onde o jogador e' largado dentro da copia")
            out.append(f"\tentry = {lua_pos(entry)},")
        if h.get("route_from_map"):
            out.append(f"\t-- {len(pts)} waypoints tirados do MAPA (tools/hunt_map.py): um por monstro do XML,")
            out.append("\t-- em ordem de caminhada por andar, com o tile da escada no meio da sequencia")
        else:
            out.append(f"\t-- {len(pts)} waypoints = centros de spawn dos monstros da hunt, em rota de vizinho mais proximo")
        out.append("\twaypoints = {")
        for p in pts:
            out.append(f"\t\t{lua_pos(p)},")
        out.append("\t},")
        if inst:
            bx0, by0, bx1, by1 = inst["bbox"]
            out.append("\t-- instancia: retangulo copiado para cada jogador (autopilot_instances.lua)")
            out.append(f"\tinstance = {{ x = {bx0}, y = {by0}, z = {inst['floor']}, width = {bx1 - bx0 + 1}, height = {by1 - by0 + 1}, floors = {inst.get('floors', 1)} }},")
            n_mon = sum(len(c[4]) for c in centers)
            out.append(f"\t-- {len(centers)} pontos de spawn do XML ({n_mon} monstros): nascem na instancia com o proprio spawntime, como no mapa")
            out.append("\tspawns = {")
            for cx, cy, cz, r, entries in centers:
                mons = ", ".join(f'{{ "{n}", {dx}, {dy}, {st} }}' for n, dx, dy, st in entries)
                out.append(f"\t\t{{ x = {cx}, y = {cy}, z = {cz}, radius = {r}, monsters = {{ {mons} }} }},")
            out.append("\t},")
        out.append("}")
        out.append("")
        print(f"  {len(pts)} waypoints, {len(all_names)} tipos de monstro, {sum(len(c[4]) for c in centers)} monstros")
    OUT.write_text("\n".join(out), encoding="utf-8")
    print("->", OUT)


if __name__ == "__main__":
    main()

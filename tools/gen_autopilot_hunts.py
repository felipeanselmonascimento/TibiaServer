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
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "server" / "data-otservbr-global"
SPAWNS = ROOT / "world" / "otservbr-monster.xml"
OTBM = ROOT / "world" / "otservbr.otbm"
ITEMS_XML = ROOT.parent / "data" / "items" / "items.xml"
APPEARANCES = str(ROOT.parents[1] / "client" / "data" / "things" / "1525" / "appearances-*.dat")
OUT = ROOT / "lib" / "core" / "autopilot_hunts.lua"

HAND_HUNTS = [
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
        # CONGELADA: a rota desta hunt foi ajustada A MAO no commit 4429fcbc (ordem dos nodes
        # + ancoras de andar) depois de gerada. Regerar produz outra ordem de waypoints, entao
        # o gerador COPIA o bloco que ja' esta' no autopilot_hunts.lua em vez de recalcular.
        # Para mexer nela de novo: tirar o "frozen", regerar e refazer o ajuste.
        "frozen": True,
        "name": "Yalahar - Cults",
        "description": "O templo dos cultistas sob o bairro dos magos. Tres andares, ligados por escadas.",
        "town": "YALAHAR",
        "temple": (32787, 31276, 7),
        "levels": (45, 90),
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
    # ------------------------------------------------------------------------------------
    # Faixa 100-130 pedida pelo Felipe (2026-09-13), da lista de hunts de sorcerer tirada
    # dos sites (TibiaVault, TibiaWiki). Cada area foi ACHADA no nosso mapa, nao copiada de
    # guia: a janela de 64x64 com mais spawns dos bichos da hunt no melhor andar, com 3 SQMs
    # de folga para as paredes entrarem na copia, e a entrada = tile andavel do componente
    # conexo mais perto do centro dos spawns (conferido com o tools/hunt_map.py). Todas sao
    # de UM andar: onde a janela pegava escada para outro andar, o outro andar nao entra —
    # sem tile do outro lado, o servidor nao move ninguem e a escada vira chao comum.
    # Templos = os do proprio .otbm (lista de towns no fim do arquivo).
    {
        "key": "banuta",
        "name": "Port Hope - Banuta",
        "description": "O andar mais fundo de Banuta: medusas, souleaters, hydras e serpent spawns.",
        "town": "PORT HOPE",
        "temple": (32594, 32745, 7),
        "levels": (110, 160),
        # 72/72 spawns alcancaveis; Medusa 26, Souleater 14, Hydra 9, Serpent Spawn 7, Eternal Guardian 5
        "instance": {"bbox": (32735, 32549, 32815, 32629), "floor": 15, "entry": (32775, 32590, 15)},
        "route_from_map": True,
    },
    {
        # O "Upper Spike" dos guias lista crystalcrusher/deepworm/diremaw. No nosso mapa os
        # crystalcrushers estao espalhados em cavernas de Kazordoon, misturados com earth
        # elemental e rato mutante; o grupo denso e conexo e' o de DIREMAW + DEEPWORM, a
        # leste de Darashia no andar 15 — e' ele que virou a hunt.
        "key": "spike",
        "name": "The Spike - Diremaws",
        "description": "O fundo da Spike: diremaws e deepworms.",
        "town": "DARASHIA",
        "temple": (33213, 32454, 1),
        "levels": (100, 140),
        # 84/84 spawns alcancaveis; Diremaw 42, Deepworm 33, Spit Nettle 6, Mole 3
        "instance": {"bbox": (33251, 32295, 33321, 32365), "floor": 15, "entry": (33284, 32329, 15)},
        "route_from_map": True,
    },
    {
        # ANDAR 9, nao o 10. O 10 tem a maior densidade de asura, mas 103 das 173 sao TRUE
        # asuras (9000 de vida, conteudo muito acima de 130): um Knight level 500 da sonda
        # morreu DUAS vezes em segundos ao entrar. O 9 e' o andar das asuras comuns
        # (~3000 de vida, 4100 de xp), que e' a Asura Palace da faixa 100-130 dos guias.
        "key": "asura",
        "name": "Port Hope - Asura Palace",
        "description": "O andar das asuras comuns: midnight, dawnfire e frost flower, com hellspawns.",
        "town": "PORT HOPE",
        "temple": (32594, 32745, 7),
        "levels": (110, 150),
        # 106/107 spawns alcancaveis; Midnight 52, Dawnfire 25, Frost Flower 13, Hellspawn 12, True 4
        "instance": {"bbox": (32809, 32736, 32879, 32806), "floor": 9, "entry": (32843, 32773, 9)},
        "route_from_map": True,
    },
    {
        "key": "krailos",
        "name": "Krailos - Werecreatures",
        "description": "Cavernas de Krailos: werewolves, werebears, wereboars e war wolves.",
        "town": "KRAILOS",
        "temple": (33657, 31665, 8),
        "levels": (90, 130),
        # 70/103 spawns alcancaveis — a caverna e' dividida em bolsoes; fica o maior
        "instance": {"bbox": (33397, 31527, 33503, 31613), "floor": 11, "entry": (33461, 31568, 11)},
        "route_from_map": True,
    },
    {
        "key": "glooth",
        "name": "Oramond - Glooth Bandits",
        "description": "O covil dos glooth bandits e brigands sob Oramond.",
        "town": "RATHLETON",
        "temple": (33594, 31899, 6),
        "levels": (100, 140),
        # 56/56 spawns alcancaveis; Glooth Bandit e Glooth Brigand
        "instance": {"bbox": (33643, 31940, 33713, 32010), "floor": 12, "entry": (33677, 31977, 12)},
        "route_from_map": True,
    },
    {
        "key": "wyrms",
        "name": "Darashia - Wyrms",
        "description": "Caverna de wyrms e elder wyrms.",
        "town": "DARASHIA",
        "temple": (33213, 32454, 1),
        "levels": (90, 130),
        # 88/88 spawns alcancaveis; Elder Wyrm 44, Wyrm 42
        "instance": {"bbox": (33044, 32351, 33114, 32421), "floor": 14, "entry": (33073, 32387, 14)},
        "route_from_map": True,
    },
]

# Hunts do TibiaWiki (level 15..300), achadas no nosso mapa pelo tools/wiki_hunts.py: mesma
# forma das de cima, em JSON. As feitas a mao vem primeiro e ganham no dedupe de area.
WIKI_HUNTS = Path(__file__).resolve().parent / "autopilot_hunts" / "wiki_hunts.json"
HUNTS = HAND_HUNTS + (json.loads(WIKI_HUNTS.read_text(encoding="utf-8")) if WIKI_HUNTS.exists() else [])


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
    # ordem em que a rota percorre os andares (default: descendo). Torre (Amazon) entra pelo
    # terreo e SOBE: o wiki_hunts.py manda `route_floors` invertido; a copia e' a mesma.
    floors = list(inst.get("route_floors") or range(inst["floor"], inst["floor"] + inst.get("floors", 1)))
    print(f"  lendo o mapa em x {x0}..{x1} y {y0}..{y1} z {floors[0]}..{floors[-1]} ...")
    tiles = hunt_map.read_region(str(OTBM), x0, y0, x1, y1)
    region_floorchange = hunt_map.load_floorchange(str(ITEMS_XML))
    region = hunt_map.Region(tiles, hunt_map.load_unpass(glob.glob(APPEARANCES)[0]), region_floorchange)
    entry = tuple(inst["entry"])
    # ESCADAS MORTAS (2026-09-13, "escada que nao sobe nem desce"): escada do componente cujo
    # destino nao entrou na copia. O copiador tira o item (ou troca o chao-escada); aqui a
    # flag some para a rota nao contar com ela. Recalculado para TODA hunt, inclusive as a mao.
    box = (x0, y0, x1, y1)
    # ate' convergir: tirar uma escada morta vira chao e o componente cresce — pode alcancar
    # OUTRA escada morta (o verificador pegou 1..5 sobrando por hunt na primeira versao)
    inst["dead_stairs"] = []
    for _ in range(8):
        comp0 = hunt_map.component_within(region, entry, floors, box)
        novas = hunt_map.dead_stairs(region, comp0, box, floors, region_floorchange)
        if not novas:
            break
        inst["dead_stairs"].extend(novas)
        for d in novas:
            region.flags.pop((d["x"], d["y"], d["z"]), None)
    if inst["dead_stairs"]:
        print(f"  {len(inst['dead_stairs'])} escada(s) morta(s) tirada(s) da copia")
    # um waypoint por MONSTRO do XML (nao por centro de spawn): e' o que faz a rota passar
    # onde o bicho nasce. Componente LIMITADO a instancia: o que so' se alcanca por um andar
    # que nao foi copiado nao entra na rota
    spawns = [(cx + dx, cy + dy, cz) for cx, cy, cz, _, entries in centers for _, dx, dy, _ in entries]
    wps, rep = hunt_map.floor_route(region, spawns, entry, floors, box)
    print(f"  componente conexo: {rep['component']} tiles;"
          f" {len(rep['stairs'])} escada(s) dentro dele")
    for a, b in rep["stairs"]:
        print(f"    escada {a[0]},{a[1]},{a[2]} -> {b[0]},{b[1]},{b[2]}")
    for z in rep.get("empty_floors", []):
        print(f"    andar z={z} sem tile alcancavel: fora da rota")
    for miss in rep.get("missing_links", []):
        print(f"    ATENCAO: sem escada de z={miss[0]} para z={miss[1]} — a rota nao fecha o circuito")
    if rep["dropped"]:
        print(f"    {len(rep['dropped'])} spawn(s) fora do componente (ignorados): {rep['dropped'][:6]}")
    # conferencia final: todo waypoint andavel e dentro do retangulo copiado
    for w in wps:
        assert w in region.walk, f"waypoint {w} nao e' andavel"
        assert w in comp0 or w in hunt_map.component_within(region, entry, floors, box), f"waypoint {w} fora do componente da entrada"
        assert x0 <= w[0] <= x1 and y0 <= w[1] <= y1 and w[2] in floors, f"waypoint {w} fora da instancia"
    per_floor = {z: sum(1 for w in wps if w[2] == z) for z in floors}
    print(f"  rota: {len(wps)} waypoints {per_floor}")
    return wps, entry, rep["keep"]


def lua_pos(p):
    return f"Position({p[0]}, {p[1]}, {p[2]})"


def main():
    out = ["-- GERADO por tools/gen_autopilot_hunts.py — nao editar a mao (regerar depois de mudar spawns ou o mapa)",
           "AutopilotHunts = AutopilotHunts or {}", ""]
    atual = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
    for h in HUNTS:
        print(f"{h['key']}:")
        if h.get("frozen"):
            # bloco ajustado a mao: copia do arquivo atual, byte a byte
            ini = atual.find(f'AutopilotHunts["{h["key"]}"] = {{')
            fim = atual.find("\n}\n", ini) if ini >= 0 else -1
            if ini < 0 or fim < 0:
                raise SystemExit(f"hunt congelada {h['key']} nao esta' no {OUT.name} — tirar o 'frozen' para gerar do zero")
            out.extend(atual[ini:fim + 2].split("\n"))
            out.append("")
            print("  congelada: bloco copiado do arquivo atual")
            continue
        inst = h.get("instance")
        floors = list(range(inst["floor"], inst["floor"] + inst.get("floors", 1))) if inst else [h["floor"]]
        # com instancia: a rota e os spawns cobrem TODO monstro do retangulo (o Helper ataca qualquer um)
        centers = spawn_centers(inst["bbox"], floors) if inst else spawn_centers(h["bbox"], h["floor"], h["monsters"])
        if h.get("route_from_map"):
            try:
                pts, entry, keep = map_route(h, centers)
            except (AssertionError, StopIteration, KeyError) as e:
                if h.get("wiki"):
                    # hunt da wiki com mapa que nao fecha: fica de fora, o resto do catalogo segue
                    print(f"  PULADA ({type(e).__name__}: {e})")
                    continue
                raise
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
        # cada hunt numa funcao propria: LuaJIT limita a 65536 constantes POR FUNCAO e, com
        # 300+ hunts do TibiaWiki num chunk so', o arquivo inteiro estourava esse teto
        out.append(f'AutopilotHunts["{h["key"]}"] = (function() return {{')
        out.append(f'\tname = "{h["name"]}",')
        out.append(f'\tdescription = "{h["description"]}",')
        out.append(f'\ttown = "{h["town"]}",')
        out.append(f'\ttemple = {lua_pos(h["temple"])},')
        out.append(f'\tminLevel = {h["levels"][0]}, maxLevel = {h["levels"][1]},')
        out.append("\t-- monstros que nascem na hunt (com instancia: todos os do retangulo, como no mapa)")
        out.append("\tmonsters = { " + ", ".join(f'["{m}"] = true' for m in (all_names if inst else h["monsters"])) + " },")
        if entry:
            out.append(f"\t-- onde o jogador e' largado dentro da copia")
            out.append(f"\tentry = {lua_pos(entry)},")
        if h.get("route_from_map"):
            out.append(f"\t-- {len(pts)} waypoints tirados do MAPA (tools/hunt_map.py): um por monstro do XML,")
            out.append("\t-- em ordem de caminhada por andar, com o tile da escada no meio da sequencia")
        else:
            out.append(f"\t-- {len(pts)} waypoints = centros de spawn dos monstros da hunt, em rota de vizinho mais proximo")
        out.append("\twaypoints = {")
        for i, p in enumerate(pts):
            prev = pts[i - 1] if i > 0 else None
            if prev is not None and prev[2] != p[2]:
                # ANCORA DE ANDAR (commit 4429fcbc): o 1o node depois de trocar de andar leva
                # `back` = o node anterior, que e' o tile da escada no andar de origem. Se o
                # cavebot mira esse node e o personagem ainda nao desceu/subiu, ele volta ate'
                # a escada em vez de reordenar o circuito. Antes o gerador nao sabia disso e
                # regerar APAGAVA as ancoras escritas a mao na Yalahar Cults.
                sentido = "desce" if p[2] > prev[2] else "sobe"
                out.append(f"\t\t-- {sentido} para o {p[2]} pela escada em {prev[0]},{prev[1]},{prev[2]}: se nao pisou nela, volta ate' la'")
                out.append(f"\t\t{{ pos = {lua_pos(p)}, back = {lua_pos(prev)} }},")
            else:
                out.append(f"\t\t{lua_pos(p)},")
        out.append("\t},")
        if inst:
            bx0, by0, bx1, by1 = inst["bbox"]
            out.append("\t-- instancia: retangulo copiado para cada jogador (autopilot_instances.lua)")
            out.append(f"\tinstance = {{ x = {bx0}, y = {by0}, z = {inst['floor']}, width = {bx1 - bx0 + 1}, height = {by1 - by0 + 1}, floors = {inst.get('floors', 1)} }},")
            if inst.get("dead_stairs"):
                out.append("\t-- escadas do componente cujo destino nao entrou na copia: o copiador tira o item")
                out.append("\t-- (ou troca o chao-escada por `ground`), senao ficava uma escada que nao sobe nem desce")
                out.append("\tdeadStairs = {")
                for d in inst["dead_stairs"]:
                    ids = ", ".join(str(i) for i in d["ids"])
                    g = f", ground = {d['ground']}" if d.get("ground") else ""
                    out.append(f"\t\t{{ x = {d['x']}, y = {d['y']}, z = {d['z']}, ids = {{ {ids} }}{g} }},")
                out.append("\t},")
            n_mon = sum(len(c[4]) for c in centers)
            out.append(f"\t-- {len(centers)} pontos de spawn do XML ({n_mon} monstros): nascem na instancia com o proprio spawntime, como no mapa")
            out.append("\tspawns = {")
            for cx, cy, cz, r, entries in centers:
                mons = ", ".join(f'{{ "{n}", {dx}, {dy}, {st} }}' for n, dx, dy, st in entries)
                out.append(f"\t\t{{ x = {cx}, y = {cy}, z = {cz}, radius = {r}, monsters = {{ {mons} }} }},")
            out.append("\t},")
        out.append("} end)()")
        out.append("")
        print(f"  {len(pts)} waypoints, {len(all_names)} tipos de monstro, {sum(len(c[4]) for c in centers)} monstros")
    OUT.write_text("\n".join(out), encoding="utf-8")
    print("->", OUT)


if __name__ == "__main__":
    main()

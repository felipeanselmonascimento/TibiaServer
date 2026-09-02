#!/usr/bin/env python3
"""Gera scripts/lib/linked_tasks_data.lua a partir do catalog.json (wiki do RubinOT).

O catalog.json foi extraido do chunk JS da pagina wiki.rubinot.com/en/linked-tasks
(page-*.js do Next.js carrega as 5 salas com criaturas, kills e recompensas).
Este gerador resolve nome de item -> id NOSSO (items.xml + customs instalados por
tools/add_rubinot_items.py, ver tools/rubinot_items/map.json) e escreve o catalogo
Lua completo: tasks, pools dos baus, lojas dos NPCs, posicoes e storages.

    python tools/linked_tasks/gen_data_lua.py
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "server", "data-otservbr-global", "lib", "core", "linked_tasks_data.lua")

clean = json.load(open(os.path.join(HERE, "catalog.json"), encoding="utf-8"))

# ---- name -> id do items.xml
xml = open(os.path.join(ROOT, "server", "data", "items", "items.xml"), encoding="utf-8", errors="replace").read()
name2id = {}
for m in re.finditer(r'<item id="(\d+)"[^>]*?name="([^"]*)"', xml):
    nm = m.group(2).strip().lower()
    if nm and nm not in name2id:
        name2id[nm] = int(m.group(1))

# customs instalados (id deles -> nosso) e oficiais sem entrada no items.xml
ALIAS = {
    "task coin": "TASKCOIN",
    "task coins": "TASKCOIN",
    "gold token": name2id.get("gold token"),
    "gold tokens": name2id.get("gold token"),
    "silver token": name2id.get("silver token"),
    "silver tokens": name2id.get("silver token"),
    "shard": name2id.get("shard"),
    "shards": name2id.get("shard"),
    "mystic bag": 55003,
    "roulette coin": 54270,
    "mini obelisk": 55288,
    "eternal mini obelisk": 55330,
    "stone of ascension": 55289,
    "eternal stone of ascension": 55331,
    "common mount box": 54286,
    "soul core bag": 55285,
    "oberon chest": 55279,
    "scarlett chest": 55280,
    "darklight heart": name2id.get("darklight heart") or 43855,
    "darklight hearts": name2id.get("darklight heart") or 43855,
    "tainted heart": name2id.get("tainted heart") or 43854,
    "tainted hearts": name2id.get("tainted heart") or 43854,
    "music box": name2id.get("music box") or 16244,
    "library ticket": name2id.get("library ticket") or 28791,
    "the lethal lissy's shirt": name2id.get("lethal lissy's shirt"),
}

unresolved = set()


def item_id(name):
    nm = name.strip().lower()
    if nm in ALIAS:
        v = ALIAS[nm]
        if v is None:
            unresolved.add(name)
        return v
    v = name2id.get(nm)
    if v is None:
        unresolved.add(name)
    return v


NUM = r"([\d.]+)"


def parse_reward(s):
    s = s.strip()
    m = re.match(rf"^{NUM} EXP x Rate$", s)
    if m:
        return {"exp": int(m.group(1).replace(".", ""))}
    m = re.match(rf"^{NUM} Gold Coins$", s, re.I)
    if m:
        return {"gold": int(m.group(1).replace(".", ""))}
    m = re.match(rf"^(\d+)x Exercise Weapon \({NUM} Charges\)$", s)
    if m:
        return {"exercise": int(m.group(2).replace(".", "")), "count": int(m.group(1))}
    m = re.match(r"^(\d+)x Prey Cards$", s)
    if m:
        return {"preycards": int(m.group(1))}
    m = re.match(r"^(\d+)x? Task Coins?$", s)
    if m:
        return {"coin": int(m.group(1))}
    m = re.match(r"^Random Item:\s*(.+)$", s)
    if m:
        ids = [item_id(nm.strip()) for nm in m.group(1).split(",")]
        return {"choice": [i for i in ids if i]}
    m = re.match(r"^(\d+)x?\s+(.+?)s?$", s)
    if m:
        count = int(m.group(1))
        base = m.group(2)
        if base.lower().endswith("prey card"):
            return {"preycards": count}
        iid = item_id(base) or item_id(base + "s")
        if iid == "TASKCOIN":
            return {"coin": count}
        if iid:
            return {"item": iid, "count": count}
    unresolved.add(s)
    return {"todo": s}


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def lua_reward(r):
    parts = []
    for k, v in r.items():
        if isinstance(v, list):
            parts.append(f"{k} = {{ {', '.join(map(str, v))} }}")
        elif isinstance(v, str):
            parts.append(f"{k} = {lua_str(v)}")
        else:
            parts.append(f"{k} = {v}")
    return "{ " + ", ".join(parts) + " }"


ROOM_ORDER = ["Lothlorien's Room", "Executioner's Room", "Morgul's Room", "Corrupted's Room", "N'Zoth's Room"]
COINS = {3: 54383, 4: 55286, 5: 55287}
CHESTS = {1: (55298, 55297), 2: (55300, 55299), 3: (55302, 55301), 4: (55304, 55303), 5: (55306, 55305)}

# pools dos baus por sala (wiki, aba "Rooms and rewards"; nomes -> nossos ids)
CHEST_POOLS = {
    1: {"guaranteed": [], "random": [54387, 55311, 54398, 55288, 55289, 55179, 54270, 55003, 55283, 55138]},
    2: {"guaranteed": [], "random": [54386, 54396, 55314, 55288, 55289, 55179, 54270, 55003, 55283, 55138]},
    3: {"guaranteed": [], "random": [55325, 54385, 54397, 55315, 55317, 55288, 55289, 55179, 54270, 54383]},
    4: {"guaranteed": [55330], "random": [55308, 55312, 55182, 55321, 55320, 55322, 55288, 55289, 54270, 55286]},
    5: {"guaranteed": [55331], "random": [55313, 55316, 55323, 55319, 55324, 55307, 55289, 54270, 55287]},
}

# lojas dos NPCs (precos em task coin da sala; wiki, tabela do NPC)
BOOSTED = [(55290, "boosted exercise axe"), (55291, "boosted exercise bow"), (55292, "boosted exercise club"),
           (55294, "boosted exercise rod"), (55296, "boosted exercise shield"), (55293, "boosted exercise sword"),
           (55295, "boosted exercise wand")]
NPC_SHOPS = {
    3: {"npc": "Morgul's Collector", "items": [(i, n, 4) for (i, n) in BOOSTED] + [
        (55003, "mystic bag", 3), (54270, "roulette coin", 4), (54397, "Morgul's backpack", 10),
        (55315, "Morgul's heart", 10), (55317, "Morgul's meal", 10), (54385, "Morgul's tapestry", 10),
        (55325, "Morgul's throne", 10)]},
    4: {"npc": "Corrupted Warrior", "items": [(i, n, 3) for (i, n) in BOOSTED] + [
        (55003, "mystic bag", 3), (54270, "roulette coin", 4), (55312, "corrupted backpack", 12),
        (55321, "corrupted chest", 12), (55322, "corrupted exercise dummy", 12), (55182, "corrupted skull", 12),
        (55320, "corrupted locker", 12), (55308, "corrupted tapestry", 12)]},
    5: {"npc": "N'Zoth Lackey", "items": [(i, n, 3) for (i, n) in BOOSTED] + [
        (55003, "mystic bag", 3), (54270, "roulette coin", 4), (55313, "N'Zoth backpack", 16),
        (55316, "N'Zoth essence", 16), (55323, "N'Zoth locker", 16), (55319, "N'Zoth mailbox", 16),
        (55324, "N'Zoth reward shrine", 16), (55307, "N'Zoth tapestry", 16)]},
}


# ---- geografia real (regiao deles importada do cache OTDH: 11840..12287 x 11840..12543).
# As "rooms" sao ilhas/torres flutuantes tematicas em z2..z6. Os baus (5529x) e as
# pedras-de-scroll (55332..55351, uma por task, arte tematica por sala) JA ESTAO no
# mapa importado — o sistema so registra Actions/MoveEvents por posicao. A ordem das
# tasks segue a ordem de leitura (z, y, x) das pedras, varridas do proprio .otbm.
ROOM_STONES = {
    1: [(11924, 12327, 3), (11929, 12330, 3), (11935, 12330, 3), (11940, 12327, 3), (11940, 12331, 3),
        (11924, 12331, 3), (11917, 12335, 3), (11924, 12335, 3), (11940, 12335, 3), (11948, 12335, 3),
        (11917, 12339, 3), (11948, 12339, 3), (11917, 12343, 3), (11948, 12343, 3), (11924, 12347, 3),
        (11940, 12347, 3), (11924, 12351, 3), (11940, 12351, 3), (11929, 12349, 3), (11935, 12349, 3)],
    2: [(12040, 12327, 2), (12049, 12327, 2), (12041, 12334, 2), (12048, 12334, 2), (12031, 12335, 2),
        (12058, 12335, 2), (12025, 12341, 2), (12064, 12341, 2), (12033, 12342, 2), (12056, 12342, 2),
        (12033, 12348, 2), (12056, 12348, 2), (12025, 12349, 2), (12064, 12349, 2), (12031, 12354, 2),
        (12058, 12354, 2), (12041, 12356, 2), (12048, 12356, 2), (12040, 12362, 2), (12049, 12362, 2)],
    3: [(12148, 12347, 3), (12156, 12347, 3), (12189, 12347, 3), (12197, 12347, 3), (12159, 12351, 3),
        (12167, 12351, 3), (12178, 12351, 3), (12186, 12351, 3), (12148, 12354, 3), (12197, 12354, 3),
        (12161, 12359, 3), (12169, 12359, 3), (12176, 12359, 3), (12184, 12359, 3), (12167, 12374, 4),
        (12179, 12374, 4), (12168, 12379, 4), (12178, 12379, 4), (12171, 12381, 4), (12176, 12381, 4)],
    4: [(12014, 12454, 4), (12016, 12454, 4), (12053, 12454, 4), (12055, 12454, 4), (12008, 12457, 4),
        (12061, 12457, 4), (12008, 12463, 4), (12061, 12463, 4), (12014, 12465, 4), (12016, 12465, 4),
        (12053, 12465, 4), (12055, 12465, 4), (12033, 12454, 6), (12037, 12454, 6), (12033, 12458, 6),
        (12037, 12458, 6), (12033, 12464, 6), (12037, 12464, 6)],
    5: [(11909, 12426, 3), (11898, 12438, 3), (11922, 12438, 3), (11898, 12459, 3), (11920, 12458, 3),
        (11904, 12435, 4), (11913, 12435, 4), (11924, 12443, 4), (11893, 12444, 4), (11893, 12451, 4),
        (11924, 12452, 4), (11905, 12462, 4), (11912, 12462, 4), (11904, 12450, 5), (11912, 12450, 5),
        (11908, 12442, 5)],
}
CHEST_POS = {1: (11932, 12339, 3), 2: (12045, 12324, 2), 3: (12173, 12349, 3), 4: (12035, 12451, 6), 5: (11909, 12460, 4)}
ROOM_ARRIVAL = {1: (11932, 12333, 3), 2: (12045, 12334, 2), 3: (12173, 12357, 3), 4: (12034, 12474, 4), 5: (11909, 12466, 4)}
ROOM_EXIT = {1: (11932, 12346, 3), 2: (12045, 12354, 2), 3: (12165, 12357, 3), 4: (12042, 12474, 4), 5: (11915, 12466, 4)}
# aneis elementais do salao da ilha-hub (z7): pisar entra na sala (verde=1 ... azul=5)
RINGS = {1: (12201, 12437, 7), 2: (12198, 12436, 7), 3: (12195, 12435, 7), 4: (12192, 12436, 7), 5: (12189, 12437, 7)}
HUB_ARRIVAL = (12195, 12441, 7)
HUB_RETURN = (12187, 12440, 7)
NPC_POS = {3: (12174, 12352, 3), 4: (12036, 12456, 6), 5: (11911, 12462, 4)}

missing_creatures = set()
out = []
out.append("-- Linked Tasks (port RubinOT) - GERADO por tools/linked_tasks/gen_data_lua.py")
out.append("-- a partir de tools/linked_tasks/catalog.json (extraido do wiki deles). Nao editar na mao:")
out.append("-- mude o gerador/catalogo e rode de novo. Recompensas: exp = base x rateExp; gold no banco;")
out.append("-- itens pelo inbox. Posicoes: regiao deles importada do cache (ilha-hub 12105..12280 z7,")
out.append("-- rooms flutuantes z2..z6); pedras-de-scroll e baus ja existem no mapa.")
out.append("LinkedTasks = LinkedTasks or {}")
out.append("")
out.append("LinkedTasks.Storage = {")
out.append("\tstarted = 61310000, -- quest log ligado")
out.append("\tactiveRoom = 61310001,")
out.append("\tactiveTask = 61310002,")
out.append("\tkills = 61310003,")
out.append("\trepeatMode = 61310004,")
out.append("\troomUnlocked = 61310010, -- +sala (1..5): maior task destravada")
out.append("\troomDoneMask = 61310020, -- +sala: bitmask de primeiras conclusoes")
out.append("\tchestClaimed = 61310030, -- +sala: bau final ja aberto")
out.append("}")
out.append("")
out.append("-- fluxo real do RubinOT: museu (2o andar da guild, z5) -> portal -> salao da")
out.append("-- ilha-hub (z7, regiao importada) -> 5 aneis elementais -> rooms tematicas.")
out.append("-- O anel da sala N so aceita quem completou a sala N-1 (mensagem no stepin).")
out.append("LinkedTasks.Portal = {")
out.append("\t-- portal do museu da guild (glow 29980 no carpete, SQM apontado pelo Felipe;")
out.append("\t-- o glow 55364 da pilha de ouro e' so decoracao)")
out.append("\tentry = { from = { x = 32206, y = 32312, z = 5 }, to = { x = %d, y = %d, z = %d } }," % HUB_ARRIVAL)
out.append("\t-- volta do salao para o museu (cai ao lado do portal)")
out.append("\texit = { from = { x = %d, y = %d, z = %d }, to = { x = 32206, y = 32313, z = 5 } }," % HUB_RETURN)
out.append("}")
out.append("LinkedTasks.PortalItemId = 1949")
out.append("LinkedTasks.HubArrival = { x = %d, y = %d, z = %d }" % HUB_ARRIVAL)
out.append("-- a subida ao museu e' pelas escadas nativas da guild deles (rampas no z6 em")
out.append("-- 32194-95/32198-99,32311 -> degraus 469 no z5) — sem lift artificial")
out.append("")
out.append("LinkedTasks.Rooms = {")
for ri, room in enumerate(ROOM_ORDER, 1):
    tasks = clean[room]
    closed, opened = CHESTS[ri]
    pool = CHEST_POOLS[ri]
    cx, cy, cz = CHEST_POS[ri]
    out.append(f"\t[{ri}] = {{")
    out.append(f"\t\tname = {lua_str(room)},")
    out.append(f"\t\tcoinId = {COINS.get(ri, 'nil')},")
    out.append(f"\t\tchestClosedId = {closed},")
    out.append(f"\t\tchestOpenId = {opened},")
    out.append(f"\t\tchestPos = {{ x = {cx}, y = {cy}, z = {cz} }},")
    out.append("\t\tchestGuaranteed = { " + ", ".join(map(str, pool["guaranteed"])) + " },")
    out.append("\t\tchestRandom = { " + ", ".join(map(str, pool["random"])) + " },")
    out.append("\t\tring = { x = %d, y = %d, z = %d }," % RINGS[ri])
    out.append("\t\tarrival = { x = %d, y = %d, z = %d }," % ROOM_ARRIVAL[ri])
    out.append("\t\texitPad = { x = %d, y = %d, z = %d }," % ROOM_EXIT[ri])
    pos = ROOM_STONES[ri]
    assert len(pos) == len(tasks), (ri, len(pos), len(tasks))
    out.append("\t\tscrolls = {")
    for (x, y, z) in pos:
        out.append(f"\t\t\t{{ x = {x}, y = {y}, z = {z} }},")
    out.append("\t\t},")
    if ri in NPC_SHOPS:
        nx, ny, nz = NPC_POS[ri]
        out.append(f"\t\tnpc = {lua_str(NPC_SHOPS[ri]['npc'])},")
        out.append(f"\t\tnpcPos = {{ x = {nx}, y = {ny}, z = {nz} }},")
    out.append("\t\ttasks = {")
    for ti, t in enumerate(tasks, 1):
        creatures = []
        for c in t["creatures"]:
            creatures.append(c)
        first = [parse_reward(r) for r in t["first_rewards"]]
        rep = [parse_reward(r) for r in (t["repeat_rewards"] or [])]
        out.append(f"\t\t\t[{ti}] = {{")
        out.append(f"\t\t\t\tname = {lua_str(t['name'])},")
        out.append(f"\t\t\t\tkills = {t['kills']},")
        out.append("\t\t\t\tcreatures = { " + ", ".join(lua_str(c) for c in creatures) + " },")
        out.append("\t\t\t\tfirstRewards = { " + ", ".join(lua_reward(r) for r in first) + " },")
        out.append("\t\t\t\trepeatRewards = { " + ", ".join(lua_reward(r) for r in rep) + " },")
        out.append("\t\t\t},")
    out.append("\t\t},")
    out.append("\t},")
out.append("}")
out.append("")
out.append("-- lojas por task coin (precos da tabela do wiki)")
out.append("LinkedTasks.NpcShops = {")
for ri, shop in NPC_SHOPS.items():
    out.append(f"\t[{ri}] = {{")
    for (iid, nm, price) in shop["items"]:
        out.append(f"\t\t{{ itemId = {iid}, itemName = {lua_str(nm)}, price = {price} }},")
    out.append("\t},")
out.append("}")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
print("nao resolvidos:", sorted(unresolved))
print("->", os.path.normpath(OUT), len(out), "linhas")

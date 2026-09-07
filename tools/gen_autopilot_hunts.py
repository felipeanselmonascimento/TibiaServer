"""Gera server/data-otservbr-global/lib/core/autopilot_hunts.lua a partir do datapack.

Uma "hunt" do autopilot = templo + loja (NPC que vende potion e compra loot) + a
lista de monstros que o personagem pode caçar + waypoints. Os waypoints saem dos
CENTROS de spawn do otservbr-monster.xml (todo centro de spawn é SQM andável),
ordenados por vizinho mais próximo a partir do templo — assim o personagem
percorre a hunt inteira sem cruzar o mapa à toa.

    python tools/gen_autopilot_hunts.py
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "server" / "data-otservbr-global"
SPAWNS = ROOT / "world" / "otservbr-monster.xml"
OUT = ROOT / "lib" / "core" / "autopilot_hunts.lua"

HUNTS = [
    {
        "key": "newhaven",
        "name": "Newhaven - Muglex",
        "description": "Os muglex da superficie de Newhaven. Para quem acabou de nascer.",
        "town": "NEWHAVEN",
        "temple": (32544, 32515, 7),
        "levels": (1, 15),
        "bbox": (32500, 32400, 32640, 32530),
        "floor": 7,
        "monsters": ["Muglex Clan Footman", "Muglex Clan Assassin"],
        "shop": {"npc": "Avriel", "file": "avriel.lua", "pos": (32554, 32505, 7)},
        "supplies": [
            # item, quantidade alvo, minimo para sair de novo
            {"id": 266, "name": "health potion", "want": 5, "min": 1},
        ],
        "hpPotionPercent": 50,
    },
]


def spawn_centers(bbox, floor, monsters):
    x0, y0, x1, y1 = bbox
    want = set(monsters)
    s = SPAWNS.read_text(encoding="utf-8", errors="ignore")
    pts = []
    for m in re.finditer(r'<monster centerx="(\d+)" centery="(\d+)" centerz="(\d+)" radius="(\d+)"\s*>(.*?)</monster>', s, re.S):
        cx, cy, cz = int(m.group(1)), int(m.group(2)), int(m.group(3))
        if cz != floor or not (x0 <= cx <= x1 and y0 <= cy <= y1):
            continue
        names = [n for n in re.findall(r'<monster\s+name="([^"]+)"', m.group(5)) if n in want]
        if names:
            pts.append((cx, cy, cz))
    return pts


def route(start, pts):
    """vizinho mais proximo a partir do templo (bom o bastante para uma ilha)"""
    left = list(pts)
    cur = start
    out = []
    while left:
        nxt = min(left, key=lambda p: max(abs(p[0] - cur[0]), abs(p[1] - cur[1])))
        left.remove(nxt)
        out.append(nxt)
        cur = nxt
    return out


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
        pts = route(h["temple"], spawn_centers(h["bbox"], h["floor"], h["monsters"]))
        sells, buys = shop_table(h["shop"]["file"])
        out.append(f'AutopilotHunts["{h["key"]}"] = {{')
        out.append(f'\tname = "{h["name"]}",')
        out.append(f'\tdescription = "{h["description"]}",')
        out.append(f'\ttown = "{h["town"]}",')
        out.append(f'\ttemple = {lua_pos(h["temple"])},')
        out.append(f'\tminLevel = {h["levels"][0]}, maxLevel = {h["levels"][1]},')
        out.append(f'\thpPotionPercent = {h["hpPotionPercent"]},')
        out.append("\tmonsters = { " + ", ".join(f'["{m}"] = true' for m in h["monsters"]) + " },")
        out.append("\tsupplies = {")
        for sup in h["supplies"]:
            out.append(f'\t\t{{ id = {sup["id"]}, name = "{sup["name"]}", want = {sup["want"]}, min = {sup["min"]} }},')
        out.append("\t},")
        out.append(f'\tshop = {{ npc = "{h["shop"]["npc"]}", position = {lua_pos(h["shop"]["pos"])},')
        out.append("\t\t-- o que o NPC vende (id -> preco)")
        out.append("\t\tsells = { " + ", ".join(f"[{cid}] = {price}" for cid, _, price in sells) + " },")
        out.append("\t\t-- o que o NPC compra do jogador (id -> preco)")
        out.append("\t\tbuys = { " + ", ".join(f"[{cid}] = {price}" for cid, _, price in buys) + " },")
        out.append("\t},")
        out.append(f"\t-- {len(pts)} waypoints = centros de spawn dos monstros da hunt, em rota de vizinho mais proximo")
        out.append("\twaypoints = {")
        for p in pts:
            out.append(f"\t\t{lua_pos(p)},")
        out.append("\t},")
        out.append("}")
        out.append("")
        print(f"{h['key']}: {len(pts)} waypoints, loja vende {len(sells)} e compra {len(buys)} itens")
    OUT.write_text("\n".join(out), encoding="utf-8")
    print("->", OUT)


if __name__ == "__main__":
    main()

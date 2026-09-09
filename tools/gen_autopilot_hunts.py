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
]


def spawn_centers(bbox, floor, monsters=None):
    """centros de spawn: (x, y, z, raio, [(nome, dx, dy, spawntime)]) — com `monsters` filtra por nome;
    sem filtro (instancia) traz TODO spawn do XML dentro do retangulo, como no mapa real"""
    x0, y0, x1, y1 = bbox
    want = set(monsters) if monsters else None
    s = SPAWNS.read_text(encoding="utf-8", errors="ignore")
    pts = []
    for m in re.finditer(r'<monster centerx="(\d+)" centery="(\d+)" centerz="(\d+)" radius="(\d+)"\s*>(.*?)</monster>', s, re.S):
        cx, cy, cz, r = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
        if cz != floor or not (x0 <= cx <= x1 and y0 <= cy <= y1):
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
        inst = h.get("instance")
        # com instancia: a rota e os spawns cobrem TODO monstro do retangulo (o Helper ataca qualquer um)
        centers = spawn_centers(inst["bbox"], inst["floor"]) if inst else spawn_centers(h["bbox"], h["floor"], h["monsters"])
        pts = route(h["temple"], [c[:3] for c in centers])
        all_names = sorted({e[0] for c in centers for e in c[4]})
        sells, buys = shop_table(h["shop"]["file"])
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
        if inst:
            bx0, by0, bx1, by1 = inst["bbox"]
            out.append("\t-- instancia: retangulo copiado para cada jogador (autopilot_instances.lua)")
            out.append(f"\tinstance = {{ x = {bx0}, y = {by0}, z = {inst['floor']}, width = {bx1 - bx0 + 1}, height = {by1 - by0 + 1} }},")
            n_mon = sum(len(c[4]) for c in centers)
            out.append(f"\t-- {len(centers)} pontos de spawn do XML ({n_mon} monstros): nascem na instancia com o proprio spawntime, como no mapa")
            out.append("\tspawns = {")
            for cx, cy, cz, r, entries in centers:
                mons = ", ".join(f'{{ "{n}", {dx}, {dy}, {st} }}' for n, dx, dy, st in entries)
                out.append(f"\t\t{{ x = {cx}, y = {cy}, z = {cz}, radius = {r}, monsters = {{ {mons} }} }},")
            out.append("\t},")
        out.append("}")
        out.append("")
        print(f"{h['key']}: {len(pts)} waypoints, {len(all_names)} tipos de monstro, loja vende {len(sells)} e compra {len(buys)} itens")
    OUT.write_text("\n".join(out), encoding="utf-8")
    print("->", OUT)


if __name__ == "__main__":
    main()

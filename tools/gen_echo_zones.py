"""Gera a tabela de zonas dos Echo Raids (Summer Update 2026) a partir do map.dat
oficial + do otservbr-monster.xml.

No oficial nasce UM eco por subarea. O map.dat do client oficial so tem geometria
(retangulo x,y,w,h no z=7) para as subareas de superficie que tem discovery — 209.
O que fica fora delas (subsolo inteiro, ilhas sem discovery) vira "celula": grade de
CELL x CELL SQM com os andares fundidos, para que uma caverna de 5 andares nao renda 5
ecos. Com CELL=256 saem ~210 zonas com spawn no mapa atual, a mesma ordem de grandeza
do oficial (o Felipe barrou "um por spawn zone": 52 mil).

Para cada zona a tabela guarda os candidatos a eco: nome do monstro + ate MAX_POS
posicoes absolutas de spawn. O filtro de ocorrencia (common/uncommon, com bestiario)
fica no Lua em runtime, via MonsterType — o XML nao sabe disso.

Uso:
    python tools/gen_echo_zones.py            # escreve data-otservbr-global/scripts/lib/echo_raid_zones.lua
    python tools/gen_echo_zones.py --cell 384 # celulas maiores = menos ecos no subsolo
"""

import argparse
import glob
import os
import random
import re
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OFFICIAL = os.environ.get(
    "TIBIA_OFFICIAL_ASSETS",
    os.path.join(os.environ.get("LOCALAPPDATA", ""), "Tibia", "packages", "Tibia", "assets"),
)
SPAWN_XML = os.path.join(ROOT, "server", "data-otservbr-global", "world", "otservbr-monster.xml")
OUT = os.path.join(ROOT, "server", "data-otservbr-global", "scripts", "lib", "echo_raid_zones.lua")
MAX_POS = 12


def varint(b, i):
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 0x7F) << s
        s += 7
        if not c & 0x80:
            return r, i


def walk(buf):
    i = 0
    while i < len(buf):
        k, i = varint(buf, i)
        f, w = k >> 3, k & 7
        if w == 0:
            v, i = varint(buf, i)
        elif w == 2:
            n, i = varint(buf, i)
            v = buf[i:i + n]
            i += n
        elif w == 5:
            v = buf[i:i + 4]
            i += 4
        elif w == 1:
            v = buf[i:i + 8]
            i += 8
        else:
            raise ValueError(f"wire {w}")
        yield f, w, v


def fields(buf):
    return {f: v for f, w, v in walk(buf)}


def load_mapdat():
    """(nomes das subareas por id, retangulos por id no z=7)."""
    path = glob.glob(os.path.join(OFFICIAL, "map-*.dat"))
    if not path:
        raise SystemExit(f"map.dat oficial nao encontrado em {OFFICIAL} (TIBIA_OFFICIAL_ASSETS)")
    data = open(path[0], "rb").read()
    names, rects = {}, defaultdict(list)
    for f, w, v in walk(data):
        if w != 2:
            continue
        if f == 1:                                   # area/subarea: 1=id 2=nome 3=tipo(1 area,2 subarea)
            F = fields(v)
            names[F[1]] = (F[2].decode("utf-8", "replace"), F.get(3))
        elif f == 3:                                 # imagem de subarea: 2=pos 4=w 5=h 6=subarea id
            F = fields(v)
            if 6 in F:
                pos = fields(F[2])
                rects[F[6]].append((pos[1], pos[2], pos[3], F[4], F[5]))
    return names, rects


def load_spawns():
    """[(cx, cy, cz, radius, [(nome, x, y, z), ...])]."""
    xml = open(SPAWN_XML, encoding="utf-8", errors="ignore").read()
    out = []
    for m in re.finditer(r'<monster centerx="(\d+)" centery="(\d+)" centerz="(\d+)" radius="(\d+)"\s*>(.*?)</monster>', xml, re.S):
        cx, cy, cz, r = (int(m.group(i)) for i in range(1, 5))
        mons = []
        for mm in re.finditer(r'<monster name="([^"]+)" x="(-?\d+)" y="(-?\d+)" z="(\d+)"', m.group(5)):
            mons.append((mm.group(1), cx + int(mm.group(2)), cy + int(mm.group(3)), int(mm.group(4))))
        out.append((cx, cy, cz, r, mons))
    return out


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cell", type=int, default=256, help="lado da celula (SQM) fora das subareas oficiais")
    ap.add_argument("--seed", type=int, default=2026)
    ap.add_argument("--out", default=OUT)
    a = ap.parse_args()
    random.seed(a.seed)

    names, rects = load_mapdat()
    spawns = load_spawns()

    zones = {}                                   # key -> {name, kind, rects, monsters{name:[pos]}}
    stats = defaultdict(int)
    for cx, cy, cz, r, mons in spawns:
        key = None
        if cz == 7:
            for sid, rl in rects.items():
                for (rx, ry, rz, rw, rh) in rl:
                    if rx <= cx < rx + rw and ry <= cy < ry + rh:
                        key = f"subarea-{sid}"
                        if key not in zones:
                            zones[key] = dict(name=names.get(sid, ("?",))[0], kind="subarea",
                                              rects=[(x, y, w, h) for (x, y, z, w, h) in rl], monsters=defaultdict(list))
                        break
                if key:
                    break
        if not key:
            gx, gy = cx // a.cell, cy // a.cell
            key = f"cell-{gx}-{gy}"
            if key not in zones:
                zones[key] = dict(name=f"cell {gx},{gy}", kind="cell", rects=[], monsters=defaultdict(list))
        stats[zones[key]["kind"]] += 1
        for (nm, x, y, z) in mons:
            zones[key]["monsters"][nm].append((x, y, z))

    lines = [
        "-- GERADO por tools/gen_echo_zones.py — nao editar a mao.",
        f"-- {len(zones)} zonas ({sum(1 for z in zones.values() if z['kind']=='subarea')} subareas oficiais do map.dat no z=7 +",
        f"-- {sum(1 for z in zones.values() if z['kind']=='cell')} celulas de {a.cell}x{a.cell} SQM com andares fundidos), "
        f"{len(spawns)} spawn zones do otservbr-monster.xml.",
        "-- Cada zona rende UM eco por vez; candidatos = nome do monstro + posicoes de spawn.",
        f"ECHO_RAID_CELL_SIZE = {a.cell}",
        "EchoRaidZones = {",
    ]
    total_pos = 0
    for key in sorted(zones):
        z = zones[key]
        lines.append(f"\t[{lua_str(key)}] = {{ name = {lua_str(z['name'])}, kind = {lua_str(z['kind'])},")
        if z["rects"]:
            lines.append("\t\trects = { " + ", ".join(f"{{{x}, {y}, {w}, {h}}}" for (x, y, w, h) in z["rects"]) + " },")
        lines.append("\t\tmonsters = {")
        for nm in sorted(z["monsters"]):
            pos = z["monsters"][nm]
            if len(pos) > MAX_POS:
                pos = random.sample(pos, MAX_POS)
            total_pos += len(pos)
            lines.append(f"\t\t\t[{lua_str(nm)}] = {{ " + ", ".join(f"{{{x}, {y}, {zz}}}" for (x, y, zz) in pos) + " },")
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    open(a.out, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print(f"{len(zones)} zonas ({stats['subarea']} spawn zones em subarea oficial, {stats['cell']} em celula), "
          f"{total_pos} posicoes -> {os.path.relpath(a.out, ROOT)} ({os.path.getsize(a.out)//1024} KB)")


if __name__ == "__main__":
    main()

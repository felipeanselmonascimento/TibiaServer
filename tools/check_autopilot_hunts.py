"""Confere cada hunt do autopilot contra o MAPA, uma a uma ("byte a byte", pedido do Felipe
2026-09-13 depois de ver instancia com caverna cortada ao meio e escada que nao subia).

Para cada hunt de tools/gen_autopilot_hunts.HUNTS (a mao + wiki_hunts.json), le' o
retangulo da instancia (+1 de borda) em todos os andares copiados, aplica as escadas
mortas (deadStairs: o copiador tira o item / troca o chao) e mede:

  spawns    quantos monstros do XML dentro da instancia o personagem alcanca a pe' a
            partir da entrada (escadas incluidas) — o resto nasce onde ele nao chega
  escadas   escadas do componente: quantas funcionam (destino dentro da copia) e quantas
            continuam MORTAS depois do deadStairs (tem que ser 0)
  rota      a rota fecha? (floor_route sem elo faltando entre andares consecutivos)
  recorte   tiles do componente encostados em chao andavel que ficou FORA da instancia
            (caverna cortada ao meio: quanto maior, pior; 0 = caverna inteira)
  fora      waypoints/entrada fora do componente (tem que ser 0)

    python tools/check_autopilot_hunts.py            # tabela + resumo; sai com 1 se alguma falhar
    python tools/check_autopilot_hunts.py --only X   # so' as hunts cujo key contem X
"""
from __future__ import annotations

import argparse
import glob
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import gen_autopilot_hunts as G  # noqa: E402
import hunt_map  # noqa: E402
from hunt_map import component_within  # noqa: E402


def inside(k, box, floors):
    return box[0] <= k[0] <= box[2] and box[1] <= k[1] <= box[3] and k[2] in floors

LUA = G.OUT


def lua_hunts():
    """{key: (entry, waypoints, deadStairs)} lidos do autopilot_hunts.lua gerado"""
    if not LUA.exists():
        return {}
    text = LUA.read_text(encoding="utf-8")
    out = {}
    for m in re.finditer(r'AutopilotHunts\["([^"]+)"\] = (?:\(function\(\) return )?\{(.*?)\n\}(?: end\)\(\))?\n', text, re.S):
        key, body = m.group(1), m.group(2)
        e = re.search(r"entry = Position\((\d+), (\d+), (\d+)\)", body)
        wp = re.search(r"waypoints = \{(.*?)\n\t\},", body, re.S)
        wps = [tuple(int(v) for v in t) for t in re.findall(r"Position\((\d+), (\d+), (\d+)\)", wp.group(1))] if wp else []
        dead = re.findall(r"\{ x = (\d+), y = (\d+), z = (\d+), ids = \{ ([\d, ]*) \}(?:, ground = (\d+))? \}", body)
        out[key] = (tuple(int(v) for v in e.groups()) if e else None, wps, dead)
    return out


def check(h, lua, unpass, floorchange):
    inst = h["instance"]
    x0, y0, x1, y1 = inst["bbox"]
    floors = list(inst.get("route_floors") or range(inst["floor"], inst["floor"] + inst.get("floors", 1)))
    fset = set(floors)
    tiles = hunt_map.read_region(str(G.OTBM), x0 - 1, y0 - 1, x1 + 1, y1 + 1)
    region = hunt_map.Region(tiles, unpass, floorchange)
    # escadas mortas: o copiador tira o item de escada (ou troca o chao) -> aqui some a flag.
    # A lista que vale e' a do LUA gerado (o gerador recalcula para toda hunt, ate' as a mao);
    # a do spec (wiki_hunts.json) e' so' a primeira estimativa
    dead_list = [(int(x), int(y), int(z)) for x, y, z, _, _ in lua[2]] if lua else         [(d["x"], d["y"], d["z"]) for d in inst.get("dead_stairs", [])]
    for k in dead_list:
        region.flags.pop(k, None)
    entry = tuple(inst["entry"])
    box = (x0, y0, x1, y1)
    comp = component_within(region, entry, fset, box) if entry in region.walk else set()
    # spawns do XML dentro da instancia
    centers = G.spawn_centers(inst["bbox"], fset)
    pts = [(cx + dx, cy + dy, cz) for cx, cy, cz, _, entries in centers for _, dx, dy, _ in entries]
    snapped = [region.nearest_walkable(p) for p in pts]
    reached = sum(1 for s in snapped if s is not None and s in comp)
    # escadas do componente
    ok_st, dead_st = 0, 0
    for k in comp:
        if k in region.flags:
            d = region.dest(k)
            if d is not None and d in region.walk and inside(d, box, fset):
                ok_st += 1
            else:
                dead_st += 1
    # rota fecha?
    _, rep = hunt_map.floor_route(region, pts, entry, floors) if comp else (None, {"missing_links": ["sem entrada"]})
    missing = len(rep.get("missing_links", []))
    # recorte
    cut = 0
    for k in comp:
        x, y, z = k
        if any((x + dx, y + dy, z) in region.walk and not inside((x + dx, y + dy, z), box, fset)
               for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            cut += 1
    # waypoints do Lua
    fora = 0
    if lua:
        e, wps, _ = lua
        fora = sum(1 for w in wps if w not in comp) + (0 if e is None or e in comp else 1)
    size = f"{x1 - x0 + 1}x{y1 - y0 + 1}x{len(floors)}"
    return dict(size=size, comp=len(comp), spawns=reached, total=len(pts), ok_st=ok_st, dead=dead_st, missing=missing, cut=cut, fora=fora)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only")
    a = ap.parse_args()
    unpass = hunt_map.load_unpass(glob.glob(G.APPEARANCES)[0])
    floorchange = hunt_map.load_floorchange(str(G.ITEMS_XML))
    lua = lua_hunts()
    bad = 0
    print(f"{'hunt':42s} {'tamanho':12s} {'comp':>6s} {'spawns':>9s} {'escadas ok/mortas':>18s} {'rota':>6s} {'recorte':>8s} {'fora':>5s}")
    for h in G.HUNTS:
        if not h.get("instance") or (a.only and a.only not in h["key"]):
            continue
        if "entry" not in h["instance"]:
            print(f"{h['key'][:42]:42s} (hunt plana, sem entrada no mapa: nao conferida)")
            continue
        r = check(h, lua.get(h["key"]), unpass, floorchange)
        flag = r["dead"] or r["missing"] or r["fora"] or r["spawns"] < 10
        bad += 1 if flag else 0
        print(f"{h['key'][:42]:42s} {r['size']:12s} {r['comp']:6d} {r['spawns']:4d}/{r['total']:<4d} {r['ok_st']:8d}/{r['dead']:<9d} "
              f"{'ok' if not r['missing'] else 'ABERTA':>6s} {r['cut']:8d} {r['fora']:5d} {'  <-- CONFERIR' if flag else ''}", flush=True)
    print(f"\n{bad} hunt(s) com problema")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()

"""Gera client/data/rubinot_regions.lua a partir de
client/mods/game_realminimap/regions.lua: os 175 retangulos clicaveis do mapa da
cyclopedia, cada um com o areaId = id da subarea (do nome do arquivo `subarea-NNNN`).

    python tools/mapareas/gen_regions.py
"""
import re, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src_path = os.path.join(ROOT, "client", "mods", "game_realminimap", "regions.lua")
src = open(src_path, encoding="utf-8-sig").read()

blocks = re.findall(r'\["([^"]+)"\]\s*=\s*\{(.*?)\n\t\}', src, re.S)
lines = [
    "-- GERADO por tools/mapareas/gen_regions.py a partir de",
    "-- mods/game_realminimap/regions.lua (regioes clicaveis do mapa da cyclopedia).",
    "-- Cada regiao: retangulo real (from/to) + areaId = subarea do map.dat (RubinotMapAreas).",
    "-- NAO editar a mao.",
    "RubinotMapRegions = {",
]


def grab(body, field):
    m = re.search(field + r'\s*=\s*\{(.*?)\}', body, re.S)
    return {k: int(v) for k, v in re.findall(r'(\w+)\s*=\s*(\d+)', m.group(1))}


n = 0
for key, body in blocks:
    fp = grab(body, 'fromPos')
    tp = grab(body, 'toPos')
    color = re.search(r'markedColor\s*=\s*"([^"]+)"', body)
    sub = re.search(r'subarea-(\d+)', body)
    lines.append(
        f'  {{from={{x={fp["x"]},y={fp["y"]},z={fp["z"]}}}, '
        f'to={{x={tp["x"]},y={tp["y"]},z={tp["z"]}}}, '
        f'areaId={int(sub.group(1)) if sub else 0}, color="{color.group(1) if color else "#FFFF0044"}"}},')
    n += 1
lines.append("}")

out = os.path.join(ROOT, "client", "data", "rubinot_regions.lua")
open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("wrote", out, n, "regions")

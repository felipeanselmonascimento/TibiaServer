"""Gera server/data/libs/tables/map_areas.lua: o retangulo (+ nome) de cada subarea
donavel, para o sistema de doacao (validar area) e o boost de respawn (localizar
spawns). Sai de client/data/rubinot_regions.lua (retangulos) + areas.json (nomes).

    python tools/mapareas/gen_server_areas.py   (rode gen_regions.py antes)
"""
import re, os, json

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = open(os.path.join(ROOT, "client", "data", "rubinot_regions.lua"), encoding="utf-8").read()
areas = json.load(open(os.path.join(os.path.dirname(__file__), "areas.json"), encoding="utf-8"))

rows = re.findall(
    r'from=\{x=(\d+),y=(\d+),z=(\d+)\},\s*to=\{x=(\d+),y=(\d+),z=(\d+)\},\s*areaId=(\d+)', src)


def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"')


lines = [
    "-- GERADO por tools/mapareas/gen_server_areas.py a partir de",
    "-- client/data/rubinot_regions.lua + areas.json. Retangulo de cada subarea donavel:",
    "-- usado pelo sistema de doacao (validar areaId) e pelo boost de respawn.",
    "-- NAO editar a mao.",
    "MapAreaRegions = {",
]
for fx, fy, fz, tx, ty, tz, aid in rows:
    a = areas.get(aid)
    name = esc(a["name"]) if a else f"area {aid}"
    lines.append(
        f'  [{aid}] = {{name="{name}", fromx={fx}, fromy={fy}, fromz={fz}, tox={tx}, toy={ty}, toz={tz}}},')
lines.append("}")

out = os.path.join(ROOT, "server", "data", "libs", "tables", "map_areas.lua")
open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("wrote", out, len(rows), "areas")

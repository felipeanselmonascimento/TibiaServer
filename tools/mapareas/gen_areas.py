"""Gera client/data/rubinot_areas.lua a partir de areas.json (tabela de areas/subareas
do map.dat do RubinOT). id -> {name, type, children}. type 1 = cidade, 2 = subarea.

    python tools/mapareas/gen_areas.py
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
areas = json.load(open(os.path.join(os.path.dirname(__file__), "areas.json"), encoding="utf-8"))


def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"')


lines = [
    "-- GERADO por tools/mapareas/gen_areas.py a partir do map.dat do RubinOT",
    "-- (decifrado com a chave AES do build; ver tools/mapareas/README.md). NAO editar a mao.",
    "-- type 1 = cidade (children = ids das subareas); type 2 = subarea (donavel).",
    "RubinotMapAreas = {",
]
for id_str in sorted(areas, key=lambda x: int(x)):
    a = areas[id_str]
    parts = [f'name="{esc(a["name"])}"', f'type={a["type"]}']
    if a["type"] == 1 and a.get("children"):
        parts.append("children={" + ",".join(str(c) for c in a["children"]) + "}")
    lines.append(f'  [{id_str}]={{{", ".join(parts)}}},')
lines.append("}")

out = os.path.join(ROOT, "client", "data", "rubinot_areas.lua")
open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("wrote", out, len(areas), "entries")

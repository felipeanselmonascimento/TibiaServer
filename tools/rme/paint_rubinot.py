#!/usr/bin/env python3
"""Escreve uma regiao de um .otbm DENTRO do mapa aberto no editor, pela ponte.

Serve para transplantar a Thais do RubinOT (exportada do cache deles) para cima do
mapa de producao, sem abrir dois editores nem mexer no arquivo a mao.

    python tools/rme/paint_rubinot.py --map "C:\\...\\rubinot-thais-corrigido-2.otbm" \\
        --bbox 32300 32180 32450 32300 --z 7 7

Como os dados chegam la: a Lua do editor NAO tem `io` (lua_engine.cpp nao abre
sol::lib::io), entao o payload vai por `app.storage("claude_tiles")` — um JSON que este
script grava na mesma pasta que a ponte resolveu — e o `eval` manda o editor le-lo. Um
pedaco por vez, cada um numa transacao (da para desfazer com Ctrl+Z no editor).

CUIDADO: isto SOBRESCREVE os tiles da regiao (limpa chao e itens antes de escrever). O
editor so grava em disco quando voce salvar.
"""

import argparse
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import bridge                                          # noqa: E402
from otbm_render import le_regiao                      # noqa: E402

LUA = """
local d = app.storage("claude_tiles"):load()
if not d then error("payload nao encontrado") end
local m = app.map
local tiles, itens, limpos = 0, 0, 0
app.transaction("RubinOT: " .. tostring(d.tag), function()
  for _, t in ipairs(d.t) do
    local tile = m:getOrCreateTile(t[1], t[2], d.z)
    if tile then
      local velhos = {}
      for _, it in ipairs(tile.items or {}) do velhos[#velhos + 1] = it end
      for i = #velhos, 1, -1 do
        if tile:removeItem(velhos[i]) then limpos = limpos + 1 end
      end
      if tile.ground then
        if tile:removeItem(tile.ground) then limpos = limpos + 1 end
      end
      for i = 3, #t do
        tile:addItem(t[i])
        itens = itens + 1
      end
      tiles = tiles + 1
    end
  end
end)
return { tiles = tiles, itens = itens, limpos = limpos }
"""


def pasta_da_ponte():
    """A pasta onde a ponte le/grava (resolve com um ping)."""
    bridge.call("ping", timeout=20)
    if bridge._resolved:
        return bridge._resolved
    return bridge.candidates()[0]


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", required=True, help=".otbm de origem")
    ap.add_argument("--bbox", nargs=4, type=int, required=True,
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[7, 7], metavar=("Z0", "Z1"))
    ap.add_argument("--chunk", type=int, default=1024, help="tiles por comando")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    x0, y0, x1, y1 = a.bbox
    destino = pasta_da_ponte()
    print(f"ponte em {destino}")
    alvo = os.path.join(destino, "claude_tiles.json")

    total_tiles = total_itens = 0
    t0 = time.time()
    for z in range(a.z[0], a.z[1] + 1):
        tiles = le_regiao(a.map, x0, y0, x1, y1, z)
        if not tiles:
            print(f"z={z}: vazio")
            continue
        lote = [[x, y] + ids for (x, y), ids in sorted(tiles.items()) if ids]
        print(f"z={z}: {len(lote):,} tiles, {sum(len(t) - 2 for t in lote):,} itens")
        if a.dry_run:
            continue
        for i in range(0, len(lote), a.chunk):
            parte = lote[i:i + a.chunk]
            payload = {"z": z, "tag": f"z{z} {i}", "t": parte}
            tmp = alvo + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(payload, f, separators=(",", ":"))
            os.replace(tmp, alvo)
            r = bridge.call("eval", {"code": LUA}, timeout=180)
            v = r.get("value", {})
            total_tiles += v.get("tiles", 0)
            total_itens += v.get("itens", 0)
            print(f"  z={z} {i + len(parte):>7,}/{len(lote):,}  "
                  f"(+{v.get('tiles', 0)} tiles, +{v.get('itens', 0)} itens, "
                  f"-{v.get('limpos', 0)} antigos)")

    print(f"\n{total_tiles:,} tiles escritos, {total_itens:,} itens, "
          f"{time.time() - t0:.0f}s")
    if total_tiles:
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        bridge.call("camera", {"x": cx, "y": cy, "z": a.z[0]})
        print(f"camera em ({cx}, {cy}, {a.z[0]}) — nao salve ate conferir")


if __name__ == "__main__":
    main()

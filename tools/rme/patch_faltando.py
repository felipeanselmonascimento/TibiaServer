#!/usr/bin/env python3
"""Repoe no mapa aberto SO os itens que faltam num tile, sem limpar o resto.

Irmao cirurgico do `paint_rubinot.py`. Aquele apaga chao+itens do tile e reescreve
a pilha inteira a partir do .otbm de origem — certo para transplantar regiao nova,
errado para consertar uma regiao ja transplantada e depois editada a mao: leva
junto tudo que foi acrescentado depois.

Este aqui recebe uma lista de alvos ja diffada (cache do RubinOT x nosso mapa) e
so faz `tile:addItem(id)` do que esta faltando:

    python tools/rme/patch_faltando.py --alvos newhaven_faltando.json --dry-run
    python tools/rme/patch_faltando.py --alvos newhaven_faltando.json

Formato do JSON de alvos (o que o diff produz):

    [{"x": 32545, "y": 32515, "z": 7, "pilha": [18459, 54700, 54767]}, ...]

`pilha` e a pilha COMPLETA que aquele tile deveria ter (chao primeiro), nao a lista
do que falta. O Lua conta o que o tile ja tem e repoe so a diferenca — e por isso
que rodar duas vezes nao duplica nada, e que da para rodar em cima de um patch que
ficou pela metade. Item que o nosso mapa tem a mais NAO e removido: quem quer a
regiao identica ao cache usa o `paint_rubinot.py`.

Mandar "o que falta" em vez da pilha inteira parece mais economico e e uma cilada:
a lista de faltantes e calculada contra o .otbm EM DISCO, enquanto o editor patcha
a copia EM MEMORIA. Na segunda rodada as duas ja divergiram.

Como sempre nesta ponte: o editor so grava em disco quando VOCE salvar, e cada
lote entra numa transacao propria (Ctrl+Z desfaz).
"""

import argparse
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bridge                                          # noqa: E402

LUA = """
local d = app.storage("claude_tiles"):load()
if not d then error("payload nao encontrado") end
local m = app.map
local tiles, itens, criados, ja = 0, 0, 0, 0
app.transaction("RubinOT patch: " .. tostring(d.tag), function()
  for _, t in ipairs(d.t) do
    local tile = m:getTile(t[1], t[2], t[3])
    if not tile then
      tile = m:getOrCreateTile(t[1], t[2], t[3])
      if tile then criados = criados + 1 end
    end
    if tile then
      -- RECONCILIACAO, nao "adicione estes": conta o que o tile ja tem e so
      -- repoe a diferenca para a pilha do cache. E o que deixa rodar de novo
      -- em cima de um patch parcial sem duplicar peca.
      local tem = {}
      if tile.ground then tem[tile.ground.id] = (tem[tile.ground.id] or 0) + 1 end
      for _, it in ipairs(tile.items or {}) do
        tem[it.id] = (tem[it.id] or 0) + 1
      end
      local mexeu = false
      for i = 4, #t do
        local id = t[i]
        if (tem[id] or 0) > 0 then
          tem[id] = tem[id] - 1
          ja = ja + 1
        else
          tile:addItem(id)
          itens = itens + 1
          mexeu = true
        end
      end
      if mexeu then tiles = tiles + 1 end
    end
  end
end)
return { tiles = tiles, itens = itens, criados = criados, ja = ja }
"""


def pasta_da_ponte():
    for d in bridge.candidates():
        if os.path.isdir(d):
            return d
    raise SystemExit("pasta da ponte nao encontrada (RME_BRIDGE_DIR?)")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--alvos", required=True, help="JSON com x/y/z/pilha")
    ap.add_argument("--chunk", type=int, default=400, help="tiles por comando")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    alvos = json.load(open(a.alvos, encoding="utf-8"))
    lote = [[t["x"], t["y"], t["z"]] + list(t["pilha"]) for t in alvos
            if t.get("pilha")]
    itens = sum(len(t) - 3 for t in lote)
    zs = sorted({t[2] for t in lote})
    print(f"{len(lote):,} tiles, pilha de {itens:,} itens a conferir, andares {zs}")
    if a.dry_run:
        for t in lote[:10]:
            print(f"  ({t[0]},{t[1]},{t[2]}) pilha {t[3:]}")
        if len(lote) > 10:
            print(f"  ... mais {len(lote) - 10:,} tiles")
        return

    destino = pasta_da_ponte()
    alvo = os.path.join(destino, "claude_tiles.json")
    print(f"ponte em {destino}")

    tot_t = tot_i = tot_c = tot_j = 0
    t0 = time.time()
    for i in range(0, len(lote), a.chunk):
        parte = lote[i:i + a.chunk]
        payload = {"tag": f"faltando {i}", "t": parte}
        tmp = alvo + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(payload, f, separators=(",", ":"))
        os.replace(tmp, alvo)
        r = bridge.call("eval", {"code": LUA}, timeout=180)
        v = r.get("value", {})
        tot_t += v.get("tiles", 0)
        tot_i += v.get("itens", 0)
        tot_c += v.get("criados", 0)
        tot_j += v.get("ja", 0)
        print(f"  {i + len(parte):>6,}/{len(lote):,}  (+{v.get('itens', 0)} itens "
              f"em {v.get('tiles', 0)} tiles"
              + (f", {v.get('criados', 0)} tiles criados" if v.get("criados") else "")
              + f", {v.get('ja', 0)} ja conferiam)")

    print(f"\n{tot_i:,} itens repostos em {tot_t:,} tiles, {tot_c:,} tiles criados, "
          f"{tot_j:,} ja conferiam, {time.time() - t0:.0f}s")
    if lote:
        t = lote[0]
        bridge.call("camera", {"x": t[0], "y": t[1], "z": t[2]})
        print(f"camera no primeiro alvo ({t[0]}, {t[1]}, {t[2]}) "
              f"— confira antes de salvar")


if __name__ == "__main__":
    main()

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
import re
import struct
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
local porta = {}
for _, id in ipairs(d.portas or {}) do porta[id] = true end
local m = app.map
local tiles, itens, limpos, mantidos = 0, 0, 0, 0
app.transaction("RubinOT: " .. tostring(d.tag), function()
  for _, t in ipairs(d.t) do
    local tile = m:getOrCreateTile(t[1], t[2], d.z)
    if tile then
      -- PRESERVACAO: a ponte recria item do zero, e item recriado nasce SEM
      -- atributo — porta trancada perde a chave (actionId), placa perde o texto,
      -- teleporte perde o destino, porta de casa perde o doorId. Entao todo item
      -- que no mapa limpo tem atributo e mantido no lugar, e so o ID dele e
      -- trocado depois (tools/otbm_patch_doors.py), o que conserva os atributos.
      -- string.format("%d"), nao concatenacao: o JSON do editor devolve numero como
      -- float, e "32315.0,32170.0" nunca casa com a chave gerada em Python.
      local guardarIds = d.manter and d.manter[string.format("%d,%d", t[1], t[2])] or nil
      -- A LISTA E LIDA UMA VEZ SO. `tile.items` devolve wrappers novos a cada acesso,
      -- entao marcar o item num acesso e compara-lo em outro nunca casa — o item
      -- "preservado" ia para a lista de remocao e sumia, enquanto o contador dizia
      -- que tinha sido mantido (e a porta nova era pulada, deixando o tile sem porta).
      local lista = {}
      for _, it in ipairs(tile.items or {}) do lista[#lista + 1] = it end
      local guardados, guardadoId = {}, {}
      if guardarIds then
        for k, it in ipairs(lista) do
          for _, id in ipairs(guardarIds) do
            if it.id == id and not guardadoId[id] then
              guardados[k] = true
              guardadoId[id] = true
              break
            end
          end
        end
      end
      local velhos = {}
      for k, it in ipairs(lista) do
        if not guardados[k] then velhos[#velhos + 1] = it end
      end
      for i = #velhos, 1, -1 do
        if tile:removeItem(velhos[i]) then limpos = limpos + 1 end
      end
      if tile.ground then
        if tile:removeItem(tile.ground) then limpos = limpos + 1 end
      end
      local temPortaGuardada = false
      for id in pairs(guardadoId) do
        if porta[id] then temPortaGuardada = true end
      end
      for i = 3, #t do
        local novo = t[i]
        -- nao duplica: pula o id que ficou preservado, e pula porta nova quando ja
        -- guardamos uma (o patch troca o id da guardada pela arte deles)
        local pular = guardadoId[novo] or (temPortaGuardada and porta[novo])
        if not pular then
          tile:addItem(novo)
          itens = itens + 1
        end
      end
      for _ in pairs(guardadoId) do mantidos = mantidos + 1 end
      tiles = tiles + 1
    end
  end
end)
return { tiles = tiles, itens = itens, limpos = limpos, mantidos = mantidos }
"""


def ids_de_porta():
    """Ids com type="door" no items.xml do servidor (o que a casa reconhece)."""
    caminho = os.path.join(os.path.dirname(HERE), "..", "server", "data", "items",
                           "items.xml")
    xml = open(caminho, encoding="utf-8", errors="ignore").read()
    out = []
    for m in re.finditer(r'<item id="(\d+)"[^>]*>(.*?)</item>', xml, re.S):
        if 'key="type" value="door"' in m.group(2):
            out.append(int(m.group(1)))
    return out


def itens_com_atributo(caminho, x0, y0, x1, y1, z0, z1):
    """{(x,y,z): [ids]} dos itens que tem atributo no mapa limpo.

    Sao os que nao podem ser recriados: actionId (chave de porta trancada), uniqueId,
    texto de placa, destino de teleporte, depotId, houseDoorId e contagem.
    """
    from otbm_minimap import Reader                      # noqa: E402
    d = open(caminho, "rb").read()
    r = Reader(d)
    NODE_START, NODE_END = 0xFE, 0xFF
    TA, T, IT, HT, AREA = 4, 5, 6, 14, 256
    out = {}
    i = 4 + 1
    i = r.node_props_end(i + 1)
    i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == NODE_START:
        i += 1
        if d[i] != TA:
            i = r.skip_node(i + 1)
            continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if (bz < z0 or bz > z1 or bx > x1 or bx + AREA <= x0
                or by > y1 or by + AREA <= y0):
            i = r.skip_node(i + 1)
            continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            i += 1
            if d[i] not in (T, HT):
                i = r.skip_node(i + 1)
                continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            i = tp
            while i < len(d) and d[i] == NODE_START:
                ini = i
                i += 1
                if d[i] == IT:
                    ip = r.node_props_end(i + 1)
                    b = r.unescape(i + 1, ip)
                    if len(b) > 2 and x0 <= gx <= x1 and y0 <= gy <= y1:
                        ident = struct.unpack_from("<H", b, 0)[0]
                        out.setdefault((gx, gy, bz), []).append(ident)
                i = r.skip_node(ini + 1)
            if i < len(d) and d[i] == NODE_END:
                i += 1
        if i < len(d) and d[i] == NODE_END:
            i += 1
    return out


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
    ap.add_argument("--limpo", help="mapa ORIGINAL: de onde sai a lista de itens "
                                   "com atributo, que serao preservados")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    x0, y0, x1, y1 = a.bbox
    destino = pasta_da_ponte()
    print(f"ponte em {destino}")
    alvo = os.path.join(destino, "claude_tiles.json")

    portas = ids_de_porta()
    print(f"ids de porta conhecidos pelo servidor: {len(portas)}")
    manter = {}
    if a.limpo:
        manter = itens_com_atributo(a.limpo, x0, y0, x1, y1, a.z[0], a.z[1])
        print(f"itens com atributo a preservar: "
              f"{sum(len(v) for v in manter.values()):,} em {len(manter):,} tiles")
    total_tiles = total_itens = total_portas = 0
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
            chave = {f"{x},{y}": ids for (x, y, zz), ids in manter.items()
                     if zz == z and any(t[0] == x and t[1] == y for t in parte)}
            payload = {"z": z, "tag": f"z{z} {i}", "t": parte, "portas": portas,
                       "manter": chave}
            tmp = alvo + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(payload, f, separators=(",", ":"))
            os.replace(tmp, alvo)
            r = bridge.call("eval", {"code": LUA}, timeout=180)
            v = r.get("value", {})
            total_tiles += v.get("tiles", 0)
            total_itens += v.get("itens", 0)
            total_portas += v.get("mantidos", 0)
            print(f"  z={z} {i + len(parte):>7,}/{len(lote):,}  "
                  f"(+{v.get('tiles', 0)} tiles, +{v.get('itens', 0)} itens, "
                  f"-{v.get('limpos', 0)} antigos"
                  + (f", {len(chave)} a preservar -> {v.get('mantidos', 0)} mantidos"
                     if chave else "") + ")")

    print(f"\n{total_tiles:,} tiles escritos, {total_itens:,} itens, "
          f"{total_portas:,} itens preservados com atributo, {time.time() - t0:.0f}s")
    if total_tiles:
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        bridge.call("camera", {"x": cx, "y": cy, "z": a.z[0]})
        print(f"camera em ({cx}, {cy}, {a.z[0]}) — nao salve ate conferir")


if __name__ == "__main__":
    main()

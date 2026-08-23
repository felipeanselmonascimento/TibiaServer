#!/usr/bin/env python3
"""Tira a marca do RubinOT (o logo "R") de uma regiao ja transplantada.

O cache deles traz a decoracao da cidade inteira, logo incluso: estandartes,
bandeirolas e paineis de parede com o "R". Isso foi limpo na mao na Thais em
2026-08-13 e o registro do que saiu ficou em `tools/rubinot_items/r_*.txt` — mas
o script nao. Este e ele, para nao refazer a garimpagem a cada regiao nova
(Newhaven, Targuna, o resto do continente).

    python tools/rme/limpar_logo_r.py --bbox 32512 32407 32633 32521 --dry-run
    python tools/rme/limpar_logo_r.py --bbox 32512 32407 32633 32521

Duas politicas, porque as pecas sao de naturezas diferentes:

- **estandarte/bandeirola** (54534..54540): nao existe versao sem o logo, entao a
  peca inteira SAI. Sem ela sobra parede limpa, que e o certo.
- **painel de parede** (54553/54554, 54555/54556, 54563/54564, 54565/54566): a
  parede e necessaria, o logo nao — cada um tem um GEMEO LISO no mesmo conjunto,
  entao troca o id e pronto.

Os alvos saem do cache do RubinOT (a fonte de onde a regiao foi pintada), nao do
mapa: e o cache que diz onde eles PUSERAM o logo. Depois disso cada tile e
conferido no editor antes de mexer — tile que ja foi limpo numa rodada anterior
simplesmente nao casa e e pulado, entao rodar de novo e inofensivo.

O editor so grava em disco quando VOCE salvar; a mudanca entra numa transacao
(Ctrl+Z desfaz).
"""

import argparse
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, RAIZ)

import bridge                                          # noqa: E402
import otdh                                            # noqa: E402

CACHE_PADRAO = r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap"
MAP_JSON = os.path.join(RAIZ, "rubinot_items", "map.json")

# id nosso -> o que fazer. None = remover; numero = trocar por esse id.
POLITICA = {
    54534: None,   # estandarte azul
    54535: None,   # estandarte vermelho
    54536: None,   # estandarte azul (diagonal)
    54537: None,   # estandarte vermelho (diagonal)
    54538: None,   # bandeirolas (fileira)
    54539: None,   # bandeirolas (vertical)
    54540: None,   # estandarte vermelho com mastro
    54553: 54552, 54554: 54552,   # painel de parede -> gemeo liso
    54555: 54560, 54556: 54560,
    54563: 54562, 54564: 54562,
    54565: 54571, 54566: 54571,
}

LUA = """
local d = app.storage("claude_tiles"):load()
if not d then error("payload nao encontrado") end
local m = app.map
local tirados, trocados, ausentes = 0, 0, 0
app.transaction("Logo R: " .. tostring(d.tag), function()
  for _, t in ipairs(d.t) do
    local tile = m:getTile(t[1], t[2], t[3])
    local alvo, novo = t[4], t[5]
    if not tile then
      ausentes = ausentes + 1
    else
      -- a lista e lida UMA vez: `tile.items` devolve wrapper novo a cada acesso,
      -- entao item marcado num acesso nunca casa no outro (a armadilha que ja
      -- custou uma depuracao inteira no paint_rubinot).
      local lista = {}
      for _, it in ipairs(tile.items or {}) do lista[#lista + 1] = it end
      local achou = false
      for i = #lista, 1, -1 do
        if lista[i].id == alvo then
          achou = true
          if tile:removeItem(lista[i]) then
            if novo > 0 then
              tile:addItem(novo)
              trocados = trocados + 1
            else
              tirados = tirados + 1
            end
          end
        end
      end
      if not achou then ausentes = ausentes + 1 end
    end
  end
end)
return { tirados = tirados, trocados = trocados, ausentes = ausentes }
"""


def pasta_da_ponte():
    for d in bridge.candidates():
        if os.path.isdir(d):
            return d
    raise SystemExit("pasta da ponte nao encontrada (RME_BRIDGE_DIR?)")


def alvos_do_cache(cache, bbox):
    """[(x, y, z, id_nosso)] das pecas com logo R dentro da bbox."""
    mapj = {int(k): v for k, v in json.load(open(MAP_JSON, encoding="utf-8")).items()}
    x0, y0, x1, y1 = bbox
    out = []
    for b in otdh.iter_blocks(cache, z=None, bbox=(x0, y0, x1, y1), quiet=True):
        for i in range(4096):
            gx, gy = b.x + i % 64, b.y + i // 64
            if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                continue
            for v in b.stack(i):
                nosso = mapj.get(v, v)
                if nosso in POLITICA:
                    out.append((gx, gy, b.z, nosso))
    return sorted(out)


def registrar(alvos):
    """Anexa o que saiu nos mesmos logs da limpeza da Thais."""
    rem = os.path.join(RAIZ, "rubinot_items", "r_bandeiras_removidas.txt")
    tro = os.path.join(RAIZ, "rubinot_items", "r_removidos.txt")
    linhas_rem = [f"{x},{y},{z}  {i}" for x, y, z, i in alvos if POLITICA[i] is None]
    linhas_tro = [f"{x},{y},{z}  {i} -> {POLITICA[i]}" for x, y, z, i in alvos
                  if POLITICA[i] is not None]
    for caminho, linhas in ((rem, linhas_rem), (tro, linhas_tro)):
        if not linhas:
            continue
        with open(caminho, "a", encoding="utf-8") as f:
            f.write("\n".join(linhas) + "\n")
        print(f"  +{len(linhas)} linhas em {os.path.relpath(caminho, RAIZ)}")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bbox", nargs=4, type=int, required=True,
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--cache", default=CACHE_PADRAO)
    ap.add_argument("--chunk", type=int, default=400)
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    alvos = alvos_do_cache(a.cache, a.bbox)
    if not alvos:
        print("nenhuma peca com logo R na regiao")
        return
    tirar = [t for t in alvos if POLITICA[t[3]] is None]
    trocar = [t for t in alvos if POLITICA[t[3]] is not None]
    print(f"{len(alvos)} pecas: {len(tirar)} a remover, {len(trocar)} a trocar")
    for x, y, z, i in alvos[:15]:
        destino = POLITICA[i]
        print(f"  ({x},{y},{z}) {i}" + (f" -> {destino}" if destino else "  [remover]"))
    if len(alvos) > 15:
        print(f"  ... mais {len(alvos) - 15}")
    if a.dry_run:
        return

    destino_dir = pasta_da_ponte()
    alvo_json = os.path.join(destino_dir, "claude_tiles.json")
    print(f"ponte em {destino_dir}")
    lote = [[x, y, z, i, POLITICA[i] or 0] for x, y, z, i in alvos]
    tot_t = tot_tr = tot_a = 0
    t0 = time.time()
    for i in range(0, len(lote), a.chunk):
        parte = lote[i:i + a.chunk]
        tmp = alvo_json + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"tag": f"logoR {i}", "t": parte}, f, separators=(",", ":"))
        os.replace(tmp, alvo_json)
        r = bridge.call("eval", {"code": LUA}, timeout=180)
        v = r.get("value", {})
        tot_t += v.get("tirados", 0)
        tot_tr += v.get("trocados", 0)
        tot_a += v.get("ausentes", 0)
        print(f"  {i + len(parte):>5,}/{len(lote):,}  (-{v.get('tirados', 0)}, "
              f"~{v.get('trocados', 0)}, {v.get('ausentes', 0)} ja limpos)")

    print(f"\n{tot_t} removidos, {tot_tr} trocados pelo gemeo liso, "
          f"{tot_a} ja estavam limpos, {time.time() - t0:.0f}s")
    if tot_t or tot_tr:
        registrar([t for t in alvos])
        x, y, z, _ = alvos[0]
        bridge.call("camera", {"x": x, "y": y, "z": z})
        print(f"camera no primeiro alvo ({x}, {y}, {z}) — confira antes de salvar")


if __name__ == "__main__":
    main()

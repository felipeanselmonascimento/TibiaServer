#!/usr/bin/env python3
"""Constroi uma regiao do mapa OFICIAL no editor, a partir do minimapa da CipSoft.

Serve para trazer area que existe no Tibia global mas nao no otservbr — o caso que
motivou isto e a **Newhaven**, a ilha de iniciante que substituiu a Dawnport no
update 15.12 e que o Canary/otservbr nao tem (nem o mapa, nem os scripts).

De onde vem a referencia: o client da CipSoft NAO guarda mapa (o mapa e do servidor
e chega tile a tile enquanto se anda; o que fica em disco e so o cache de minimapa).
O acervo completo e do projeto tibiamaps/tibia-map-data, que publica o minimapa
oficial do mundo inteiro, um par de PNG por andar:

    data/floor-07-map.png   cor de automapa por tile (paleta de 216)
    data/floor-07-path.png  custo de caminho — AMARELO (255,255,0) = intransponivel
    data/bounds.json        offset do canto (xMin 31744, yMin 30976)

**O par map+path e o que faz sair casa, e nao mancha.** A cor sozinha e ambigua; com
o path ela vira classe util:

    vermelho + bloqueado -> PAREDE      vermelho + andavel -> PORTA
    cinza escuro         -> montanha    verde escuro      -> arvore sobre grama

O vermelho ser parede (e nao telhado) foi conferido no Bounac, que existe nos dois
lados: os pixels vermelhos batem com os itens 1450..1453 (stone wall) e o miolo
cinza com o chao 416. Cada andar e desenhado do proprio PNG, entao predio de dois
andares sai com os dois — no Bounac o z=6 do mesmo predio tem outra familia de
parede (33584/33605), que e o segundo pavimento.

    python tools/rme/paint_from_minimap.py --data <pasta data/ do tibia-map-data> \\
        --seed 32570 32460 --z 4 5 6 7 8 9 10 11 12 13

O payload chega no editor como o paint_rubinot.py faz: um JSON em
app.storage("claude_tiles") (a Lua do editor nao tem `io`), lido por um eval. Cada
pedaco e uma transacao — Ctrl+Z desfaz. Quem salva o mapa e o humano.

LIMITE: o minimapa da a planta, nao a decoracao. Sai chao, parede, porta, montanha e
arvore; nao sai mobilia, placa, escada nem o estilo certo de cada parede.
"""

import argparse
import json
import os
import sys
import time
from collections import Counter, deque

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bridge                                            # noqa: E402

AGUA = (51, 102, 153)
VAZIO = (0, 0, 0)


def andavel(cor):
    """No path.png so o CINZA e passagem.

    Amarelo (255,255,0) e bloqueio e magenta (255,0,255) e "sem dado" — e magenta
    e o que cobre os andares altos da ilha. Tratar "sem dado" como passagem fazia
    todo tile vermelho de z=4/z=5 virar porta: 538 portas flutuando e nenhuma parede.
    """
    r, g, b = cor
    return r == g == b and 0 < r < 255


GRAMA, PEDRA, MADEIRA, AREIA, MONTANHA = "grass", "stone floor", "wooden floor", "sand", "mountain"
CAVERNA = "cave"
PAREDE = "stone wall"

# cor de automapa -> (brush de chao, papel). O papel decide o que vai POR CIMA.
CORES = {
    (0, 204, 0):     (GRAMA, None),
    (0, 102, 0):     (GRAMA, "arvore"),
    (153, 255, 102): (GRAMA, None),
    (153, 153, 153): (PEDRA, None),
    (102, 102, 102): (MONTANHA, None),
    (255, 51, 0):    (None, "parede"),      # chao vem do vizinho
    (153, 102, 51):  (MADEIRA, None),
    (255, 204, 153): (AREIA, None),
    (255, 255, 0):   (PEDRA, None),         # escada/alcapao: so o chao
    (153, 51, 0):    (CAVERNA, None),       # chao de caverna (dominante em z 8..10)
}

# 5122/5125 sao o par de "closed door" do items.xml (orientacoes opostas); 3614 e a
# arvore que o Bounac usa nos tiles de verde escuro (achada por correlacao de cor).
PORTA_H, PORTA_V, ARVORE = 5125, 5122, 3614

LUA = """
local d = app.storage("claude_tiles"):load()
if not d then error("payload nao encontrado") end
local m = app.map
local pintados, itens, falhas = 0, 0, 0
app.transaction("Newhaven " .. tostring(d.tag), function()
  for _, t in ipairs(d.t) do
    local tile = m:getOrCreateTile(t[1], t[2], d.z)
    if tile then
      if t[3] > 0 then
        -- applyBrush recebe o NOME do brush (lua_api_tile.cpp:277); passar o objeto
        -- que Brushes.get() devolve falha em silencio.
        if tile:applyBrush(d.brushes[t[3]]) then pintados = pintados + 1
        else falhas = falhas + 1 end
      end
      if t[4] and t[4] > 0 then
        tile:addItem(t[4])
        itens = itens + 1
      end
    end
  end
end)
return { pintados = pintados, itens = itens, falhas = falhas }
"""


def carrega(data_dir, z):
    from PIL import Image
    bounds = json.load(open(os.path.join(data_dir, "bounds.json")))
    mapa = Image.open(os.path.join(data_dir, "floor-%02d-map.png" % z)).convert("RGB")
    caminho = os.path.join(data_dir, "floor-%02d-path.png" % z)
    path = Image.open(caminho).convert("RGB").load() if os.path.exists(caminho) else None
    return mapa.load(), path, bounds["xMin"], bounds["yMin"], mapa.size


def ilha(px, x0, y0, tam, seed):
    """Componente conexa de terra a partir da semente (nao pega o continente vizinho)."""
    def terra(x, y):
        ix, iy = x - x0, y - y0
        if not (0 <= ix < tam[0] and 0 <= iy < tam[1]):
            return False
        c = px[ix, iy]
        return c != AGUA and c != VAZIO

    if not terra(*seed):
        raise SystemExit(f"semente {seed} caiu na agua/vazio — escolha um tile de terra")
    vis = {seed}
    fila = deque(vis)
    while fila:
        x, y = fila.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n not in vis and terra(*n):
                vis.add(n)
                fila.append(n)
    return vis


def classifica(mp, pt, zx0, zy0, ztam, bx0, bx1, by0, by1):
    """{(x,y): (chao, papel)} do andar. Papel: None, 'parede', 'porta', 'arvore'."""
    plano, ignoradas = {}, Counter()
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            ix, iy = x - zx0, y - zy0
            if not (0 <= ix < ztam[0] and 0 <= iy < ztam[1]):
                continue
            c = mp[ix, iy]
            if c == AGUA or c == VAZIO:
                continue
            regra = CORES.get(c)
            if regra is None:
                ignoradas[c] += 1
                continue
            chao, papel = regra
            if papel == "parede" and pt is not None and andavel(pt[ix, iy]):
                papel = "porta"          # vermelho que se atravessa e vao de porta
            plano[(x, y)] = [chao, papel]
    return plano, ignoradas


def preenche_chao(plano):
    """Tile de parede/porta nao tem cor de chao propria: herda a do vizinho.

    Sem isto a parede nasceria sobre tile vazio e o predio ficaria sem piso — e o
    borderize depois faz borda contra o nada.
    """
    for (x, y), v in plano.items():
        if v[0] is not None:
            continue
        vizinhos = Counter()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            n = plano.get((x + dx, y + dy))
            if n and n[0] not in (None, MONTANHA):
                vizinhos[n[0]] += 1
        v[0] = vizinhos.most_common(1)[0][0] if vizinhos else PEDRA


def orienta_porta(plano, x, y):
    """Porta em parede que corre leste-oeste usa a arte horizontal, senao a vertical."""
    def eh_parede(nx, ny):
        v = plano.get((nx, ny))
        return v is not None and v[1] == "parede"
    # os DOIS lados: predio com parede grossa tem vizinho de parede nas quatro
    # direcoes, e o teste com "ou" devolvia vertical para toda porta de fachada
    if eh_parede(x - 1, y) and eh_parede(x + 1, y):
        return PORTA_H
    if eh_parede(x, y - 1) and eh_parede(x, y + 1):
        return PORTA_V
    return PORTA_H if eh_parede(x - 1, y) or eh_parede(x + 1, y) else PORTA_V


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", required=True, help="pasta data/ do tibia-map-data")
    ap.add_argument("--seed", nargs=2, type=int, required=True, metavar=("X", "Y"))
    ap.add_argument("--seed-z", type=int, default=7)
    ap.add_argument("--z", nargs="+", type=int, default=[7])
    ap.add_argument("--margem", type=int, default=6)
    ap.add_argument("--chunk", type=int, default=1024)
    ap.add_argument("--sem-borderize", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    mp, _, x0, y0, tam = carrega(a.data, a.seed_z)
    massa = ilha(mp, x0, y0, tam, tuple(a.seed))
    xs = [p[0] for p in massa]
    ys = [p[1] for p in massa]
    bx0, bx1 = min(xs) - a.margem, max(xs) + a.margem
    by0, by1 = min(ys) - a.margem, max(ys) + a.margem
    print(f"ilha em z={a.seed_z}: {len(massa):,} tiles, bbox x {bx0}..{bx1}  y {by0}..{by1}")

    brushes = [GRAMA, PEDRA, MADEIRA, AREIA, MONTANHA, CAVERNA, PAREDE]
    idx = {b: i + 1 for i, b in enumerate(brushes)}      # Lua indexa de 1

    destino = None
    if not a.dry_run:
        bridge.call("ping", timeout=20)
        destino = bridge._resolved or bridge.candidates()[0]
        print(f"ponte em {destino}")
    alvo = os.path.join(destino, "claude_tiles.json") if destino else None

    def manda(z, tag, lote):
        total = {"pintados": 0, "itens": 0}
        for i in range(0, len(lote), a.chunk):
            payload = {"z": z, "tag": f"{tag} {i}", "t": lote[i:i + a.chunk],
                       "brushes": brushes}
            tmp = alvo + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(payload, f, separators=(",", ":"))
            os.replace(tmp, alvo)
            v = bridge.call("eval", {"code": LUA}, timeout=300).get("value", {})
            total["pintados"] += v.get("pintados", 0)
            total["itens"] += v.get("itens", 0)
        return total

    t0 = time.time()
    geral = Counter()
    for z in a.z:
        mpz, ptz, zx0, zy0, ztam = carrega(a.data, z)
        plano, ignoradas = classifica(mpz, ptz, zx0, zy0, ztam, bx0, bx1, by0, by1)
        if not plano:
            print(f"z={z}: vazio")
            continue
        preenche_chao(plano)
        papeis = Counter(v[1] for v in plano.values())
        print(f"z={z}: {len(plano):,} tiles — "
              f"{papeis.get('parede', 0):,} paredes, {papeis.get('porta', 0)} portas, "
              f"{papeis.get('arvore', 0):,} arvores"
              + (f", {sum(ignoradas.values())} de cor nao mapeada" if ignoradas else ""))
        if a.dry_run:
            continue

        # 1) chao em tudo (inclusive debaixo de parede)
        chao = [[x, y, idx[v[0]], 0] for (x, y), v in sorted(plano.items())]
        r = manda(z, f"z{z} chao", chao)
        # 2) parede por cima
        paredes = [[x, y, idx[PAREDE], 0] for (x, y), v in sorted(plano.items())
                   if v[1] == "parede"]
        r2 = manda(z, f"z{z} parede", paredes) if paredes else {"pintados": 0, "itens": 0}
        # 3) porta e arvore como item
        avulsos = []
        for (x, y), v in sorted(plano.items()):
            if v[1] == "porta":
                avulsos.append([x, y, 0, orienta_porta(plano, x, y)])
            elif v[1] == "arvore":
                avulsos.append([x, y, 0, ARVORE])
        r3 = manda(z, f"z{z} itens", avulsos) if avulsos else {"pintados": 0, "itens": 0}
        print(f"  -> {r['pintados']:,} chao, {r2['pintados']:,} parede, {r3['itens']:,} itens")
        geral["tiles"] += r["pintados"] + r2["pintados"]
        geral["itens"] += r3["itens"]

        if not a.sem_borderize:
            # a ponte recusa mais de 4096 tiles por comando: borderize em blocos
            passo = 60
            for by in range(by0, by1 + 1, passo):
                for bx in range(bx0, bx1 + 1, passo):
                    bridge.call("borderize", {
                        "x": bx, "y": by, "z": z,
                        "w": min(passo, bx1 - bx + 1), "h": min(passo, by1 - by + 1),
                    }, timeout=300)

    if geral:
        print(f"\n{geral['tiles']:,} tiles pintados, {geral['itens']:,} itens, "
              f"{time.time() - t0:.0f}s")
        bridge.call("camera", {"x": (bx0 + bx1) // 2, "y": (by0 + by1) // 2, "z": a.z[0]})
        print("camera na ilha — confira antes de salvar (a ponte nunca grava em disco)")


if __name__ == "__main__":
    main()

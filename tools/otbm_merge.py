#!/usr/bin/env python3
"""Emenda as tile-areas de um .otbm doador dentro de um .otbm base.

Feito para colar regioes exportadas do cache OTDH do RubinOT (otdh_to_otbm.py)
no otservbr.otbm — Thalassara foi a estreia (2026-08-25). O merge e por NOS da
arvore binaria: os filhos TILE_AREA do map_data do doador entram, byte a byte,
como primeiros filhos do map_data do base. Nada e reserializado, entao nenhum
tile existente muda de um bit sequer.

    python tools/otbm_merge.py --base server/data-otservbr-global/world/otservbr.otbm \\
        --donor thalassara.otbm --aplicar          # grava in-place com .bak ao lado
    python tools/otbm_merge.py --base ... --donor ... --out novo.otbm

Regras de seguranca:
- os headers precisam casar (versao OTBM e versao de items);
- largura/altura do base precisam cobrir o doador (nao ha bump automatico:
  mudar o header reserializa o no raiz, e ai o "nada muda de um bit" cai);
- TILE_AREA com a MESMA base (x,y,z) nos dois lados e aceita — o loader do
  Canary/RME apenas acumula os tiles de cada area — mas ai a checagem desce ao
  NIVEL DO TILE: um mesmo (x,y,z) presente nos dois lados aborta, porque o tile
  carregaria a pilha duas vezes. (Thalassara: as areas de base x=33792 sao
  compartilhadas com o leste de Kilmaresh/Marapur, tiles disjuntos.)

O formato: `ident(4)` + FE 00 <props do root> + FE 02 <props do map_data> +
filhos (FE 04 tile areas, FE 0C towns, FE 0F waypoints) + FF FF. Props sao
escapadas com FD, entao qualquer FE NAO escapado abre no e FF fecha — o walker
respeita a cadeia de escapes (FD FD FE: o primeiro escapa o segundo e o FE vale).
"""

import argparse
import os
import re
import shutil
import struct
import sys

ESC, ST, EN = 0xFD, 0xFE, 0xFF
OTBM_MAP_DATA = 2
OTBM_TILE_AREA = 4
MARCADORES = re.compile(rb"[\xfd\xfe\xff]")


def unescape(data, i, n):
    """n bytes de props a partir de i, pulando escapes. -> (bytes, i_final)"""
    out = bytearray()
    while len(out) < n:
        b = data[i]
        if b == ESC:
            i += 1
            b = data[i]
        out.append(b)
        i += 1
    return bytes(out), i


def survey(data, rotulo):
    """Anda a arvore e devolve:
    (props do root, posicao do 1o filho do map_data, {(x,y,z): (ini, fim)} das
    tile areas, posicao do FF que fecha o map_data)."""
    if data[4] != ST:
        sys.exit(f"{rotulo}: nao comeca com no raiz")
    depth = 0
    skip = -1
    root_props = None
    primeiro_filho = None
    fecha_map_data = None
    areas = {}
    aberto = None                    # (ini, tipo, base) do no de profundidade 3
    for m in MARCADORES.finditer(data, 4):
        p = m.start()
        if p < skip:
            continue
        b = data[p]
        if b == ESC:
            skip = p + 2
            continue
        if b == ST:
            depth += 1
            tipo = data[p + 1]
            if depth == 1:
                root_props, _ = unescape(data, p + 2, 16)   # u32 + 2*u16 + 2*u32
            elif depth == 2 and tipo != OTBM_MAP_DATA:
                sys.exit(f"{rotulo}: no de nivel 2 nao e map_data (tipo {tipo})")
            elif depth == 3:
                if primeiro_filho is None:
                    primeiro_filho = p
                base = None
                if tipo == OTBM_TILE_AREA:
                    props, _ = unescape(data, p + 2, 5)
                    base = struct.unpack("<HHB", props)
                aberto = (p, tipo, base)
            skip = p + 2             # o byte de tipo nunca e marcador (0..15)
            continue
        # b == EN
        if depth == 3 and aberto:
            ini, tipo, base = aberto
            if tipo == OTBM_TILE_AREA:
                areas[base] = (ini, p + 1)
            aberto = None
        elif depth == 2:
            fecha_map_data = p
        depth -= 1
    if depth != 0:
        sys.exit(f"{rotulo}: arvore desbalanceada (depth final {depth})")
    return root_props, primeiro_filho, areas, fecha_map_data


def tiles_da_area(data, ini, fim):
    """{(dx, dy): (ini, fim)} dos tiles de uma TILE_AREA (span do arquivo)."""
    tiles = {}
    depth = 0
    skip = -1
    aberto = None
    for m in MARCADORES.finditer(data, ini, fim):
        p = m.start()
        if p < skip:
            continue
        b = data[p]
        if b == ESC:
            skip = p + 2
            continue
        if b == ST:
            depth += 1
            if depth == 2:                   # filho direto da area = tile
                props, _ = unescape(data, p + 2, 2)
                aberto = (p, (props[0], props[1]))
            skip = p + 2
            continue
        if depth == 2 and aberto:
            tiles[aberto[1]] = (aberto[0], p + 1)
            aberto = None
        depth -= 1
    return tiles


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--base", required=True)
    ap.add_argument("--donor", required=True)
    grupo = ap.add_mutually_exclusive_group(required=True)
    grupo.add_argument("--out")
    grupo.add_argument("--aplicar", action="store_true",
                       help="grava por cima do --base (backup .bak-merge ao lado)")
    ap.add_argument("--preferir-base", action="store_true",
                    help="em tile presente nos dois mapas, mantem o do base e "
                         "excisa o do doador (sem isso, conflito aborta)")
    a = ap.parse_args()

    base = open(a.base, "rb").read()
    donor = open(a.donor, "rb").read()
    if base[:4] != donor[:4]:
        sys.exit("identificadores diferentes")

    print(f"base : {a.base}  ({len(base):,} bytes)")
    rb, base_ins, base_areas, _ = survey(base, "base")
    print(f"donor: {a.donor}  ({len(donor):,} bytes)")
    rd, _, donor_areas, donor_fim = survey(donor, "donor")

    vb, wb, hb, mjb, mnb = struct.unpack_from("<IHHII", rb, 0)
    vd, wd, hd, mjd, mnd = struct.unpack_from("<IHHII", rd, 0)
    print(f"  base {wb}x{hb} v{vb} items {mjb}.{mnb}, {len(base_areas):,} areas | "
          f"donor {wd}x{hd} v{vd} items {mjd}.{mnd}, {len(donor_areas):,} areas")
    if (vb, mjb, mnb) != (vd, mjd, mnd):
        sys.exit("versoes OTBM/items nao casam")
    dx = max(x for x, y, z in donor_areas) + 256
    dy = max(y for x, y, z in donor_areas) + 256
    if dx > wb or dy > hb:
        sys.exit(f"header do base ({wb}x{hb}) nao cobre o doador (precisa "
                 f"{dx}x{dy}); nao ha bump automatico de proposito")

    if not donor_areas:
        sys.exit("doador sem tile areas")

    comum = set(base_areas) & set(donor_areas)
    cortar = {}                       # area -> [spans de tile a excisar do donor]
    if comum:
        print(f"  {len(comum)} area(s) compartilhadas — checando tile a tile ...")
        conflitos = 0
        for chave in sorted(comum):
            tb = tiles_da_area(base, *base_areas[chave])
            td = tiles_da_area(donor, *donor_areas[chave])
            spans = [td[t] for t in tb.keys() & td.keys()]
            if spans:
                conflitos += len(spans)
                cortar[chave] = sorted(spans)
        if conflitos and not a.preferir_base:
            sys.exit(f"{conflitos} tile(s) existem nos dois mapas — use "
                     f"--preferir-base para manter os do base e enxertar o resto")
        if conflitos:
            print(f"  {conflitos:,} tile(s) em conflito: ficam os do BASE "
                  f"(--preferir-base)")
        else:
            print("  tiles disjuntos em todas — ok, areas duplicadas sao "
                  "acumuladas pelo loader")

    # enxerto area por area, excisando os tiles em conflito (e area que ficar
    # vazia nem entra)
    partes = []
    areas_enxertadas = 0
    chaves_enxertadas = set()
    for chave, (ini, fim) in sorted(donor_areas.items(), key=lambda kv: kv[1][0]):
        if fim > donor_fim:
            sys.exit("area do doador depois do fim do map_data — arquivo estranho")
        spans = cortar.get(chave, [])
        todos = tiles_da_area(donor, ini, fim)
        if len(spans) == len(todos):
            continue                   # sobrou so o cabecalho da area
        pedaco = bytearray()
        pos = ini
        for ti, tf in spans:
            pedaco += donor[pos:ti]
            pos = tf
        pedaco += donor[pos:fim]
        partes.append(bytes(pedaco))
        areas_enxertadas += 1
        chaves_enxertadas.add(chave)
    enxerto = b"".join(partes)
    print(f"  enxerto: {len(enxerto):,} bytes, {areas_enxertadas:,} areas")

    novo = base[:base_ins] + enxerto + base[base_ins:]

    destino = a.base if a.aplicar else a.out
    if a.aplicar:
        bak = a.base + ".bak-merge"
        if os.path.exists(bak):
            sys.exit(f"{bak} ja existe — resolva antes (nao vou sobrescrever backup)")
        shutil.copy2(a.base, bak)
        print(f"  backup: {bak}")
    with open(destino, "wb") as f:
        f.write(novo)
    print(f"  -> {destino}  ({len(novo):,} bytes, "
          f"{len(base_areas) + areas_enxertadas:,} areas)")

    # sanidade: re-anda o resultado (o survey colapsa areas de MESMA base no
    # dict, entao a conta esperada e por chave unica)
    _, _, areas_novas, _ = survey(novo, "resultado")
    esperado = len(set(base_areas) | chaves_enxertadas)
    if len(areas_novas) != esperado:
        sys.exit(f"VERIFICACAO FALHOU: {len(areas_novas)} chaves de area no "
                 f"resultado, esperava {esperado}")
    print(f"  verificado: {len(areas_novas):,} chaves de area no resultado")


if __name__ == "__main__":
    main()

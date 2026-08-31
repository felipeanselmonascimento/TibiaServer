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
    (props do root, posicao do 1o filho do map_data, {(x,y,z): [spans]} das
    tile areas, posicao do FF que fecha o map_data).

    ATENCAO: a MESMA base (x,y,z) aparece em MUITOS nos — o otservbr.otbm do
    Canary tem 1.186.780 nos de area para 1.175 chaves unicas. Guardar um span
    so por chave foi o bug da 1a versao: o cheque de conflito olhava um no e
    ignorava os outros, e o RME acusou "Duplicate tile" no resultado."""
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
                areas.setdefault(base, []).append((ini, p + 1))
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
    ap.add_argument("--preferir-donor-lista", metavar="ARQ",
                    help="arquivo com posicoes 'x y z' (uma por linha) onde, em "
                         "conflito, e o tile do BASE que sai e o do doador entra "
                         "(ex.: rocha de preenchimento do RME sobre piso oficial)")
    a = ap.parse_args()
    donor_vence = set()
    if a.preferir_donor_lista:
        for linha in open(a.preferir_donor_lista, encoding="utf-8"):
            partes_l = linha.split()
            if len(partes_l) >= 3:
                donor_vence.add(tuple(int(v) for v in partes_l[:3]))
        print(f"  {len(donor_vence):,} posicao(oes) onde o DOADOR vence")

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
    print(f"  base {wb}x{hb} v{vb} items {mjb}.{mnb}, "
          f"{sum(len(v) for v in base_areas.values()):,} nos de area "
          f"({len(base_areas):,} chaves) | donor {wd}x{hd} v{vd} items "
          f"{mjd}.{mnd}, {sum(len(v) for v in donor_areas.values()):,} nos "
          f"({len(donor_areas):,} chaves)")
    if (vb, mjb, mnb) != (vd, mjd, mnd):
        sys.exit("versoes OTBM/items nao casam")
    dx = max(x for x, y, z in donor_areas) + 256
    dy = max(y for x, y, z in donor_areas) + 256
    if dx > wb or dy > hb:
        sys.exit(f"header do base ({wb}x{hb}) nao cobre o doador (precisa "
                 f"{dx}x{dy}); nao ha bump automatico de proposito")

    if not donor_areas:
        sys.exit("doador sem tile areas")

    # tiles do BASE nas chaves compartilhadas: uniao de TODOS os nos daquela
    # chave (o bug da 1a versao foi olhar um no so — ver docstring do survey)
    comum = set(base_areas) & set(donor_areas)
    base_tiles = {}                   # chave -> {(dx, dy)}
    base_spans = {}                   # chave -> {(dx, dy): [spans no base]}
    if comum:
        print(f"  {len(comum)} chave(s) de area compartilhadas — checando "
              f"tile a tile ...")
        for chave in comum:
            juntos = set()
            por_tile = {}
            for span in base_areas[chave]:
                td_b = tiles_da_area(base, *span)
                juntos |= td_b.keys()
                for t, sp in td_b.items():
                    por_tile.setdefault(t, []).append(sp)
            base_tiles[chave] = juntos
            base_spans[chave] = por_tile

    # conflitos, no por no do doador
    cortar = {}                       # span do NO do donor -> [spans de tile]
    cortar_base = []                  # spans de tile do BASE que saem
    conflitos = 0
    vencidos = 0
    for chave in sorted(comum):
        for span in donor_areas[chave]:
            td = tiles_da_area(donor, *span)
            spans = []
            for t in sorted(base_tiles[chave] & td.keys()):
                pos_abs = (chave[0] + t[0], chave[1] + t[1], chave[2])
                if pos_abs in donor_vence:
                    cortar_base.extend(base_spans[chave][t])
                    vencidos += 1
                else:
                    spans.append(td[t])
            if spans:
                spans.sort()          # a excisao anda o no em ordem de posicao
                conflitos += len(spans)
                cortar[span] = spans
    if vencidos:
        print(f"  {vencidos:,} tile(s) em conflito: sai o do BASE, entra o do "
              f"DOADOR (lista)")
    if conflitos and not a.preferir_base:
        sys.exit(f"{conflitos} tile(s) existem nos dois mapas — use "
                 f"--preferir-base para manter os do base e enxertar o resto")
    if conflitos:
        print(f"  {conflitos:,} tile(s) em conflito: ficam os do BASE "
              f"(--preferir-base)")
    elif comum:
        print("  tiles disjuntos em todas — ok, areas duplicadas sao "
              "acumuladas pelo loader")

    # enxerto no por no, excisando os tiles em conflito (e no que ficar
    # vazio nem entra)
    nos_donor = sorted((span, chave)
                       for chave, spans in donor_areas.items()
                       for span in spans)
    partes = []
    areas_enxertadas = 0
    chaves_enxertadas = set()
    for (ini, fim), chave in nos_donor:
        if fim > donor_fim:
            sys.exit("area do doador depois do fim do map_data — arquivo estranho")
        spans = cortar.get((ini, fim), [])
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
    print(f"  enxerto: {len(enxerto):,} bytes, {areas_enxertadas:,} nos de area")

    if cortar_base:
        cortar_base.sort()
        for (a1, b1), (a2, b2) in zip(cortar_base, cortar_base[1:]):
            if a2 < b1:
                sys.exit("spans do base a excisar se sobrepoem — abortando")
        if cortar_base[0][0] < base_ins:
            sys.exit("span do base antes do 1o filho do map_data — abortando")
        resto = bytearray()
        pos = base_ins
        for ti, tf in cortar_base:
            resto += base[pos:ti]
            pos = tf
        resto += base[pos:]
        print(f"  base: {len(cortar_base):,} span(s) de tile excisados, "
              f"{len(base) - base_ins - len(resto):,} bytes")
        novo = base[:base_ins] + enxerto + bytes(resto)
    else:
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
    print(f"  -> {destino}  ({len(novo):,} bytes)")

    # sanidade 1: contagem de nos e chaves no resultado
    _, _, areas_novas, _ = survey(novo, "resultado")
    nos_esperados = (sum(len(v) for v in base_areas.values()) + areas_enxertadas)
    nos_novos = sum(len(v) for v in areas_novas.values())
    chaves_esperadas = len(set(base_areas) | chaves_enxertadas)
    if nos_novos != nos_esperados or len(areas_novas) != chaves_esperadas:
        sys.exit(f"VERIFICACAO FALHOU: {nos_novos}/{len(areas_novas)} "
                 f"nos/chaves no resultado, esperava "
                 f"{nos_esperados}/{chaves_esperadas}")
    print(f"  verificado: {nos_novos:,} nos de area, {len(areas_novas):,} chaves")

    # sanidade 2: NENHUM tile duplicado nas chaves que o doador tocou (e o que
    # o RME acusaria com "Duplicate tile at ...")
    duplicados = 0
    for chave in sorted(chaves_enxertadas):
        vistos = {}
        for span in areas_novas[chave]:
            for t in tiles_da_area(novo, *span):
                if t in vistos:
                    duplicados += 1
                vistos[t] = True
    if duplicados:
        sys.exit(f"VERIFICACAO FALHOU: {duplicados} tile(s) duplicados no "
                 f"resultado")
    print("  verificado: zero tile duplicado nas chaves enxertadas")


if __name__ == "__main__":
    main()

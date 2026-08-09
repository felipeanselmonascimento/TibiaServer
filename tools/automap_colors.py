#!/usr/bin/env python3
"""Indexa a cor de minimapa (flag automap) de cada item do appearances.dat.

A cor que o minimapa pinta num tile NAO e escolhida pelo minimapa: ela vem da
flag `automap` do item mais alto do tile (AppearanceFlagAutomap.color, um indice
na paleta de 216 cores). Logo, a cor de um render de .otmm pode ser invertida em
"quais itens produzem esta cor" — o que transforma um minimapa de referencia
numa lista de candidatos de brush para mapear no Remere's.

Nao e 1:1: dezenas de itens compartilham a mesma cor (toda grama e 0x78). Serve
para dizer "aqui e telhado marrom", nao "aqui e o item 1054".

Parser de wire-format proprio — o binding Python do protobuf nao esta instalado
nesta maquina e a arvore que interessa e rasa:
    Appearances.object(1) -> Appearance{ id(1), flags(3), name(4) }
    AppearanceFlags.automap(30) -> AppearanceFlagAutomap{ color(1) }

Uso:
    python tools/automap_colors.py <appearances.dat> [--color 114] [--top 20]
"""

import argparse
import os
import sys
from collections import defaultdict

WIRE_VARINT, WIRE_64, WIRE_LEN, WIRE_32 = 0, 1, 2, 5


def read_varint(buf, i):
    val = shift = 0
    while i < len(buf):
        b = buf[i]
        i += 1
        val |= (b & 0x7F) << shift
        if not b & 0x80:
            return val, i
        shift += 7
    raise ValueError("varint truncado")


def fields(buf):
    """Itera (numero_do_campo, valor) de uma mensagem protobuf serializada."""
    i = 0
    while i < len(buf):
        key, i = read_varint(buf, i)
        num, wire = key >> 3, key & 7
        if wire == WIRE_VARINT:
            val, i = read_varint(buf, i)
        elif wire == WIRE_LEN:
            ln, i = read_varint(buf, i)
            val = buf[i:i + ln]
            i += ln
        elif wire == WIRE_64:
            val, i = buf[i:i + 8], i + 8
        elif wire == WIRE_32:
            val, i = buf[i:i + 4], i + 4
        else:
            raise ValueError(f"wire type {wire} desconhecido")
        yield num, val


def from8bit(c):
    """Mesma conta do Color::from8bit (framework/util/color.h)."""
    if c >= 216 or c <= 0:
        return None
    return (c // 36 % 6 * 51, c // 6 % 6 * 51, c % 6 * 51)


def parse(path):
    """Devolve {cor: [(id, nome), ...]} dos objetos que pintam o minimapa."""
    with open(path, "rb") as f:
        data = f.read()

    by_color = defaultdict(list)
    total = 0
    for num, val in fields(data):
        if num != 1:                      # so Appearances.object
            continue
        total += 1
        oid = name = color = None
        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 4:
                name = bytes(fval).decode("utf-8", "replace")
            elif fnum == 3:               # AppearanceFlags
                for gnum, gval in fields(fval):
                    if gnum == 30:        # automap
                        for hnum, hval in fields(gval):
                            if hnum == 1:
                                color = hval
        if color is not None:
            by_color[color].append((oid, name or ""))
    return by_color, total


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("appearances", help="caminho do appearances-*.dat")
    ap.add_argument("--color", type=int, help="lista os itens de UMA cor")
    ap.add_argument("--top", type=int, default=20, help="quantas cores mostrar")
    args = ap.parse_args()

    if not os.path.exists(args.appearances):
        print(f"erro: {args.appearances} nao existe", file=sys.stderr)
        return 1

    by_color, total = parse(args.appearances)
    painted = sum(len(v) for v in by_color.values())
    print(f"{total:,} objetos lidos | {painted:,} pintam minimapa "
          f"| {len(by_color)} cores distintas\n")

    if args.color is not None:
        items = by_color.get(args.color, [])
        rgb = from8bit(args.color)
        print(f"cor {args.color} (RGB {rgb}) — {len(items)} itens:")
        for oid, name in items[:80]:
            print(f"  {oid:>6}  {name}")
        if len(items) > 80:
            print(f"  ... e mais {len(items) - 80}")
        return 0

    print(f"{'cor':>4} {'RGB':>16} {'itens':>6}  exemplos")
    for color, items in sorted(by_color.items(), key=lambda kv: -len(kv[1]))[:args.top]:
        rgb = from8bit(color)
        ex = ", ".join(n for _, n in items[:3] if n) or "(sem nome)"
        print(f"{color:>4} {str(rgb):>16} {len(items):>6}  {ex[:60]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

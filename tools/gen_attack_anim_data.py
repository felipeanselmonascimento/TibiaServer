"""Gera a tabela item -> efeito das animacoes de auto-attack melee (oficial 15.12).

O update oficial 15.12 (Newhaven, 2025-10-21) introduziu "An optional melee weapon
animation for auto-attacks": ao dar um golpe basico, o client desenha sobre o alvo um
efeito de golpe da classe da arma. A arte sao os efeitos 304..309 do appearances
(unicos com pattern 3x3: 8 direcoes do atacante em relacao ao alvo + centro VAZIO,
sprite 190290):

    304 espada | 305 clava | 306 machado | 307 bastao (jo/bo) | 308 laminas
    pareadas (sai/garra/katar) | 309 punho

A classe da arma vem do PROPRIO appearances oficial: o campo 64 dos flags e um enum
de classe de ataque (medido em 2026-09-02 cruzando com o weaponType do items.xml):

    1=sword  2=axe  3=club  4=fist weapon  5=bow  6=crossbow  7=wand/rod  8=arremesso

So as classes melee (1..4) entram na tabela. A 4 (armas de fist) cobre bastoes E
laminas pareadas E punhos de ferro num grupo so — o desempate e por nome (items.xml).
Item custom (RubinOT 546xx etc.) nao tem campo 64: o motor Lua cai no fallback por
weaponType em runtime.

Uso:
    python tools/gen_attack_anim_data.py
    # escreve server/data-otservbr-global/lib/core/attack_animations_data.lua
"""

import os
import re
import glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THINGS = os.path.join(ROOT, "client", "data", "things", "1525")
ITEMS_XML = os.path.join(ROOT, "server", "data", "items", "items.xml")
OUT = os.path.join(ROOT, "server", "data-otservbr-global", "lib", "core",
                   "attack_animations_data.lua")

FX_SWORD, FX_CLUB, FX_AXE, FX_STAFF, FX_PAIRED, FX_FIST = 304, 305, 306, 307, 308, 309

# classe 4 (fist weapon): a arte se divide em tres — bastao, lamina pareada e punho
STAFF_WORDS = ("staff", " jo", "jo ", " bo", "bo ", "nunchaku", "drachaku", "spade")
FIST_WORDS = ("fist",)


def varint(b, i):
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 0x7F) << s
        if not c & 0x80:
            return r, i
        s += 7


def fields(b):
    i = 0
    while i < len(b):
        tag, i = varint(b, i)
        f, wt = tag >> 3, tag & 7
        if wt == 0:
            v, i = varint(b, i)
            yield f, v
        elif wt == 2:
            ln, i = varint(b, i)
            yield f, b[i:i + ln]
            i += ln
        elif wt == 5:
            yield f, b[i:i + 4]
            i += 4
        elif wt == 1:
            yield f, b[i:i + 8]
            i += 8
        else:
            raise ValueError("wire type %d" % wt)


def item_names():
    names = {}
    xml = open(ITEMS_XML, encoding="utf-8", errors="replace").read()
    for m in re.finditer(r'<item id="(\d+)"[^>]*name="([^"]*)"', xml):
        names[int(m.group(1))] = m.group(2).lower()
    return names


def class4_effect(name):
    padded = " %s " % name
    if any(w in padded for w in FIST_WORDS):
        return FX_FIST
    if any(w in padded for w in STAFF_WORDS):
        return FX_STAFF
    return FX_PAIRED  # sai, claws, katar, kama, kusarigama...


def main():
    dats = glob.glob(os.path.join(THINGS, "appearances-*.dat"))
    dats = [d for d in dats if not d.endswith((".bak", ".bak-flag"))]
    if not dats:
        raise SystemExit("appearances nao encontrado em %s" % THINGS)
    data = open(dats[0], "rb").read()
    names = item_names()

    table = {}
    for f, v in fields(data):
        if f != 1:  # objetos
            continue
        oid = wclass = None
        for f2, v2 in fields(v):
            if f2 == 1:
                oid = v2
            elif f2 == 3:
                for f3, v3 in fields(v2):
                    if f3 == 64:
                        wclass = v3
        if oid is None or wclass is None:
            continue
        if wclass == 1:
            table[oid] = FX_SWORD
        elif wclass == 2:
            table[oid] = FX_AXE
        elif wclass == 3:
            table[oid] = FX_CLUB
        elif wclass == 4:
            table[oid] = class4_effect(names.get(oid, ""))

    lines = [
        "-- GERADO por tools/gen_attack_anim_data.py — nao editar na mao.",
        "-- Animacoes de auto-attack melee (oficial 15.12): item id -> efeito 304..309.",
        "-- Fonte: campo 64 dos flags do appearances oficial 15.25 (classe da arma);",
        "-- a classe 4 (fist weapons) desempata bastao/lamina/punho pelo nome do items.xml.",
        "AttackAnimations = AttackAnimations or {}",
        "",
        "AttackAnimations.EFFECTS = {",
        "\tSWORD = %d," % FX_SWORD,
        "\tCLUB = %d," % FX_CLUB,
        "\tAXE = %d," % FX_AXE,
        "\tSTAFF = %d," % FX_STAFF,
        "\tPAIRED = %d," % FX_PAIRED,
        "\tFIST = %d," % FX_FIST,
        "}",
        "",
        "AttackAnimations.effectByItemId = {",
    ]
    for oid in sorted(table):
        name = names.get(oid)
        suffix = " -- %s" % name if name else ""
        lines.append("\t[%d] = %d,%s" % (oid, table[oid], suffix))
    lines.append("}")
    lines.append("")

    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    counts = {}
    for fx in table.values():
        counts[fx] = counts.get(fx, 0) + 1
    print("gravado %s: %d itens %s" % (OUT, len(table), counts))


if __name__ == "__main__":
    main()

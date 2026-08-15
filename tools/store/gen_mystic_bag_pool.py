#!/usr/bin/env python3
"""Gera o pool de premios da Mystic Bag a partir do appearances.dat.

A regra e a da descricao da loja do RubinOT: "any item in the game" de uso
convencional, sem os unicos (ferumbras' hat, golden helmet...). O filtro que
implementa isso e MARKETABLE (flag `market` no appearances) — item de quest/
unico nao e negociavel no Market. A raridade sai da classificacao oficial de
upgrade (a mesma do forge): 0 = comum, 1..4 (4 = sanguine) — campo
`upgradeclassification` do appearances.

Saida: server/data/scripts/lib/mystic_bag_pool.lua (global MYSTIC_BAG_POOL,
consumida por data/scripts/actions/items/mystic_bag.lua). Regerar apos trocar
o appearances.dat:

    python tools/store/gen_mystic_bag_pool.py
"""
import os

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
OUT = os.path.join(REPO, "server", "data", "scripts", "lib", "mystic_bag_pool.lua")

# Os "uniques" da descricao deles: marketaveis, mas fora da bag.
BLACKLIST = {
    3365,   # golden helmet
    3368,   # winged helmet
    3390,   # horned helmet
    3422,   # great shield
    3423,   # blessed shield
    5903,   # Ferumbras' hat
}

# So EQUIPAMENTO entra na bag (decisao do Felipe, 2026-08-15): categorias de
# Market do appearances.proto. Fora: potions, runas, food, tools, valuables,
# creature products, decoracao, containers, ammo...
EQUIP_CATEGORIES = {
    1,   # armors
    2,   # amulets
    3,   # boots
    7,   # helmets/hats
    8,   # legs
    11,  # rings
    13,  # shields
    17,  # axes
    18,  # clubs
    19,  # distance weapons
    20,  # swords
    21,  # wands/rods
    25,  # quivers
    26,  # two-hand weapons
    27,  # fist weapons
    29,  # one-hand weapons
}

data = open(DAT, "rb").read()


def varint(buf, p):
    r = 0
    s = 0
    while True:
        b = buf[p]
        p += 1
        r |= (b & 0x7F) << s
        if not b & 0x80:
            return r, p
        s += 7


def fields(buf):
    """Itera (numero, wire type, valor-ou-blob) de uma mensagem protobuf."""
    p = 0
    while p < len(buf):
        tag, p = varint(buf, p)
        f, wt = tag >> 3, tag & 7
        if wt == 0:
            v, p = varint(buf, p)
        elif wt == 2:
            ln, p = varint(buf, p)
            v = buf[p:p + ln]
            p += ln
        elif wt == 5:
            v = buf[p:p + 4]
            p += 4
        elif wt == 1:
            v = buf[p:p + 8]
            p += 8
        else:
            raise ValueError(f"wire type {wt}")
        yield f, wt, v


pool = []
pos = 0
while pos < len(data):
    tag, pos = varint(data, pos)
    f = tag >> 3
    ln, pos = varint(data, pos)
    blob = data[pos:pos + ln]
    pos += ln
    if f != 1:                                     # so objects
        continue
    oid = None
    flags = None
    name = ""
    for fn, wt, v in fields(blob):
        if fn == 1 and wt == 0:
            oid = v
        elif fn == 3 and wt == 2:                  # AppearanceFlags
            flags = v
        elif fn == 4 and wt == 2:                  # name
            name = v.decode("utf-8", "replace")
    if oid is None or flags is None:
        continue
    category = None
    stackable = False
    takeable = False
    classification = 0
    for fn, wt, v in fields(flags):
        if fn == 36 and wt == 2:                   # market
            category = 0
            for fn2, _, v2 in fields(v):
                if fn2 == 1:                       # ITEM_CATEGORY_*
                    category = v2
        elif fn == 6 and wt == 0:                  # cumulative
            stackable = v != 0
        elif fn == 18 and wt == 0:                 # take (pegavel)
            takeable = v != 0
        elif fn == 48 and wt == 2:                 # upgradeclassification
            for fn2, _, v2 in fields(v):
                if fn2 == 1:
                    classification = v2
    # soul cores vem com categoria de ARMA no appearances da CipSoft (813 casos);
    # corta por nome, senao viram 1/3 do pool
    if "soul core" in name.lower():
        continue
    if category in EQUIP_CATEGORIES and takeable and oid not in BLACKLIST:
        pool.append((oid, classification, stackable, name))

pool.sort()
by_class = {}
for _, c, _, _ in pool:
    by_class[c] = by_class.get(c, 0) + 1
print(f"{len(pool)} itens marketaveis; por classe: "
      + ", ".join(f"c{c}={n}" for c, n in sorted(by_class.items())))

with open(OUT, "w", encoding="utf-8") as f:
    f.write("-- GERADO por tools/store/gen_mystic_bag_pool.py - NAO editar na mao.\n")
    f.write("-- Itens marketaveis do appearances.dat: { id, classificacao, stackavel }.\n")
    f.write("-- Regerar apos trocar o appearances.dat.\n")
    f.write("MYSTIC_BAG_POOL = {\n")
    for oid, c, s, name in pool:
        f.write("\t{ %d, %d, %s }, -- %s\n" % (oid, c, "true" if s else "false", name))
    f.write("}\n")
print("gravado", OUT)

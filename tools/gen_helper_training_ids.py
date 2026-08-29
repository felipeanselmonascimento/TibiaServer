#!/usr/bin/env python3
"""Sincroniza as listas de exercise dummy / exercise weapon do game_helper.

O `checkExerciseEvent` do helper (client/mods/game_helper/helper.lua) procura o
dummy no chao com `g_map.findItemsById` sobre uma lista FECHADA de ids, e a lista
que veio decompilada do client do RubinOT tem os ids DELES (61621..65902) — que
aqui nao existem como item nenhum. Resultado: quem compra um dummy custom na loja
("Rubini Exercise Dummy" 55100, "Twin Lords Exercise Dummy" 54993, ...) usa ele na
mao normalmente, mas o helper responde "No exercise dummy found." e desmarca o
Auto Training sozinho.

A lista boa e' derivavel do servidor, entao este script a reconstroi:

  * dummies         -> `server/data/items/items.xml`, todo item com
                       <attribute key="type" value="dummy">  (a mesma fonte do
                       `Item::items.getDummys()` que o proprio Canary usa)
  * exercise weapons-> `server/data/scripts/actions/items/exercise_training_weapons.lua`,
                       as chaves de `exerciseWeaponsTable` (a lista que de fato
                       treina; a do helper nao tinha as training weapons 28540..28545)

Rodar depois de acrescentar dummy ou exercise weapon novo no datapack:

    python tools/gen_helper_training_ids.py           # reescreve o helper.lua
    python tools/gen_helper_training_ids.py --check   # so' compara, exit 1 se sujo
"""

import argparse
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEMS_XML = os.path.join(REPO, "server", "data", "items", "items.xml")
WEAPONS_LUA = os.path.join(
    REPO, "server", "data", "scripts", "actions", "items", "exercise_training_weapons.lua"
)
HELPER_LUA = os.path.join(REPO, "client", "mods", "game_helper", "helper.lua")

# Nomes decompilados das duas listas no helper.lua.
DUMMY_LIST = "var_0_56"
WEAPON_LIST = "var_0_57"


def read(path):
    with io.open(path, encoding="utf-8", errors="replace", newline="") as f:
        return f.read()


def dummy_ids():
    src = read(ITEMS_XML)
    ids = []
    for m in re.finditer(r"<item\s+([^>]*?)>(.*?)</item>", src, re.S):
        attrs, body = m.group(1), m.group(2)
        if 'key="type" value="dummy"' not in body:
            continue
        idm = re.search(r'\bid="(\d+)"', attrs)
        if idm:
            ids.append(int(idm.group(1)))
    return sorted(set(ids))


def weapon_ids():
    src = read(WEAPONS_LUA)
    m = re.search(r"exerciseWeaponsTable\s*=\s*\{(.*?)\n\}", src, re.S)
    if not m:
        raise SystemExit("exerciseWeaponsTable nao encontrada em " + WEAPONS_LUA)
    return sorted(set(int(x) for x in re.findall(r"\[(\d+)\]", m.group(1))))


def render(name, ids, comment):
    body = ",\n".join("\t%d" % i for i in ids)
    return "%slocal %s = {\n%s\n}" % (comment, name, body)


def replace_list(src, name, ids, comment):
    # a lista vai de "local <name> = {" ate' a primeira linha com "}" sozinha
    pattern = re.compile(
        r"(?:^--[^\n]*\n)*^local %s = \{\r?\n.*?^\}" % re.escape(name),
        re.S | re.M,
    )
    if not pattern.search(src):
        raise SystemExit("lista %s nao encontrada em %s" % (name, HELPER_LUA))
    new = render(name, ids, comment)
    if "\r\n" in src:
        new = new.replace("\n", "\r\n")
    return pattern.sub(lambda _: new, src, count=1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="so' verifica, nao escreve")
    args = ap.parse_args()

    dummies = dummy_ids()
    weapons = weapon_ids()

    src = read(HELPER_LUA)
    out = replace_list(
        src,
        DUMMY_LIST,
        dummies,
        "-- Exercise dummies: gerado por tools/gen_helper_training_ids.py a partir do\n"
        "-- items.xml (type=dummy). NAO editar a mao -- os ids do RubinOT que vinham\n"
        "-- aqui (61621..65902) nao existem no nosso datapack.\n",
    )
    out = replace_list(
        out,
        WEAPON_LIST,
        weapons,
        "-- Exercise weapons: gerado por tools/gen_helper_training_ids.py a partir do\n"
        "-- exerciseWeaponsTable do exercise_training_weapons.lua.\n",
    )

    print("dummies: %d  exercise weapons: %d" % (len(dummies), len(weapons)))

    if out == src:
        print("helper.lua ja' esta' em dia")
        return 0

    if args.check:
        print("helper.lua DESATUALIZADO -- rode sem --check")
        return 1

    with io.open(HELPER_LUA, "w", encoding="utf-8", newline="") as f:
        f.write(out)
    print("helper.lua atualizado")
    return 0


if __name__ == "__main__":
    sys.exit(main())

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

O webclient (webclient/src/core/helper/training_ids.ts) recebe as MESMAS listas,
mais o skill de cada exercise weapon (rotulo do picker) e quais spells de stance
do Helper existem de fato no servidor (spell:name nos scripts de spells) --
o RubinOT tem Master of Flames/Aura of.../Divine Defiance etc. que o nosso
datapack ainda nao tem; o helper web dispensa essas em vez de gritar no chat.

Rodar depois de acrescentar dummy, exercise weapon ou spell de stance no datapack:

    python tools/gen_helper_training_ids.py           # reescreve helper.lua + training_ids.ts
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
WEB_TS = os.path.join(REPO, "webclient", "src", "core", "helper", "training_ids.ts")
SPELL_DIRS = [
    os.path.join(REPO, "server", "data", "scripts", "spells"),
    os.path.join(REPO, "server", "data-otservbr-global", "scripts"),
]

# Spells de "Stance"/"Aura" do painel do shooter (helper.lua var_0_49), por
# vocacao promovida (8 EK, 7 RP, 6 ED, 9 EM, 5 MS) -- copia fiel da lista do .exe.
STANCE_NAMES = {
    8: ["Protector", "Blood Rage"],
    7: ["Sharpshooter", "Divine Defiance"],
    6: ["Elemental Synthesis", "Shared Conservation"],
    9: ["Virtue of Harmony", "Virtue of Justice", "Virtue of Sustain"],
    5: ["Master of Decay", "Master of Flames", "Master of Thunder", "Aura of Sapped Strength", "Aura of Exposed Weakness"],
}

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


def weapon_table():
    """{id: 'SKILL_SWORD', ...} da exerciseWeaponsTable."""
    src = read(WEAPONS_LUA)
    m = re.search(r"exerciseWeaponsTable\s*=\s*\{(.*?)\n\}", src, re.S)
    if not m:
        raise SystemExit("exerciseWeaponsTable nao encontrada em " + WEAPONS_LUA)
    table = {}
    for idm, skill in re.findall(r"\[(\d+)\]\s*=\s*\{\s*skill\s*=\s*(SKILL_\w+)", m.group(1)):
        table[int(idm)] = skill
    return table


def weapon_ids():
    return sorted(weapon_table())


def stances_on_server():
    """Nomes de stance que tem spell:name(...) em algum script de spell do servidor."""
    wanted = set(n for names in STANCE_NAMES.values() for n in names)
    found = set()
    for root in SPELL_DIRS:
        for dirpath, _dirs, files in os.walk(root):
            for fn in files:
                if not fn.endswith(".lua"):
                    continue
                src = read(os.path.join(dirpath, fn))
                for name in re.findall(r'spell:name\("([^"]+)"\)', src):
                    if name in wanted:
                        found.add(name)
    return sorted(found)


def render_ts(dummies, weapons, stances):
    lines = [
        "// GERADO por tools/gen_helper_training_ids.py -- NAO editar a mao.",
        "// Fontes: items.xml (type=dummy), exercise_training_weapons.lua (exerciseWeaponsTable)",
        "// e spell:name(...) dos scripts de spells do servidor (stances que existem de fato).",
        "",
        "/** exercise dummies (id de item) que o Auto Training procura no chao */",
        "export const EXERCISE_DUMMIES: number[] = [%s];" % ", ".join(str(i) for i in dummies),
        "",
        "/** exercise weapons: id do item -> skill que treina (constante do servidor) */",
        "export const EXERCISE_WEAPONS: Record<number, string> = {",
    ]
    for i in sorted(weapons):
        lines.append('  %d: "%s",' % (i, weapons[i]))
    lines += [
        "};",
        "",
        "/** spells de Stance/Aura do painel do shooter, por vocacao promovida (helper.lua var_0_49) */",
        "export const STANCE_NAMES: Record<number, string[]> = {",
    ]
    for voc in sorted(STANCE_NAMES):
        lines.append("  %d: [%s]," % (voc, ", ".join('"%s"' % n for n in STANCE_NAMES[voc])))
    lines += [
        "};",
        "",
        "/** stances que o servidor conhece (spell:name nos scripts); as outras sao do RubinOT e ainda nao existem aqui */",
        "export const STANCES_ON_SERVER: string[] = [%s];" % ", ".join('"%s"' % n for n in stances),
        "",
    ]
    return "\n".join(lines)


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
    weapons_table = weapon_table()
    weapons = sorted(weapons_table)
    stances = stances_on_server()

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

    ts_new = render_ts(dummies, weapons_table, stances)
    ts_old = read(WEB_TS) if os.path.exists(WEB_TS) else None

    print("dummies: %d  exercise weapons: %d  stances no servidor: %d/%d" % (
        len(dummies), len(weapons), len(stances), sum(len(v) for v in STANCE_NAMES.values())))

    dirty = []
    if out != src:
        dirty.append("helper.lua")
    if ts_new != ts_old:
        dirty.append("training_ids.ts")
    if not dirty:
        print("helper.lua e training_ids.ts ja' estao em dia")
        return 0

    if args.check:
        print("DESATUALIZADO (%s) -- rode sem --check" % ", ".join(dirty))
        return 1

    if out != src:
        with io.open(HELPER_LUA, "w", encoding="utf-8", newline="") as f:
            f.write(out)
        print("helper.lua atualizado")
    if ts_new != ts_old:
        with io.open(WEB_TS, "w", encoding="utf-8", newline="") as f:
            f.write(ts_new)
        print("training_ids.ts atualizado")
    return 0


if __name__ == "__main__":
    sys.exit(main())

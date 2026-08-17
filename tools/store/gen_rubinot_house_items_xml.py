# -*- coding: utf-8 -*-
"""Registra os House Items do RubinOT no items.xml e gera as acoes de shrine.

Entrada: tools/store/house_items_datmap.json  (categoria/Nome -> id no dat deles)
         tools/rubinot_items/map.json         (id do dat -> id NOSSO no appearances)

Saida:
  server/data/items/items.xml                 bloco entre marcadores (idempotente)
  server/data/scripts/actions/objects/rubinot_house_items.lua
      - daily reward shrines + reward chests -> DailyReward.loadDailyReward
      - imbuing shrines -> openImbuementWindow (mesmo gate do imbuement_shrine.lua)

Rodar DEPOIS de tools/add_rubinot_items.py (que preenche o map.json).
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
ITEMS_XML = os.path.join(REPO, "server", "data", "items", "items.xml")
ACTIONS = os.path.join(REPO, "server", "data", "scripts", "actions", "objects", "rubinot_house_items.lua")

INICIO = "\t<!-- RUBINOT HOUSE ITEMS: inicio (gerado por tools/store/gen_rubinot_house_items_xml.py) -->"
FIM = "\t<!-- RUBINOT HOUSE ITEMS: fim -->"

DUMMY_DESC = "You can train your skills by using training weapons with this exercise dummy."
KIT = 23398  # ITEM_DECORATION_KIT (wrapableto)


def artigo(nome):
    return "an" if nome[:1].lower() in "aeiou" else "a"


def atributos(cat):
    """Lista de (chave, valor) por categoria; type dummy vira no aninhado."""
    base = [("primarytype", "furniture"), ("wrapableto", str(KIT))]
    if cat == "containers":
        return base + [("containersize", "18")]
    if cat == "lockers":
        return base + [("containersize", "30")]
    if cat == "dustbins":
        return [("primarytype", "utilities"), ("wrapableto", str(KIT)), ("type", "trashholder")]
    if cat == "mailboxes":
        return [("primarytype", "utilities"), ("wrapableto", str(KIT)),
                ("type", "mailbox"), ("usedbyhouseguests", "1")]
    return base


def main():
    datmap = json.load(open(os.path.join(HERE, "house_items_datmap.json"), encoding="utf-8"))
    idmap = json.load(open(os.path.join(REPO, "tools", "rubinot_items", "map.json"), encoding="utf-8"))

    itens = []          # (nosso id, categoria, Nome)
    faltando = []
    for chave, datid in sorted(datmap.items()):
        cat, nome = chave.split("/", 1)
        nosso = idmap.get(str(datid))
        if not nosso:
            faltando.append(chave)
            continue
        itens.append((int(nosso), cat, nome))
    if faltando:
        raise SystemExit(f"sem id nosso (rode add_rubinot_items.py): {faltando}")
    itens.sort()

    # ---------------- items.xml ----------------
    linhas = [INICIO]
    for oid, cat, nome in itens:
        nome_xml = nome.lower().replace('"', "&quot;")
        linhas.append(f'\t<item id="{oid}" article="{artigo(nome)}" name="{nome_xml}">')
        for k, v in atributos(cat):
            linhas.append(f'\t\t<attribute key="{k}" value="{v}"/>')
        if cat == "dummies":
            linhas.append(f'\t\t<attribute key="description" value="{DUMMY_DESC}"/>')
            linhas.append('\t\t<attribute key="type" value="dummy">')
            linhas.append('\t\t\t<attribute key="rate" value="110"/>')
            linhas.append("\t\t</attribute>")
        linhas.append("\t</item>")
    linhas.append(FIM)
    bloco = "\n".join(linhas)

    xml = open(ITEMS_XML, encoding="utf-8").read()
    if INICIO in xml:
        xml = re.sub(re.escape(INICIO) + r".*?" + re.escape(FIM), bloco, xml, flags=re.S)
    else:
        xml = xml.replace("</items>", bloco + "\n</items>")
    open(ITEMS_XML, "w", encoding="utf-8", newline="\n").write(xml)
    print(f"items.xml: {len(itens)} itens no bloco")

    # ---------------- acoes ----------------
    reward_ids = sorted(oid for oid, cat, _ in itens if cat in ("daily-rewards", "reward-chests"))
    imbu_ids = sorted(oid for oid, cat, _ in itens if cat == "imbuing-shrines")
    lua = f"""-- Gerado por tools/store/gen_rubinot_house_items_xml.py
-- House Items custom do RubinOT: shrines de daily reward (+ reward chests) e
-- imbuing shrines compraveis na Game Store.

local rubinotRewardShrine = Action()

function rubinotRewardShrine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
\tDailyReward.loadDailyReward(player, 0)
\treturn true
end

rubinotRewardShrine:id({", ".join(map(str, reward_ids))})
rubinotRewardShrine:register()

local rubinotImbuingShrine = Action()

function rubinotImbuingShrine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
\tif configManager.getBoolean(configKeys.TOGGLE_IMBUEMENT_SHRINE_STORAGE) and player:getStorageValue(Storage.Quest.U11_02.ForgottenKnowledge.Tomes) ~= 1 then
\t\treturn player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You did not collect enough knowledge from the ancient Shapers. Visit the Shaper temple in Thais for help.")
\tend

\tplayer:openImbuementWindow()
\treturn true
end

rubinotImbuingShrine:id({", ".join(map(str, imbu_ids))})
rubinotImbuingShrine:register()
"""
    open(ACTIONS, "w", encoding="utf-8", newline="\n").write(lua)
    print(f"acoes: {len(reward_ids)} reward + {len(imbu_ids)} imbuing -> {os.path.relpath(ACTIONS, REPO)}")


if __name__ == "__main__":
    main()

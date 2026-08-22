# -*- coding: utf-8 -*-
"""Gera as tabs de House Items do RubinOT na Game Store.

Fonte: C:\\Users\\felip\\Desktop\\RubinOT-HouseItems\\ (imagens 64x64 do wiki,
coletadas por fetch_house_items.py + README.md com o "como obter" de cada item).

Saida:
  server/store-images/64/<Nome_Do_Item>.png     (icone da oferta; nao sobrescreve
                                                 icone ja existente no acervo)
  server/store-images/13/Category_House<X>.png  (icone da tab, copiado do 1o item)
  server/data/modules/scripts/gamestore/catalog/house_rubinot_<slug>.lua

itemtype: sai de house_items_datmap.json (categoria/Nome -> id do dat deles) +
tools/rubinot_items/map.json (dat -> id NOSSO no appearances, preenchido por
add_rubinot_items.py). Item sem id portado cai no PLACEHOLDER oficial da categoria,
marcado com TODO.

Idempotente: rodar de novo regenera os .lua e so escreve imagem que falta.
"""
import json
import os
import re
import sys

from PIL import Image

SRC = r"C:\Users\felip\Desktop\RubinOT-HouseItems"
REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
IMG64 = os.path.join(REPO, "server", "store-images", "64")
IMG13 = os.path.join(REPO, "server", "store-images", "13")
CATALOG = os.path.join(REPO, "server", "data", "modules", "scripts", "gamestore", "catalog")

# slug do wiki -> (nome da tab, itemtype placeholder oficial, preco placeholder)
CATEGORIES = {
    "containers": ("Containers", 31687, 250),  # Hrodmiran Chest
    "daily-rewards": ("Daily Rewards", 25720, 300),  # reward shrine
    "dummies": ("Dummies", 28558, 300),  # exercise dummy
    "dustbins": ("Dustbins", 2526, 100),  # dustbin
    "imbuing-shrines": ("Imbuing Shrines", 25103, 300),  # imbuing shrine
    "lockers": ("Lockers", 2791, 150),  # locker kit
    "mailboxes": ("Mailboxes", 3501, 150),  # mailbox
    "orbs": ("Orbs", 3060, 150),  # orb
    "pedestals": ("Pedestals", 2049, 150),  # pedestal
    "house-others": ("House Others", 27679, 150),  # alchemistic bookstand
    "reward-chests": ("Reward Chests", 19250, 250),  # reward chest
    "thrones": ("Thrones", 2354, 250),  # throne
}

DESCRIPTION = "{house}\\n{box}\\n{storeinbox}\\n{backtoinbox}"


def icon_name(item):
    s = re.sub(r"[^A-Za-z0-9 _\-]", "", item)  # tira apostrofo etc.
    return re.sub(r"\s+", "_", s.strip()) + ".png"


def first_frame_png(src_path, dest_path):
    im = Image.open(src_path)
    try:
        im.seek(0)
    except Exception:
        pass
    im = im.convert("RGBA")
    if im.size != (64, 64):
        im = im.resize((64, 64), Image.NEAREST)
    im.save(dest_path)


def parse_readme():
    """README.md -> {slug: {nome do item: como obter}}"""
    info = {}
    cur = None
    path = os.path.join(SRC, "README.md")
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^## ([a-z\-]+) ", line)
        if m:
            cur = m.group(1)
            info[cur] = {}
            continue
        m = re.match(r"^\| (.+?) \| (.*?) \| (.*?) \|$", line)
        if m and cur and m.group(1) != "Item" and not m.group(1).startswith("---"):
            info[cur][m.group(1)] = m.group(2).strip()
    return info


def lua_str(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def load_ids():
    """categoria/Nome -> id NOSSO no appearances (None se ainda nao portado)."""
    here = os.path.dirname(os.path.abspath(__file__))
    try:
        datmap = json.load(open(os.path.join(here, "house_items_datmap.json"), encoding="utf-8"))
        idmap = json.load(open(os.path.join(REPO, "tools", "rubinot_items", "map.json"), encoding="utf-8"))
    except FileNotFoundError:
        return {}
    return {chave: int(idmap[str(datid)]) for chave, datid in datmap.items() if str(datid) in idmap}


def main():
    obtain_info = parse_readme()
    ids = load_ids()
    total, reused, placeholders = 0, 0, 0
    for slug, (tab_name, placeholder, price) in CATEGORIES.items():
        cat_dir = os.path.join(SRC, slug)
        items = sorted(f for f in os.listdir(cat_dir) if not f.endswith(".md"))
        if not items:
            print(f"[aviso] {slug} vazio")
            continue

        offers = []
        for fname in items:
            name = os.path.splitext(fname)[0]
            icon = icon_name(name)
            dest = os.path.join(IMG64, icon)
            if os.path.exists(dest):
                reused += 1  # icone ja existente (ex.: dump da loja deles) — manter
            else:
                first_frame_png(os.path.join(cat_dir, fname), dest)
            obtain = obtain_info.get(slug, {}).get(name, "")
            desc = DESCRIPTION
            if obtain:
                desc = f"<i>{lua_str(obtain)}</i>\\n\\n" + DESCRIPTION
            oid = ids.get(f"{slug}/{name}")
            if oid is None:
                placeholders += 1
            offers.append((name, icon, desc, oid))
            total += 1

        # icone da tab: primeiro item da categoria
        cat_icon = "Category_HouseRubinot_" + re.sub(r"[^A-Za-z0-9]", "", tab_name) + ".png"
        cat_icon_path = os.path.join(IMG13, cat_icon)
        if not os.path.exists(cat_icon_path):
            first_frame_png(os.path.join(cat_dir, items[0]), cat_icon_path)

        lua = []
        lua.append("-- Gerado por tools/store/gen_rubinot_house_tabs.py — House Items do RubinOT")
        lua.append("-- (wiki.rubinot.com). ATENCAO: itemtype e PLACEHOLDER oficial ate o port dos")
        lua.append("-- itens custom (ver tools/rubinot_items/ e add_rubinot_items.py).")
        lua.append("return {")
        lua.append(f'\ticons = {{ "{cat_icon}" }},')
        lua.append(f'\tname = "{tab_name}",')
        # as tabs custom sairam de "House" em 2026-08-22: eram 12 e afogavam as
        # abas oficiais na arvore, entao moram numa categoria propria
        lua.append('\tparent = "House Customs",')
        lua.append("\trookgaard = true,")
        lua.append("\tstate = GameStore.States.STATE_NONE,")
        lua.append("\toffers = {")
        for name, icon, desc, oid in offers:
            lua.append("\t\t{")
            lua.append(f'\t\t\ticons = {{ "{icon}" }},')
            lua.append(f'\t\t\tname = "{lua_str(name)}",')
            lua.append(f"\t\t\tprice = {price},")
            if oid is not None:
                lua.append(f"\t\t\titemtype = {oid},")
            else:
                lua.append(f"\t\t\titemtype = {placeholder}, -- TODO: id custom RubinOT (placeholder)")
            lua.append("\t\t\tcount = 1,")
            lua.append(f'\t\t\tdescription = "{desc}",')
            lua.append("\t\t\ttype = GameStore.OfferTypes.OFFER_TYPE_HOUSE,")
            lua.append("\t\t},")
        lua.append("\t},")
        lua.append("}")
        out = os.path.join(CATALOG, f"house_rubinot_{slug.replace('-', '_')}.lua")
        with open(out, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lua) + "\n")
        print(f"[ok] {slug}: {len(offers)} ofertas -> {os.path.basename(out)}")

    print(f"Total: {total} ofertas ({reused} icones ja existiam no acervo e foram mantidos, "
          f"{placeholders} ainda com itemtype placeholder)")


if __name__ == "__main__":
    sys.exit(main())

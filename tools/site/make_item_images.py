#!/usr/bin/env python3
"""Gera as imagens de item que o site usa (equipamento da ficha do personagem).

O MyAAC monta `images/items/<id>.<ext>` (getItemImage, system/functions.php) mas
so traz os 11 placeholders de slot vazio — todo item equipado virava imagem
quebrada com o id no alt. As figuras saem dos NOSSOS assets (appearances.dat +
folhas do catalog em client/data/things/1525), entao item custom do Elysera
tambem aparece; o leitor e o mesmo do tools/otbm_render.py.

    python tools/site/make_item_images.py            # so os equipaveis
    python tools/site/make_item_images.py --ids 3031 3043

So os equipaveis: o appearances tem 43 mil objetos (parede, chao, decoracao) e
a ficha do personagem so mostra os 10 slots. A lista sai do items.xml, dos que
tem slot/weaponType/armor/attack/defense/shootType — ~1,6 mil arquivos, ~2 MB.

Saida: server/docker/quickstart/myaac/items/<id>.png (COPY do Dockerfile do
MyAAC para /var/www/html/images/items/, junto dos no_*.gif do proprio MyAAC).
"""

import argparse
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "outfits"))

from otbm_render import Assets  # noqa: E402

ITEMS_XML = ROOT / "server" / "data" / "items" / "items.xml"
OUT = ROOT / "server" / "docker" / "quickstart" / "myaac" / "items"
SLOT = 32
# `slot` e a chave que este datapack usa (nao `slotType`) — e a que pega mochila,
# anel e amuleto; o resto sao armas/armaduras. `stopduration` entra pelas tochas
# e lampiões, que o jogador carrega no slot de municao e nao tem nenhuma das
# outras (11 ids a mais). O que escapar cai na arte de slot vazio no twig.
EQUIP_KEYS = {"slot", "slottype", "weapontype", "armor", "attack", "defense",
              "shoottype", "stopduration"}


def equippable_ids() -> set:
    """Ids do items.xml que podem ocupar um slot do inventario.

    Regex e nao ElementTree de proposito: o items.xml do datapack tem entidade
    invalida (o parser morre na linha 86128) e aqui so interessa o cabecalho de
    cada <item> e as chaves dos <attribute>.

    O corpo vai ate o PROXIMO <item, nao ate </item>: o arquivo tem entradas sem
    tag de fechamento, e casar com </item> faz uma entrada engolir a seguinte —
    foi o que deixou de fora o spellbook of the novice (21400) e o scorcher
    (21348), que vem logo depois de uma dessas.
    """
    src = ITEMS_XML.read_text(encoding="utf-8", errors="replace")
    ids = set()
    for m in re.finditer(r"<item\b([^>]*)>(.*?)(?=<item\b|</items>|\Z)", src, re.S):
        head, body = m.group(1), m.group(2)
        keys = {k.lower() for k in re.findall(r'key="([^"]+)"', body)}
        if not (EQUIP_KEYS & keys):
            continue
        one = re.search(r'\bid="(\d+)"', head)
        if one:
            ids.add(int(one.group(1)))
            continue
        lo, hi = re.search(r'fromid="(\d+)"', head), re.search(r'toid="(\d+)"', head)
        if lo and hi:
            ids.update(range(int(lo.group(1)), int(hi.group(1)) + 1))
    return ids


def icon(assets: Assets, oid: int):
    """Sprite do item num quadro de 32x32, como o slot do inventario."""
    art = assets.item(oid, 0, 0, 0)
    if art is None:
        return None
    box = art.getbbox()
    if box is None:
        return None
    art = art.crop(box)
    if art.width > SLOT or art.height > SLOT:
        # item de 64px (dois-maos, moveis): o client tambem encolhe para caber
        # no slot — LANCZOS porque NEAREST em /2 come metade dos pixels
        scale = min(SLOT / art.width, SLOT / art.height)
        art = art.resize((max(1, round(art.width * scale)),
                          max(1, round(art.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (SLOT, SLOT), (0, 0, 0, 0))
    out.alpha_composite(art, ((SLOT - art.width) // 2, (SLOT - art.height) // 2))
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--ids", nargs="*", type=int, help="so estes ids")
    args = ap.parse_args()

    assets = Assets()
    ids = set(args.ids) if args.ids else equippable_ids()
    OUT.mkdir(parents=True, exist_ok=True)

    done, missing = 0, []
    for oid in sorted(ids):
        img = icon(assets, oid)
        if img is None:
            missing.append(oid)
            continue
        img.save(OUT / f"{oid}.png", optimize=True)
        done += 1

    total = sum(f.stat().st_size for f in OUT.glob("*.png")) // 1024
    print(f"{done} imagens em {OUT} ({total} KB)")
    if missing:
        # id do items.xml sem aparencia e normal: item de servidor sem arte
        # propria (o cliente resolve por outro id) ou faixa fromid/toid larga
        print(f"{len(missing)} sem sprite no appearances: "
              f"{', '.join(map(str, missing[:12]))}{' ...' if len(missing) > 12 else ''}")


if __name__ == "__main__":
    main()

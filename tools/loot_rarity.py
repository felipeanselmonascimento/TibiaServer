r"""Molduras de loot value (Colourise Loot Value) — arte do RubinOT.

O client deles desenha a moldura em C++ (`UIItem::draw`, 0x14075f030 no
rubinot_dx.exe): monta o caminho `data/images/ui/rarity_` + `square_`/`corner_`
+ a cor da faixa e desenha a textura no rect do item com 1 px de recuo. O
estado (0 None / 1 Frames / 2 Corners) decide QUANDO desenhar:

    estado 1 (Frames)  -> ANTES do sprite do item (fundo)
    estado 2 (Corners) -> DEPOIS do sprite do item (overlay)

Como aqui a moldura e' Lua e todo filho de widget desenha depois do item, o
modo Frames entra pre-composto no proprio fundo do slot (item.png + a moldura
32x32 em 1,1) -> `item_rarity_<cor>.png`. O modo Corners continua sendo um
filho por cima, que e' exatamente a ordem deles.

A arte sai do dump `RubinOT-Images\_unnamed` (nomes viraram hash porque o
caminho e' concatenado em runtime, entao o rtc_dump nao resolve o nome).

    python tools/loot_rarity.py
"""
import os
import shutil
import sys

from PIL import Image

COLORS = ["white", "green", "blue", "purple", "gold"]

# hash do indice do RTC (rtc_dump.key) do caminho normalizado ui/rarity_*.png
RUBINOT_ART = {
    "rarity_square_white": "dat05_e3c3ddc7873f5093_32x32.png",
    "rarity_square_green": "dat05_5ad48222fa6aac7a_32x32.png",
    "rarity_square_blue": "dat05_9e8943908fec6519_32x32.png",
    "rarity_square_purple": "dat05_10f3b9512c4478c7_32x32.png",
    "rarity_square_gold": "dat05_2a839e1ca0a39f22_32x32.png",
    "rarity_corner_white": "dat05_bc2df1e8eb54dbe1_32x32.png",
    "rarity_corner_green": "dat05_cb9f39e66a1f8e96_32x32.png",
    "rarity_corner_blue": "dat05_146b99a42ebef596_32x32.png",
    "rarity_corner_purple": "dat05_8a116a7f4ac63089_32x32.png",
    "rarity_corner_gold": "dat05_e0088feafc6c8997_32x32.png",
}

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "client", "data", "images", "ui")
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "RubinOT-Images", "_unnamed")


def copy_art():
    if not os.path.isdir(SRC):
        print("dump do RubinOT ausente (%s) — usando a arte ja versionada" % SRC)
        return
    for name, blob in RUBINOT_ART.items():
        src = os.path.join(SRC, blob)
        if not os.path.exists(src):
            print("faltando: %s" % src)
            continue
        shutil.copy(src, os.path.join(UI, name + ".png"))
    print("arte copiada: %d arquivos" % len(RUBINOT_ART))


def make_slots():
    """item.png + rarity_square_<cor> em (1,1) — o fundo do slot ja com moldura"""
    base = Image.open(os.path.join(UI, "item.png")).convert("RGBA")
    for color in COLORS:
        frame = Image.open(os.path.join(UI, "rarity_square_%s.png" % color)).convert("RGBA")
        out = base.copy()
        out.alpha_composite(frame, ((base.width - frame.width) // 2, (base.height - frame.height) // 2))
        out.save(os.path.join(UI, "item_rarity_%s.png" % color))
    print("slots compostos: %d" % len(COLORS))


if __name__ == "__main__":
    copy_art()
    make_slots()

"""Gera a arte do HUD que o port do RubinOT referencia e que nao veio no acervo.

Duas familias de arquivo faltavam, e as duas causam falha *silenciosa* na tela
(a textura nao carrega, o widget fica vazio e o jogo nao acusa nada alem de uma
linha no `otclient.log`):

1. `data/images/game/topbar/progress/` — **a pasta inteira nao existia**. O
   `game_topbar` monta o caminho em runtime
   (`progressbar-large-{100,95,60,30,10,4}`, `mana-`, `manashield-`,
   `shieldmana-`, com sufixo `-vertical` nos layouts left/right e prefixo
   `wide-` no vertical+large) e pinta a barra com
   `setImageClip` (recorte na fonte) + `setImageRect` (retangulo de destino,
   encolhido pela porcentagem). Sem a arte, vida e mana ficavam com o texto
   certo e a barra sempre vazia.

   A arte sai das tiras de 1 px do cliente oficial que ja estao no repo
   (`data/images/bars/horizontal_*_progressbar_*`): sao gradientes verticais de
   1 px de largura feitos justamente para ser esticados. As faixas do oficial
   (100/95/60/30/10/4) sao as MESMAS que o modulo pede, entao o mapeamento e
   direto. `small` (1x12) serve as barras horizontais (altura 12) e `large`
   (1x25) a espessura do layout vertical+large (25).

2. `data/images/game/states/` — 8 icones de condicao. O acervo do RubinOT tem
   30 dos 38, e os que faltam sao recortados de `player-state-flags.png`
   (369x9 = 41 celulas de 9x9, a folha do mehah/cliente oficial). O indice de
   cada condicao veio da tabela `ConditionIcons` do gamelib pre-port
   (`git show cf9d05e:client/modules/gamelib/player.lua`), e a convencao
   (1-based, celula de 9 px) se confirma sozinha: 17 dos 23 icones que existem
   nos dois lados batem pixel a pixel na celula prevista.

Os dois arquivos de nome numerico (`28.png`, `39.png`) sao celulas da mesma
folha com deslocamento +2 (28->celula 30, 39->celula 41), o que da `29.png` =
celula 31 — e a celula 31 e mesmo o par de 30: o mesmo arbusto, com o "certo"
verde por cima (area de descanso ativa).

    python tools/hud/make_hud_assets.py

Idempotente: reescreve sempre a barra (deterministica) e so cria icone de
estado que estiver faltando, para nao passar por cima da arte do RubinOT que ja
esta instalada.
"""

import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "client", "data", "images")
STRIPS = os.path.join(DATA, "bars")
PROGRESS = os.path.join(DATA, "game", "topbar", "progress")
STATES = os.path.join(DATA, "game", "states")

# --------------------------------------------------------------- barras do topo
#
# Maior recorte que o modulo pede em cada eixo (topbar.lua, tabelas de tamanho):
# vida 803, mana/escudo 827. Gerar tudo no maior cobre todos os layouts.
LONG = 827
THIN = 12       # altura das barras horizontais / largura das verticais
WIDE = 25       # espessura do layout vertical+large
SHIELD_IN_MANA = 6   # altura que o modulo forca quando o escudo ocupa a barra de mana
SHIELD_BAR = 5       # altura da barra separada de escudo

TIERS = ("100", "95", "60", "30", "10", "4")


def strip(name):
    """Le uma tira de 1 px do oficial e devolve a coluna de pixels."""
    img = Image.open(os.path.join(STRIPS, name)).convert("RGBA")
    if img.width != 1:
        raise SystemExit("%s deveria ter 1 px de largura, tem %d" % (name, img.width))
    return img


def horizontal(col, length, thickness):
    """Estica a coluna para (length x thickness): gradiente na altura, uniforme na largura."""
    return col.resize((1, thickness), Image.LANCZOS).resize((length, thickness), Image.NEAREST)


def vertical(col, length, thickness):
    """Mesma tira virada 90 graus: gradiente na largura, uniforme na altura."""
    return horizontal(col, length, thickness).transpose(Image.ROTATE_90)


def write(img, name):
    path = os.path.join(PROGRESS, name)
    img.save(path)
    return path


def make_topbar_bars():
    os.makedirs(PROGRESS, exist_ok=True)
    written = 0

    for tier in TIERS:
        small = strip("horizontal_health_progressbar_small_%s.png" % tier)
        large = strip("horizontal_health_progressbar_large_%s.png" % tier)
        write(horizontal(small, LONG, THIN), "progressbar-large-%s.png" % tier)
        write(vertical(small, LONG, THIN), "progressbar-large-%s-vertical.png" % tier)
        write(vertical(large, LONG, WIDE), "wide-progressbar-large-%s-vertical.png" % tier)
        written += 3

    mana_small = strip("horizontal_mana_progressbar_small.png")
    mana_large = strip("horizontal_mana_progressbar_large.png")
    write(horizontal(mana_small, LONG, THIN), "mana-progressbar-large-100.png")
    write(vertical(mana_small, LONG, THIN), "mana-progressbar-large-100-vertical.png")
    write(vertical(mana_large, LONG, WIDE), "wide-mana-progressbar-large-100-vertical.png")
    written += 3

    # escudo magico: dentro da barra de mana (6 px) e na barra propria (5 px)
    shield = strip("horizontal_manashield_progressbar_small.png")
    write(horizontal(shield, LONG, SHIELD_IN_MANA), "manashield-progressbar-large-100.png")
    write(vertical(shield, LONG, SHIELD_IN_MANA), "manashield-progressbar-large-100-vertical.png")
    write(horizontal(shield, LONG, SHIELD_BAR), "shieldmana-progressbar-large-100.png")
    write(vertical(shield, LONG, SHIELD_BAR), "shieldmana-progressbar-large-100-vertical.png")
    written += 4

    print("barras do topbar: %d arquivos em %s" % (written, PROGRESS))


# ------------------------------------------------------------ icones de estado
#
# indice (1-based) da celula em player-state-flags.png -> nome do arquivo que o
# gamelib do port pede. So os que faltam no acervo do RubinOT.
MISSING_STATES = {
    2: "burning",
    11: "dazzled",
    14: "protection_zone_block",
    18: "sufferringintenserhex",
    19: "sufferringgreaterhex",
    23: "curseii",
    25: "curseiv",
    31: "29",            # par do 28.png (area de descanso ativa)
}

# icones que existem dos dois lados: servem de prova de que o indice esta certo
KNOWN_STATES = {
    1: "poisoned", 3: "electrified", 4: "drunk", 6: "slowed", 7: "haste",
    8: "logout_block", 9: "drowning", 10: "freezing", 12: "cursed",
    13: "strengthened", 15: "protection_zone", 16: "bleeding",
    17: "sufferringlesserhex", 20: "rooted", 21: "feared", 28: "agony",
    30: "28", 32: "hungry", 41: "39",
}

CELL = 9


def cell(sheet, index):
    x = (index - 1) * CELL
    return sheet.crop((x, 0, x + CELL, CELL))


def make_state_icons():
    sheet = Image.open(os.path.join(STATES, "player-state-flags.png")).convert("RGBA")
    if sheet.height != CELL:
        raise SystemExit("folha com altura inesperada: %d" % sheet.height)

    ok = bad = 0
    for index, name in sorted(KNOWN_STATES.items()):
        path = os.path.join(STATES, "%s.png" % name)
        if not os.path.exists(path):
            continue
        ref = Image.open(path).convert("RGBA")
        if cell(sheet, index).tobytes() == ref.tobytes():
            ok += 1
        else:
            bad += 1
            print("  aviso: %s nao bate com a celula %d (arte propria do RubinOT)" % (name, index))
    print("conferencia da folha: %d de %d icones conhecidos batem pixel a pixel" % (ok, ok + bad))

    created = 0
    for index, name in sorted(MISSING_STATES.items()):
        path = os.path.join(STATES, "%s.png" % name)
        if os.path.exists(path):
            continue
        cell(sheet, index).save(path)
        created += 1
        print("  criado %s.png (celula %d)" % (name, index))
    print("icones de estado: %d criados" % created)


if __name__ == "__main__":
    make_topbar_bars()
    make_state_icons()

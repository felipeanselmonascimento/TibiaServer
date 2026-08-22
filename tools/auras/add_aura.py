#!/usr/bin/env python3
"""Instala as AURAS do RubinOT no nosso appearances (client + servidor).

Aura no nosso stack e um *attached effect*: o servidor guarda o id no campo `lookAura`
do outfit (Canary ja tem tudo isso pronto — `attachedeffects.xml`, storage, janela de
outfit) e o client desenha o thing correspondente grudado no personagem. O que faltava
era a ARTE: as auras do RubinOT sao things de creature do DatSpr legado deles, que o
nosso appearances nao tem.

    python tools/auras/add_aura.py            # instala a lista AURAS abaixo
    python tools/auras/add_aura.py --listar   # so mostra o que seria instalado

Depois de rodar:
  1. `client/mods/game_attachedeffects/auras.lua` e regerado por este script;
  2. as entradas <aura> de `server/data/XML/attachedeffects.xml` idem;
  3. rebuild do client (a arte vai no appearances, que nao e versionado) e
     `docker restart otbr-server-1` (o appearances do server e bind mount).

## Como funciona

- **Arte**: cada aura e um ThingType de creature deles (grupo 0 = parado, 4 direcoes,
  N fases, 1 camada). No DatSpr um thing 2x2 sao QUATRO sprites de 32x32; no
  appearances e UMA celula (spritetype 3 = 64x64, 14 = 96x96, 21 = 128x128 — o mehah
  le sheets estendidos ate 384x384). A ordem de montagem da celula e a do
  `ThingType::draw` com espelhamento, que e a convencao da faixa custom deles.
- **Looktype**: por convencao do repo o id e o PROPRIO id do RubinOT (mesma regra dos
  outfits custom). Os oficiais do 15.25 param em 1949, entao 25xx/27xx esta livre.
- **Idempotente**: guarda o blob protobuf e a lista de folhas da ultima execucao em
  tools/auras/; na proxima remove aquilo antes de reinstalar. Nao mexe no que o
  add_outfit.py e o add_rubinot_items.py instalaram (faixas de sprite id separadas).

Faixa de sprite id: 900.000 pra cima (outfits vao ate ~401.143, itens custom de
500.000 ate ~890 mil).
"""

import argparse
import hashlib
import json
import os
import struct
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "tools"))
sys.path.insert(0, os.path.join(REPO, "tools", "outfits"))

import fetch_rubinot_exe as F                                          # noqa: E402
from add_outfit import (SHEET_SIZE, compress_sheet, decompress_sheet,   # noqa: E402
                        find_client_appearances, to_cip_bmp)

THINGS = os.path.join(REPO, "client", "data", "things", "1525")
CATALOG = os.path.join(THINGS, "catalog-content.json")
SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
PROTOC = os.path.join(REPO, "client", "vcpkg_installed", "windows-release",
                      "x64-windows-static-release", "tools", "protobuf", "protoc.exe")
PROTO_DIR = os.path.join(REPO, "server", "src", "protobuf")   # o .proto do Canary
STATE = os.path.join(HERE, "state.json")
BLOB = os.path.join(HERE, "last_blob.bin")

CREATURE_SECTION = 0x3BFF10
SPRITE = 32
FIRST_SPRITE_ID = 900_000
# spritetype por tamanho de celula (SpriteLayout do client, spriteappearances.cpp)
LAYOUT = {64: 3, 96: 14, 128: 21}

# id da aura (o que vai no lookAura e no attachedeffects.xml) -> thing do RubinOT.
# O nome e o que aparece na Customize Character.
# Id do APPEARANCE da aura no nosso arquivo. Era o proprio `thing` do RubinOT, e isso
# COLIDIU em 2026-08-22: a leva de 69 outfits deles trouxe looktype 2557 (Brino's
# Magician) e 2764 (Oriental Fire femea) — os mesmos numeros de duas auras — e o client
# ficava com um dos dois blocos (a aura, 4x1x1), deixando o outfit sem camada de cor.
#
# O id daqui e' interno: o jogador guarda a aura por `id` (1..8, o que vai no
# attachedeffects.xml e no lookAura), e o registro do client casa por esse mesmo id. Entao
# o appearance mora agora em 3000+, acima de tudo que o catalogo do RubinOT usa.
#
# (O `thing` continua sendo o indice na secao de creature DELES, contado a partir de 1 —
# um a menos que o looktype real, que e' como a fetch_rubinot_exe.py calibra. Era essa
# diferenca de um que fazia os numeros baterem com outfit de verdade.)
LOOK_BASE = 3000


def look_id(aura):
    return LOOK_BASE + aura["id"]


AURAS = [
    {"id": 1, "name": "Ember Wisps",     "thing": 2764},
    {"id": 2, "name": "Blazing Core",    "thing": 2765},
    {"id": 3, "name": "Verdant Motes",   "thing": 2766},
    {"id": 4, "name": "Pale Feather",    "thing": 2767},
    {"id": 5, "name": "Golden Trail",    "thing": 2557},
    {"id": 6, "name": "Crimson Swarm",   "thing": 2642},
    {"id": 7, "name": "Frost Shards",    "thing": 2669},
    {"id": 8, "name": "Arcane Bloom",    "thing": 2727},
]


# ------------------------------------------------------------------ dat deles
class Reader:
    __slots__ = ("d", "o")

    def __init__(self, d, o=0):
        self.d, self.o = d, o

    def u8(self):
        v = self.d[self.o]
        self.o += 1
        return v

    def u16(self):
        v = struct.unpack_from("<H", self.d, self.o)[0]
        self.o += 2
        return v

    def u32(self):
        v = struct.unpack_from("<I", self.d, self.o)[0]
        self.o += 4
        return v

    def skip(self, n):
        self.o += n

    def string(self):
        self.skip(self.u16())


def _s16(v):
    return v - 0x10000 if v >= 0x8000 else v


def read_attributes(r):
    """Mesma tabela do fetch_rubinot_exe (a lista termina em 0xFF).

    Devolve o DISPLACEMENT (attr 25 cru) com sinal: as auras wisp do RubinOT
    carregam valores NEGATIVOS (ex. 65529 = -7) que puxam o canvas para cima do
    corpo — e o desenhador deles subtrai esse par do dest (conferido no binario,
    Creature::internalDraw -> 0x140836060). Vira setOffset no registro do client.
    """
    disp = (0, 0)
    for _ in range(300):
        attr = r.u8()
        if attr == 0xFF:
            return disp
        if attr == 43:                        # custom deles: [u32 id][string]
            r.skip(4)
            r.string()
            continue
        if attr == 16:
            attr = 253
        elif attr == 254:
            attr = 34
        elif attr == 35:
            attr = 251
        elif attr > 16:
            attr -= 1
        if attr == 24:                        # Displacement
            disp = (_s16(r.u16()), _s16(r.u16()))
        elif attr == 21:                      # Light
            r.skip(4)
        elif attr == 33:
            r.skip(10)
            r.string()
            r.skip(3)
        elif attr in (0, 8, 9, 25, 28, 29, 32, 251):
            r.skip(2)
    raise ValueError("lista de atributos sem ThingLastAttr")


def read_creature(r):
    disp = read_attributes(r)
    groups = []
    count = r.u8()
    if not 1 <= count <= 4:
        raise ValueError(f"frame groups fora da faixa: {count}")
    for _ in range(count):
        group_type = r.u8()
        w, h = r.u8(), r.u8()
        if not (1 <= w <= 8 and 1 <= h <= 8):
            raise ValueError(f"tamanho fora da faixa: {w}x{h}")
        if w > 1 or h > 1:
            r.u8()                            # realSize
        layers, px, py, pz = r.u8(), r.u8(), r.u8(), r.u8()
        r.skip(1)                             # byte extra
        r.skip(4 * r.u8())                    # bounding box por direcao
        phases = r.u8()
        durations = []
        if phases > 1:
            r.skip(8)
            durations = [(r.u32(), r.u32()) for _ in range(phases)]
        total = w * h * layers * px * py * pz * phases
        sprites = [r.u32() for _ in range(total)]
        groups.append({"type": group_type, "size": (w, h), "layers": layers,
                       "patterns": (px, py, pz), "phases": phases,
                       "durations": durations, "sprites": sprites,
                       "disp": disp})
    return groups


def load_things(wanted):
    data = open(F.decrypt("Rubinot.dat"), "rb").read()
    n_outfits = struct.unpack_from("<H", data, 8)[0]
    r = Reader(data, CREATURE_SECTION)
    out = {}
    for look_type in range(1, n_outfits + 1):
        try:
            groups = read_creature(r)
        except Exception:
            break
        if look_type in wanted:
            out[look_type] = groups
    missing = wanted - set(out)
    if missing:
        sys.exit(f"nao achei no dat deles: {sorted(missing)}")
    return out


def cell(spr, group, phase, direction):
    """Uma celula (w*32 x h*32) do grupo, na fase e direcao pedidas."""
    px, py, pz = group["patterns"]
    layers, (w, h) = group["layers"], group["size"]
    base = ((((phase * pz + 0) * py + 0) * px + direction) * layers + 0) * h * w
    out = Image.new("RGBA", (w * SPRITE, h * SPRITE), (0, 0, 0, 0))
    for i, sprite_id in enumerate(group["sprites"][base:base + w * h]):
        row, col = divmod(i, w)
        row, col = h - row - 1, w - col - 1        # convencao da faixa custom deles
        out.alpha_composite(spr.get(sprite_id), (col * SPRITE, row * SPRITE))
    return out


# ------------------------------------------------------------------ protobuf
def frame_group(name, group_id, sprite_ids, durations):
    phase_block = ""
    if len(durations) > 1:
        phases = "".join(
            f"        sprite_phase {{ duration_min: {a} duration_max: {b} }}\n"
            for a, b in durations
        )
        phase_block = (
            "      animation {\n"
            "        default_start_phase: 0\n"
            "        synchronized: true\n"
            "        random_start_phase: false\n"
            "        loop_type: ANIMATION_LOOP_TYPE_INFINITE\n"
            "        loop_count: 0\n"
            + phases
            + "      }\n"
        )
    ids = "".join(f"      sprite_id: {sid}\n" for sid in sprite_ids)
    return (
        f"  frame_group {{\n"
        f"    fixed_frame_group: {name}\n"
        f"    id: {group_id}\n"
        f"    sprite_info {{\n"
        f"      pattern_width: 4\n"
        f"      pattern_height: 1\n"
        f"      pattern_depth: 1\n"
        f"      layers: 1\n"
        + ids
        + "      is_opaque: false\n"
        + phase_block
        + "    }\n"
        "  }\n"
    )


def outfit_block(look_type, sprite_ids, durations):
    # os dois grupos usam a mesma arte: aura nao muda entre parado e andando
    return (
        f"outfit {{\n  id: {look_type}\n"
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_IDLE", 0, sprite_ids, durations)
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_MOVING", 1, sprite_ids, durations)
        + "  flags {\n  }\n}\n"
    )


# ------------------------------------------------------------------- saidas
def write_lua(installed):
    path = os.path.join(REPO, "client", "mods", "game_attachedeffects", "auras.lua")
    lines = [
        "-- Auras da Customize Character (arte portada do RubinOT por tools/auras/add_aura.py).",
        "-- ARQUIVO GERADO — reinstalar as auras reescreve este arquivo.",
        "--",
        "-- O id do registro TEM que ser o proprio id do attachedeffects.xml: o Canary",
        "-- entrega a aura pelo canal de attached effect (0x34/0x35 e a lista do",
        "-- AddCreature) usando o id cru do XML — o campo lookAura do outfit so alimenta",
        "-- a janela. Por isso os ids 1..N ficam reservados para aura (os registros demo",
        "-- do mehah em effects.lua foram removidos).",
        "--",
        "-- setOnTop(true): no engine do RubinOT a aura do personagem e desenhada DEPOIS",
        "-- do outfit (na frente) — lido do Creature::internalDraw do rubinot_dx.exe.",
        "-- setOffset: o displacement (attr 25) do thing deles, com sinal — o desenhador",
        "-- subtrai do dest, igualzinho ao offset do AttachedEffect daqui.",
        "",
    ]
    for aura in installed:
        lines.append(
            f'local aura{aura["id"]} = g_attachedEffects.registerByThing({aura["id"]}, '
            f'"{aura["name"]}", {look_id(aura)}, ThingCategoryCreature)'
        )
        lines.append(f'aura{aura["id"]}:setOnTop(true)')
        dx, dy = aura.get("offset", (0, 0))
        if (dx, dy) != (0, 0):
            lines.append(f'aura{aura["id"]}:setOffset({dx}, {dy})')
    lines.append("")
    open(path, "w", encoding="utf-8").write("\n".join(lines))
    print(f"  {os.path.relpath(path, REPO)}")


def write_xml(installed):
    path = os.path.join(REPO, "server", "data", "XML", "attachedeffects.xml")
    auras = "".join(f'\t<aura id="{a["id"]}" name="{a["name"]}" />\n' for a in installed)
    text = (
        "<attachedeffects>\n"
        "\t<!-- aura — arte portada do RubinOT (tools/auras/add_aura.py); o client casa\n"
        "\t     o id com o registro de attached effect em mods/game_attachedeffects/auras.lua -->\n"
        + auras
        + "\t<!-- shader -->\n"
        '\t<shader id="1" name="Outfit - Rainbow" />\n'
        '\t<shader id="2" name="Outfit - Ghost" />\n'
        '\t<shader id="3" name="Outfit - Jelly" />\n'
        '\t<shader id="4" name="Outfit - Fragmented" />\n'
        '\t<shader id="5" name="Outfit - Outline" />\n'
        "</attachedeffects>\n"
    )
    open(path, "w", encoding="utf-8").write(text)
    print(f"  {os.path.relpath(path, REPO)}")


# --------------------------------------------------------------------- main
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--listar", action="store_true")
    args = parser.parse_args()

    things = load_things({a["thing"] for a in AURAS})
    if args.listar:
        for aura in AURAS:
            g = things[aura["thing"]][0]
            w, h = g["size"]
            print(f'{aura["id"]:2d} {aura["name"]:16s} thing {aura["thing"]} '
                  f'{w * SPRITE}x{h * SPRITE} {g["phases"]} fases')
        return

    if not os.path.exists(PROTOC):
        sys.exit(f"protoc nao encontrado em {PROTOC} (compile o client primeiro)")

    client_dat = find_client_appearances()
    catalog = json.load(open(CATALOG, encoding="utf-8"))
    state = json.load(open(STATE)) if os.path.exists(STATE) else {"sheets": []}

    # limpa a instalacao anterior (folhas + blob), para poder reinstalar a vontade
    for name in state.get("sheets", []):
        stale = os.path.join(THINGS, name)
        if os.path.exists(stale):
            os.remove(stale)
    catalog = [e for e in catalog if e.get("file") not in set(state.get("sheets", []))]
    old_blob = open(BLOB, "rb").read() if os.path.exists(BLOB) else b""

    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header = template[:struct.unpack("<I", template[10:14])[0]]

    spr = F.Sprites()
    text, sheets, installed = "", [], []
    next_id = FIRST_SPRITE_ID
    for aura in AURAS:
        group = things[aura["thing"]][0]
        w, h = group["size"]
        size = w * SPRITE
        if w != h or size not in LAYOUT:
            sys.exit(f'{aura["name"]}: celula {w}x{h} sem spritetype equivalente')
        columns = SHEET_SIZE // size
        slots = columns * columns

        # ordem de emissao: (fase, direcao) — casa com o indice do sprite_info
        cells = [cell(spr, group, phase, direction)
                 for phase in range(group["phases"])
                 for direction in range(4)]
        # durações EXATAS do dat deles — sem clamp. Elas são desenhadas de
        # proposito: a Frost Shards pausa 3-9 s (random) e dispara 115 quadros a
        # 40 ms; a Golden Trail para 6 s e pisca. Clampar em 60 ms achatava isso.
        durations = [(max(1, a), max(1, b)) for a, b in group["durations"]] or [(100, 100)]

        # Posicionamento (lido do rubinot_dx.exe + medido da arte):
        # - canvas 2x2: o proprio displacement do dat (com sinal) — e o ajuste
        #   fino autoral deles (wisps: -7,-5 / -5,-5);
        # - canvas maior: o engine deles CENTRA a aura no corpo (GameBigAurasCenter)
        #   e ignora o displacement. No anchor do mehah um pixel (cx,cy) do canvas
        #   cai em dest+(cx,cy)-(w-1)*32 e o corpo fica em ~dest+8, entao o offset
        #   (que o AttachedEffect SUBTRAI) = centroDaArte - (w-1)*32 - 8.
        if w > 2:
            # centro ponderado por alfa, medido nas celulas ja compostas
            sx = sy = sw = 0.0
            for img in cells:
                alpha = img.getchannel("A")
                for y in range(0, img.height, 2):
                    for x in range(0, img.width, 2):
                        a_ = alpha.getpixel((x, y))
                        if a_:
                            sx += x * a_
                            sy += y * a_
                            sw += a_
            cx, cy = (sx / sw, sy / sw) if sw else (w * 16, h * 16)
            aura["offset"] = (round(cx - (w - 1) * SPRITE - 8),
                              round(cy - (h - 1) * SPRITE - 8))
        else:
            aura["offset"] = group["disp"]

        first = next_id
        for start in range(0, len(cells), slots):
            sheet = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, img in enumerate(cells[start:start + slots]):
                sheet.paste(img, ((slot % columns) * size, (slot // columns) * size))
            container = compress_sheet(to_cip_bmp(sheet, header))
            sheet_name = f"sprites-{hashlib.sha256(container).hexdigest()}.bmp.lzma"
            with open(os.path.join(THINGS, sheet_name), "wb") as f:
                f.write(container)
            sheet_first = next_id + start
            catalog.append({"type": "sprite", "file": sheet_name,
                            "spritetype": LAYOUT[size],
                            "firstspriteid": sheet_first,
                            "lastspriteid": sheet_first + slots - 1, "area": 0})
            sheets.append(sheet_name)

        ids = [first + i for i in range(len(cells))]
        text += outfit_block(look_id(aura), ids, durations)
        next_id = first + -(-len(cells) // slots) * slots      # folha inteira por aura
        installed.append(aura)
        print(f'{aura["id"]:2d} {aura["name"]:16s} appearance {look_id(aura)} '
              f'{size}x{size} {group["phases"]} fases, sprites {first}-{first + len(cells) - 1}')

    enc = subprocess.run(
        [PROTOC, f"--proto_path={PROTO_DIR}",
         "--encode=Canary.protobuf.appearances.Appearances", "appearances.proto"],
        input=text.encode(), capture_output=True,
    )
    if enc.returncode != 0:
        sys.exit("protoc encode falhou:\n" + enc.stderr.decode())
    blob = enc.stdout

    for path, label in ((client_dat, "client"), (SERVER_DAT, "server")):
        data = open(path, "rb").read()
        if old_blob and data.endswith(old_blob):
            data = data[:-len(old_blob)]
        elif old_blob and old_blob in data:
            data = data.replace(old_blob, b"", 1)
        with open(path, "wb") as f:
            f.write(data + blob)
        print(f"{label}: appearances.dat = {os.path.getsize(path)} bytes (+{len(blob)})")

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    open(BLOB, "wb").write(blob)
    json.dump({"sheets": sheets}, open(STATE, "w"), indent=1)

    print("gerados:")
    write_lua(installed)
    write_xml(installed)


if __name__ == "__main__":
    main()

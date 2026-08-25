"""
Instala as montarias extraídas por rubinot_mount.py no client e no servidor.

    python tools/mounts/add_mount.py

Faz três coisas: monta os sheets a partir de tools/mounts/source/<slug>/, junta o
appearance de cada montaria no appearances.dat (client e server) e emite as linhas
do mounts.xml para você conferir antes de colar.

## Por que é um instalador separado do de outfit

Montaria é `4x1x1` com uma camada, e o tamanho da célula varia: as raposas comuns
são 64x64 (spritetype 3) e a Frozen Vulpes é 128x128 (spritetype 21, 9 por sheet)
por causa do brilho de gelo em volta. O add_outfit.py tem 4x3x2, duas camadas e
64x64 fixos.

## A armadilha da ordem (leia antes de rodar)

O add_outfit.py reconstrói o appearances.dat a partir do backup DELE e apaga do
catalog tudo acima do FIRST_SPRITE_ID dele — ou seja, rodar o instalador de
outfit depois deste apagaria as montarias.

Este script se defende sozinho: a linha de base dele é o arquivo atual sempre que
o arquivo atual **não** contém as montarias (foi o que o de outfit acabou de
produzir), e o backup guardado quando contém. Assim a ordem certa é sempre
outfits → montarias, e reinstalar qualquer um dos dois continua idempotente —
mas se você rodar o de outfit, rode este em seguida.
"""

import hashlib
import json
import lzma
import os
import struct
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(HERE, "source")
BACKUP = os.path.join(HERE, "backup")
BLOB = os.path.join(HERE, "last_blob.bin")

THINGS = os.path.join(REPO, "client", "data", "things", "1525")
CATALOG = os.path.join(THINGS, "catalog-content.json")
SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
PROTOC = os.path.join(REPO, "client", "vcpkg_installed", "windows-release",
                      "x64-windows", "tools", "protobuf", "protoc.exe")
PROTO_DIR = os.path.join(REPO, "server", "src", "protobuf")

MAGIC = bytes([0x70, 0x0A, 0xFA, 0x80, 0x24])
SHEET_SIZE = 384
# tamanho da célula -> spritetype (SpriteSheet::getSpriteSize, spriteappearances.cpp)
SPRITE_TYPE = {64: 3, 128: 21}

# Faixa de sprite id das montarias. Ficava em 400.000 e COLIDIU em 2026-08-22 com a
# leva de 69 outfits (o add_outfit.py foi ate 417.471); mudou para 1.000.000 e colidiu
# DE NOVO, agora com o repaint_rubinot_item.py, que e dono do que esta acima de
# 1.000.000 e apaga do catalog tudo naquela faixa — foi o que sumiu com a arte da
# Loot Pouch. Mapa atual, sem encostar: outfits 289.768..499.999, itens custom
# 500.000..~890 mil, auras 900.000+, repinturas 1.000.000+, montarias 2.000.000+,
# pegadas 2.100.000+ e itens oficiais 15.30+ (add_official_items.py) 3.000.000+.
FIRST_SPRITE_ID = 2_000_000
LAST_SPRITE_ID = 3_000_000        # teto da banda: dali pra cima e do add_official_items.py

# --- o que instalar -------------------------------------------------------
# looktype = o id do RubinOT; "mount" e o id interno do mounts.xml (segue o
# ultimo oficial, 236). O Canary le esse id como uint8_t,
# entao o teto e 255: acima disso ele trunca e vira OUTRA montaria.
MOUNTS = [
    {"name": "frozen_vulpes", "looktype": 2660, "mount": 237,
     "label": "Frozen Vulpes", "speed": 10},
]

# Pegadas: efeitos custom, um par por direcao (o passo alterna A/B). Os oficiais
# do 15.25 param no id 349, entao daqui pra cima e nosso. O vinculo montaria ->
# pegada nao existe nos assets do RubinOT; e decisao nossa, e mora no client.
#
# ATENCAO: os rotulos sul_*/leste_* das pastas estao TROCADOS em relacao a arte
# (os efeitos 535-542 do RubinOT seguem a ordem N,N,E,E,S,S,W,W; a extracao
# assumiu N,N,S,S,E,E,W,W). Conferido pelos dedos das patas: 402/403 apontam
# LESTE, 404/405 apontam SUL. O TRAILS do mods/game_mount_trails ja compensa;
# se um dia renomear as pastas, corrija la tambem (senao desfaz o conserto).
FIRST_EFFECT_SPRITE_ID = 2_100_000
EFFECTS = [
    {"name": f"frozen_vulpes_pegada_{lado}", "effect": 400 + i}
    for i, lado in enumerate(("norte_a", "norte_b", "sul_a", "sul_b",
                              "leste_a", "leste_b", "oeste_a", "oeste_b"))
]


# ---------------------------------------------------------------- CIP/LZMA
def read_varint(data, off):
    val, shift = 0, 0
    while True:
        b = data[off]
        off += 1
        val |= (b & 0x7F) << shift
        if not (b & 0x80):
            return val, off
        shift += 7


def write_varint(val):
    out = bytearray()
    while True:
        b = val & 0x7F
        val >>= 7
        if val:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def decompress_sheet(data):
    idx = data.find(MAGIC)
    if idx < 0:
        raise ValueError("header CIP não encontrado")
    _, off = read_varint(data, idx + 5)
    props = data[off]
    dict_size = struct.unpack("<I", data[off + 1:off + 5])[0]
    lc, rem = props % 9, props // 9
    dec = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[
        {"id": lzma.FILTER_LZMA1, "lc": lc, "lp": rem % 5, "pb": rem // 5,
         "dict_size": dict_size}
    ])
    return dec.decompress(data[off + 13:])


def compress_sheet(bmp):
    filters = [{"id": lzma.FILTER_LZMA1, "lc": 3, "lp": 0, "pb": 2,
                "dict_size": 0x02000000}]
    payload = lzma.compress(bmp, format=lzma.FORMAT_RAW, filters=filters)
    body = bytes([0x5D]) + struct.pack("<I", 0x02000000) \
        + struct.pack("<Q", len(payload)) + payload
    return b"\x00" * 24 + MAGIC + write_varint(len(body)) + body


def to_cip_bmp(sheet, header):
    """Sheet RGBA -> BMP no formato dos sheets oficiais (pixels de baixo para
    cima, BGRA; transparente vira magenta, que é o vazio da convenção deles)."""
    flipped = sheet.transpose(Image.FLIP_TOP_BOTTOM)
    alpha = flipped.getchannel("A")
    magenta = Image.new("RGBA", flipped.size, (255, 0, 255, 0))
    flipped = Image.composite(flipped, magenta, alpha.point(lambda v: 255 if v else 0))
    r, g, b, a = flipped.split()
    return header + Image.merge("RGBA", (b, g, r, a)).tobytes()


# ---------------------------------------------------------------- protobuf
def frame_group(name, group_id, sprite_ids, phases, duration, directions):
    phase_block = ""
    if phases > 1:
        phase_lines = "".join(
            f"        sprite_phase {{ duration_min: {duration} duration_max: {duration} }}\n"
            for _ in range(phases)
        )
        phase_block = (
            "      animation {\n"
            "        default_start_phase: 0\n"
            "        synchronized: true\n"
            "        random_start_phase: false\n"
            "        loop_type: ANIMATION_LOOP_TYPE_INFINITE\n"
            "        loop_count: 0\n"
            + phase_lines
            + "      }\n"
        )
    ids = "".join(f"      sprite_id: {sid}\n" for sid in sprite_ids)
    return (
        f"  frame_group {{\n"
        f"    fixed_frame_group: {name}\n"
        f"    id: {group_id}\n"
        f"    sprite_info {{\n"
        f"      pattern_width: {directions}\n"
        f"      pattern_height: 1\n"
        f"      pattern_depth: 1\n"
        f"      layers: 1\n"
        + ids
        + "      is_opaque: false\n"
        + phase_block
        + "    }\n"
        "  }\n"
    )


def effect_block(effect_id, sprite_ids, duration):
    """Efeito toca UMA vez (loop_type COUNTED, loop_count 1) — e o que os
    oficiais do 15.25 fazem, e e o que a pegada precisa: aparece, desbota e some."""
    phases = "".join(
        f"        sprite_phase {{ duration_min: {duration} duration_max: {duration} }}" + chr(10)
        for _ in sprite_ids)
    ids = "".join(f"      sprite_id: {sid}" + chr(10) for sid in sprite_ids)
    return (
        f"effect {{" + chr(10) + f"  id: {effect_id}" + chr(10)
        + "  frame_group {" + chr(10)
        + "    sprite_info {" + chr(10)
        + "      pattern_width: 1" + chr(10)
        + "      pattern_height: 1" + chr(10)
        + "      pattern_depth: 1" + chr(10)
        + "      layers: 1" + chr(10)
        + ids
        + "      is_opaque: false" + chr(10)
        + "      animation {" + chr(10)
        + "        default_start_phase: 0" + chr(10)
        + "        synchronized: false" + chr(10)
        + "        random_start_phase: false" + chr(10)
        + "        loop_type: ANIMATION_LOOP_TYPE_COUNTED" + chr(10)
        + "        loop_count: 1" + chr(10)
        + phases
        + "      }" + chr(10) + "    }" + chr(10) + "  }" + chr(10)
        + "  flags {" + chr(10) + "  }" + chr(10) + "}" + chr(10)
    )


def mount_block(look_type, idle_ids, moving_ids, spec):
    return (
        f"outfit {{\n  id: {look_type}\n"
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_IDLE", 0, idle_ids,
                      spec["idle"]["phases"], spec["idle"]["duration"], spec["directions"])
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_MOVING", 1, moving_ids,
                      spec["walk"]["phases"], spec["walk"]["duration"], spec["directions"])
        + "  flags {\n  }\n}\n"
    )


# ---------------------------------------------------------------- helpers
def find_client_appearances():
    for name in sorted(os.listdir(THINGS)):
        if name.startswith("appearances-") and name.endswith(".dat"):
            return os.path.join(THINGS, name)
    raise FileNotFoundError("appearances-*.dat não encontrado nos assets do client")


def has_mounts(path):
    """As montarias deste script já estão neste appearances.dat?"""
    data = open(path, "rb").read()
    alvo = {m["looktype"] for m in MOUNTS}
    o = 0
    achados = set()
    while o < len(data):
        tag, o = read_varint(data, o)
        if tag & 7 != 2:
            return False                      # não é o appearances que esperamos
        n, o = read_varint(data, o)
        bloco, o = data[o:o + n], o + n
        if tag >> 3 == 2:                     # repeated Appearance outfit = 2
            t2, o2 = read_varint(bloco, 0)
            if t2 == 8:                       # id (campo 1, varint)
                v, _ = read_varint(bloco, o2)
                if v in alvo:
                    achados.add(v)
    return achados == alvo


def baseline(path, _label=None):
    """O arquivo ATUAL sem o blob que esta ferramenta anexou da ultima vez.

    Antes isto guardava um snapshot do appearances "de antes das montarias" e
    reinstalava a partir dele — e o snapshot envelhecia: em 2026-08-22 ele era
    de antes dos itens custom, do gemeo andavel e da repintura da Loot Pouch, e
    cada rodada das montarias apagava os tres. Agora e o mesmo padrao do
    add_aura.py: guarda-se o proprio blob (last_blob.bin) e so ele sai do
    arquivo, deixando intacto o que os outros instaladores anexaram depois.
    """
    data = open(path, "rb").read()
    if os.path.exists(BLOB):
        antigo = open(BLOB, "rb").read()
        if antigo and data.endswith(antigo):
            return data[:-len(antigo)]
        if antigo and antigo in data:
            return data.replace(antigo, b"", 1)
    return data


def load_frames(slug):
    spec = json.load(open(os.path.join(SOURCE, slug, "frames.json"), encoding="utf-8"))
    order = []
    for frames in ([f"idle{i}" for i in range(spec["idle"]["phases"])],
                   [str(i) for i in range(spec["walk"]["phases"])]):
        for frame in frames:
            for direction in range(spec["directions"]):
                order.append(f"{slug}_d{direction + 1}_f{frame}.png")
    return spec, order


# ---------------------------------------------------------------- main
def main():
    if not os.path.exists(PROTOC):
        sys.exit(f"protoc não encontrado em {PROTOC} (compile o client primeiro)")

    client_dat = find_client_appearances()
    print(f"{len(MOUNTS)} montaria(s): " + ", ".join(m["label"] for m in MOUNTS))

    base_client = baseline(client_dat, "client-appearances.dat")
    base_server = baseline(SERVER_DAT, "server-appearances.dat")
    if base_client != base_server:
        sys.exit("client e server partem de appearances.dat diferentes — "
                 "rode tools/outfits/add_outfit.py primeiro")

    catalog = json.load(open(CATALOG, encoding="utf-8"))
    # so as folhas DESTE instalador: o >= cru apagava tambem as dos itens custom
    # (500.000+) e as das auras (900.000+), que so voltavam se voce lembrasse de
    # rodar os outros dois logo depois
    for entry in [e for e in catalog
                  if min(FIRST_SPRITE_ID, FIRST_EFFECT_SPRITE_ID)
                  <= e.get("firstspriteid", -1) < LAST_SPRITE_ID]:
        stale = os.path.join(THINGS, entry["file"])
        if os.path.exists(stale):
            os.remove(stale)
        catalog.remove(entry)

    text = ""
    linhas_xml = []
    first_id = FIRST_SPRITE_ID
    for mount in MOUNTS:
        slug = mount["name"]
        spec, order = load_frames(slug)
        primeira = Image.open(os.path.join(SOURCE, slug, order[0]))
        cell = primeira.width
        if primeira.width != primeira.height or cell not in SPRITE_TYPE:
            sys.exit(f"{slug}: célula {primeira.size} não tem spritetype "
                     f"(suportados: {sorted(SPRITE_TYPE)})")
        slots = (SHEET_SIZE // cell) ** 2
        print(f"\n{slug}: {len(order)} quadros de {cell}x{cell} "
              f"(spritetype {SPRITE_TYPE[cell]}, {slots} por sheet), "
              f"parado {spec['idle']['phases']}x{spec['idle']['duration']}ms, "
              f"andando {spec['walk']['phases']}x{spec['walk']['duration']}ms")

        # cabeçalho BMP: de um sheet oficial, para bater byte a byte o formato
        template = next(e for e in catalog if e.get("type") == "sprite")
        bmp = decompress_sheet(open(os.path.join(THINGS, template["file"]), "rb").read())
        header = bmp[:struct.unpack("<I", bmp[10:14])[0]]

        for i in range(0, len(order), slots):
            sheet = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, nome in enumerate(order[i:i + slots]):
                img = Image.open(os.path.join(SOURCE, slug, nome)).convert("RGBA")
                colunas = SHEET_SIZE // cell
                sheet.paste(img, ((slot % colunas) * cell, (slot // colunas) * cell))
            container = compress_sheet(to_cip_bmp(sheet, header))
            if decompress_sheet(container) != to_cip_bmp(sheet, header):
                sys.exit("roundtrip do sheet falhou")
            nome_sheet = f"sprites-{hashlib.sha256(container).hexdigest()}.bmp.lzma"
            with open(os.path.join(THINGS, nome_sheet), "wb") as f:
                f.write(container)
            primeiro = first_id + i
            catalog.append({"type": "sprite", "file": nome_sheet,
                            "spritetype": SPRITE_TYPE[cell],
                            "firstspriteid": primeiro,
                            "lastspriteid": primeiro + slots - 1, "area": 0})
            print(f"  sheet: {nome_sheet} ids {primeiro}-{primeiro + slots - 1}")

        ids = [first_id + i for i in range(len(order))]
        corte = spec["idle"]["phases"] * spec["directions"]
        text += mount_block(mount["looktype"], ids[:corte], ids[corte:], spec)
        linhas_xml.append(
            f'\t<mount id="{mount["mount"]}" clientid="{mount["looktype"]}" '
            f'name="{mount["label"]}" speed="{mount["speed"]}" premium="no" type="custom" />')
        first_id += -(-len(order) // slots) * slots

    # --- pegadas (efeitos) -------------------------------------------------
    first_id = FIRST_EFFECT_SPRITE_ID
    for efeito in EFFECTS:
        slug = efeito["name"]
        pasta = os.path.join(SOURCE, slug)
        meta = json.load(open(os.path.join(pasta, "frames.json"), encoding="utf-8"))
        quadros = [f"{slug}_f{i}.png" for i in range(meta["phases"])]
        cell = meta["size"][0]
        if cell not in SPRITE_TYPE:
            sys.exit(f"{slug}: célula {cell} não tem spritetype")
        slots = (SHEET_SIZE // cell) ** 2
        template = next(e for e in catalog if e.get("type") == "sprite")
        bmp = decompress_sheet(open(os.path.join(THINGS, template["file"]), "rb").read())
        header = bmp[:struct.unpack("<I", bmp[10:14])[0]]
        for i in range(0, len(quadros), slots):
            sheet = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, nome in enumerate(quadros[i:i + slots]):
                img = Image.open(os.path.join(pasta, nome)).convert("RGBA")
                colunas = SHEET_SIZE // cell
                sheet.paste(img, ((slot % colunas) * cell, (slot // colunas) * cell))
            container = compress_sheet(to_cip_bmp(sheet, header))
            nome_sheet = f"sprites-{hashlib.sha256(container).hexdigest()}.bmp.lzma"
            with open(os.path.join(THINGS, nome_sheet), "wb") as f:
                f.write(container)
            primeiro = first_id + i
            catalog.append({"type": "sprite", "file": nome_sheet,
                            "spritetype": SPRITE_TYPE[cell], "firstspriteid": primeiro,
                            "lastspriteid": primeiro + slots - 1, "area": 0})
        ids = [first_id + i for i in range(len(quadros))]
        text += effect_block(efeito["effect"], ids, meta["duration"])
        print(f"  efeito {efeito['effect']} ({slug}): {len(quadros)} quadros, "
              f"sprites {ids[0]}-{ids[-1]}")
        first_id += -(-len(quadros) // slots) * slots

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    print("\ncatalog atualizado")

    enc = subprocess.run(
        [PROTOC, f"--proto_path={PROTO_DIR}",
         "--encode=Canary.protobuf.appearances.Appearances", "appearances.proto"],
        input=text.encode(), capture_output=True,
    )
    if enc.returncode != 0:
        sys.exit("protoc encode falhou:\n" + enc.stderr.decode())

    for path, base, label in ((client_dat, base_client, "client"),
                              (SERVER_DAT, base_server, "server")):
        with open(path, "wb") as f:
            f.write(base + enc.stdout)
        print(f"{label}: appearances.dat = {os.path.getsize(path)} bytes (+{len(enc.stdout)})")
    with open(BLOB, "wb") as f:                # o que sair daqui na proxima rodada
        f.write(enc.stdout)

    print("\nfalta colar em server/data/XML/mounts.xml:")
    for linha in linhas_xml:
        print(linha)


if __name__ == "__main__":
    main()

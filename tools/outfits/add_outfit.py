"""
Instala um outfit customizado completo (4 direções, animação de caminhada,
addons e cores tingíveis) nos assets do client 15.25 e no appearances.dat do
servidor Canary.

    python tools/outfits/add_outfit.py

Fonte dos sprites: tools/outfits/source/<outfit>/{base,template}/
    base/     -> camada 0, a arte
    template/ -> camada 1, máscara de cor
                 (amarelo = cabeça | vermelho = corpo | verde = pernas | azul = pés)
    nomes: <outfit>_a<addon>_d<direcao>_f<frame>.png
           addon   0..2  (corpo base, addon 1, addon 2)
           direcao 1..4  (Norte, Leste, Sul, Oeste — a ordem do Tibia)
           frame   idle | 0..7

Depois de rodar:
    1. adicionar as entradas em server/data/XML/outfits.xml
    2. publicar no container e reiniciar:
         docker cp server/data/items/appearances.dat otbr-server-1:/canary/data/items/appearances.dat
         docker cp server/data/XML/outfits.xml       otbr-server-1:/canary/data/XML/outfits.xml
         docker restart otbr-server-1

Os assets do client (client/data/things/) não são versionados — este script mais
os PNGs em source/ são a fonte da verdade para reconstruí-los. Backups dos
arquivos originais ficam em tools/outfits/backup/ na primeira execução.
"""

import hashlib
import json
import lzma
import os
import shutil
import struct
import subprocess
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.join(REPO, "tools", "outfits")
SOURCE = os.path.join(HERE, "source")
BACKUP = os.path.join(HERE, "backup")
BUILD_SHEETS_PS1 = os.path.join(HERE, "build_sheets.ps1")

THINGS = os.path.join(REPO, "client", "data", "things", "1525")
CATALOG = os.path.join(THINGS, "catalog-content.json")
SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
PROTOC = os.path.join(REPO, "client", "vcpkg_installed", "windows-release",
                      "x64-windows", "tools", "protobuf", "protoc.exe")
PROTO_DIR = os.path.join(REPO, "server", "src", "protobuf")

MAGIC = bytes([0x70, 0x0A, 0xFA, 0x80, 0x24])
SHEET_SIZE = 384
CELL = 64                                     # spritetype 3 = 64x64
SLOTS = (SHEET_SIZE // CELL) ** 2             # 36 sprites por sheet
SPRITE_TYPE = 3

# estrutura de um outfit do Tibia
DIRECTIONS = 4        # pattern_width  (Norte, Leste, Sul, Oeste)
ADDONS = 3            # pattern_height (base, addon 1, addon 2)
DEPTH = 1             # pattern_depth  (montaria — não usado aqui)
LAYERS = 2            # arte + máscara de cor
WALK_FRAMES = 8

# --- o que instalar -------------------------------------------------------
OUTFIT_NAME = "draconic"
LOOKTYPES = {"male": 2608, "female": 2609}    # ids livres (assets oficiais vão até 1949)
FIRST_SPRITE_ID = 289768                      # primeiro id livre depois dos assets 15.25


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
    """Descompacta um sheet no formato CIP e devolve o BMP cru."""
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
    """Empacota um BMP no formato CIP (.bmp.lzma) usado pelos assets do Tibia."""
    filters = [{"id": lzma.FILTER_LZMA1, "lc": 3, "lp": 0, "pb": 2,
                "dict_size": 0x02000000}]
    payload = lzma.compress(bmp, format=lzma.FORMAT_RAW, filters=filters)
    body = bytes([0x5D]) + struct.pack("<I", 0x02000000) \
        + struct.pack("<Q", len(payload)) + payload
    return b"\x00" * 24 + MAGIC + write_varint(len(body)) + body


# ---------------------------------------------------------------- sprites
def sprite_order():
    """
    Lista dos sprites na ordem exata em que o client os indexa.

    De ThingType::getSpriteIndex (client/src/client/thingtype.cpp):
        índice = (((fase * patternZ + z) * patternY + addon) * patternX + dir) * layers + layer

    Ou seja, o laço mais externo é a fase e o mais interno é a camada. Emitir
    fora dessa ordem faz o outfit renderizar o sprite errado (ou sumir) ao virar.
    Devolve [(frame, addon, direcao, layer), ...] — IDLE primeiro, depois MOVING.
    """
    out = []
    for frames in (["idle"], [str(f) for f in range(WALK_FRAMES)]):
        for frame in frames:
            for _z in range(DEPTH):
                for addon in range(ADDONS):
                    for direction in range(DIRECTIONS):
                        for layer in range(LAYERS):
                            out.append((frame, addon, direction, layer))
    return out


def png_path(frame, addon, direction, layer):
    folder = "base" if layer == 0 else "template"
    name = f"{OUTFIT_NAME}_a{addon}_d{direction + 1}_f{frame}.png"
    return os.path.join(SOURCE, OUTFIT_NAME, folder, name)


def build_sheets(order, workdir):
    """Gera os BMPs 384x384 via System.Drawing e devolve os caminhos."""
    manifest = {"sheetSize": SHEET_SIZE, "cell": CELL, "sprites": []}
    for index, key in enumerate(order):
        path = png_path(*key)
        if not os.path.exists(path):
            sys.exit(f"sprite faltando: {path}")
        manifest["sprites"].append({
            "sheet": index // SLOTS,
            "slot": index % SLOTS,
            "png": path,
        })

    manifest_path = os.path.join(workdir, "manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f)

    res = subprocess.run(
        ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
         "-File", BUILD_SHEETS_PS1, "-Manifest", manifest_path, "-OutDir", workdir],
        capture_output=True, text=True,
    )
    if res.returncode != 0:
        sys.exit("falha ao montar os sheets:\n" + res.stdout + res.stderr)
    print(res.stdout.strip())

    count = (len(order) + SLOTS - 1) // SLOTS
    return [os.path.join(workdir, f"sheet_{i}.bmp") for i in range(count)]


def to_cip_bmp(gdi_bmp_path, header):
    """
    Converte o BMP do System.Drawing (BITMAPINFOHEADER, BI_RGB) para o layout
    que o client espera (mesmo cabeçalho dos sheets oficiais: BITMAPV4, BI_BITFIELDS).
    Os pixels já vêm no formato certo (BGRA bottom-up), só o cabeçalho muda.
    """
    data = open(gdi_bmp_path, "rb").read()
    offbits = struct.unpack("<I", data[10:14])[0]
    pixels = data[offbits:]
    expected = SHEET_SIZE * SHEET_SIZE * 4
    if len(pixels) != expected:
        raise ValueError(f"tamanho de pixels inesperado: {len(pixels)} != {expected}")
    return header + pixels


# ---------------------------------------------------------------- protobuf
def frame_group(name, group_id, sprite_ids, phases):
    phase_block = ""
    if phases > 1:
        phase_lines = "".join(
            "        sprite_phase { duration_min: 300 duration_max: 300 }\n"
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
        f"      pattern_width: {DIRECTIONS}\n"
        f"      pattern_height: {ADDONS}\n"
        f"      pattern_depth: {DEPTH}\n"
        f"      layers: {LAYERS}\n"
        + ids
        + "      is_opaque: false\n"
        + phase_block
        + "    }\n"
        "  }\n"
    )


def outfit_block(look_type, idle_ids, moving_ids):
    return (
        f"outfit {{\n  id: {look_type}\n"
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_IDLE", 0, idle_ids, 1)
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_MOVING", 1, moving_ids, WALK_FRAMES)
        + "  flags {\n  }\n}\n"
    )


# ---------------------------------------------------------------- helpers
def find_client_appearances():
    for name in sorted(os.listdir(THINGS)):
        if name.startswith("appearances-") and name.endswith(".dat"):
            return os.path.join(THINGS, name)
    raise FileNotFoundError("appearances-*.dat não encontrado nos assets do client")


def backup(path, label):
    os.makedirs(BACKUP, exist_ok=True)
    dst = os.path.join(BACKUP, label)
    if not os.path.exists(dst):
        shutil.copy2(path, dst)
        print(f"  backup: {label}")


# ---------------------------------------------------------------- main
def main():
    if not os.path.exists(PROTOC):
        sys.exit(f"protoc não encontrado em {PROTOC} (compile o client primeiro)")

    client_dat = find_client_appearances()
    order = sprite_order()
    idle_count = ADDONS * DIRECTIONS * LAYERS * DEPTH
    print(f"outfit '{OUTFIT_NAME}': {len(order)} sprites "
          f"({idle_count} idle + {len(order) - idle_count} caminhada)")

    print("backups:")
    backup(client_dat, "client-appearances.dat")
    backup(CATALOG, "catalog-content.json")
    backup(SERVER_DAT, "server-appearances.dat")

    # cabeçalho BMP: copiado de um sheet oficial (BITMAPV4 / BI_BITFIELDS)
    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header = template[:struct.unpack("<I", template[10:14])[0]]

    with tempfile.TemporaryDirectory() as workdir:
        bmp_paths = build_sheets(order, workdir)

        catalog = json.load(open(CATALOG, encoding="utf-8"))
        # remove instalações anteriores deste outfit
        our_ids = range(FIRST_SPRITE_ID, FIRST_SPRITE_ID + len(bmp_paths) * SLOTS)
        for entry in [e for e in catalog if e.get("firstspriteid") in our_ids]:
            stale = os.path.join(THINGS, entry["file"])
            if os.path.exists(stale):
                os.remove(stale)
            catalog.remove(entry)

        for i, bmp_path in enumerate(bmp_paths):
            bmp = to_cip_bmp(bmp_path, header)
            container = compress_sheet(bmp)
            if decompress_sheet(container) != bmp:
                sys.exit("roundtrip do sheet falhou")
            name = f"sprites-{hashlib.sha256(container).hexdigest()}.bmp.lzma"
            with open(os.path.join(THINGS, name), "wb") as f:
                f.write(container)
            first = FIRST_SPRITE_ID + i * SLOTS
            catalog.append({
                "type": "sprite",
                "file": name,
                "spritetype": SPRITE_TYPE,
                "firstspriteid": first,
                "lastspriteid": first + SLOTS - 1,
                "area": 0,
            })
            print(f"  sheet {i}: {name} ({len(container)} bytes) ids {first}-{first + SLOTS - 1}")

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    print("catalog atualizado")

    # sprite_ids na ordem de emissão; idle vem antes do walking
    ids = [FIRST_SPRITE_ID + i for i in range(len(order))]
    idle_ids, moving_ids = ids[:idle_count], ids[idle_count:]

    text = "".join(outfit_block(lt, idle_ids, moving_ids) for lt in LOOKTYPES.values())
    enc = subprocess.run(
        [PROTOC, f"--proto_path={PROTO_DIR}",
         "--encode=Canary.protobuf.appearances.Appearances", "appearances.proto"],
        input=text.encode(), capture_output=True,
    )
    if enc.returncode != 0:
        sys.exit("protoc encode falhou:\n" + enc.stderr.decode())
    blob = enc.stdout

    for path, label in ((client_dat, "client"), (SERVER_DAT, "server")):
        original = open(os.path.join(BACKUP, f"{label}-appearances.dat"), "rb").read()
        with open(path, "wb") as f:      # sempre a partir do backup: reinstalar é idempotente
            f.write(original + blob)
        print(f"{label}: appearances.dat = {os.path.getsize(path)} bytes (+{len(blob)})")

    print("\nlooktypes:", ", ".join(f"{k}={v}" for k, v in LOOKTYPES.items()))
    print("Próximos passos: outfits.xml + docker cp + docker restart (ver docstring).")


if __name__ == "__main__":
    main()

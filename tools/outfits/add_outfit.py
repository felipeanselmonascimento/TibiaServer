"""
Instala os outfits customizados da lista OUTFITS (4 direções, animação de
caminhada, addons e cores tingíveis) nos assets do client 15.25 e no
appearances.dat do servidor Canary.

    python tools/outfits/add_outfit.py

Instala SEMPRE a lista inteira, a partir dos backups — para acrescentar um
outfit, junte a entrada em OUTFITS e rode de novo (é idempotente). Os sprites
de um outfit novo saem do fetch_rubinot.py.

Fonte dos sprites: tools/outfits/source/<outfit>/{base,template}/
    base/     -> camada 0, a arte
    template/ -> camada 1, máscara de cor
                 (amarelo = cabeça | vermelho = corpo | verde = pernas | azul = pés)
    nomes: <outfit>_z<z>_a<addon>_d<direcao>_f<frame>.png
           z       0 = a pé, 1 = montado
           addon   0..2  (corpo base, addon 1, addon 2)
           direcao 1..4  (Norte, Leste, Sul, Oeste — a ordem do Tibia)
           frame   idle0..idle7 | 0..7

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

from PIL import Image

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.join(REPO, "tools", "outfits")
SOURCE = os.path.join(HERE, "source")
BACKUP = os.path.join(HERE, "backup")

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
# marcadores de região da camada 1 (o client casa por igualdade exata)
MASK_COLORS = {(255, 255, 0), (255, 0, 0), (0, 255, 0), (0, 0, 255)}

# estrutura de um outfit do Tibia
DIRECTIONS = 4        # pattern_width  (Norte, Leste, Sul, Oeste)
ADDONS = 3            # pattern_height (base, addon 1, addon 2)
DEPTH = 2             # pattern_depth  (z=0 a pé, z=1 montado). O Canary SÓ deixa
                      # montar se o appearance tiver pattern_depth > 1 nos dois
                      # frame groups (Game::outfitAppearanceSupportsMount) — com
                      # 1, montar responde "Not possible", trocar de outfit zera
                      # a montaria e a janela de outfit nem oferece a opção.
LAYERS = 2            # arte + máscara de cor
WALK_FRAMES = 8
IDLE_FRAMES = 8       # o grupo parado também anima: é o que faz o efeito do
                      # outfit (fogo, fumaça) continuar vivo com o personagem
                      # parado. Com 1 fase só, o efeito congela. 236 outfits
                      # oficiais do 15.25 fazem igual.

# Duração de cada fase, em ms — os dois grupos NÃO usam o mesmo valor. Medido
# nos assets oficiais do 15.25: caminhada 300 (10.210 fases contra 100 em 100ms)
# e parado 100 (1.840 fases contra 123 em 300ms). Pôr 300 no idle deixa o ciclo
# de 8 quadros em 2,4 s, que se vê na tela como efeito lento demais.
IDLE_PHASE_MS = 100
WALK_PHASE_MS = 300

# --- o que instalar -------------------------------------------------------
# Um outfit = 768 sprites (22 sheets) + dois looktypes. Por convenção o
# looktype é o próprio id do outfit no RubinOT (ver rubinot_outfits.json): os
# assets oficiais do 15.25 vão até 1949, então de 2000 pra cima é tudo nosso.
# Os sprites são alocados em sequência, na ordem desta lista — mexer na ordem
# reescreve os ids de quem vem depois (inofensivo, o script reinstala tudo).
#
# "art" é opcional e diz de onde vem a arte de cada sexo. Sem ela, os dois
# looktypes compartilham a mesma pasta (e portanto os mesmos sprites) — é o que
# a fetch_rubinot.py permite, porque o render do wiki é pedido por looktype e
# ali só se baixou um dos dois. A fetch_rubinot_exe.py extrai os dois do
# cliente deles, então cada sexo ganha a sua pasta e a sua faixa de sprites.
def _exe(slug, male, female):
    """Outfit vindo da fetch_rubinot_exe.py: arte própria para cada sexo."""
    return {"name": slug, "male": male, "female": female,
            "art": {"male": f"{slug}_male", "female": f"{slug}_female"}}


OUTFITS = [
    # Draconic (2608/2609) veio pela rota do wiki e saiu daqui; o resto é .exe.
    {"name": "special_hunter_energy", "male": 2628, "female": 2629},
    _exe("assassin_fire", 2689, 2690),
    _exe("flamebringer", 2606, 2607),
    _exe("abyssal_archmage", 2516, 2524),           # fêmea: Illuminated Witch
    _exe("darkness_sentinel", 2518, 2523),          # fêmea: Celestial Protector
    _exe("saintblade", 2665, 2666),                 # fêmea: Saintbloom
    _exe("eclipse_priest_paladin", 2718, 2719),
    _exe("eclipse_priest_sorcerer_druid", 2720, 2721),
    _exe("eclipse_priest_knight", 2722, 2723),
    _exe("eclipse_priest_monk", 2724, 2725),
    _exe("frostbringer", 2604, 2605),
    # --- leva de 2026-08-22: todo o resto do catálogo deles menos
    # o King (2506/2505), que tem a capa com o "R" do RubinOT.
    _exe("demonic_kid", 2502, 2501),                      # fêmea: Angelical Kid
    _exe("gladiator", 2504, 2503),
    _exe("dukoth_s_physique", 2512, 2538),
    _exe("nightshade_shaman", 2517, 2522),                # fêmea: Divine Dawn
    _exe("darklight_guardian_axe", 2519, 2525),           # fêmea: Twilight Guardian (Axe)
    _exe("darklight_guardian_club", 2520, 2526),          # fêmea: Twilight Guardian (Club)
    _exe("darklight_guardian_sword", 2521, 2527),         # fêmea: Twilight Guardian (Sword)
    _exe("buozzi", 2536, 2537),
    _exe("nordic_santa", 2555, 2556),
    {"name": "brino_s_magician_male", "male": 2557, "female": 2557},   # o mesmo looktype serve os dois sexos
    _exe("flame_reaper", 2560, 2561),
    _exe("special_citizen", 2564, 2565),
    _exe("special_citizen_death", 2566, 2567),
    _exe("special_citizen_energy", 2568, 2569),
    _exe("special_citizen_holy", 2570, 2571),
    _exe("special_citizen_ice", 2572, 2573),
    _exe("special_citizen_earth", 2574, 2575),
    _exe("special_citizen_fire", 2576, 2577),
    _exe("special_warrior", 2578, 2579),
    _exe("special_warrior_death", 2580, 2581),
    _exe("special_warrior_energy", 2582, 2583),
    _exe("special_warrior_holy", 2584, 2585),
    _exe("special_warrior_ice", 2586, 2587),
    _exe("special_warrior_earth", 2588, 2589),
    _exe("special_warrior_fire", 2590, 2591),
    _exe("draconic", 2608, 2609),
    _exe("special_wizard", 2610, 2611),
    _exe("special_wizard_death", 2612, 2613),
    _exe("special_wizard_energy", 2614, 2615),
    _exe("special_wizard_holy", 2616, 2617),
    _exe("special_wizard_ice", 2618, 2619),
    _exe("special_wizard_earth", 2620, 2621),
    _exe("special_wizard_fire", 2622, 2623),
    _exe("special_hunter", 2624, 2625),
    _exe("special_hunter_death", 2626, 2627),
    _exe("special_hunter_holy", 2630, 2631),
    _exe("special_hunter_ice", 2632, 2633),
    _exe("special_hunter_earth", 2634, 2635),
    _exe("special_hunter_fire", 2636, 2637),
    _exe("bloodbreaker", 2638, 2639),
    _exe("royal_vanguard", 2673, 2674),
    _exe("king_highlord", 2675, 2676),                    # fêmea: Queen Highlady
    _exe("special_assassin", 2677, 2678),
    _exe("assassin_death", 2679, 2680),
    _exe("assassin_energy", 2681, 2682),
    _exe("assassin_holy", 2683, 2684),
    _exe("assassin_ice", 2685, 2686),
    _exe("assassin_earth", 2687, 2688),
    _exe("special_barbarian", 2691, 2692),
    _exe("barbarian_death", 2693, 2694),
    _exe("barbarian_energy", 2695, 2696),
    _exe("barbarian_holy", 2697, 2698),
    _exe("barbarian_ice", 2699, 2700),
    _exe("barbarian_earth", 2701, 2702),
    _exe("barbarian_fire", 2703, 2704),
    _exe("special_knight", 2737, 2738),
    _exe("knight_death", 2739, 2740),
    _exe("knight_energy", 2741, 2742),
    _exe("knight_holy", 2743, 2744),
    _exe("knight_ice", 2745, 2746),
    _exe("knight_earth", 2747, 2748),
    _exe("knight_fire", 2749, 2750),
    _exe("special_oriental", 2751, 2752),
    _exe("oriental_death", 2753, 2754),
    _exe("oriental_energy", 2755, 2756),
    _exe("oriental_holy", 2757, 2758),
    _exe("oriental_ice", 2759, 2760),
    _exe("oriental_earth", 2761, 2762),
    _exe("oriental_fire", 2763, 2764),
]
FIRST_SPRITE_ID = 289768                      # primeiro id livre depois dos assets 15.25
ITEM_SPRITE_LIMIT = 500_000                   # daqui pra cima e do add_rubinot_items.py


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
def frame_spec(name):
    """Fases e durações do outfit — do frames.json quando existir.

    A fetch_rubinot_exe.py grava o que está no dat do RubinOT, e isso VARIA por
    outfit: o Flamebringer anda a 100 ms por fase e o Assassin Fire a 300. Sem
    ler o arquivo, todo mundo herdaria os defaults abaixo e metade dos outfits
    andaria na velocidade errada. A arte do wiki não traz essa informação, então
    quem veio de lá continua nos defaults.
    """
    spec = {"idle": {"phases": IDLE_FRAMES, "duration": IDLE_PHASE_MS},
            "walk": {"phases": WALK_FRAMES, "duration": WALK_PHASE_MS}}
    path = os.path.join(SOURCE, name, "frames.json")
    if os.path.exists(path):
        spec = json.load(open(path, encoding="utf-8"))
    return spec


def sprite_order(idle_frames=None, walk_frames=None):
    """
    Lista dos sprites na ordem exata em que o client os indexa.

    De ThingType::getSpriteIndex (client/src/client/thingtype.cpp):
        índice = (((fase * patternZ + z) * patternY + addon) * patternX + dir) * layers + layer

    Ou seja, o laço mais externo é a fase e o mais interno é a camada. Emitir
    fora dessa ordem faz o outfit renderizar o sprite errado (ou sumir) ao virar.
    Devolve [(frame, z, addon, direcao, layer), ...] — IDLE primeiro, depois MOVING.
    """
    out = []
    for frames in ([f"idle{f}" for f in range(idle_frames or IDLE_FRAMES)],
                   [str(f) for f in range(walk_frames or WALK_FRAMES)]):
        for frame in frames:
            for z in range(DEPTH):
                for addon in range(ADDONS):
                    for direction in range(DIRECTIONS):
                        for layer in range(LAYERS):
                            out.append((frame, z, addon, direction, layer))
    return out


def png_path(outfit, frame, z, addon, direction, layer):
    folder = "base" if layer == 0 else "template"
    name = f"{outfit}_z{z}_a{addon}_d{direction + 1}_f{frame}.png"
    return os.path.join(SOURCE, outfit, folder, name)


def downscale_mask(image, size):
    """Reduz a máscara decidindo cada pixel por MAIORIA do bloco de origem.

    Não dá para interpolar (o client casa a cor do marcador por igualdade
    exata), e pegar um pixel só do bloco — vizinho-mais-próximo — descarta
    marcação e deixa parte da arte sem tingir. A moda do bloco preserva a cor
    exata e mantém a cobertura.
    """
    src = image.load()
    block = image.width // size
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dst = out.load()
    for y in range(size):
        for x in range(size):
            votes = {}
            for by in range(block):
                for bx in range(block):
                    p = src[x * block + bx, y * block + by]
                    if p[3] and p[:3] in MASK_COLORS:
                        votes[p[:3]] = votes.get(p[:3], 0) + 1
            if votes:
                dst[x, y] = max(votes.items(), key=lambda kv: kv[1])[0] + (255,)
    return out


def build_sheets(outfit, order):
    """Monta os sheets 384x384 (imagens RGBA) a partir dos PNG de origem.

    A CAMADA DE MÁSCARA É REDUZIDA POR MAIORIA DO BLOCO (downscale_mask):
    o client compara a cor do pixel com o marcador por igualdade exata
    (Image::overwriteMask, framework/graphics/image.cpp), então qualquer
    interpolação que misture amarelo com vermelho gera uma cor que não é
    marcador nenhum — e aquele pixel simplesmente não é tingido. Sintoma:
    outfit pintado em manchas, reagindo pouco à troca de cor.
    """
    sheets = []
    columns = SHEET_SIZE // CELL
    for start in range(0, len(order), SLOTS):
        sheet = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
        for slot, key in enumerate(order[start:start + SLOTS]):
            path = png_path(outfit, *key)
            if not os.path.exists(path):
                sys.exit(f"sprite faltando: {path}")
            is_mask = key[4] == 1
            src = Image.open(path).convert("RGBA")
            # a fetch_rubinot_exe.py já entrega no tamanho final (sprite nativo);
            # só a arte do wiki (128) precisa ser reduzida
            if src.size == (CELL, CELL):
                cell = src
            else:
                cell = (downscale_mask(src, CELL) if is_mask
                        else src.resize((CELL, CELL), Image.BICUBIC))
            if is_mask:
                bad = {p[:3] for p in cell.getdata() if p[3] and p[:3] not in MASK_COLORS}
                if bad:
                    sys.exit(f"máscara com cor que não é marcador em {path}: "
                             f"{sorted(bad)[:5]} — o client não tinge esses pixels")
            sheet.paste(cell, ((slot % columns) * CELL, (slot // columns) * CELL))
        sheets.append(sheet)
    return sheets


def to_cip_bmp(sheet, header):
    """Sheet RGBA -> BMP com o cabeçalho dos sheets oficiais (BITMAPV4).
    Pixels bottom-up em BGRA; totalmente transparente vira magenta, que é a
    convenção que o loader do client reconhece como vazio."""
    flipped = sheet.transpose(Image.FLIP_TOP_BOTTOM)
    alpha = flipped.getchannel("A")
    magenta = Image.new("RGBA", flipped.size, (255, 0, 255, 0))
    flipped = Image.composite(flipped, magenta, alpha.point(lambda v: 255 if v else 0))
    r, g, b, a = flipped.split()
    pixels = Image.merge("RGBA", (b, g, r, a)).tobytes()
    expected = SHEET_SIZE * SHEET_SIZE * 4
    if len(pixels) != expected:
        raise ValueError(f"tamanho de pixels inesperado: {len(pixels)} != {expected}")
    return header + pixels


# ---------------------------------------------------------------- protobuf
def frame_group(name, group_id, sprite_ids, phases, duration):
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


def outfit_block(look_type, idle_ids, moving_ids, spec):
    return (
        f"outfit {{\n  id: {look_type}\n"
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_IDLE", 0, idle_ids,
                      spec["idle"]["phases"], spec["idle"]["duration"])
        + frame_group("FIXED_FRAME_GROUP_OUTFIT_MOVING", 1, moving_ids,
                      spec["walk"]["phases"], spec["walk"]["duration"])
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
    jobs = []                                 # (pasta da arte, [looktypes que a usam])
    for outfit in OUTFITS:
        art = outfit.get("art")
        if art:
            jobs += [(art[sex], [outfit[sex]]) for sex in ("male", "female")]
        else:
            jobs.append((outfit["name"], [outfit["male"], outfit["female"]]))
    print(f"{len(OUTFITS)} outfit(s) em {len(jobs)} conjunto(s) de arte: "
          + ", ".join(o["name"] for o in OUTFITS))

    print("backups:")
    backup(client_dat, "client-appearances.dat")
    backup(CATALOG, "catalog-content.json")
    backup(SERVER_DAT, "server-appearances.dat")

    # cabeçalho BMP: copiado de um sheet oficial (BITMAPV4 / BI_BITFIELDS)
    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header = template[:struct.unpack("<I", template[10:14])[0]]

    catalog = json.load(open(CATALOG, encoding="utf-8"))
    # remove qualquer instalação anterior: a faixa entre FIRST_SPRITE_ID e o limite é
    # nossa. O teto existe porque tools/add_rubinot_items.py usa de 500.000 para cima —
    # sem ele, reinstalar outfit apagaria as folhas dos itens custom do RubinOT.
    for entry in [e for e in catalog
                  if FIRST_SPRITE_ID <= e.get("firstspriteid", -1) < ITEM_SPRITE_LIMIT]:
        stale = os.path.join(THINGS, entry["file"])
        if os.path.exists(stale):
            os.remove(stale)
        catalog.remove(entry)

    text = ""
    installed = []
    first_id = FIRST_SPRITE_ID
    for name, look_types in jobs:
        spec = frame_spec(name)
        order = sprite_order(spec["idle"]["phases"], spec["walk"]["phases"])
        idle_count = ADDONS * DIRECTIONS * LAYERS * DEPTH * spec["idle"]["phases"]
        print(f"\n{name}: sprites {first_id}-{first_id + len(order) - 1} — "
              f"parado {spec['idle']['phases']}x{spec['idle']['duration']}ms, "
              f"andando {spec['walk']['phases']}x{spec['walk']['duration']}ms")

        for i, sheet_image in enumerate(build_sheets(name, order)):
            bmp = to_cip_bmp(sheet_image, header)
            container = compress_sheet(bmp)
            if decompress_sheet(container) != bmp:
                sys.exit("roundtrip do sheet falhou")
            sheet_name = f"sprites-{hashlib.sha256(container).hexdigest()}.bmp.lzma"
            with open(os.path.join(THINGS, sheet_name), "wb") as f:
                f.write(container)
            first = first_id + i * SLOTS
            catalog.append({
                "type": "sprite",
                "file": sheet_name,
                "spritetype": SPRITE_TYPE,
                "firstspriteid": first,
                "lastspriteid": first + SLOTS - 1,
                "area": 0,
            })
            print(f"  sheet {i}: {sheet_name} ({len(container)} bytes) "
                  f"ids {first}-{first + SLOTS - 1}")

        # sprite_ids na ordem de emissão; idle vem antes do walking
        ids = [first_id + i for i in range(len(order))]
        idle_ids, moving_ids = ids[:idle_count], ids[idle_count:]
        # dict.fromkeys: o Brino's Magician usa o MESMO looktype (2557) para os dois
        # sexos e o bloco não pode sair duplicado no appearances
        for look_type in dict.fromkeys(look_types):
            text += outfit_block(look_type, idle_ids, moving_ids, spec)
        installed.append((name, look_types, first_id, first_id + len(order) - 1))
        # cada conjunto reserva sheets inteiros, senão o próximo começaria no meio de um
        first_id += -(-len(order) // SLOTS) * SLOTS

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    print("\ncatalog atualizado")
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

    print("\ninstalado:")
    for name, look_types, first, last in installed:
        types = ", ".join(str(t) for t in look_types)
        print(f"  {name:22s} looktype {types:12s} sprites {first}-{last}")
    print("\nPróximos passos: outfits.xml + docker cp + docker restart (ver docstring).")


if __name__ == "__main__":
    main()

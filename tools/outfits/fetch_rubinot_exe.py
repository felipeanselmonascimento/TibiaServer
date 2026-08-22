"""
Extrai os 768 sprites de um outfit do RubinOT direto dos assets do cliente
instalado e grava em tools/outfits/source/<slug>/{base,template}/ — o mesmo
formato que o add_outfit.py lê.

    python tools/outfits/fetch_rubinot_exe.py "Assassin Fire"
    python tools/outfits/fetch_rubinot_exe.py --list

É a alternativa à fetch_rubinot.py (que pega a arte renderizada pelo wiki deles).
Esta rota é EXATA: os sprites saem no tamanho nativo, sem render nem downscale.
Medido: o Citizen (looktype 128) extraído aqui bate **0 pixel de diferença** com
o sprite oficial do nosso appearances.dat 15.25 — é essa comparação que a função
`calibrate()` refaz a cada execução, porque ela também descobre o índice da
seção de creatures (ver adiante).

## Onde a arte mora

Os outfits customizados NÃO estão no appearances.dat deles: aquele arquivo tem só
os 1443 oficiais (id máximo 1949), igual ao nosso. O que o cliente do RubinOT usa
para criatura é o par **DatSpr legado** `things/rubini/Rubinot.dat` + `Rubinot1..13.spr`
(o `Rubinot.otfi` declara: extended, transparency, frame-durations, frame-groups,
bounding-box, sprite-size 32). Os dois formatos convivem: appearances para item,
DatSpr para creature.

Tudo (dat, spr, appearances, catalog) é AES-256-CBC sobre `[16 B de cabeçalho][zlib]`,
com a MESMA chave dos assets — ver `RubinOT-Assets/_tools/` e a memória
`rubinot-things-cifrados`. O IV não é guardado e não faz falta: em CBC o bloco N só
depende de C[N-1], então decifra-se a partir do bloco 1 e o zlib (que começa no
offset 16 do texto claro) sai inteiro.

## O formato do Rubinot.dat (medido, não documentado)

É o `ThingType::unserialize` do otclient com quatro desvios — cada um custou uma
rodada de tentativa e erro:

  1. **Cabeçalho com 5 contagens** (u32 assinatura + 5×u16), não 4.
  2. **Bounding box por direção**: depois de `pattern_z` vêm um byte extra e um
     `count` de caixas de 4 bytes (x, y, w, h) — é o `bounding-box: true` do otfi.
  3. **Animator com 2 bytes a mais** no cabeçalho (8 em vez dos 6 do otclient).
  4. **Atributos custom**: o Market guarda tradeAs/showAs em u32 (não u16) e o
     atributo 43 é `[u32 id][string nome]`. A seção de ITEM tem ainda mais
     metadata custom (lista de NPC/cidade/preço), por isso este script **não a
     lê**: ele localiza a seção de creature direto (`CREATURE_SECTION`).

E a ordem dos 4 sprites de 32 que formam a célula de 64 é a natural
(esquerda→direita, cima→baixo), não a invertida do `ThingType::draw` do mehah.

## Armadilhas

  - **Camada 0 é a MÁSCARA, camada 1 é a arte** — o inverso do nosso appearances.
  - **O índice da seção começa no looktype 2**, não no 1 (por isso `calibrate()`
    testa os dois deslocamentos em vez de assumir).
  - Os addons já vêm ISOLADOS (peça só do addon), que é o que o client empilha —
    do wiki eles vêm como composite e precisam ser separados por diferença.
"""

import argparse
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import zlib

from PIL import Image, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
LIST = os.path.join(HERE, "rubinot_outfits.json")
SOURCE = os.path.join(HERE, "source")
CACHE = os.path.join(HERE, ".rubinot_cache")
THINGS = os.path.join(REPO, "client", "data", "things", "1525")

RUBINOT = os.environ.get(
    "RUBINOT_THINGS",
    r"C:\Program Files (x86)\RubinOT 2.0\bin\things\rubini",
)

# chave dos assets do RubinOT (achada por oráculo de padding PKCS#7 varrendo o
# rubinot_dx.exe — RubinOT-Assets/_tools/keyhunt2.cpp)
KEY = "f85bc1fca8e29aa19c26b70622b98dd700a89ea8eadd14ea55516fa6b487ced2"

SPRITE = 32
SPRITES_PER_FILE = 100000
CREATURE_SECTION = 0x3BFF10        # confirmado por calibrate(); ver --start

# marcadores de região da camada de máscara (o client casa por igualdade exata)
MASK_COLORS = {(255, 255, 0), (255, 0, 0), (0, 255, 0), (0, 0, 255)}

DIRECTIONS, ADDONS, DEPTH, LAYERS = 4, 3, 2, 2

# PowerShell faz o AES (.NET) — é instantâneo e evita implementar cifra em Python.
DECRYPT_PS = r"""
param([string]$In, [string]$Out, [string]$Hex)
$key = [byte[]]::new(32)
for ($i = 0; $i -lt 32; $i++) { $key[$i] = [Convert]::ToByte($Hex.Substring($i * 2, 2), 16) }
$c = [System.IO.File]::ReadAllBytes($In)
$aes = [System.Security.Cryptography.Aes]::Create()
$aes.KeySize = 256; $aes.Key = $key
$aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
$aes.Padding = [System.Security.Cryptography.PaddingMode]::None
$iv = New-Object byte[] 16
[Array]::Copy($c, 0, $iv, 0, 16)      # IV descartável: o bloco 0 é cabeçalho
$aes.IV = $iv
$body = New-Object byte[] ($c.Length - 16)
[Array]::Copy($c, 16, $body, 0, $c.Length - 16)
[System.IO.File]::WriteAllBytes($Out, $aes.CreateDecryptor().TransformFinalBlock($body, 0, $body.Length))
"""


# ---------------------------------------------------------------- assets
def decrypt(name):
    """Decifra+infla things/rubini/<name> e devolve o caminho no cache."""
    out = os.path.join(CACHE, name)
    if os.path.exists(out):
        return out
    src = os.path.join(RUBINOT, name)
    if not os.path.exists(src):
        sys.exit(f"não achei {src} — instale o cliente do RubinOT ou aponte RUBINOT_THINGS")
    os.makedirs(CACHE, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        script = os.path.join(tmp, "dec.ps1")
        raw = os.path.join(tmp, "raw.bin")
        with open(script, "w", encoding="utf-8") as f:
            f.write(DECRYPT_PS)
        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                        "-File", script, "-In", src, "-Out", raw, "-Hex", KEY],
                       check=True, capture_output=True)
        data = zlib.decompressobj().decompress(open(raw, "rb").read())
    with open(out, "wb") as f:
        f.write(data)
    print(f"  {name}: {os.path.getsize(src)} B cifrados -> {len(data)} B")
    return out


# ---------------------------------------------------------------- Rubinot.dat
class Reader:
    def __init__(self, data, off=0):
        self.d, self.o = data, off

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


def read_attributes(r):
    """Pula a lista de atributos (o que interessa é o que vem depois dela)."""
    for _ in range(300):
        attr = r.u8()
        if attr == 0xFF:                      # ThingLastAttr
            return
        if attr == 43:                        # custom do RubinOT: [u32 id][string]
            r.skip(4)
            r.string()
            continue
        if attr == 16:                        # 10.10+: NoMoveAnimation
            attr = 253
        elif attr == 254:
            attr = 34
        elif attr == 35:
            attr = 251
        elif attr > 16:
            attr -= 1
        if attr in (21, 24):                  # Light, Displacement
            r.skip(4)
        elif attr == 33:                      # Market (tradeAs/showAs em u32 aqui)
            r.skip(10)
            r.string()
            r.skip(3)
        elif attr in (0, 8, 9, 25, 28, 29, 32, 251):
            r.skip(2)
    raise ValueError("lista de atributos sem ThingLastAttr")


def read_creature(r):
    """Um ThingType de creature -> lista de frame groups."""
    read_attributes(r)
    groups = []
    count = r.u8()
    if not 1 <= count <= 4:
        raise ValueError(f"frame groups fora da faixa: {count}")
    for _ in range(count):
        group_type = r.u8()
        width, height = r.u8(), r.u8()
        if not (1 <= width <= 8 and 1 <= height <= 8):
            raise ValueError(f"tamanho fora da faixa: {width}x{height}")
        if width > 1 or height > 1:
            r.u8()                            # realSize
        layers, px, py, pz = r.u8(), r.u8(), r.u8(), r.u8()
        if not (1 <= layers <= 4 and 1 <= px <= 16 and 1 <= py <= 16 and 1 <= pz <= 8):
            raise ValueError(f"padrões fora da faixa: {layers} {px} {py} {pz}")
        r.skip(1)                             # byte extra (não é usado pelo desenho)
        r.skip(4 * r.u8())                    # bounding box por direção
        phases = r.u8()
        durations = []
        if phases > 1:
            r.skip(8)                         # cabeçalho do animator (2 B a mais que o otclient)
            durations = [(r.u32(), r.u32()) for _ in range(phases)]
        total = width * height * layers * px * py * pz * phases
        sprites = [r.u32() for _ in range(total)]
        groups.append({"type": group_type, "size": (width, height), "layers": layers,
                       "patterns": (px, py, pz), "phases": phases,
                       "durations": durations, "sprites": sprites})
    return groups


def creatures(dat, start, count):
    """Lê `count` creatures a partir de `start` (índice 0 = primeiro armazenado)."""
    r = Reader(dat, start)
    out = []
    for _ in range(count):
        out.append(read_creature(r))
    return out


# ---------------------------------------------------------------- Rubinot*.spr
class Sprites:
    def __init__(self):
        self.parts = {}

    def part(self, n):
        if n not in self.parts:
            data = open(decrypt(f"Rubinot{n}.spr"), "rb").read()
            _, count = struct.unpack_from("<II", data, 0)
            self.parts[n] = (data, count)
        return self.parts[n]

    def get(self, sprite_id):
        """Sprite 32x32 RGBA (SPR clássico: color key, u16 tamanho, RLE com alfa)."""
        blank = Image.new("RGBA", (SPRITE, SPRITE), (0, 0, 0, 0))
        if sprite_id <= 0:
            return blank
        data, count = self.part((sprite_id - 1) // SPRITES_PER_FILE + 1)
        local = (sprite_id - 1) % SPRITES_PER_FILE
        if local >= count:
            raise IndexError(f"sprite {sprite_id} fora do arquivo ({count} sprites)")
        address = struct.unpack_from("<I", data, 8 + 4 * local)[0]
        if address == 0:
            return blank
        o = address + 3                        # pula a color key RGB
        size = struct.unpack_from("<H", data, o)[0]
        o, end = o + 2, o + 2 + size
        pixels = bytearray(SPRITE * SPRITE * 4)
        written = 0
        while o + 4 <= end and written < len(pixels):
            transparent, colored = struct.unpack_from("<HH", data, o)
            o += 4
            written += transparent * 4         # já é zero
            need = colored * 4
            if o + need > end:
                break
            pixels[written:written + need] = data[o:o + need]
            o += need
            written += need
        image = Image.new("RGBA", (SPRITE, SPRITE))
        image.frombytes(bytes(pixels))
        return image


def cell(spr, group, phase, z, addon, direction, layer, mirrored=True):
    """Uma célula de 64x64 montada a partir dos 4 sprites de 32.

    `mirrored` é a fórmula do próprio otclient (ThingType::draw): o sprite de
    índice (w,h) vai para ((largura-w-1), (altura-h-1)) — é a convenção dos
    outfits CUSTOM deles. As entradas OFICIAIS do mesmo dat estão gravadas com
    o bloco de 8 ids ao contrário (máscara antes da arte e quadrantes
    invertidos), e por isso saem certas com `mirrored=False` + camada 1; ver
    calibrate(). Não misture: cada faixa usa a sua.
    """
    px, py, pz = group["patterns"]
    layers, (w, h) = group["layers"], group["size"]
    base = ((((phase * pz + z) * py + addon) * px + direction) * layers + layer) * h * w
    out = Image.new("RGBA", (w * SPRITE, h * SPRITE), (0, 0, 0, 0))
    for i, sprite_id in enumerate(group["sprites"][base:base + w * h]):
        row, col = divmod(i, w)
        if mirrored:
            row, col = h - row - 1, w - col - 1
        out.alpha_composite(spr.get(sprite_id), (col * SPRITE, row * SPRITE))
    return out


# ---------------------------------------------------------------- calibração
def protobuf_fields(data):
    """[(campo, wiretype, valor|bytes)] — protobuf cru, sem protoc."""
    out, o = [], 0
    while o < len(data):
        tag, o = read_varint(data, o)
        field, wire = tag >> 3, tag & 7
        if wire == 0:
            value, o = read_varint(data, o)
        elif wire == 2:
            n, o = read_varint(data, o)
            value, o = data[o:o + n], o + n
        elif wire == 5:
            value, o = data[o:o + 4], o + 4
        elif wire == 1:
            value, o = data[o:o + 8], o + 8
        else:
            raise ValueError(f"wiretype {wire}")
        out.append((field, wire, value))
    return out


def read_varint(data, o):
    value = shift = 0
    while True:
        b = data[o]
        o += 1
        value |= (b & 0x7F) << shift
        if not b & 0x80:
            return value, o
        shift += 7


def official_citizen():
    """O sprite oficial do Citizen (looktype 128) do nosso appearances 15.25."""
    sys.path.insert(0, HERE)
    import add_outfit as installer

    data = open(installer.find_client_appearances(), "rb").read()
    # Appearances { repeated Appearance outfit = 2 }; Appearance { id = 1, frame_group = 2 }
    appearance = next(
        v for f, w, v in protobuf_fields(data)
        if f == 2 and w == 2
        and next((x for g, _, x in protobuf_fields(v) if g == 1), None) == 128)
    # o último frame group é o MOVING; FrameGroup { sprite_info = 3 }
    sprite_info = [x for g, _, x in protobuf_fields(appearance) if g == 2][-1]
    sprite_info = next(x for g, _, x in protobuf_fields(sprite_info) if g == 3)
    info = {"sprite_id": []}
    for field, wire, value in protobuf_fields(sprite_info):
        if field == 5:
            info["sprite_id"].append(value)
        elif field in (1, 2, 3, 4):
            info[field] = value
    px, py, pz, layers = info[1], info[2], info[3], info[4]
    index = ((((0 * pz + 0) * py + 0) * px + 2) * layers + 0)
    sprite_id = info["sprite_id"][index]

    catalog = json.load(open(os.path.join(THINGS, "catalog-content.json"), encoding="utf-8"))
    entry = next(e for e in catalog if e.get("type") == "sprite"
                 and e["firstspriteid"] <= sprite_id <= e["lastspriteid"])
    bmp = installer.decompress_sheet(open(os.path.join(THINGS, entry["file"]), "rb").read())
    offset = struct.unpack("<I", bmp[10:14])[0]
    sheet = Image.frombytes("RGBA", (384, 384), bmp[offset:offset + 384 * 384 * 4])
    b, g, r, a = sheet.split()
    sheet = Image.merge("RGBA", (r, g, b, a)).transpose(Image.FLIP_TOP_BOTTOM)
    n = sprite_id - entry["firstspriteid"]
    x, y = (n % 6) * 64, (n // 6) * 64
    out = sheet.crop((x, y, x + 64, y + 64))
    px_ = out.load()
    for yy in range(64):                       # magenta = vazio nos sheets oficiais
        for xx in range(64):
            if px_[xx, yy][:3] == (255, 0, 255):
                px_[xx, yy] = (0, 0, 0, 0)
    return out


def calibrate(dat, spr, start):
    """Descobre o deslocamento do índice de looktype, provando com o Citizen.

    É também o teste de sanidade da rota inteira — decifragem, parse do dat,
    decodificação do spr e montagem da célula: o Citizen (looktype 128) tem que
    sair IDÊNTICO ao sprite do nosso appearances.dat 15.25. Se não sair, alguma
    coisa mudou nos assets deles e é melhor parar do que instalar arte errada.

    O que ele NÃO decide é a convenção de montagem dos outfits custom: as
    entradas oficiais deste dat estão gravadas espelhadas (ver cell()), então a
    combinação que casa aqui não é a que se usa na extração.
    """
    reference = official_citizen()
    for shift in (2, 1):                       # armazenado #1 = looktype `shift`
        group = creatures(dat, start, 128 - shift + 1)[-1][-1]
        for layer in range(group["layers"]):
            probe = cell(spr, group, 0, 0, 0, 2, layer, mirrored=False)
            diff = ImageChops.difference(reference, probe)
            if not any(sum(p) for p in diff.get_flattened_data()):
                print(f"  calibração: looktype = armazenado + {shift - 1} "
                      f"(Citizen bateu 0 pixel na camada {layer})")
                return shift
    sys.exit("calibração falhou: o Citizen extraído não bate com o oficial")


def check_against_wiki(spr, group, look_type):
    """Confere a montagem contra o renderizador do próprio RubinOT.

    O Citizen prova a leitura dos bytes, não a convenção de montagem dos custom
    — quem prova essa é o wiki, que é o renderizador oficial deles. Compara o
    formato (alfa) do quadro parado virado para o sul; medido, casa em 0,99.
    """
    try:
        sys.path.insert(0, HERE)
        import fetch_rubinot as wiki
        rendered = wiki.poses(look_type, 3, 0, {r: wiki.NEUTRAL for r in wiki.REGIONS},
                              walking=True)[0].resize((64, 64), Image.BICUBIC)
    except Exception as e:                     # sem rede: segue, a extração não depende disso
        print(f"  (conferência com o wiki pulada: {e})")
        return None
    ours = cell(spr, group, 0, 0, 0, 2, 0)
    a = [p[3] > 32 for p in rendered.get_flattened_data()]
    b = [p[3] > 32 for p in ours.get_flattened_data()]
    union = sum(1 for x, y in zip(a, b) if x or y)
    overlap = sum(1 for x, y in zip(a, b) if x and y) / union if union else 0
    print(f"  conferência com o wiki: sobreposição {overlap:.2f}")
    if overlap < 0.85:
        sys.exit(f"looktype {look_type}: a montagem não bate com o render do wiki "
                 f"({overlap:.2f}) — a convenção dos assets deles pode ter mudado")
    return overlap


# ---------------------------------------------------------------- saída
def clean_mask(image):
    """Conserta a camada de máscara: aproxima o que dá, descarta o resto.

    `Image::overwriteMask` (framework/graphics/image.cpp) compara a cor do
    marcador por IGUALDADE EXATA, então qualquer pixel que não seja um dos 4
    simplesmente nunca é tingido — no cliente deles também.

    A arte do RubinOT tem os dois casos. O Saintbloom tem 782 pixels em
    `(0,255,9)`, que é o verde da perna com 9 de erro no azul: é claramente um
    deslize e vale corrigir, senão fica um pedaço da perna sem tingir. Já o
    Assassin Fire tem 14 pixels ciano `(0,255,255)`, que fica à mesma distância
    do verde e do azul — não dá para adivinhar a região, e o certo é descartar.

    Daí a regra: aproxima quando UM marcador está a até SNAP por canal; empata
    ou fica longe, descarta. Descartar dá o mesmo resultado em tela que o
    cliente deles, e mantém válida a checagem estrita do add_outfit.py, que
    existe para pegar máscara borrada por interpolação (o risco da rota do wiki).
    """
    SNAP = 16
    pixels = image.load()
    snapped = dropped = 0
    for y in range(image.height):
        for x in range(image.width):
            p = pixels[x, y]
            if not p[3] or p[:3] in MASK_COLORS:
                continue
            perto = [c for c in MASK_COLORS
                     if max(abs(a - b) for a, b in zip(c, p[:3])) <= SNAP]
            if len(perto) == 1:
                pixels[x, y] = perto[0] + (255,)
                snapped += 1
            else:
                pixels[x, y] = (0, 0, 0, 0)
                dropped += 1
    return snapped, dropped


def write_outfit(dat, spr, look_type, slug, shift, start, check_wiki=True):
    groups = creatures(dat, start, look_type - shift + 1)[-1]
    if len(groups) != 2:
        sys.exit(f"looktype {look_type}: esperava 2 frame groups, veio {len(groups)}")
    idle, moving = groups
    for group, name in ((idle, "parado"), (moving, "andando")):
        px, py, pz = group["patterns"]
        if (px, py, pz, group["layers"]) != (DIRECTIONS, ADDONS, DEPTH, LAYERS):
            sys.exit(f"looktype {look_type} ({name}): padrões inesperados "
                     f"{px}x{py}x{pz} layers {group['layers']}")
    # grupo com UMA fase não traz animator no dat (durations vazio) — é estático,
    # e a duração vai no default do add_outfit.py. Acontece de verdade: o Special
    # Warrior (2578) tem o grupo parado com 1 fase só.
    def duration(group, default):
        return group["durations"][0][0] if group["durations"] else default

    print(f"  looktype {look_type}: parado {idle['phases']} fases "
          f"({duration(idle, 100)} ms), andando {moving['phases']} fases "
          f"({duration(moving, 300)} ms)")
    # o add_outfit.py lê isto: fase e duração variam por outfit (o Flamebringer
    # anda a 100 ms, o Assassin Fire a 300) e os defaults dele não serviriam
    os.makedirs(os.path.join(SOURCE, slug), exist_ok=True)
    with open(os.path.join(SOURCE, slug, "frames.json"), "w", encoding="utf-8") as f:
        json.dump({"idle": {"phases": idle["phases"], "duration": duration(idle, 100)},
                   "walk": {"phases": moving["phases"], "duration": duration(moving, 300)}},
                  f, indent=2)
    if check_wiki:
        check_against_wiki(spr, moving, look_type)

    art_layer, mask_layer = 0, 1               # custom: arte na 0, máscara na 1
    written = snapped = dropped = 0
    for group, frames in ((idle, [f"idle{i}" for i in range(idle["phases"])]),
                          (moving, [str(i) for i in range(moving["phases"])])):
        for phase, frame in enumerate(frames):
            for z in range(DEPTH):
                for addon in range(ADDONS):
                    for direction in range(DIRECTIONS):
                        for layer, folder in ((art_layer, "base"), (mask_layer, "template")):
                            image = cell(spr, group, phase, z, addon, direction, layer)
                            if folder == "template":
                                a, b = clean_mask(image)
                                snapped += a
                                dropped += b
                            path = os.path.join(
                                SOURCE, slug, folder,
                                f"{slug}_z{z}_a{addon}_d{direction + 1}_f{frame}.png")
                            os.makedirs(os.path.dirname(path), exist_ok=True)
                            image.save(path)
                            written += 1
    if snapped or dropped:
        print(f"  máscara com cor fora do marcador: {snapped} aproximado(s) para o "
              f"marcador vizinho, {dropped} descartado(s) por ambiguidade")
    return written


def main():
    outfits = json.load(open(LIST, encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[1])
    parser.add_argument("name", nargs="?", help="nome do outfit (--list mostra todos)")
    parser.add_argument("--list", action="store_true", help="lista os outfits disponíveis")
    parser.add_argument("--start", type=lambda v: int(v, 0), default=CREATURE_SECTION,
                        help="offset da seção de creature no Rubinot.dat")
    parser.add_argument("--no-wiki-check", action="store_true",
                        help="não conferir a montagem contra o render do wiki")
    args = parser.parse_args()

    if args.list or not args.name:
        for o in outfits:
            nomes = o["name"]
            if o.get("female_name", o["name"]) != o["name"]:
                nomes += f" / {o['female_name']}"
            print(f"{o['male']:>5} / {o['female']:<5} {nomes}")
        return

    # o wiki lista macho e fêmea como linhas separadas e 14 pares têm nomes
    # diferentes (Saintblade/Saintbloom), então procurar pelos dois
    alvo = args.name.lower()
    outfit = next((o for o in outfits
                   if alvo in (o["name"].lower(), o.get("female_name", o["name"]).lower())), None)
    if not outfit:
        sys.exit(f"outfit '{args.name}' não está em rubinot_outfits.json")
    slug = re.sub(r"[^a-z0-9]+", "_", outfit["name"].lower()).strip("_")

    print(f"{outfit['name']}: macho {outfit['male']}, fêmea {outfit['female']}")
    print("assets:")
    dat = open(decrypt("Rubinot.dat"), "rb").read()
    spr = Sprites()
    shift = calibrate(dat, spr, args.start)

    total = 0
    for sex in ("male", "female"):
        total += write_outfit(dat, spr, outfit[sex], f"{slug}_{sex}", shift,
                              args.start, not args.no_wiki_check)
    print(f"gravados {total} PNGs em {os.path.join(SOURCE, slug)}_(male|female)")


if __name__ == "__main__":
    main()

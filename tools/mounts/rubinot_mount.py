"""
Leitura dos assets do cliente do RubinOT para MONTARIA.

    python tools/mounts/rubinot_mount.py --preview 2507 2508 2509
    python tools/mounts/rubinot_mount.py --extract 2508 --name frozen_vulpes

Montaria não é outfit: no dat deles ela é `4x1x1` com **uma** camada (não tem
máscara de cor, ou seja, não é tingível) contra `4x3x2` com duas dos outfits. Por
isso este módulo é separado do `tools/outfits/` — as ferramentas de lá têm a
forma do outfit fixa e recusariam estas entradas.

O preço da separação é a duplicação da leitura de baixo nível (decifrar, dat,
spr). Ela é de propósito: mexer no `fetch_rubinot_exe.py` para caber montaria
arriscaria a rota de outfit, que está validada. **A referência do formato é a
docstring do `tools/outfits/fetch_rubinot_exe.py`** — leia lá antes de mexer
aqui; em especial: o cabeçalho do dat tem 5 contagens, o animator tem 2 bytes a
mais que o do otclient, há bounding box por direção e a seção de creature começa
no looktype 2 (por isso `LOOKTYPE_OFFSET`).

Onde ficam os ids: o wiki deles não tem página de montaria e o dat não guarda
nome, então achar a montaria é visual — use `--preview` numa faixa de ids. As
montarias custom ficam intercaladas com os outfits customizados (as faixas 2507-
2511, 2528-2535, 2539-2554, 2592-2603, 2640-2664, 2667-2672, 2705-2717, 2726-
2736); o bloco 1950-2500 é criatura comum.
"""

import argparse
import os
import struct
import subprocess
import sys
import tempfile
import zlib

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(HERE, "source")
CACHE = os.path.join(REPO, "tools", "outfits", ".rubinot_cache")   # o mesmo cache

RUBINOT = os.environ.get(
    "RUBINOT_THINGS",
    r"C:\Program Files (x86)\RubinOT 2.0\bin\things\rubini",
)
KEY = "f85bc1fca8e29aa19c26b70622b98dd700a89ea8eadd14ea55516fa6b487ced2"

SPRITE = 32
SPRITES_PER_FILE = 100000
CREATURE_SECTION = 0x3BFF10
LOOKTYPE_OFFSET = 2                # a primeira creature armazenada é o looktype 2
CREATURE_COUNT = 2767              # canário: mudou, os assets deles mudaram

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
[Array]::Copy($c, 0, $iv, 0, 16)
$aes.IV = $iv
$body = New-Object byte[] ($c.Length - 16)
[Array]::Copy($c, 16, $body, 0, $c.Length - 16)
[System.IO.File]::WriteAllBytes($Out, $aes.CreateDecryptor().TransformFinalBlock($body, 0, $body.Length))
"""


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
        script, raw = os.path.join(tmp, "dec.ps1"), os.path.join(tmp, "raw.bin")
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
    for _ in range(300):
        attr = r.u8()
        if attr == 0xFF:
            return
        if attr == 43:                        # custom do RubinOT: [u32 id][string]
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
        if attr in (21, 24):                  # Light, Displacement
            r.skip(4)
        elif attr == 33:                      # Market
            r.skip(10)
            r.string()
            r.skip(3)
        elif attr in (0, 8, 9, 25, 28, 29, 32, 251):
            r.skip(2)
    raise ValueError("lista de atributos sem ThingLastAttr")


def read_creature(r):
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
        # a faixa é o que separa o fim da seção do lixo que vem depois: sem ela o
        # laço de load_creatures() engole mais duas entradas inválidas
        if not (1 <= layers <= 4 and 1 <= px <= 16 and 1 <= py <= 16 and 1 <= pz <= 8):
            raise ValueError(f"padrões fora da faixa: {layers} {px} {py} {pz}")
        r.skip(1)
        boxes = [tuple(r.u8() for _ in range(4)) for _ in range(r.u8())]
        phases = r.u8()
        durations = []
        if phases > 1:
            r.skip(8)                         # cabeçalho do animator
            durations = [(r.u32(), r.u32()) for _ in range(phases)]
        total = width * height * layers * px * py * pz * phases
        groups.append({"type": group_type, "size": (width, height), "layers": layers,
                       "patterns": (px, py, pz), "phases": phases,
                       "durations": durations, "boxes": boxes,
                       "sprites": [r.u32() for _ in range(total)]})
    return groups


def load_creatures():
    """Lê a seção inteira de creature. Devolve {looktype: [frame groups]}."""
    data = open(decrypt("Rubinot.dat"), "rb").read()
    r = Reader(data, CREATURE_SECTION)
    out = {}
    look = LOOKTYPE_OFFSET
    while True:
        try:
            out[look] = read_creature(r)
        except Exception:
            break
        look += 1
    if len(out) != CREATURE_COUNT:
        print(f"  aviso: {len(out)} creatures (esperava {CREATURE_COUNT}) — os assets "
              f"deles mudaram; confira a rota com tools/outfits/fetch_rubinot_exe.py")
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
            written += transparent * 4
            need = colored * 4                 # transparency: true -> RGBA
            if o + need > end:
                break
            pixels[written:written + need] = data[o:o + need]
            o += need
            written += need
        image = Image.new("RGBA", (SPRITE, SPRITE))
        image.frombytes(bytes(pixels))
        return image


# O emblema do RubinOT na sela: o "R" dourado (3 tons) sobre uma placa marrom
# escura (2 tons). Medido nos quatro mounts que o têm (2507, 2508, 2509, 2660):
# são sempre estas cores exatas, e a placa é sempre o que encosta no dourado.
BRAND_GOLD = {(214, 187, 102), (255, 245, 187), (162, 119, 79)}
BRAND_PLATE = {(84, 54, 47), (57, 32, 30)}
OUTLINE = (0, 0, 0)


def strip_brand(image):
    """Apaga o "R" da sela e preenche com o que estava em volta.

    A placa é apagada por REGIÃO CONECTADA ao dourado, não por cor solta: os dois
    marrons da placa também aparecem na pelagem das raposas marrons, e apagar por
    cor deixaria buracos no bicho. Depois cada pixel do emblema recebe a cor do
    pixel opaco mais próximo que sobrou (busca em largura a partir da borda da
    região), que a esta escala reconstrói o azul da sela sem costura visível.
    """
    px = image.load()
    w, h = image.size
    regiao = {(x, y) for y in range(h) for x in range(w)
              if px[x, y][3] and px[x, y][:3] in BRAND_GOLD}
    if not regiao:
        return image, 0

    def interno(x, y):
        """Preto de dentro do desenho, e nao a silhueta: nenhum vizinho vazado."""
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = x + dx, y + dy
            if not (0 <= a < w and 0 <= b < h) or not px[a, b][3]:
                return False
        return True

    fila = list(regiao)                       # cresce para a placa colada no dourado
    while fila:
        x, y = fila.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = x + dx, y + dy
            if not (0 <= a < w and 0 <= b < h) or (a, b) in regiao or not px[a, b][3]:
                continue
            cor = px[a, b][:3]
            # o emblema tem contorno preto proprio; ele sai junto, mas so o preto
            # que esta no meio do desenho -- o da silhueta do bicho fica
            if cor in BRAND_PLATE or (cor == OUTLINE and interno(a, b)):
                regiao.add((a, b))
                fila.append((a, b))

    fonte = {}                                # pixel da regiao -> cor de origem
    fila = []
    for (x, y) in regiao:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = x + dx, y + dy
            # preto nao serve de fonte: preencher com ele deixa o buraco escuro
            # no lugar do emblema em vez de continuar a sela
            if 0 <= a < w and 0 <= b < h and (a, b) not in regiao \
                    and px[a, b][3] and px[a, b][:3] != OUTLINE:
                fonte.setdefault((x, y), px[a, b])
                fila.append((x, y))
                break
    while fila:                               # espalha para o miolo da regiao
        proxima = []
        for (x, y) in fila:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, b = x + dx, y + dy
                if (a, b) in regiao and (a, b) not in fonte:
                    fonte[(a, b)] = fonte[(x, y)]
                    proxima.append((a, b))
        fila = proxima

    for (x, y) in regiao:
        px[x, y] = fonte.get((x, y), (0, 0, 0, 0))
    return image, len(regiao)


def art_extent(spr, groups):
    """Até onde a arte REALMENTE vai, em todos os quadros e direções.

    A bounding box do dat não serve para isto: ela diz (0,0,96,96) na Frozen
    Vulpes, mas o brilho de gelo chega a 115. Foi confiar nela que cortou o rabo
    no norte e no leste.
    """
    right = bottom = 0
    for group in groups:
        for phase in range(group["phases"]):
            for direction in range(group["patterns"][0]):
                box = cell(spr, group, phase, direction).getbbox()
                if box:
                    right, bottom = max(right, box[2]), max(bottom, box[3])
    return right, bottom


def anchor(image, shift):
    """Desce/empurra a arte dentro da mesma célula, sem cortar nada.

    Por que precisa: o client ancora criatura no canto inferior-direito da
    célula, e a arte desta montaria vem no meio — sem deslocar, ela aparece uma
    tile acima e à esquerda do personagem.

    Por que o deslocamento não é o ideal: para o cavaleiro sentar exatamente como
    no RubinOT a arte teria que descer 32 px (medido alinhando o cavaleiro do
    render deles com o nosso), mas aí 19 px de brilho sairiam do canvas. O canvas
    não pode crescer para esse lado porque o canto inferior-direito DELE é a
    tile. O cliente deles usa a bounding box para desenhar e deixa a arte
    transbordar a tile; o nosso, vindo do appearances, não tem esse campo. Então
    aqui vale o maior deslocamento que não perde pixel — a montaria fica um pouco
    mais alta em relação ao cavaleiro do que no original, e nada é cortado.
    """
    dx, dy = shift
    if dx <= 0 and dy <= 0:
        return image
    movida = Image.new("RGBA", image.size, (0, 0, 0, 0))
    movida.paste(image, (dx, dy))
    return movida


def cell(spr, group, phase, direction, layer=0):
    """Célula de 64x64. Quadrantes espelhados, como o ThingType::draw do otclient."""
    px, py, pz = group["patterns"]
    layers, (w, h) = group["layers"], group["size"]
    base = ((((phase * pz + 0) * py + 0) * px + direction) * layers + layer) * h * w
    out = Image.new("RGBA", (w * SPRITE, h * SPRITE), (0, 0, 0, 0))
    for i, sprite_id in enumerate(group["sprites"][base:base + w * h]):
        row, col = divmod(i, w)
        out.alpha_composite(spr.get(sprite_id), ((w - col - 1) * SPRITE, (h - row - 1) * SPRITE))
    return out


# ---------------------------------------------------------------- comandos
def describe(look_type, groups):
    return " | ".join(
        f"{'parado' if i == 0 else 'andando'} {g['phases']} fases de "
        f"{g['durations'][0][0] if g['durations'] else 0} ms, "
        f"patterns {g['patterns'][0]}x{g['patterns'][1]}x{g['patterns'][2]}, "
        f"{g['layers']} camada(s), {g['size'][0]*32}x{g['size'][1]*32}"
        for i, g in enumerate(groups))


def preview(look_types, path, zoom=3):
    creatures = load_creatures()
    spr = Sprites()
    linhas = []
    for look in look_types:
        groups = creatures.get(look)
        if not groups:
            print(f"  looktype {look} não existe no dat")
            continue
        print(f"  {look}: {describe(look, groups)}")
        moving = groups[-1]
        quadros = [cell(spr, moving, f, d)
                   for d in range(moving["patterns"][0])
                   for f in (0, moving["phases"] // 2)]
        linhas.append((look, quadros))

    if not linhas:
        sys.exit("nada para mostrar")
    largura = max(len(q) for _, q in linhas)
    passo = 64 * zoom
    img = Image.new("RGBA", (largura * passo + 20, len(linhas) * (passo + 20) + 10),
                    (24, 24, 28, 255))
    dr = ImageDraw.Draw(img)
    for row, (look, quadros) in enumerate(linhas):
        y = row * (passo + 20) + 6
        dr.text((8, y), f"looktype {look}", fill=(235, 235, 235))
        for i, q in enumerate(quadros):
            img.alpha_composite(q.resize((passo, passo), Image.NEAREST), (10 + i * passo, y + 14))
    img.save(path)
    print(f"gravado {path}")


def extract(look_type, slug, keep_brand=False):
    """Grava os quadros em tools/mounts/source/<slug>/ (uma camada, sem addons).

    Por padrao APAGA o "R" do RubinOT da sela (ver strip_brand): e a marca deles,
    nao vai para o nosso servidor. --keep-brand desliga.
    """
    creatures = load_creatures()
    groups = creatures.get(look_type)
    if not groups:
        sys.exit(f"looktype {look_type} não existe no dat")
    if len(groups) != 2:
        sys.exit(f"looktype {look_type}: esperava 2 frame groups, veio {len(groups)}")
    idle, moving = groups
    for g in groups:
        if g["patterns"][1] != 1 or g["patterns"][2] != 1 or g["layers"] != 1:
            sys.exit(f"looktype {look_type} não tem forma de montaria: "
                     f"patterns {g['patterns']} layers {g['layers']} — isto parece outfit, "
                     f"use tools/outfits/fetch_rubinot_exe.py")
    print(f"  {look_type}: {describe(look_type, groups)}")

    spr = Sprites()
    largura = idle["size"][0] * SPRITE
    direita, baixo = art_extent(spr, groups)
    shift = (largura - direita, largura - baixo)
    print(f"  arte vai ate ({direita},{baixo}) de {largura}; deslocamento {shift} "
          f"(o ideal seria 32, ver anchor())")
    folder = os.path.join(SOURCE, slug)
    os.makedirs(folder, exist_ok=True)
    written = apagados = 0
    for group, frames in ((idle, [f"idle{i}" for i in range(idle["phases"])]),
                          (moving, [str(i) for i in range(moving["phases"])])):
        for phase, frame in enumerate(frames):
            for direction in range(group["patterns"][0]):
                image = anchor(cell(spr, group, phase, direction), shift)
                if not keep_brand:
                    image, marca = strip_brand(image)
                    apagados += marca
                image.save(os.path.join(folder, f"{slug}_d{direction + 1}_f{frame}.png"))
                written += 1
    meta = {"idle": {"phases": idle["phases"], "duration": idle["durations"][0][0]},
            "walk": {"phases": moving["phases"], "duration": moving["durations"][0][0]},
            "directions": moving["patterns"][0], "looktype": look_type}
    import json
    with open(os.path.join(folder, "frames.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)
    if apagados:
        print(f"  emblema do RubinOT apagado: {apagados} pixels em {written} quadros")
    print(f"gravados {written} PNGs em {folder}")
    return written


def read_simple(r):
    """Thing sem frame group: efeito e missile. Um grupo, sem o byte de tipo."""
    read_attributes(r)
    width, height = r.u8(), r.u8()
    if not 1 <= width <= 16 or not 1 <= height <= 16:
        raise ValueError(f"tamanho fora da faixa: {width}x{height}")
    if width > 1 or height > 1:
        r.u8()
    layers, px, py, pz = r.u8(), r.u8(), r.u8(), r.u8()
    if not (1 <= layers <= 4 and 1 <= px <= 16 and 1 <= py <= 16 and 1 <= pz <= 8):
        raise ValueError("padrões fora da faixa")
    r.skip(1)
    r.skip(4 * r.u8())
    phases = r.u8()
    durations = []
    if phases > 1:
        r.skip(8)
        durations = [(r.u32(), r.u32()) for _ in range(phases)]
    total = width * height * layers * px * py * pz * phases
    return {"size": (width, height), "layers": layers, "patterns": (px, py, pz),
            "phases": phases, "durations": durations,
            "sprites": [r.u32() for _ in range(total)]}


def load_effects():
    """Efeitos do dat. A seção vem logo depois da de creature.

    Três detalhes que travam quem tentar de novo: a última creature (2768) é
    degenerada e só passa com validação frouxa; efeito pode ser bem maior que
    creature (o 696 é 320x160); e acima do id 345 a tabela é cheia de buraco —
    só 496-558, 604 e 696-710 têm arte.
    """
    data = open(decrypt("Rubinot.dat"), "rb").read()
    r = Reader(data, CREATURE_SECTION)
    for _ in range(CREATURE_COUNT):
        read_creature(r)
    try:
        read_creature(r)                       # a 2768, degenerada
    except Exception:
        pass
    out = {}
    i = 1
    while r.o < len(data):
        try:
            out[i] = read_simple(r)
        except Exception:
            break
        i += 1
    return out


def extract_effect(effect_id, slug):
    """Grava os quadros de um efeito em tools/mounts/source/<slug>/."""
    effects = load_effects()
    e = effects.get(effect_id)
    if not e or not any(e["sprites"]):
        sys.exit(f"efeito {effect_id} não existe ou está vazio")
    spr = Sprites()
    w, h = e["size"]
    folder = os.path.join(SOURCE, slug)
    os.makedirs(folder, exist_ok=True)
    n = w * h

    def monta(phase):
        image = Image.new("RGBA", (w * SPRITE, h * SPRITE), (0, 0, 0, 0))
        for i, sprite_id in enumerate(e["sprites"][phase * n:(phase + 1) * n]):
            row, col = divmod(i, w)
            image.alpha_composite(spr.get(sprite_id),
                                  ((w - col - 1) * SPRITE, (h - row - 1) * SPRITE))
        return image

    # Mesma correcao de ancora da montaria, pelo mesmo motivo: a arte vem no meio
    # do canvas e o client ancora criatura/efeito no canto inferior-direito, que
    # e a tile. Sem isto a pegada sai uma tile acima e a esquerda de onde o passo
    # aconteceu. Mede-se a extensao REAL das patas (a bounding box do dat mente,
    # ver anchor()) em TODAS as fases, para o deslocamento nao cortar nem variar
    # de quadro para quadro -- se variasse, a pegada tremeria enquanto desbota.
    direita = baixo = 0
    for phase in range(e["phases"]):
        box = monta(phase).getbbox()
        if box:
            direita, baixo = max(direita, box[2]), max(baixo, box[3])
    shift = (w * SPRITE - direita, h * SPRITE - baixo)
    print(f"  patas vao ate ({direita},{baixo}); deslocamento {shift}")

    for phase in range(e["phases"]):
        image = anchor(monta(phase), shift)
        image.save(os.path.join(folder, f"{slug}_f{phase}.png"))
    import json
    with open(os.path.join(folder, "frames.json"), "w", encoding="utf-8") as f:
        json.dump({"kind": "effect", "effect": effect_id, "size": [w * SPRITE, h * SPRITE],
                   "phases": e["phases"], "duration": e["durations"][0][0] if e["durations"] else 100},
                  f, indent=2)
    print(f"  efeito {effect_id} -> {slug}: {e['phases']} quadros de {w*32}x{h*32}, "
          f"{e['durations'][0][0] if e['durations'] else 0} ms")
    return e["phases"]


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[1])
    parser.add_argument("--preview", nargs="+", type=int, metavar="LOOKTYPE",
                        help="renderiza os looktypes num PNG para identificar a montaria")
    parser.add_argument("--out", default=os.path.join(os.path.expanduser("~"), "Desktop",
                                                      "mounts_preview.png"),
                        help="onde gravar o PNG do --preview")
    parser.add_argument("--extract", type=int, metavar="LOOKTYPE",
                        help="extrai os quadros de uma montaria")
    parser.add_argument("--name", help="slug da pasta de saída do --extract")
    parser.add_argument("--effect", type=int, metavar="ID",
                        help="extrai um efeito (pegada, etc.) em vez de montaria")
    parser.add_argument("--keep-brand", action="store_true",
                        help="não apagar o emblema do RubinOT da sela")
    args = parser.parse_args()

    if args.effect:
        if not args.name:
            sys.exit("--effect precisa de --name")
        extract_effect(args.effect, args.name)
    elif args.preview:
        preview(args.preview, args.out)
    elif args.extract:
        if not args.name:
            sys.exit("--extract precisa de --name")
        extract(args.extract, args.name, args.keep_brand)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()

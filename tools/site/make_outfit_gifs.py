#!/usr/bin/env python3
"""Gera os GIFs animados de outfit/montaria usados no site (Latest News etc.).

A arte sai de tools/outfits/source/<slug>/base (extraida do cliente do RubinOT
pela fetch_rubinot_exe.py) — 64x64, alfa binario, entao o GIF transparente sai
sem franja. Cada GIF empilha as tres camadas do outfit (a0 corpo, a1 addon 1,
a2 addon 2 — full addon) na animacao de caminhada virada para o sul, ampliada
em NEAREST para nao borrar o pixel art.

    python tools/site/make_outfit_gifs.py            # todos do SHOWCASE
    python tools/site/make_outfit_gifs.py --sheet    # + contact sheet de conferencia

Saida: server/docker/quickstart/myaac/news/<slug>.gif (COPY do Dockerfile do
MyAAC para /var/www/html/images/news/).
"""
import argparse
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools" / "outfits" / "source"
OUT = ROOT / "server" / "docker" / "quickstart" / "myaac" / "news"

DIR_SOUTH = 3          # d1=norte, d2=leste, d3=sul, d4=oeste
WALK = [f"f{i}" for i in range(8)]
SCALE = 2              # ampliacao NEAREST (o CSS nao redimensiona: veja normalize)
FRAME_MS = 120

# A arte crua vem em tons de cinza nas regioes tingiveis: o client multiplica
# o pixel base pela cor escolhida para cada regiao da mascara (amarelo=cabeca,
# vermelho=corpo, verde=pernas, azul=pes). Sem isso o outfit sai todo prateado.
MASK_HEAD = (255, 255, 0)
MASK_BODY = (255, 0, 0)
MASK_LEGS = (0, 255, 0)
MASK_FEET = (0, 0, 255)

# slug da pasta -> (nome no site, (cabeca, corpo, pernas, pes))
SHOWCASE = [
    ("draconic_male", "Draconic",
     ((190, 60, 45), (190, 60, 45), (70, 66, 76), (70, 66, 76))),
    ("king_highlord_male", "King Highlord",
     ((232, 192, 84), (232, 192, 84), (160, 42, 42), (160, 42, 42))),
    ("royal_vanguard_male", "Royal Vanguard",
     ((222, 222, 232), (62, 112, 202), (62, 112, 202), (222, 222, 232))),
    ("flamebringer_male", "Flamebringer",
     ((240, 140, 40), (240, 140, 40), (84, 72, 72), (84, 72, 72))),
    ("abyssal_archmage_female", "Illuminated Witch",
     ((214, 196, 246), (150, 90, 210), (150, 90, 210), (232, 222, 250))),
    ("eclipse_priest_knight_male", "Eclipse Priest",
     ((242, 236, 216), (242, 236, 216), (96, 84, 148), (96, 84, 148))),
    ("bloodbreaker_male", "Bloodbreaker",
     ((182, 32, 32), (182, 32, 32), (52, 52, 58), (52, 52, 58))),
    ("assassin_fire_male", "Assassin Fire",
     ((240, 120, 30), (46, 46, 52), (46, 46, 52), (240, 120, 30))),
]


def tint(base: Image.Image, mask: Image.Image, colors) -> Image.Image:
    """Multiplica o pixel base pela cor da regiao — o mesmo que o shader faz."""
    head, body, legs, feet = colors
    px, mx = base.load(), mask.load()
    w, h = base.size
    table = {MASK_HEAD: head, MASK_BODY: body, MASK_LEGS: legs, MASK_FEET: feet}
    for y in range(h):
        for x in range(w):
            m = mx[x, y]
            if m[3] == 0:
                continue
            c = table.get(m[:3])
            if c is None:                      # cor que nao e marcador: nao tinge
                continue
            r, g, b, a = px[x, y]
            px[x, y] = (r * c[0] // 255, g * c[1] // 255, b * c[2] // 255, a)
    return base


def frame(slug: str, d: int, f: str, colors=None, z: int = 0) -> Image.Image:
    """Composita as 3 camadas de addon num quadro (full addon), ja tingido."""
    out = None
    for addon in (0, 1, 2):
        name = f"{slug}_z{z}_a{addon}_d{d}_{f}.png"
        png = SRC / slug / "base" / name
        if not png.exists():
            continue
        im = Image.open(png).convert("RGBA")
        msk = SRC / slug / "template" / name
        if colors and msk.exists():
            im = tint(im, Image.open(msk).convert("RGBA"), colors)
        out = im if out is None else Image.alpha_composite(out, im)
    if out is None:
        raise SystemExit(f"sem quadros para {slug} z{z} d{d} {f}")
    return out


# Montaria custom (tools/mounts/source) + cavaleiro na pose montada (z1).
# Em jogo o client desenha a montaria em dest + getMountOffset() e o cavaleiro
# em dest (creature.cpp ~438); a arte da Frozen Vulpes e 128x128 (thing 2x2,
# ancorada pelo canto inferior-direito) e o offset dela e (19,19) — o mesmo
# MOUNT_OFFSETS do mod game_mount_trails.
MOUNTS = [
    ("frozen_vulpes", "Frozen Vulpes", (19, 19), "king_highlord_male",
     ((232, 192, 84), (232, 192, 84), (160, 42, 42), (160, 42, 42))),
]
MOUNT_SRC = ROOT / "tools" / "mounts" / "source"


def mount_frame(mount: str, offset, rider: str, colors, d: int, f: str) -> Image.Image:
    art = Image.open(MOUNT_SRC / mount / f"{mount}_d{d}_{f}.png").convert("RGBA")
    ox, oy = offset
    size = art.width + max(ox, 0) + 8
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    anchor = (size - 8, size - 8)                    # canto inferior-direito da tile
    canvas.alpha_composite(art, (anchor[0] + ox - art.width, anchor[1] + oy - art.height))
    ride = frame(rider, d, f, colors, z=1)
    canvas.alpha_composite(ride, (anchor[0] - ride.width, anchor[1] - ride.height))
    return canvas


def crop_box(frames):
    """Bbox comum a todos os quadros — recorta o vazio sem tremer a animacao."""
    box = None
    for im in frames:
        b = im.getbbox()
        if b is None:
            continue
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]),
                                     max(box[2], b[2]), max(box[3], b[3]))
    # margem de 1px para o contorno nao encostar na borda
    x0, y0, x1, y1 = box
    w, h = frames[0].size
    return (max(0, x0 - 1), max(0, y0 - 1), min(w, x1 + 1), min(h, y1 + 1))


def cropped(frames: list) -> list:
    """Corta o vazio comum a todos os quadros da animacao."""
    box = crop_box(frames)
    return [im.crop(box) for im in frames]


def normalize(anims: list) -> list:
    """Poe todas as animacoes na MESMA caixa e amplia por inteiro.

    Uniformizar aqui (e nao com max-height no CSS) e o que mantem o pixel art
    nitido: o navegador nao redimensiona nada e os cards da noticia ficam todos
    da mesma altura, com os personagens apoiados na mesma linha de chao.
    """
    w = max(im.width for a in anims for im in a)
    h = max(im.height for a in anims for im in a)
    out = []
    for anim in anims:
        padded = []
        for im in anim:
            canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            canvas.alpha_composite(im, ((w - im.width) // 2, h - im.height))
            padded.append(canvas.resize((w * SCALE, h * SCALE), Image.NEAREST))
        out.append(padded)
    return out


def build(slug: str, colors=None) -> list:
    return cropped([frame(slug, DIR_SOUTH, f, colors) for f in WALK])


def save_gif(frames, path: Path) -> None:
    """GIF transparente: paleta adaptativa em 255 cores + indice 255 vazio."""
    conv = []
    for im in frames:
        p = im.convert("RGB").quantize(colors=255, method=Image.MEDIANCUT)
        alpha = im.getchannel("A").point(lambda a: 255 if a < 128 else 0)
        p.paste(255, alpha)                      # tudo que era vazio vai pro indice 255
        conv.append(p)
    conv[0].save(path, save_all=True, append_images=conv[1:], loop=0,
                 duration=FRAME_MS, transparency=255, disposal=2, optimize=True)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--sheet", action="store_true", help="salva um PNG de conferencia")
    ap.add_argument("--only", nargs="*", help="so estes slugs")
    args = ap.parse_args()

    OUT.mkdir(parents=True, exist_ok=True)
    jobs = []          # (nome do arquivo, rotulo, quadros crus)
    for slug, label, colors in SHOWCASE:
        if args.only and slug not in args.only:
            continue
        jobs.append((slug, label, build(slug, colors)))
    for mount, label, offset, rider, colors in MOUNTS:
        if args.only and mount not in args.only:
            continue
        jobs.append((f"mount_{mount}", label,
                     cropped([mount_frame(mount, offset, rider, colors, DIR_SOUTH, f)
                              for f in WALK])))
    if not jobs:
        raise SystemExit("nada a gerar (--only nao casou com nada)")

    sheet_cells = []
    for (name, label, _), frames in zip(jobs, normalize([j[2] for j in jobs])):
        gif = OUT / f"{name}.gif"
        save_gif(frames, gif)
        print(f"{label:20s} {name:30s} {frames[0].size[0]}x{frames[0].size[1]}  "
              f"{gif.stat().st_size // 1024} KB")
        sheet_cells.append(frames[0])

    if args.sheet:
        cw = max(c.width for c in sheet_cells) + 8
        ch = max(c.height for c in sheet_cells) + 8
        sheet = Image.new("RGBA", (cw * len(sheet_cells), ch), (40, 34, 24, 255))
        for i, c in enumerate(sheet_cells):
            sheet.alpha_composite(c, (i * cw + 4, ch - 4 - c.height))
        p = ROOT / "tools" / "site" / "_sheet.png"
        sheet.save(p)
        print(f"sheet: {p}")


if __name__ == "__main__":
    main()

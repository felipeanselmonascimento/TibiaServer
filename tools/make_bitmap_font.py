"""Gera uma bitmap font .otfont+.png no formato do client (grade 16x14, chars 32..255
cp1252, glifos brancos com contorno preto de 1 px) a partir de uma TTF.

Feita para criar a Verdana Bold-17px do infobanner (titulo do banner oficial usa
TibiaStyle.infoBannerCaptionFont = Verdana bold 17px); serve para outros tamanhos:

    python tools/make_bitmap_font.py C:/Windows/Fonts/verdanab.ttf 17 "Verdana Bold-17px"
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

COLS, ROWS = 16, 14
FIRST = 32
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "client", "data", "fonts")


def main(ttf, size, name):
    font = ImageFont.truetype(ttf, size)
    ascent, descent = font.getmetrics()
    stroke = 1

    chars = []
    for code in range(FIRST, 256):
        try:
            ch = bytes([code]).decode("cp1252")
        except UnicodeDecodeError:
            ch = " "
        chars.append(ch)

    # celula: maior avanco + folga do contorno
    maxw = 0
    probe = ImageDraw.Draw(Image.new("RGBA", (8, 8)))
    for ch in chars:
        w = probe.textlength(ch, font=font)
        maxw = max(maxw, int(w))
    cellw = maxw + 2 * stroke + 1
    cellh = ascent + descent + 2 * stroke

    img = Image.new("RGBA", (COLS * cellw, ROWS * cellh), (0, 0, 0, 0))

    # cada glifo num tile proprio: glifo com bearing esquerdo negativo (ex.: 'j')
    # vazaria para a celula do vizinho, e o engine mede o avanco pelo ultimo pixel
    # com tinta da celula -- o vizinho ficaria com avanco de celula inteira
    for i, ch in enumerate(chars):
        tile = Image.new("RGBA", (cellw, cellh), (0, 0, 0, 0))
        ImageDraw.Draw(tile).text((stroke, stroke), ch, font=font,
                                  fill=(255, 255, 255, 255),
                                  stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
        img.alpha_composite(tile, ((i % COLS) * cellw, (i // COLS) * cellh))

    space = max(3, int(probe.textlength(" ", font=font)))

    img.save(os.path.join(OUT, name + ".png"))
    with open(os.path.join(OUT, name + ".otfont"), "w") as f:
        f.write("Font\n")
        f.write("  name: %s\n" % name)
        f.write("  texture: %s\n" % name)
        f.write("  height: %d\n" % cellh)
        f.write("  glyph-size: %d %d\n" % (cellw, cellh))
        f.write("  space-width: %d\n" % space)

    print("ok: %s (%dx%d por glifo, atlas %dx%d)" % (name, cellw, cellh, img.width, img.height))


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]), sys.argv[3])

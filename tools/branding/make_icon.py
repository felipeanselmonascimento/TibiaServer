# Gera o icon.ico do launcher a partir do brasao Elysera.
#
# O brasao vai em TODOS os quadros (16 a 256) — a barra de tarefas e a barra de
# titulo mostram a mesma arte. Foi decisao do Felipe (2026-08-21) manter a marca
# em vez de uma versao simplificada nos tamanhos pequenos.
#
# Duas coisas importam para o resultado nao sair borrado:
#
#  1. reducao com alfa PRE-MULTIPLICADO (senao halo claro na borda) e um unsharp
#     leve nos quadros <= 48, que devolve o contorno perdido na reducao;
#  2. o quadro certo tem que chegar na tela. A barra de titulo pede o icone no
#     tamanho de SM_CXSMICON — 32 px numa tela a 200% — mas o padrao acaba
#     esticando o quadro de 16. Quem resolve isso e o set_crisp_icons() do
#     launcher (LoadImageW + WM_SETICON em src/main.rs); sem ele nenhum ajuste
#     de arte aqui adianta.
#
#   python tools/branding/make_icon.py
#
# Depois recompilar o launcher — o .ico entra como resource do .exe. ARMADILHA:
# o build script do tauri nao declara o .ico como dependencia, entao um
# "cargo build" depois de trocar so o icone termina em 0,3 s sem religar nada.
# Forcar com "touch build.rs" (ou tocar em src/main.rs) antes do cargo build.
import os
import numpy as np
from PIL import Image, ImageFilter

_ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CREST = os.path.join(_ROOT, "tools", "branding", "elysera_crest.png")
OUT = os.path.join(_ROOT, "launcher", "src-tauri", "icons", "icon.ico")

SIZES = (16, 24, 32, 48, 64, 128, 256)
SHARPEN_UP_TO = 48          # so os pequenos precisam do reforco de contorno


def square(im):
    """centraliza numa moldura quadrada transparente"""
    w, h = im.size
    s = max(w, h)
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.paste(im, ((s - w) // 2, (s - h) // 2))
    return out


def downscale(im, n):
    """LANCZOS com alfa pre-multiplicado — sem isso sai halo claro na borda"""
    a = np.asarray(im, dtype=np.float32)
    pre = np.concatenate([a[..., :3] * (a[..., 3:4] / 255.0), a[..., 3:4]], axis=-1)
    r = np.asarray(Image.fromarray(np.uint8(pre)).resize((n, n), Image.LANCZOS), dtype=np.float32)
    alpha = np.clip(r[..., 3:4], 1, 255)
    rgb = np.clip(r[..., :3] / (alpha / 255.0), 0, 255)
    return Image.fromarray(np.uint8(np.concatenate([rgb, r[..., 3:4]], axis=-1)), "RGBA")


def sharpen(im):
    """unsharp so no RGB: passar o filtro no alfa serrilharia a silhueta"""
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.0, percent=140, threshold=2))
    rgb.putalpha(im.getchannel("A"))
    return rgb


def main():
    crest = square(Image.open(CREST).convert("RGBA"))
    frames = []
    for n in SIZES:
        f = downscale(crest, n)
        frames.append(sharpen(f) if n <= SHARPEN_UP_TO else f)

    frames[-1].save(OUT, format="ICO", sizes=[(f.size[0], f.size[0]) for f in frames],
                    append_images=frames[:-1])
    print(f"{OUT} - {len(frames)} quadros do brasao: "
          + ", ".join(f"{n}{'*' if n <= SHARPEN_UP_TO else ''}" for n in SIZES)
          + f" ({os.path.getsize(OUT) // 1024} KB; * = com unsharp)")


if __name__ == "__main__":
    main()

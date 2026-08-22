#!/usr/bin/env python3
"""Gera o "E" da Elysera que substitui o "R" do RubinOT na Game Store.

O icone da categoria "Elysera Special" era o `r_logo.png` deles — um R dourado
de 13x13 com contorno escuro. Este script desenha o E equivalente, na mesma
paleta (amostrada do proprio r_logo: ouro claro no topo, cobre embaixo,
contorno marrom-escuro), nos dois tamanhos que o client pede:

    tools/store/overrides/13/e_logo.png   arvore de categorias ("13/<icone>")
    tools/store/overrides/64/e_logo.png   caixa de oferta ("64/<icone>")

Por que em `overrides/` e nao direto em server/store-images/: aquele espelho e
uma copia do repo de imagens do RubinOT e o
tools/store/fetch_rubinot_store_images.py o reescreve inteiro — arte nossa
gravada la sumiria na proxima rodada. O fetch copia esta pasta por cima no fim.

    python tools/branding/make_store_logo.py

Detalhes que importam no resultado:

  - **contorno por dilatacao, nao stroke da fonte**: o `stroke_width` do
    ImageDraw engrossa a letra para dentro tambem e come o miolo em 13 px;
  - **reducao com alfa pre-multiplicado** (mesma licao do make_icon.py): sem
    isso a borda do glifo fica com halo claro;
  - **unsharp so no 13**: a reducao de 512 para 13 apaga o contorno, e um
    unsharp leve devolve a leitura da letra.
"""

import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
DEST = os.path.join(REPO, "tools", "store", "overrides")

RENDER = 512
# paleta amostrada do r_logo.png deles (topo -> base)
OURO = [(238, 236, 152), (236, 206, 126), (223, 171, 36), (187, 113, 34), (144, 61, 5)]
CONTORNO = (76, 0, 6, 255)
FONTES = [
    r"C:\Windows\Fonts\georgiab.ttf",
    r"C:\Windows\Fonts\timesbd.ttf",
    r"C:\Windows\Fonts\seguisb.ttf",
]


def gradiente(tamanho):
    """Faixa vertical com a paleta do ouro, interpolada."""
    grad = Image.new("RGB", (1, tamanho))
    px = grad.load()
    for y in range(tamanho):
        t = y / max(tamanho - 1, 1) * (len(OURO) - 1)
        i = min(int(t), len(OURO) - 2)
        f = t - i
        a, b = OURO[i], OURO[i + 1]
        px[0, y] = tuple(round(a[c] + (b[c] - a[c]) * f) for c in range(3))
    return grad.resize((tamanho, tamanho))


def desenhar():
    fonte_path = next((f for f in FONTES if os.path.exists(f)), None)
    if not fonte_path:
        raise SystemExit("nenhuma fonte serif encontrada: " + ", ".join(FONTES))
    fonte = ImageFont.truetype(fonte_path, int(RENDER * 0.82))

    # desenha grande, recorta no bbox e ESTICA para preencher o quadro: o E e
    # mais estreito que o R deles, e sem isso o icone sai pequeno do lado do
    # resto da arvore de categorias
    bruto = Image.new("L", (RENDER * 2, RENDER * 2), 0)
    d = ImageDraw.Draw(bruto)
    d.text((RENDER * 0.5, RENDER * 0.3), "E", font=fonte, fill=255)
    caixa = bruto.getbbox()
    corpo = bruto.crop(caixa)

    margem = round(RENDER * 0.06)
    largura, altura = RENDER - 2 * margem, RENDER - 2 * margem
    glifo = Image.new("L", (RENDER, RENDER), 0)
    glifo.paste(corpo.resize((largura, altura), Image.LANCZOS), (margem, margem))

    # contorno: dilata a mascara (MaxFilter) em vez de engrossar a fonte
    grosso = glifo.filter(ImageFilter.MaxFilter(int(RENDER * 0.075) | 1))

    arte = Image.new("RGBA", (RENDER, RENDER), (0, 0, 0, 0))
    arte.paste(Image.new("RGBA", (RENDER, RENDER), CONTORNO), (0, 0), grosso)
    arte.paste(gradiente(RENDER).convert("RGBA"), (0, 0), glifo)
    return arte


def reduzir(arte, tamanho, unsharp):
    """Reducao com alfa pre-multiplicado (senao halo claro na borda)."""
    r, g, b, a = arte.split()
    pre = Image.merge("RGB", [Image.eval(c, lambda v: v) for c in (r, g, b)])
    pre = Image.composite(pre, Image.new("RGB", arte.size, (0, 0, 0)), a)
    pre = pre.resize((tamanho, tamanho), Image.LANCZOS)
    alfa = a.resize((tamanho, tamanho), Image.LANCZOS)
    out = Image.new("RGBA", (tamanho, tamanho), (0, 0, 0, 0))
    px, pp, pa = out.load(), pre.load(), alfa.load()
    for y in range(tamanho):
        for x in range(tamanho):
            av = pa[x, y]
            if av == 0:
                continue
            c = pp[x, y]
            px[x, y] = (min(255, round(c[0] * 255 / av)),
                        min(255, round(c[1] * 255 / av)),
                        min(255, round(c[2] * 255 / av)), av)
    if unsharp:
        out = out.filter(ImageFilter.UnsharpMask(radius=1, percent=110, threshold=0))
    return out


def main():
    arte = desenhar()
    for tamanho in (13, 64):
        pasta = os.path.join(DEST, str(tamanho))
        os.makedirs(pasta, exist_ok=True)
        caminho = os.path.join(pasta, "e_logo.png")
        reduzir(arte, tamanho, unsharp=(tamanho == 13)).save(caminho)
        print(f"  {os.path.relpath(caminho, REPO)}")
    print("agora: python tools/store/fetch_rubinot_store_images.py --normalizar-apenas "
          "(copia os overrides para o espelho)")


if __name__ == "__main__":
    main()

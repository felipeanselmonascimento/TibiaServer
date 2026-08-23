#!/usr/bin/env python3
"""Troca o "R" do RubinOT pelo "E" da Elysera no icone do Battle Pass.

O icone e um APNG de 16x15 com 13 quadros (`mainIcon1.png`): um pergaminho
dourado com a letra em marrom escuro e um brilho que varre a arte da esquerda
para a direita. So a LETRA muda aqui — o pergaminho, o brilho, as duracoes e a
quantidade de quadros saem identicos ao original, que fica guardado em
`tools/branding/source/battlepass_mainicon_rubinot.png`.

    python tools/branding/make_battlepass_icon.py [--preview]

Como o R vira E sem estragar a animacao:

  - a mascara do R sai dos PROPRIOS quadros: pixel escuro em TODOS os 13 (o
    brilho passa por cima do ouro, nunca da letra) dentro da caixa da letra;
  - onde o E pede tinta e o R nao tinha, copia-se a cor do pixel de letra mais
    proximo NAQUELE quadro — assim o sombreado da letra (e qualquer variacao
    quadro a quadro) vem junto de graca;
  - onde o R tinha tinta e o E nao tem, o buraco e preenchido interpolando o
    ouro da mesma LINHA (o brilho e uma faixa vertical que anda na horizontal,
    entao o gradiente correto ali e o horizontal) e depois encaixado na cor
    mais proxima da paleta daquele quadro — nada de cor nova, senao a arte
    perde o aspecto de pixel art.
"""

import argparse
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
ORIGEM = os.path.join(HERE, "source", "battlepass_mainicon_rubinot.png")
DESTINO = os.path.join(REPO, "client", "data", "images", "game", "battlepass", "mainIcon1.png")

# caixa onde mora a letra (o resto de escuro na arte e a borda do pergaminho)
CAIXA = (5, 2, 12, 10)  # x0, y0, x1, y1 (fim exclusivo)

# O E: haste de 2 px e as tres barras, na mesma altura/peso do R deles.
HASTE_X = (6, 7)
LINHAS_E = {
    2: range(6, 12),
    3: range(6, 12),
    4: HASTE_X,
    5: range(6, 11),
    6: range(6, 11),
    7: HASTE_X,
    8: range(6, 12),
    9: range(6, 12),
}


def carregar(caminho):
    im = Image.open(caminho)
    quadros, duracoes = [], []
    for i in range(getattr(im, "n_frames", 1)):
        im.seek(i)
        quadros.append(im.convert("RGBA"))
        duracoes.append(int(im.info.get("duration", 100)))
    return quadros, duracoes, im.getpalette(), im.info.get("transparency", 0)


def luminancia(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def mascara_r(quadros):
    """Pixel que e escuro em todos os quadros, dentro da caixa da letra."""
    x0, y0, x1, y1 = CAIXA
    pix = [q.load() for q in quadros]
    return {
        (x, y)
        for y in range(y0, y1)
        for x in range(x0, x1)
        if all(p[x, y][3] and luminancia(p[x, y]) < 110 for p in pix)
    }


def mascara_e():
    return {(x, y) for y, xs in LINHAS_E.items() for x in xs}


def mais_proximo(px, alvo, fonte):
    """Cor do pixel de `fonte` mais perto de `alvo` (distancia euclidiana)."""
    ax, ay = alvo
    x, y = min(fonte, key=lambda p: (p[0] - ax) ** 2 + (p[1] - ay) ** 2)
    return px[x, y]


def ouro_da_linha(px, largura, x, y, letra):
    """Interpola o ouro dos dois lados da letra na mesma linha."""
    esq = next((i for i in range(x - 1, -1, -1) if (i, y) not in letra and px[i, y][3]), None)
    dir_ = next((i for i in range(x + 1, largura) if (i, y) not in letra and px[i, y][3]), None)
    if esq is None and dir_ is None:
        return None
    if esq is None:
        return px[dir_, y]
    if dir_ is None:
        return px[esq, y]
    a, b = px[esq, y], px[dir_, y]
    t = (x - esq) / (dir_ - esq)
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(4))


def encaixar(cor, paleta):
    return min(paleta, key=lambda c: sum((c[i] - cor[i]) ** 2 for i in range(3)))


def repintar(quadros):
    r_mask, e_mask = mascara_r(quadros), mascara_e()
    if not r_mask:
        raise SystemExit("nao achei a letra no APNG de origem")
    tirar, por = r_mask - e_mask, e_mask - r_mask
    saida = []
    for quadro in quadros:
        largura, altura = quadro.size
        px = quadro.load()
        # paleta do ouro DESTE quadro (tudo que nao e letra nem transparente)
        paleta = {
            px[x, y]
            for y in range(altura)
            for x in range(largura)
            if px[x, y][3] and (x, y) not in r_mask
        }
        novo = quadro.copy()
        np = novo.load()
        for alvo in tirar:
            cor = ouro_da_linha(px, largura, alvo[0], alvo[1], r_mask)
            if cor is not None:
                np[alvo] = encaixar(cor, paleta)
        for alvo in por:
            np[alvo] = mais_proximo(px, alvo, r_mask)
        saida.append(novo)
    return saida


def para_paleta(quadro, paleta, transparente):
    """Volta para modo P com a paleta EXATA do original (indice 0 = vazio).

    Nao se repinta com cor nova (o `encaixar` garante isso), entao o mapeamento
    e direto — e o arquivo sai no mesmo formato do original, ~3x menor que RGBA.
    """
    cores = {tuple(paleta[i * 3:i * 3 + 3]): i for i in range(len(paleta) // 3)}
    saida = Image.new("P", quadro.size, transparente)
    saida.putpalette(paleta)
    px, sp = quadro.load(), saida.load()
    for y in range(quadro.height):
        for x in range(quadro.width):
            c = px[x, y]
            sp[x, y] = transparente if c[3] == 0 else cores[c[:3]]
    return saida


def preview(quadros, novos, caminho, zoom=10):
    largura, altura = quadros[0].size
    folha = Image.new("RGBA", (largura * zoom * len(quadros), altura * zoom * 2), (40, 40, 40, 255))
    for linha, seq in enumerate((quadros, novos)):
        for i, q in enumerate(seq):
            folha.alpha_composite(
                q.resize((largura * zoom, altura * zoom), Image.NEAREST),
                (i * largura * zoom, linha * altura * zoom),
            )
    folha.save(caminho)
    print("  preview:", caminho)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--preview", metavar="PNG", help="grava uma folha ampliada (antes/depois)")
    ap.add_argument("--destino", default=DESTINO)
    args = ap.parse_args()

    quadros, duracoes, paleta, transparente = carregar(ORIGEM)
    novos = repintar(quadros)
    if args.preview:
        preview(quadros, novos, args.preview)

    indexados = [para_paleta(q, paleta, transparente) for q in novos]
    indexados[0].save(
        args.destino,
        save_all=True,
        append_images=indexados[1:],
        duration=duracoes,
        loop=0,
        disposal=0,
        blend=0,
        transparency=transparente,
    )
    print(f"  {os.path.relpath(args.destino, REPO)}  ({len(novos)} quadros)")


if __name__ == "__main__":
    main()

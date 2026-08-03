"""Gera os arcos de vida/mana do HUD nas proporcoes do cliente oficial.

As medidas sairam do `HitpointsManaArcHud.qml` / `ArcProgressBar.qml` do cliente
oficial (via tools/qv4dump.py) e da medicao pixel a pixel de um screenshot dele
(`%LOCALAPPDATA%\\Tibia\\packages\\Tibia\\screenshots`), com a janela do mapa em
960x704 (15x11 campos, zoom 2x):

    centro do circulo  = centro do personagem   (os dois arcos sao o MESMO circulo)
    raio externo       = 171.8 px  -> 85.9 em escala 1x
    raio interno       = 151.5 px  -> 75.8 em escala 1x
    espessura da faixa =  20.3 px  ->  10.2  == opcao playerHudArcWidth = 10
    abertura           = +-45 graus a partir da horizontal
    altura do arco     = 2*Rout*sen45 = 121.6 (1x) = 0.345 da altura do mapa
                         == opcao playerHudArcHeight = 0.35

Como tudo escala junto, a arte e gerada com o raio em unidades da propria altura
do arco; o modulo Lua so precisa esticar a imagem para 35% da altura do mapa.

    python tools/healthcircle/make_arcs.py
"""

import math
import os

from PIL import Image, ImageDraw

# ---------------------------------------------------------------- proporcoes
R_OUT = 344.0                     # 86 * 4 (arte em 4x para o downscale ficar liso)
R_IN = R_OUT * (75.8 / 85.9)      # razao medida no oficial
HALF_SPAN = 45.0                  # graus para cada lado da horizontal
BORDER = 4.0                      # 1 px depois do downscale de 4x
SS = 4                            # supersampling do rasterizador

# A parte vazia do arco tem a MESMA moldura preta opaca da cheia; so o miolo e
# fraco (no oficial ele escurece o chao em ~30%, com o widget a 75% de alfa isso
# da 0.30/0.75 = 40% aqui dentro da arte).
EMPTY_FILL = (0, 0, 0, 102)

COS45 = math.cos(math.radians(HALF_SPAN))
SIN45 = math.sin(math.radians(HALF_SPAN))

# a caixa da arte e exatamente a do arco: do ponto mais externo ate as pontas
W = int(round(R_OUT - R_IN * COS45))
H = int(round(2 * R_OUT * SIN45))

DEST = os.path.join("client", "data", "images", "game", "healthcircle")


def _draw(r_in, r_out, fill):
    """Desenha o arco virado para a esquerda (bojo em -x) numa imagem WxH."""
    s = SS
    img = Image.new("RGBA", (W * s, H * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # centro do circulo, em coordenadas da imagem: o ponto mais externo do arco
    # encosta na borda esquerda, entao o centro fica R_OUT a direita dela.
    cx, cy = R_OUT * s, (H / 2) * s

    def box(r):
        return [cx - r * s, cy - r * s, cx + r * s, cy + r * s]

    a0, a1 = 180 - HALF_SPAN, 180 + HALF_SPAN

    # miolo: um arco grosso, largura = faixa. No PIL a `width` do arco cresce
    # para DENTRO da caixa, entao a caixa e sempre o raio externo do traco.
    d.arc(box(r_out), a0, a1, fill=fill, width=int(round((r_out - r_in) * s)))

    # contorno preto de 1 px por dentro da faixa: bordas externa/interna e pontas
    b = max(1, int(round(BORDER * s)))
    d.arc(box(r_out), a0, a1, fill=(0, 0, 0, 255), width=b)
    d.arc(box(r_in + b / s), a0, a1, fill=(0, 0, 0, 255), width=b)
    for ang in (a0, a1):
        rad = math.radians(ang)
        p0 = (cx + r_in * s * math.cos(rad), cy + r_in * s * math.sin(rad))
        p1 = (cx + r_out * s * math.cos(rad), cy + r_out * s * math.sin(rad))
        d.line([p0, p1], fill=(0, 0, 0, 255), width=b)

    return img.resize((W, H), Image.LANCZOS)


def save(name, img):
    path = os.path.join(DEST, name + ".png")
    img.save(path)
    print("%-24s %dx%d" % (name + ".png", img.width, img.height))


def build(prefix, r_in, r_out):
    """`_full` e branco (o client tinge com image-color), `_empty` e preto."""
    full = _draw(r_in, r_out, (255, 255, 255, 255))
    empty = _draw(r_in, r_out, EMPTY_FILL)

    save(prefix + "left_full", full)
    save(prefix + "left_empty", empty)
    save(prefix + "right_full", full.transpose(Image.FLIP_LEFT_RIGHT))
    save(prefix + "right_empty", empty.transpose(Image.FLIP_LEFT_RIGHT))
    if not prefix:
        # exp/skill: o mesmo arco deitado (nao existe no oficial, mas segue o estilo)
        save("top_full", full.transpose(Image.ROTATE_270))
        save("top_empty", empty.transpose(Image.ROTATE_270))
        save("bottom_full", full.transpose(Image.ROTATE_90))
        save("bottom_empty", empty.transpose(Image.ROTATE_90))


def main():
    if not os.path.isdir(DEST):
        raise SystemExit("nao achei %s (rode da raiz do repo)" % DEST)

    band = R_OUT - R_IN
    build("", R_IN, R_OUT)

    # com mana shield ligado o oficial divide a MESMA faixa em duas barras
    # concentricas (progressBarsToDivide): mana por dentro, shield por fora.
    save("right_tiny_full", _draw(R_IN, R_IN + band * 0.45,
                                  (255, 255, 255, 255)).transpose(Image.FLIP_LEFT_RIGHT))
    save("right_tiny_empty", _draw(R_IN, R_IN + band * 0.45,
                                   EMPTY_FILL).transpose(Image.FLIP_LEFT_RIGHT))
    save("right_extra_full", _draw(R_OUT - band * 0.45, R_OUT,
                                   (255, 255, 255, 255)).transpose(Image.FLIP_LEFT_RIGHT))
    save("right_extra_empty", _draw(R_OUT - band * 0.45, R_OUT,
                                    EMPTY_FILL).transpose(Image.FLIP_LEFT_RIGHT))

    print("\ncaixa da arte: %dx%d  (largura/altura = %.4f)" % (W, H, W / H))
    print("raio externo = %.4f da altura da caixa" % (R_OUT / H))


if __name__ == "__main__":
    main()

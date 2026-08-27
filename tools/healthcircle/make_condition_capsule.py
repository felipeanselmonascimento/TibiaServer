#!/usr/bin/env python3
"""Gera o fundo da capsula de icones de condicao do HUD (a "pill" vertical que
fica ao lado do arco de vida, como no cliente oficial).

A capsula e' um rounded-rect de largura fixa 24 px com raio 12 (caps
semicirculares). O game_healthcircle estica so o miolo via image-border: 12,
entao a imagem so precisa de 24x26 (12 de cada cap + 2 px de miolo).

Cores aproximadas do screenshot do oficial (cinza translucido que sobre areia
fica oliva): miolo rgba(50,50,42,150) com contorno de 1 px rgba(25,25,20,200).

Desenha em 8x e reduz com LANCZOS para o contorno sair liso.

Saida: client/data/images/arcs/hud-conditions-capsule.png
"""

from pathlib import Path

from PIL import Image, ImageDraw

SCALE = 8
WIDTH, HEIGHT = 24, 26
RADIUS = 12
FILL = (50, 50, 42, 150)
OUTLINE = (25, 25, 20, 200)
OUT = Path(__file__).resolve().parents[2] / "client" / "data" / "images" / "arcs" / "hud-conditions-capsule.png"


def main() -> None:
    big = Image.new("RGBA", (WIDTH * SCALE, HEIGHT * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(big)
    draw.rounded_rectangle(
        [0, 0, WIDTH * SCALE - 1, HEIGHT * SCALE - 1],
        radius=RADIUS * SCALE,
        fill=FILL,
        outline=OUTLINE,
        width=SCALE,
    )
    small = big.resize((WIDTH, HEIGHT), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    small.save(OUT)
    print(f"ok: {OUT} ({WIDTH}x{HEIGHT})")


if __name__ == "__main__":
    main()

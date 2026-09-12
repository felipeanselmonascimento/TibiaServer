"""Tira os ICONES dos modos de combate do client (.exe) e grava mascaras alpha para o webclient.

A arte oficial (`client/data/images/game/combatmodes/*.png`) e' um BOTAO: 20x40, dois
estados de 20x20 empilhados (0 = solto, 20 = marcado), cada um com o fundo de pedra e
uma moldura de 1 px desenhados junto. O webclient quer so' o DESENHO — o Felipe pediu
"sem o background, so' o desenho mesmo" — e quer que ele siga a cor do botao (dourado
quando ligado, apagado quando desligado).

Por isso a saida e' uma MASCARA: branco no desenho, transparente no resto, usada em
`mask-image` no CSS (a cor vem do `currentColor`). O recorte sai do estado SOLTO, que e'
o desenho em branco — o marcado e' vermelho/verde e a luminancia dele nao serve de limiar.

    python tools/webclient/extract_combat_icons.py

Saida: webclient/public/ui/combat/{stand,chase,safe}.png (60x60 = 20x20 em 3x NEAREST,
para ficar nitido em tela de celular com DPR 2 ou 3).
"""
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
ORIGEM = RAIZ / "client/data/images/game/combatmodes"
DESTINO = RAIZ / "webclient/public/ui/combat"
# arquivo oficial -> nome no webclient
ICONES = {"standmode": "stand", "chasemode": "chase", "safefight": "safe"}
ESCALA = 3
# o desenho e' o que passa de ~110 de luminancia; o fundo de pedra fica em 36..110
LIM_BAIXO, LIM_ALTO = 110.0, 185.0


def mascara(png: Path) -> Image.Image:
    folha = Image.open(png).convert("RGB")
    if folha.size != (20, 40):
        raise SystemExit(f"{png.name}: esperava 20x40 (dois estados), veio {folha.size}")
    a = np.asarray(folha.crop((0, 0, 20, 20))).astype(float)
    lum = 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]
    # a moldura de 1 px do botao tem pixel claro o bastante para vazar no limiar
    lum[0, :] = lum[-1, :] = lum[:, 0] = lum[:, -1] = 0
    alpha = np.clip((lum - LIM_BAIXO) / (LIM_ALTO - LIM_BAIXO), 0, 1)
    if int((alpha > 0.5).sum()) < 12:
        raise SystemExit(f"{png.name}: a mascara saiu vazia — conferir o limiar")
    m = np.zeros((20, 20, 4), dtype=np.uint8)
    m[..., 0:3] = 255
    m[..., 3] = (alpha * 255).astype(np.uint8)
    img = Image.fromarray(m, "RGBA")
    return img.resize((20 * ESCALA, 20 * ESCALA), Image.NEAREST)


def main() -> None:
    DESTINO.mkdir(parents=True, exist_ok=True)
    for oficial, nome in ICONES.items():
        img = mascara(ORIGEM / f"{oficial}.png")
        saida = DESTINO / f"{nome}.png"
        img.save(saida)
        opacos = int((np.asarray(img)[..., 3] > 127).sum() / ESCALA**2)
        print(f"{oficial}.png -> {saida.relative_to(RAIZ)}  {img.size[0]}x{img.size[1]}  {opacos} px de desenho")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Exporta a arte dos outfits CUSTOM para o renderizador de outfit do site.

O MyAAC pede a figura do personagem a um renderizador externo
(outfit-images.ots.me), que so conhece os looktypes oficiais — todo jogador com
outfit do Elysera (2501+) ficava com imagem quebrada na ficha e na lista de
quem esta online. O `outfit.php` do site desenha esses aqui localmente; este
script prepara o que ele precisa.

Para cada looktype sai um par de tiras com as tres camadas de addon lado a lado
(quadro parado virado para o sul); o lado do quadro e a largura / 3, porque a
arte vinda do wiki e 128 e a vinda do .exe deles e 64 — nada e reamostrado aqui,
senao a mascara de cor perde os marcadores exatos e o tingimento sai em manchas:

    server/docker/quickstart/myaac/outfits/<looktype>_base.png   arte
    server/docker/quickstart/myaac/outfits/<looktype>_mask.png   mascara de cor

A mascara e o que permite tingir com as cores do jogador (amarelo=cabeca,
vermelho=corpo, verde=pernas, azul=pes) — o mesmo que o client faz no shader.
Tira unica em vez de um arquivo por addon: sao 158 looktypes, e 6 arquivos cada
viraria mil arquivos no repo por nada.

    python tools/site/make_outfit_art.py
"""

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "outfits"))

from add_outfit import OUTFITS  # noqa: E402

SRC = ROOT / "tools" / "outfits" / "source"
OUT = ROOT / "server" / "docker" / "quickstart" / "myaac" / "outfits"
FRAME = "fidle0"      # parado, virado para o sul
DIR_SOUTH = 3


def strip(slug: str, kind: str):
    """As 3 camadas de addon lado a lado (a0 corpo, a1 addon 1, a2 addon 2)."""
    layers = []
    for addon in (0, 1, 2):
        png = SRC / slug / kind / f"{slug}_z0_a{addon}_d{DIR_SOUTH}_{FRAME}.png"
        layers.append(Image.open(png).convert("RGBA") if png.exists() else None)
    real = [im for im in layers if im is not None]
    if not real:
        return None
    side = real[0].width
    if any(im.size != (side, side) for im in real):
        raise SystemExit(f"{slug}/{kind}: camadas de tamanhos diferentes")
    out = Image.new("RGBA", (side * 3, side), (0, 0, 0, 0))
    for addon, im in enumerate(layers):
        if im is not None:
            out.paste(im, (addon * side, 0))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    done, skipped = 0, []
    for outfit in OUTFITS:
        art = outfit.get("art", {})
        for sex in ("male", "female"):
            looktype = outfit[sex]
            slug = art.get(sex, outfit["name"])
            if not (SRC / slug).is_dir():
                skipped.append(f"{looktype} ({slug})")
                continue
            base = strip(slug, "base")
            mask = strip(slug, "template")
            if base is None or mask is None:
                skipped.append(f"{looktype} ({slug})")
                continue
            base.save(OUT / f"{looktype}_base.png", optimize=True)
            mask.save(OUT / f"{looktype}_mask.png", optimize=True)
            done += 1

    total = sum(f.stat().st_size for f in OUT.glob("*.png")) // 1024
    print(f"{done} looktypes em {OUT} ({total} KB)")
    if skipped:
        print(f"{len(skipped)} sem arte em tools/outfits/source: {', '.join(skipped)}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Gera os previews de outfit do launcher a partir de tools/outfits/source/.

O launcher mostra o personagem selecionado ao lado da lista; para os outfits
customizados (que não existem no renderizador público ots.me) ele colore a
arte localmente via canvas. Este script empacota, por outfit, a animação
IDLE virada para o sul (d3, z0) em strips de 8 quadros de 128x128:

    launcher/ui/outfits/<slug>_a{0,1,2}.png    — camadas base (corpo, addon 1, addon 2)
    launcher/ui/outfits/<slug>_a{0,1,2}_m.png  — máscaras de cor correspondentes
    launcher/ui/outfits/index.json             — looktype -> slug/frames/size

Rodar depois de instalar um outfit novo (add_outfit.py) e recompilar o launcher.
"""
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent
OUT = ROOT.parent.parent / "launcher" / "ui" / "outfits"

# slug -> looktypes (macho/fêmea usam a mesma arte)
OUTFITS = {
    "draconic": [2608, 2609],
    "abyssal_archmage": [2516, 2524],
    "special_hunter_energy": [2628, 2629],
}

FRAMES = [f"idle{i}" for i in range(8)]  # parado, virado para o sul
SIZE = 128


def strip(slug: str, layer: str, addon: int) -> Image.Image:
    src = ROOT / "source" / slug / layer
    out = Image.new("RGBA", (SIZE * len(FRAMES), SIZE), (0, 0, 0, 0))
    for i, frame in enumerate(FRAMES):
        png = src / f"{slug}_z0_a{addon}_d3_f{frame}.png"
        im = Image.open(png).convert("RGBA")
        if im.size != (SIZE, SIZE):
            raise SystemExit(f"{png}: esperado {SIZE}x{SIZE}, veio {im.size}")
        out.paste(im, (i * SIZE, 0))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    index = {}
    for slug, looktypes in OUTFITS.items():
        for addon in (0, 1, 2):
            strip(slug, "base", addon).save(OUT / f"{slug}_a{addon}.png", optimize=True)
            strip(slug, "template", addon).save(OUT / f"{slug}_a{addon}_m.png", optimize=True)
        for lt in looktypes:
            index[str(lt)] = {"slug": slug, "frames": len(FRAMES), "size": SIZE}
        print(f"{slug}: ok ({', '.join(map(str, looktypes))})")

    (OUT / "index.json").write_text(json.dumps(index, indent=2), encoding="utf-8")
    total = sum(f.stat().st_size for f in OUT.glob("*.png")) // 1024
    print(f"index.json com {len(index)} looktypes — {total} KB de strips em {OUT}")


if __name__ == "__main__":
    sys.exit(main())

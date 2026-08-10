"""Monta os cursores animados do client a partir das pastas de quadros do RubinOT.

O cursors.otml deles declara `frames: N` e guarda a arte em `data/cursors/<nome>/0.png..`,
convencao que o nosso engine nao conhece. O que o nosso engine JA sabe fazer e' cursor
animado a partir de um **APNG** de arquivo unico: `Image::load` le os quadros
(image.cpp, load_apng) e o `WIN32Window::internalLoadMouseCursor` monta um HCURSOR por
quadro, com o `updateCursor()` trocando no tempo de cada um.

Entao a ponte e' so' empacotar as pastas em APNG por cima do `<nome>.png` de um quadro
so' que veio junto -- sem tocar em C++ nem no .otml. As pastas de quadros continuam no
repo como fonte, entao rodar de novo e' idempotente.

    python tools/cursors/make_animated_cursors.py

"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

CURSOR_DIR = Path(__file__).resolve().parents[2] / "client" / "data" / "cursors"

# ms por quadro. O cursors.otml deles so' diz quantos quadros sao; 100 ms e' a cadencia
# do cursor animado do cliente oficial (10 fps) e bate com o olhar do look/attack.
FRAME_DELAY_MS = 100


def frame_files(folder: Path) -> list[Path]:
    frames = []
    i = 0
    while True:
        frame = folder / f"{i}.png"
        if not frame.is_file():
            break
        frames.append(frame)
        i += 1
    return frames


def build(folder: Path) -> str:
    files = frame_files(folder)
    if len(files) < 2:
        return f"{folder.name}: menos de 2 quadros, pulado"

    images = [Image.open(f).convert("RGBA") for f in files]
    out = folder.with_suffix(".png")

    images[0].save(
        out,
        format="PNG",
        save_all=True,
        append_images=images[1:],
        duration=FRAME_DELAY_MS,
        loop=0,
        disposal=1,  # cada quadro comeca do zero: cursor tem alfa e nao pode acumular
    )
    return f"{folder.name}: {len(images)} quadros -> {out.name}"


def main() -> int:
    if not CURSOR_DIR.is_dir():
        print(f"pasta de cursores nao encontrada: {CURSOR_DIR}", file=sys.stderr)
        return 1

    folders = sorted(p for p in CURSOR_DIR.iterdir() if p.is_dir())
    if not folders:
        print("nenhuma pasta de quadros em data/cursors/", file=sys.stderr)
        return 1

    for folder in folders:
        print(build(folder))

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

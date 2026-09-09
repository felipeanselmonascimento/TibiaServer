#!/usr/bin/env python3
"""Atlas recortado das AURAS para o client web (usado por build_assets.py).

## Por que existe

Aura e' uma aparencia de criatura com MUITOS quadros e sprite grande: a Frost Shards
(3007) tem 116 quadros x 4 direcoes de 128x128, a Arcane Bloom (3008) tem 196 x 4. Numa
folha CIP de 384x384 cabem 9 sprites de 128, entao essas duas moram em 50 e 78 folhas —
e a animacao passa por TODAS em segundos. No browser isso e' 30 MB e 51 MB de bitmap
decodificado vivos ao mesmo tempo (o desktop le do disco, o browser nao).

Era por isso que o webclient capava a animacao em 12 folhas (27 dos 116/196 quadros): a
aura girava um pedaco do ciclo e voltava.

A arte, porem, e' RAREFEITA — o maior quadro da Frost Shards ocupa 52x57 de um canvas de
128x128, e 155 dos 784 quadros da Arcane Bloom sao vazios. Recortando cada quadro na
propria caixa e empacotando tudo num PNG so':

    3007  30,7 MB em 50 folhas  ->  1,4 MB de pixel util
    3008  51,9 MB em 78 folhas  ->  1,9 MB de pixel util

ou seja a animacao INTEIRA cabe em menos memoria do que o pedaco que se mostrava antes,
e num pedido de rede so'.

## Formato

Entra em `index.json` como `auras[<id da aparencia>]`:

    {"file": "aura-3007-<sha8>.png", "cell": [128, 128],
     "frames": [[ax, ay, w, h, ox, oy], ...]}

`frames` e' PARALELO a `groups[0].spriteIds` da aparencia (mesma ordem, mesmo indice —
o quadro de (fase, direcao) e' `fase * patternWidth + direcao`). `ax,ay,w,h` e' o
retangulo dentro do atlas e `ox,oy` a posicao do recorte dentro da celula original, que
e' o que recoloca a arte no lugar certo. Quadro vazio vem com w=h=0.
"""
from __future__ import annotations

import hashlib
from pathlib import Path

# Faixa de aparencia reservada as auras (tools/auras/add_aura.py: LOOK_BASE + id).
AURA_FIRST, AURA_LAST = 3001, 3099
# Largura do atlas. 1024 e' seguro no limite de textura de qualquer GPU de celular.
ATLAS_WIDTH = 1024


def _sprite_ref(sheets: list, sprite_sizes: dict, sprite_id: int):
    """sprite id -> (arquivo png, x, y, w, h) — mesma conta do SheetIndex do webclient."""
    lo, hi = 0, len(sheets) - 1
    while lo <= hi:
        mid = (lo + hi) // 2
        s = sheets[mid]
        if sprite_id < s[0]:
            hi = mid - 1
        elif sprite_id > s[1]:
            lo = mid + 1
        else:
            w, h = sprite_sizes.get(s[2], (32, 32))
            off = sprite_id - s[0]
            cols = 384 // w
            return s[3], (off % cols) * w, (off // cols) * h, w, h
    return None


def build(index: dict, sheets: list, sprite_sizes: dict, out: Path, log=print) -> dict:
    """Gera um atlas por aura em <out>/sheets/ e devolve o dicionario para o index.json."""
    import numpy as np
    from PIL import Image

    cache: dict[str, "np.ndarray"] = {}
    atlases: dict[str, dict] = {}
    for app in index.get("outfits", []):
        thing = app[0]
        if not (AURA_FIRST <= thing <= AURA_LAST) or not app[2]:
            continue
        group = app[2][0]
        ids = group[6]
        if not ids:
            continue
        first = _sprite_ref(sheets, sprite_sizes, ids[0])
        if first is None:
            log(f"  aura {thing}: sprite {ids[0]} fora das folhas — pulada")
            continue
        cell_w, cell_h = first[3], first[4]

        # 1) recorta cada quadro na propria caixa
        crops = []
        for sid in ids:
            ref = _sprite_ref(sheets, sprite_sizes, sid)
            if ref is None:
                crops.append(None)
                continue
            png, x, y, w, h = ref
            img = cache.get(png)
            if img is None:
                path = out / "sheets" / png
                if not path.exists():
                    log(f"  aura {thing}: falta {png} (converta as folhas antes) — pulada")
                    crops = None
                    break
                img = np.asarray(Image.open(path).convert("RGBA"))
                cache[png] = img
            cell = img[y:y + h, x:x + w]
            ys, xs = np.nonzero(cell[:, :, 3])
            if len(xs) == 0:
                crops.append(None)
                continue
            x0, x1, y0, y1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
            crops.append((cell[y0:y1, x0:x1].copy(), x0, y0))
        if crops is None:
            continue

        # 2) empacota por prateleiras (altura decrescente: pouca sobra e conta trivial)
        order = sorted((i for i, c in enumerate(crops) if c is not None),
                       key=lambda i: -crops[i][0].shape[0])
        places: dict[int, tuple[int, int]] = {}
        px = py = shelf = 0
        for i in order:
            h, w = crops[i][0].shape[:2]
            if px + w > ATLAS_WIDTH:
                px, py, shelf = 0, py + shelf, 0
            places[i] = (px, py)
            px += w
            shelf = max(shelf, h)
        height = py + shelf
        atlas = np.zeros((max(1, height), ATLAS_WIDTH, 4), dtype=np.uint8)
        frames = []
        for i, c in enumerate(crops):
            if c is None:
                frames.append([0, 0, 0, 0, 0, 0])
                continue
            pix, ox, oy = c
            ax, ay = places[i]
            h, w = pix.shape[:2]
            atlas[ay:ay + h, ax:ax + w] = pix
            frames.append([ax, ay, w, h, ox, oy])

        # 3) grava com hash no nome (cache do browser) e limpa as versoes velhas
        png_bytes = _encode(atlas, Image)
        name = f"aura-{thing}-{hashlib.sha256(png_bytes).hexdigest()[:8]}.png"
        for old in (out / "sheets").glob(f"aura-{thing}-*.png"):
            if old.name != name:
                old.unlink()
        (out / "sheets" / name).write_bytes(png_bytes)
        atlases[str(thing)] = {"file": name, "cell": [cell_w, cell_h], "frames": frames}
        used = sum(f[2] * f[3] for f in frames)
        log(f"  aura {thing}: {len(ids)} quadros {cell_w}x{cell_h} -> {ATLAS_WIDTH}x{height} "
            f"({used * 4 / 1e6:.1f} MB de pixel util, {len(png_bytes) / 1e6:.2f} MB de PNG)")
    return atlases


def _encode(atlas, Image) -> bytes:
    import io

    buf = io.BytesIO()
    Image.fromarray(atlas, "RGBA").save(buf, "PNG", optimize=True)
    return buf.getvalue()

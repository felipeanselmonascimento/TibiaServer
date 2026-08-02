"""
Baixa os 768 sprites de um outfit customizado do RubinOT e grava em
tools/outfits/source/<slug>/{base,template}/ — o formato que o add_outfit.py lê.

    python tools/outfits/fetch_rubinot.py "Abyssal Archmage"
    python tools/outfits/fetch_rubinot.py --list

De onde vem a arte: o cliente do RubinOT é todo cifrado (chave dentro de um exe
protegido com Themida), mas o wiki deles expõe o renderizador oficial em
/api/outfit-proxy, que devolve PNG 128x128 já composto. Os ids dos 81 outfits
customizados estão em rubinot_outfits.json (extraídos do chunk JS do wiki).

Como a máscara de cor é obtida: a API tinge por região (head/body/legs/feet).
Pedindo a mesma pose com a cor neutra e depois com uma cor de sonda em UMA
região, os pixels que mudaram são exatamente os daquela região — é isso que
vira a camada 1 (o template que o client tinge).

Addons: a API entrega COMPOSITES (addons=1 = corpo+addon1 inteiro), mas o client
empilha as camadas (base, depois addon 1, depois addon 2), então o script isola
a peça de cada addon por diferença contra o corpo base. Sem isso, com os dois
addons ligados o composite do addon 2 é desenhado por cima e apaga o addon 1.

Montaria: o Tibia guarda o corpo montado como profundidade z=1 do mesmo outfit
(o Canary só libera montar se o appearance tiver pattern_depth > 1). Pedir um id
de montaria inexistente à API devolve o corpo na pose montada sem montaria
nenhuma — ver MOUNT_POSE.

Limitações herdadas da fonte:
  - a separação por diferença de pixel é aproximada onde o addon cobre o corpo
    base com arte quase igual;
  - região sem pixels na máscara = aquele outfit não tinge ali (normal).
"""

import argparse
import io
import json
import os
import sys
import time
import urllib.request

from PIL import Image, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
LIST = os.path.join(HERE, "rubinot_outfits.json")
SOURCE = os.path.join(HERE, "source")

API = "https://wiki.rubinot.com/api/outfit-proxy"
REFERER = "https://wiki.rubinot.com/en/outfits"
DELAY = 0.35

DIRECTIONS = [1, 2, 3, 4]          # Norte, Leste, Sul, Oeste (a ordem do Tibia)
ADDONS = [0, 1, 2]
REGIONS = ["head", "body", "legs", "feet"]
MASK_COLOR = {"head": (255, 255, 0), "body": (255, 0, 0),
              "legs": (0, 255, 0), "feet": (0, 0, 255)}
NEUTRAL = 0        # cor 0 = branco: multiplicação neutra, revela a arte base
PROBE = 50         # cor de sonda para isolar cada região
MASK_THRESHOLD = 12   # o render deles é determinístico e o PNG é sem perda, então
                      # dava para usar 0; medido, 0 acrescenta só ~1% de pixels, todos
                      # quase pretos (contorno), onde tingir não muda nada visível

# Um id de montaria INEXISTENTE faz o renderizador deles desenhar o corpo na pose
# montada sem montaria nenhuma — que é exatamente o sprite z=1 que o Tibia quer.
# Conferido contra o Citizen (type 128, que tem z=1 oficial): a imagem da API cai
# em bbox (26,15,57,44), a mesma do sprite oficial, deslocamento (0,0). E 99% dos
# pixels dela aparecem iguais no composite com uma montaria de verdade.
#
# NÃO usar mount=1: ele devolve a mesma pose, mas com uma BARRA DE VIDA da
# interface deles ("HP" em texto branco + barra laranja) desenhada no primeiro
# quadro da folha de caminhada para o norte — que vira um "HP" flutuando sobre a
# cabeça do personagem dentro do jogo. É determinístico (3 pedidos idênticos
# devolveram a mesma imagem suja) e só acontece com o id 1; 2, 3, 7, 1651 e 9999
# vêm limpos.
MOUNT_POSE = 1651
DEPTHS = [0, 1]       # 0 = a pé, 1 = montado

_cache = {}


def api(type_id, **params):
    query = "&".join(f"{k}={v}" for k, v in sorted(params.items()))
    key = (type_id, query)
    if key in _cache:
        return _cache[key]
    req = urllib.request.Request(
        f"{API}?type={type_id}&{query}",
        headers={"User-Agent": "Mozilla/5.0 Chrome/120", "Referer": REFERER},
    )
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                image = Image.open(io.BytesIO(resp.read())).convert("RGBA")
            break
        except Exception:
            if attempt == 2:
                raise
            time.sleep(1.5)
    time.sleep(DELAY)
    _cache[key] = image
    return image


def poses(type_id, direction, addons, colors, walking, mounted=False):
    """Os 8 quadros 128x128 de uma pose.

    walk=0 devolve a animação PARADA (o corpo não se mexe, mas os efeitos do
    outfit — fogo, fumaça, brilho — sim). É o que alimenta o frame group IDLE:
    com uma fase só, quem está parado fica com o efeito congelado.

    mounted usa mount=MOUNT_POSE — ver a constante.
    """
    kw = dict(addons=addons, direction=direction, size=0, **colors)
    if mounted:
        kw["mount"] = MOUNT_POSE
    sheet = api(type_id, animated=1, walk=1 if walking else 0, **kw)
    n = sheet.width // sheet.height
    return [sheet.crop((i * sheet.height, 0, (i + 1) * sheet.height, sheet.height))
            for i in range(n)]


def isolate_addon(composite, plain, threshold=12):
    """Deixa no quadro só o que o addon acrescentou ao corpo base.

    A API entrega COMPOSITES (addons=1 é corpo+addon1 inteiro), mas o client
    desenha as camadas de addon EMPILHADAS sobre a base (creature.cpp: yPattern
    0, depois 1, depois 2). Guardar o composite faz a camada de cima tapar a de
    baixo — com os dois addons ligados, o addon 2 apaga o addon 1.
    """
    out = composite.copy()
    px, ref = out.load(), plain.load()
    kept = 0
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            r2, g2, b2, a2 = ref[x, y]
            if a == 0:
                continue
            if a2 == 0 or abs(r - r2) + abs(g - g2) + abs(b - b2) + abs(a - a2) > threshold:
                kept += 1
            else:
                px[x, y] = (0, 0, 0, 0)
    return out, kept


def apply_alpha(image, reference):
    """Recorta `image` pelo alfa de `reference` (usado na máscara de cor)."""
    out = image.copy()
    px, ref = out.load(), reference.load()
    for y in range(out.height):
        for x in range(out.width):
            if ref[x, y][3] == 0:
                px[x, y] = (0, 0, 0, 0)
    return out


def build_mask(base, probes, index):
    """Camada 1: pixel que mudou quando a região foi tingida recebe a cor dela."""
    mask = Image.new("RGBA", base.size, (0, 0, 0, 0))
    out = mask.load()
    for region in REGIONS:
        diff = ImageChops.difference(base.convert("RGB"),
                                     probes[region][index].convert("RGB")).load()
        color = MASK_COLOR[region] + (255,)
        for y in range(base.height):
            for x in range(base.width):
                r, g, b = diff[x, y]
                if r + g + b > MASK_THRESHOLD:
                    out[x, y] = color
    return mask


# NÃO recortar o canvas: calibrado contra o Citizen (type 128), que existe dos
# dois lados, o canvas de 128 da API é EXATAMENTE o sprite de 64x64 em 2x —
# mesma escala (1.000x) e mesma âncora (deslocamento 0,0). Recortar uma janela
# menor e deixar o montador esticá-la para 64x64 amplia o outfit e tira ele do
# canto inferior-direito, que é onde o client ancora o personagem no tile.


def main():
    entries = json.load(open(LIST, encoding="utf-8"))

    parser = argparse.ArgumentParser(description="baixa um outfit do RubinOT")
    parser.add_argument("outfit", nargs="?", help="nome do outfit (ver --list)")
    parser.add_argument("--slug", help="nome da pasta em source/ (padrão: derivado do nome)")
    parser.add_argument("--sex", choices=["male", "female"], default="male")
    parser.add_argument("--depth", choices=["0", "1", "both"], default="both",
                        help="baixa só uma profundidade (0 = a pé, 1 = montado)")
    parser.add_argument("--list", action="store_true", help="lista os outfits disponíveis")
    args = parser.parse_args()

    if args.list or not args.outfit:
        for e in entries:
            print(f"  {e['name']:36s} male={e['male']} female={e['female']}")
        return

    wanted = args.outfit.casefold()
    match = [e for e in entries if e["name"].casefold() == wanted]
    if not match:
        match = [e for e in entries if wanted in e["name"].casefold()]
    if len(match) != 1:
        sys.exit(f"'{args.outfit}' casou com {len(match)} outfits: "
                 + ", ".join(e["name"] for e in match[:8]))
    entry = match[0]
    type_id = entry[args.sex]
    slug = args.slug or "".join(c if c.isalnum() else "_" for c in entry["name"].casefold()).strip("_")
    while "__" in slug:
        slug = slug.replace("__", "_")

    print(f"{entry['name']} ({args.sex}) = type {type_id}  ->  source/{slug}/")

    neutral = {r: NEUTRAL for r in REGIONS}
    collected = {}
    union = None

    kept_px = {1: 0, 2: 0}
    depths = DEPTHS if args.depth == "both" else [int(args.depth)]
    for z in depths:
        for direction in DIRECTIONS:
            for walking in (False, True):
                frames, masks = {}, {}
                for addon in ADDONS:
                    frames[addon] = poses(type_id, direction, addon, neutral,
                                          walking, mounted=bool(z))
                    probes = {r: poses(type_id, direction, addon,
                                       {**neutral, r: PROBE}, walking,
                                       mounted=bool(z)) for r in REGIONS}
                    masks[addon] = [build_mask(f, probes, i)
                                    for i, f in enumerate(frames[addon])]
                for addon in ADDONS:
                    for i, base in enumerate(frames[addon]):
                        mask = masks[addon][i]
                        if addon > 0:  # só a peça do addon; a base já é desenhada embaixo
                            base, kept = isolate_addon(base, frames[0][i])
                            kept_px[addon] += kept
                            mask = apply_alpha(mask, base)
                        frame = i if walking else f"idle{i}"
                        collected[(z, addon, direction, frame)] = (base, mask)
                        box = base.getbbox()
                        if box:
                            union = box if union is None else (
                                min(union[0], box[0]), min(union[1], box[1]),
                                max(union[2], box[2]), max(union[3], box[3]))
        print(f"  profundidade {z} ({'montado' if z else 'a pé'}): "
              f"{len(collected)} sprites acumulados")
    print(f"  pixels próprios de cada addon: 1 -> {kept_px[1]}, 2 -> {kept_px[2]}")

    if union is None:
        sys.exit("a API devolveu só quadros vazios — type errado?")
    print(f"  bbox de todos os quadros: {union} (canvas 128 = sprite 64 em 2x, sem recorte)")

    for layer in ("base", "template"):
        os.makedirs(os.path.join(SOURCE, slug, layer), exist_ok=True)
    for (z, addon, direction, frame), (base, mask) in collected.items():
        stem = f"{slug}_z{z}_a{addon}_d{direction}_f{frame}.png"
        base.save(os.path.join(SOURCE, slug, "base", stem))
        mask.save(os.path.join(SOURCE, slug, "template", stem))

    print(f"\nOK: {len(collected)} sprites em source/{slug}/base e /template")
    print(f"Agora acrescente {{'name': '{slug}', ...}} na lista OUTFITS do add_outfit.py e rode-o.")


if __name__ == "__main__":
    main()

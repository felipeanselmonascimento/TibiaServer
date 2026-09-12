#!/usr/bin/env python3
"""
Converte os assets do client 15.25 (client/data/things/1525) para o formato que o
client web nativo (webclient/) consome direto no browser — sem LZMA, sem protobuf:

  webclient/public/webassets/
    index.json            catalogo compacto derivado do appearances.dat
    sheets.json           [[firstId, lastId, spriteType, "arquivo.png"], ...]
    sheets/<hash>.png     cada folha CIP (384x384, BGRA + magenta) virou PNG RGBA

O appearances.dat e' protobuf (server/src/protobuf/appearances.proto); aqui o wire e'
decodificado a mao (varint/length-delimited) para nao depender de protoc/protobuf.

Uso:
  python tools/webclient/build_assets.py            # tudo (folhas so as que faltam)
  python tools/webclient/build_assets.py --index    # so index.json + sheets.json
  python tools/webclient/build_assets.py --force    # reconverte todas as folhas

ARMADILHA (custou uma rodada): o BMP dentro da folha e bottom-up de verdade — o
OTClient faz "vertical flip" depois de descompactar (spriteappearances.cpp ~219) e o
tools/otbm_render.py tambem (FLIP_TOP_BOTTOM). Sem inverter as linhas, o sprite N sai
de outra celula da folha (chao de madeira virava pedra cinza; grama virava parede).
"""
from __future__ import annotations

import argparse
import json
import lzma
import os
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import aura_atlas  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
THINGS = ROOT / "client" / "data" / "things" / "1525"
OUT = ROOT / "webclient" / "public" / "webassets"
MAGIC = bytes([0x70, 0x0A, 0xFA, 0x80, 0x24])
SHEET = 384
# spritetype do catalog -> (largura, altura) do sprite (spriteappearances.cpp)
# spritetype -> (largura, altura). Enum SpriteLayout inteiro do client
# (client/src/client/spriteappearances.h): alem dos quatro classicos existem as
# folhas "estendidas" que as nossas ferramentas geram (auras 96x96, custom 128x128).
# A tabela que VALE em runtime e' a do webclient (src/core/assets/AssetTypes.ts).
SPRITE_SIZES = dict(enumerate(
    [(32, 32), (32, 64), (64, 32), (64, 64)]
    + [(32, h) for h in (96, 128, 192, 384)]
    + [(64, h) for h in (96, 128, 192, 384)]
    + [(w, h) for w in (96, 128, 192, 384) for h in (32, 64, 96, 128, 192, 384)]
))


# ------------------------------------------------------------------ protobuf wire
def _varint(b: bytes, i: int) -> tuple[int, int]:
    v = 0
    s = 0
    while True:
        x = b[i]
        i += 1
        v |= (x & 0x7F) << s
        s += 7
        if not x & 0x80:
            return v, i


def decode_message(b: bytes) -> dict[int, list]:
    """campo -> lista de valores (int para varint, bytes para length-delimited)."""
    out: dict[int, list] = {}
    i = 0
    n = len(b)
    while i < n:
        key, i = _varint(b, i)
        f, wt = key >> 3, key & 7
        if wt == 0:
            v, i = _varint(b, i)
        elif wt == 2:
            ln, i = _varint(b, i)
            v = b[i:i + ln]
            i += ln
        elif wt == 1:
            v = struct.unpack_from("<Q", b, i)[0]
            i += 8
        elif wt == 5:
            v = struct.unpack_from("<I", b, i)[0]
            i += 4
        else:
            raise ValueError(f"wire type {wt} inesperado no campo {f}")
        out.setdefault(f, []).append(v)
    return out


def _uint(m: dict, f: int, default=0):
    v = m.get(f)
    return v[-1] if v else default


def _bool(m: dict, f: int) -> bool:
    v = m.get(f)
    return bool(v[-1]) if v else False


def _sub(m: dict, f: int) -> dict | None:
    v = m.get(f)
    return decode_message(v[-1]) if v else None


def _packed_or_repeated(m: dict, f: int) -> list[int]:
    vals: list[int] = []
    for v in m.get(f, []):
        if isinstance(v, (bytes, bytearray)):  # packed
            i = 0
            while i < len(v):
                x, i = _varint(v, i)
                vals.append(x)
        else:
            vals.append(v)
    return vals


# ------------------------------------------------------------------ appearances
def convert_flags(fl: dict | None) -> dict:
    """Flags que o client web usa para desenhar/empilhar; chaves curtas = JSON menor."""
    o: dict = {}
    if not fl:
        return o
    bank = _sub(fl, 1)
    if bank is not None:
        o["g"] = _uint(bank, 1)  # ground: waypoints (velocidade do chao)
    for key, f in (("c", 2), ("b", 3), ("t", 4), ("ct", 5), ("st", 6), ("us", 7), ("fu", 8),
                   ("mu", 9), ("sp", 12), ("up", 13), ("um", 14), ("bp", 15), ("av", 16),
                   ("tk", 18), ("fl", 19), ("hg", 20), ("ro", 22), ("dh", 24), ("tr", 25),
                   ("ly", 28), ("aa", 29), ("fb", 32), ("il", 33), ("te", 39), ("co", 42),
                   ("so", 46), ("wo", 53), ("ce", 54), ("ex", 55), ("es", 56), ("wk", 57)):
        if _bool(fl, f):
            o[key] = 1
    hook = _sub(fl, 21)
    if hook is not None:
        o["hk"] = _uint(hook, 1)  # 1 = south, 2 = east
    light = _sub(fl, 23)
    if light is not None:
        o["li"] = [_uint(light, 1), _uint(light, 2)]
    shift = _sub(fl, 26)
    if shift is not None:
        o["dx"], o["dy"] = _uint(shift, 1), _uint(shift, 2)
    height = _sub(fl, 27)
    if height is not None:
        o["el"] = _uint(height, 1)
    automap = _sub(fl, 30)
    if automap is not None:
        o["am"] = _uint(automap, 1)
    clothes = _sub(fl, 34)
    if clothes is not None:
        o["cl"] = _uint(clothes, 1)
    market = _sub(fl, 36)
    if market is not None:
        o["mk"] = _uint(market, 1)
    upg = _sub(fl, 48)
    if upg is not None:
        o["uc"] = _uint(upg, 1)
    # npcsaledata (campo 40, repetido): o MAIOR buy_price e' o "NPC Buy Value" da
    # cyclopedia — a fonte de preco do Colourise Loot Value (mesma conta do
    # Item:getDefaultValue do client de PC). So' isso cabe aqui: media de market vem
    # do servidor em runtime (opcode estendido 112).
    melhor_npc = 0
    for ent in fl.get(40, []):
        melhor_npc = max(melhor_npc, _uint(decode_message(ent), 4))
    if melhor_npc:
        o["pv"] = melhor_npc
    if fl.get(10):
        o["wr"] = 1
    if fl.get(11):
        o["wo1"] = 1
    return o


def convert_group(fg: dict) -> list:
    info = _sub(fg, 3) or {}
    anim = _sub(info, 6)
    phases: list = []
    start = 0
    loop_type = 0
    loop_count = 0
    sync = 0
    if anim:
        for ph in anim.get(6, []):
            p = decode_message(ph)
            phases.append([_uint(p, 1), _uint(p, 2)])
        start = _uint(anim, 1)
        lt = _uint(anim, 4)
        loop_type = lt - (1 << 64) if lt >= (1 << 63) else lt  # enum negativo (pingpong=-1)
        loop_count = _uint(anim, 5)
        sync = 1 if _bool(anim, 2) else 0
    return [
        _uint(fg, 1),                      # fixed_frame_group (0 idle, 1 moving, 2 initial)
        _uint(info, 1, 1) or 1,            # pattern width
        _uint(info, 2, 1) or 1,            # pattern height
        _uint(info, 3, 1) or 1,            # pattern depth
        _uint(info, 4, 1) or 1,            # layers
        max(1, len(phases)),               # phases
        _packed_or_repeated(info, 5),      # sprite ids
        phases if phases else 0,           # [[min,max],...]
        start, loop_type, loop_count, sync,
    ]


def convert_appearance(raw: bytes) -> list:
    m = decode_message(raw)
    entry = [
        _uint(m, 1),
        convert_flags(_sub(m, 3)),
        [convert_group(decode_message(g)) for g in m.get(2, [])],
    ]
    name = m.get(4)
    if name:
        entry.append(name[-1].decode("utf-8", "replace"))
    return entry


def build_index(dat: Path) -> dict:
    top = decode_message(dat.read_bytes())
    return {
        "version": "1525",
        "objects": [convert_appearance(x) for x in top.get(1, [])],
        "outfits": [convert_appearance(x) for x in top.get(2, [])],
        "effects": [convert_appearance(x) for x in top.get(3, [])],
        "missiles": [convert_appearance(x) for x in top.get(4, [])],
    }


# ------------------------------------------------------------------ sprite sheets
def decompress_sheet(data: bytes) -> bytes:
    idx = data.find(MAGIC)
    if idx < 0:
        raise ValueError("header CIP nao encontrado")
    i = idx + 5
    while data[i] & 0x80:
        i += 1
    i += 1
    props = data[i]
    dict_size = struct.unpack_from("<I", data, i + 1)[0]
    lc, rem = props % 9, props // 9
    dec = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[
        {"id": lzma.FILTER_LZMA1, "lc": lc, "lp": rem % 5, "pb": rem // 5, "dict_size": dict_size}
    ])
    return dec.decompress(data[i + 13:])


def sheet_to_png(job: tuple[str, str]) -> str | None:
    src, dst = job
    try:
        import numpy as np
        from PIL import Image

        bmp = decompress_sheet(Path(src).read_bytes())
        off = struct.unpack_from("<I", bmp, 10)[0]
        px = np.frombuffer(bmp, dtype=np.uint8, count=SHEET * SHEET * 4, offset=off).reshape(SHEET, SHEET, 4)
        rgba = px[::-1, :, [2, 1, 0, 3]].copy()  # BGRA -> RGBA e BMP bottom-up -> top-down (flip vertical)
        magenta = (rgba[:, :, 0] == 255) & (rgba[:, :, 1] == 0) & (rgba[:, :, 2] == 255)
        rgba[magenta] = 0
        # pixel 100% transparente fica com RGB zero (ha' folhas com branco sob alpha 0;
        # com blend premultiplicado isso vira um quadrado branco)
        rgba[rgba[:, :, 3] == 0] = 0
        Image.fromarray(rgba, "RGBA").save(dst, optimize=False, compress_level=6)
        return None
    except Exception as e:  # noqa: BLE001
        return f"{Path(src).name}: {e}"


def build_races(staticdata: Path) -> list:
    """[raceId, name, lookType, head, body, legs, feet, addons, lookItem, boss] de monsters (1) e bosses (4)."""
    m = decode_message(staticdata.read_bytes())
    out = []
    for field, boss in ((1, 0), (4, 1)):
        for raw in m.get(field, []):
            c = decode_message(raw)
            o = _sub(c, 3) or {}
            colors = _sub(o, 2) or {}
            name = c.get(2)
            out.append([_uint(c, 1), name[-1].decode("utf-8", "replace") if name else "", _uint(o, 1),
                        _uint(colors, 1), _uint(colors, 2), _uint(colors, 3), _uint(colors, 4), _uint(o, 3), _uint(o, 4), boss])
    return out


def build_achievements(staticdata: Path) -> list:
    """[id, name, description, grade] do campo 2 (achievements) do staticdata.dat."""
    m = decode_message(staticdata.read_bytes())
    out = []
    for raw in m.get(2, []):
        a = decode_message(raw)
        name = a.get(2)
        desc = a.get(3)
        out.append([_uint(a, 1), name[-1].decode("utf-8", "replace") if name else "",
                    desc[-1].decode("utf-8", "replace") if desc else "", _uint(a, 4)])
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--things", default=str(THINGS))
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--index", action="store_true", help="so index.json + sheets.json")
    ap.add_argument("--force", action="store_true", help="reconverte folhas ja existentes")
    ap.add_argument("--jobs", type=int, default=max(2, (os.cpu_count() or 4) - 1))
    args = ap.parse_args()

    things = Path(args.things)
    out = Path(args.out)
    (out / "sheets").mkdir(parents=True, exist_ok=True)
    catalog = json.loads((things / "catalog-content.json").read_text("utf-8"))

    dat = next(e["file"] for e in catalog if e["type"] == "appearances")
    print(f"[index] {dat}")
    index = build_index(things / dat)
    (out / "index.json").write_text(json.dumps(index, separators=(",", ":")), "utf-8")
    print(f"[index] objetos={len(index['objects'])} outfits={len(index['outfits'])} "
          f"efeitos={len(index['effects'])} missiles={len(index['missiles'])} "
          f"-> {(out / 'index.json').stat().st_size // 1024} KB")

    static = next((e["file"] for e in catalog if e["type"] == "staticdata"), None)
    if static:
        races = build_races(things / static)
        (out / "races.json").write_text(json.dumps(races, separators=(",", ":"), ensure_ascii=False), "utf-8")
        print(f"[races] {len(races)} racas (monstros+bosses) do {static}")
        achievements = build_achievements(things / static)
        (out / "achievements.json").write_text(json.dumps(achievements, separators=(",", ":"), ensure_ascii=False), "utf-8")
        print(f"[achievements] {len(achievements)} achievements")

    sheets = []
    jobs = []
    for e in catalog:
        if e["type"] != "sprite":
            continue
        png = e["file"].replace(".bmp.lzma", ".png")
        sheets.append([e["firstspriteid"], e["lastspriteid"], e["spritetype"], png])
        dst = out / "sheets" / png
        if args.force or not dst.exists():
            jobs.append((str(things / e["file"]), str(dst)))
    sheets.sort()
    (out / "sheets.json").write_text(json.dumps(sheets, separators=(",", ":")), "utf-8")
    print(f"[sheets] {len(sheets)} folhas no catalogo, {len(jobs)} a converter")

    errors = 0
    if jobs and not args.index:
        with ProcessPoolExecutor(max_workers=args.jobs) as ex:
            for n, err in enumerate(ex.map(sheet_to_png, jobs, chunksize=16), 1):
                if err:
                    errors += 1
                    print("  ERRO", err)
                if n % 500 == 0 or n == len(jobs):
                    print(f"  {n}/{len(jobs)}")
        print(f"[sheets] pronto, erros={errors}")

    # Atlas das auras: le as folhas JA convertidas, entao vem depois. Sem ele o
    # webclient cai no caminho antigo (folha a folha, com teto de 12 folhas).
    print("[auras] atlas recortado")
    index["auras"] = aura_atlas.build(index, sheets, SPRITE_SIZES, out)
    (out / "index.json").write_text(json.dumps(index, separators=(",", ":")), "utf-8")
    print(f"[auras] {len(index['auras'])} auras no index.json "
          f"({(out / 'index.json').stat().st_size // 1024} KB)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

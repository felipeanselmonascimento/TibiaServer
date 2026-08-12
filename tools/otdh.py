#!/usr/bin/env python3
"""Le o cache de mapa do cliente do RubinOT (formato OTDH).

O RubinOT distribui o mundo inteiro pre-populado em
    "C:\\Program Files (x86)\\RubinOT 2.0\\bin\\minimap\\"
com um arquivo por bloco de 64x64, nomeado minimap<versao>_<x>_<y>_<z>.otmm.

A extensao mente: NAO e o .otmm do mehah (que e "OTMM" + blocos zlib de
MinimapTile). E um formato proprio deles, "OTDH" v4, sem compressao — e que
guarda MUITO mais: alem de cor/flags/velocidade do minimapa, guarda a PILHA DE
ITENS de cada tile. Ou seja, da para reconstruir o mapa, nao so a planta baixa.

Layout (deduzido do escritor em rubinot_dx.exe, funcao 0x140825860 — os memcpy
de 0x140825b3d a 0x140825c12 dao os offsets, e o laco de soma-prefixa em
0x140825e77 amarra as contagens a cauda):

    0x00000  "OTDH" ; u32 versao(=4) ; u32 x ; u32 y ; u32 z ; u32 total
    0x00018  u8  flags[4096]        MinimapTileFlags (1 visto, 4 nao-caminhavel, 8 vazio)
    0x01018  u8  cor[4096]          indice na paleta de 216 (Color::from8bit)
    0x02018  u8  velocidade[4096]   ms/10
    0x03018  u32 ground[4096]       cache: L1[0] quando e chao, 0 se nao
    0x07018  u32 top[4096]          cache: L1[-1] quando e item de topo, 0 se nao
    0x0b018  u32 offset[4096]       soma-prefixa de (n1+n2) — indice na cauda
    0x0f018  u16 n1[4096]           tamanho da lista 1 (itens do tile)
    0x11018  u16 n2[4096]           tamanho da lista 2 (quase sempre 0)
    0x13018  u32 cauda[total]       as duas listas de cada tile, em sequencia

    total == soma(n1) + soma(n2); tamanho do arquivo == 0x13018 + total*4.

Os ids sao ids de aparencia (client id). O Canary 3.6.1 nao usa items.otb — ele
resolve `Item::items[id]` direto do appearances.dat — entao client id = server
id e os ids entram num OTBM sem traducao.

RESOLVIDO pela reversao do escritor/leitor (2026-08-12): a entrada da cauda e um
INDICE no vetor de itens do ThingTypeManager deles, o que equivale a um id de
item — nao ha deslocamento nenhum.

    escritor 0x1408252f0..0x140825bed: cada entrada e `objeto->campo_0x5C`
        140825a90  mov rax, [r9]              ; ponteiro do item na pilha do tile
        140825a96  mov eax, [rax + 0x5c]      ; valor que vai para a cauda
    leitor 0x1408263a0..0x140826d20: usa a entrada como indice de tabela
        1408269c5  mov ecx, [rax + rcx*4 + 0x13018]   ; valor da cauda
        1408269d9  mov rax, [rip + 0x3f21030]         ; 0x144747a10 = ThingTypeManager
        1408269e0  mov rcx, [rax + rcx*8]             ; m_thingTypes[item][valor]

O manager tem 4 vetores (item, outfit, effect, missile) e o primeiro id de item e
100 (`mov edx, 0x64` em 0x1407e34a4). O vetor de item deles tem **66.125**
entradas, vindas do `Rubinot.dat` (cabecalho: u32 assinatura, u32 itens, u16
outfits=2768, u16 efeitos=716, u16 missiles=87) — muito mais que os 42.107
objetos do appearances (id maximo 54.266).

Consequencia pratica: entrada <= 54.266 e id de aparencia e entra no OTBM direto;
entrada acima disso (medido em Thais: 61.604..65.912, 787 ids distintos) e ITEM
CUSTOM do cliente deles, que so existe no par DatSpr. Nao da para traduzir por
aritmetica — subtrair 0xF000 cai em outro item, e foi isso que enchia o mapa de
parede errada. Para portar esses tiles e preciso extrair o ThingType + sprites do
`Rubinot.dat`/`Rubinot*.spr` e criar o item do nosso lado.

Uso:
    python tools/otdh.py info <arquivo.otmm>
    python tools/otdh.py regions --dir <pasta>            # o que o acervo cobre
    python tools/otdh.py render --dir <pasta> --z 7 --center 3551 4991 --radius 600
    python tools/otdh.py tiles  --dir <pasta> --z 7 --center 3551 4991 --radius 3
"""

import argparse
import glob
import os
import re
import struct
import sys
from collections import Counter, defaultdict

SIDE = 64
N = SIDE * SIDE

OFF_FLAGS = 0x18
OFF_COLOR = 0x1018
OFF_SPEED = 0x2018
OFF_GROUND = 0x3018
OFF_TOP = 0x7018
OFF_OFFSET = 0xB018
OFF_N1 = 0xF018
OFF_N2 = 0x11018
OFF_TAIL = 0x13018

# Maior id de objeto do appearances 15.25. Entrada acima disso e item custom do
# cliente do RubinOT (existe so no Rubinot.dat) — ver a nota no topo do arquivo.
MAX_APPEARANCE_ID = 54266

# Hipotese REPROVADA de que a entrada vinha deslocada de 0xF000 (mantida so porque
# o otdh_to_otbm.py ainda expoe `--decode-bias`). Nao usar em codigo novo.
ENTRY_BIAS = 0xF000


def decode_entry(entry):
    """Aplica o deslocamento REPROVADO de 0xF000 — nao e o significado da entrada."""
    return entry - ENTRY_BIAS if entry >= ENTRY_BIAS else entry


def is_custom_item(entry):
    """True se a entrada e item que so existe no par DatSpr do RubinOT."""
    return entry > MAX_APPEARANCE_ID


# MinimapTileFlags
FLAG_WAS_SEEN = 1
FLAG_NOT_PATHABLE = 2
FLAG_NOT_WALKABLE = 4
FLAG_EMPTY = 8

NAME_RE = re.compile(r"minimap(\d+)_(\d+)_(\d+)_(\d+)\.otmm$", re.I)


def from8bit(c):
    """Color::from8bit do framework/util/color.h — paleta de 216 cores."""
    if c >= 216 or c <= 0:
        return None
    return (c // 36 % 6 * 51, c // 6 % 6 * 51, c % 6 * 51)


class Block:
    """Um bloco de 64x64 tiles. Indices locais sao i = ty*64 + tx."""

    __slots__ = ("x", "y", "z", "total", "flags", "color", "speed",
                 "ground", "top", "offset", "n1", "n2", "tail", "path")

    def __init__(self, data, path=""):
        magic, ver, x, y, z, total = struct.unpack_from("<4sIIIII", data, 0)
        if magic != b"OTDH":
            raise ValueError(f"assinatura {magic!r} nao e OTDH")
        if ver != 4:
            raise ValueError(f"versao OTDH {ver} nao suportada")
        want = OFF_TAIL + total * 4
        if len(data) < want:
            raise ValueError(f"truncado: {len(data)} B, esperava {want}")

        self.path = path
        self.x, self.y, self.z, self.total = x, y, z, total
        self.flags = data[OFF_FLAGS:OFF_FLAGS + N]
        self.color = data[OFF_COLOR:OFF_COLOR + N]
        self.speed = data[OFF_SPEED:OFF_SPEED + N]
        self.ground = struct.unpack_from(f"<{N}I", data, OFF_GROUND)
        self.top = struct.unpack_from(f"<{N}I", data, OFF_TOP)
        self.offset = struct.unpack_from(f"<{N}I", data, OFF_OFFSET)
        self.n1 = struct.unpack_from(f"<{N}H", data, OFF_N1)
        self.n2 = struct.unpack_from(f"<{N}H", data, OFF_N2)
        self.tail = struct.unpack_from(f"<{total}I", data, OFF_TAIL)

    def items(self, i):
        """Pilha CRUA do tile local i, de baixo para cima (com o deslocamento)."""
        o, c = self.offset[i], self.n1[i]
        return self.tail[o:o + c]

    def item_ids(self, i):
        """Pilha do tile ja com os ids decodificados, sem o id 0.

        E esta que se usa para reconstruir o mapa: `items()` devolve entrada com
        0xF000 somado, e usar aquilo como id joga as paredes fora.
        """
        return [decode_entry(v) for v in self.items(i) if v]

    def extra(self, i):
        """Lista 2 do tile: e onde ficam as PORTAS (e afins).

        Identificada em 2026-08-12: no miolo de Thais sao 740 tiles com 787 entradas,
        e os ids mais comuns (8243, 8246, 6883, 6882, 7707, 8251) sao porta. O leitor
        deles carrega as duas listas na MESMA pilha do tile, a 2 depois da 1 — ver
        `0x140825a50` (escritor) e `0x1408269b0` (leitor). Ignorar esta lista tirava a
        porta de cada casa: o tile ficava so com o chao e um vao na parede.
        """
        o = self.offset[i] + self.n1[i]
        return self.tail[o:o + self.n2[i]]

    def stack(self, i):
        """A pilha COMPLETA do tile (lista 1 + lista 2), sem os zeros."""
        return [v for v in self.items(i) if v] + [v for v in self.extra(i) if v]

    def __repr__(self):
        return f"<Block {self.x},{self.y},{self.z} total={self.total}>"


def read_block(path):
    with open(path, "rb") as f:
        return Block(f.read(), path)


def index_dir(directory):
    """[(x, y, z, caminho)] pelos NOMES — nao abre arquivo nenhum."""
    out = []
    for path in glob.glob(os.path.join(directory, "*.otmm")):
        m = NAME_RE.search(os.path.basename(path))
        if m:
            out.append((int(m.group(2)), int(m.group(3)), int(m.group(4)), path))
    return out


def iter_blocks(directory, z=None, bbox=None, quiet=False):
    """Le os blocos que interessam. bbox = (x0, y0, x1, y1) inclusivo."""
    for bx, by, bz, path in sorted(index_dir(directory)):
        if z is not None and bz != z:
            continue
        if bbox:
            x0, y0, x1, y1 = bbox
            if bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0:
                continue
        try:
            yield read_block(path)
        except (ValueError, OSError) as e:
            if not quiet:
                print(f"  aviso: {os.path.basename(path)}: {e}", file=sys.stderr)


# ------------------------------------------------------------------ comandos
def cmd_info(args):
    b = read_block(args.file)
    print(f"{os.path.basename(args.file)}")
    print(f"  bloco  : x={b.x} y={b.y} z={b.z}  ({b.x}..{b.x+63}, {b.y}..{b.y+63})")
    print(f"  total  : {b.total:,} ids na cauda")
    print(f"  soma n1={sum(b.n1):,}  n2={sum(b.n2):,}  -> "
          f"{'consistente' if sum(b.n1)+sum(b.n2) == b.total else 'INCONSISTENTE'}")
    vazios = sum(1 for f in b.flags if f & FLAG_EMPTY)
    com_item = sum(1 for c in b.n1 if c)
    print(f"  tiles  : {com_item:,} com itens, {vazios:,} marcados vazios")
    ids = Counter(b.tail)
    print(f"  ids    : {len(ids):,} distintos, mais comuns "
          f"{ids.most_common(6)}")
    print("  amostra:")
    shown = 0
    for i in range(N):
        if b.n1[i] and shown < 10:
            print(f"    ({b.x+i%SIDE},{b.y+i//SIDE}) flags={b.flags[i]:>2} "
                  f"cor={b.color[i]:>3} vel={b.speed[i]:>2}  {list(b.items(i))}")
            shown += 1
    return 0


def cmd_regions(args):
    """Agrupa os blocos em regioes conexas — mostra o que o acervo cobre."""
    idx = index_dir(args.dir)
    cols = defaultdict(set)
    for x, y, z, _ in idx:
        cols[(x // SIDE, y // SIDE)].add(z)
    print(f"{len(idx):,} blocos, {len(cols):,} colunas\n")

    gap = args.gap
    seen, regions = set(), []
    for start in cols:
        if start in seen:
            continue
        stack, comp = [start], []
        seen.add(start)
        while stack:
            cx, cy = stack.pop()
            comp.append((cx, cy))
            for dx in range(-gap, gap + 1):
                for dy in range(-gap, gap + 1):
                    nb = (cx + dx, cy + dy)
                    if nb in cols and nb not in seen:
                        seen.add(nb)
                        stack.append(nb)
        regions.append(comp)

    regions.sort(key=len, reverse=True)
    print(f"{'#':>3} {'cols':>5} {'x':>17} {'y':>17} {'w x h':>12} {'z':>7}  centro")
    for i, comp in enumerate(regions, 1):
        xs = [c[0] for c in comp]
        ys = [c[1] for c in comp]
        x0, x1 = min(xs) * SIDE, (max(xs) + 1) * SIDE - 1
        y0, y1 = min(ys) * SIDE, (max(ys) + 1) * SIDE - 1
        zs = sorted({z for c in comp for z in cols[c]})
        zr = f"{zs[0]}..{zs[-1]}" if len(zs) > 1 else str(zs[0])
        print(f"{i:>3} {len(comp):>5} {x0:>7}..{x1:<8} {y0:>7}..{y1:<8} "
              f"{x1-x0+1:>5}x{y1-y0+1:<6} {zr:>7}  {(x0+x1)//2},{(y0+y1)//2}")
    return 0


def resolve_bbox(args):
    if args.bbox:
        x0, y0, x1, y1 = args.bbox
    else:
        if not args.center:
            print("erro: use --center X Y --radius R ou --bbox X0 Y0 X1 Y1",
                  file=sys.stderr)
            sys.exit(1)
        cx, cy = args.center
        r = args.radius
        x0, y0, x1, y1 = cx - r, cy - r, cx + r - 1, cy + r - 1
    return x0, y0, x1, y1


def cmd_render(args):
    from PIL import Image

    x0, y0, x1, y1 = resolve_bbox(args)
    w, h = x1 - x0 + 1, y1 - y0 + 1
    print(f"regiao x {x0}..{x1}  y {y0}..{y1}  z={args.z}  ({w}x{h} tiles)")

    img = Image.new("RGB", (w, h), (0, 0, 0))
    px = img.load()
    nblocks = painted = 0
    for b in iter_blocks(args.dir, z=args.z, bbox=(x0, y0, x1, y1)):
        nblocks += 1
        for ty in range(SIDE):
            gy = b.y + ty
            if not (y0 <= gy <= y1):
                continue
            row = gy - y0
            base = ty * SIDE
            for tx in range(SIDE):
                gx = b.x + tx
                if not (x0 <= gx <= x1):
                    continue
                i = base + tx
                if b.flags[i] & FLAG_EMPTY:
                    continue
                rgb = from8bit(b.color[i])
                if rgb is None:
                    continue
                if args.walls and (b.flags[i] & FLAG_NOT_WALKABLE):
                    rgb = tuple(min(255, int(v * 0.45) + 40) for v in rgb)
                px[gx - x0, row] = rgb
                painted += 1

    print(f"  {nblocks} bloco(s), {painted:,} tiles pintados")
    if args.scale != 1:
        img = img.resize((w * args.scale, h * args.scale), Image.NEAREST)
    img.save(args.out)
    print(f"  -> {args.out}  ({img.width}x{img.height})")
    return 0


def cmd_tiles(args):
    x0, y0, x1, y1 = resolve_bbox(args)
    print(f"regiao x {x0}..{x1}  y {y0}..{y1}  z={args.z}\n")
    for b in iter_blocks(args.dir, z=args.z, bbox=(x0, y0, x1, y1)):
        for ty in range(SIDE):
            gy = b.y + ty
            if not (y0 <= gy <= y1):
                continue
            for tx in range(SIDE):
                gx = b.x + tx
                if not (x0 <= gx <= x1):
                    continue
                i = ty * SIDE + tx
                if not b.n1[i] and not b.n2[i]:
                    continue
                extra = f"  extra={list(b.extra(i))}" if b.n2[i] else ""
                print(f"  ({gx},{gy},{args.z}) flags={b.flags[i]:>2} "
                      f"cor={b.color[i]:>3} vel={b.speed[i]:>2}  "
                      f"{list(b.items(i))}{extra}")
    return 0


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("info", help="cabecalho e amostra de um bloco")
    p.add_argument("file")
    p.set_defaults(func=cmd_info)

    p = sub.add_parser("regions", help="regioes conexas do acervo")
    p.add_argument("--dir", required=True)
    p.add_argument("--gap", type=int, default=3, help="folga em blocos ao agrupar")
    p.set_defaults(func=cmd_regions)

    for name, fn, extra in (("render", cmd_render, True), ("tiles", cmd_tiles, False)):
        p = sub.add_parser(name)
        p.add_argument("--dir", required=True)
        p.add_argument("--z", type=int, default=7)
        p.add_argument("--center", nargs=2, type=int, metavar=("X", "Y"))
        p.add_argument("--radius", type=int, default=160)
        p.add_argument("--bbox", nargs=4, type=int,
                       metavar=("X0", "Y0", "X1", "Y1"))
        if extra:
            p.add_argument("--scale", type=int, default=1)
            p.add_argument("--walls", action="store_true",
                           help="escurece tiles nao-caminhaveis")
            p.add_argument("--out", required=True)
        p.set_defaults(func=fn)

    args = ap.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())

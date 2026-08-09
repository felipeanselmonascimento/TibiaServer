#!/usr/bin/env python3
"""Exporta uma regiao do cache OTDH do RubinOT para um .otbm.

O cache do cliente deles guarda a pilha de itens de cada tile (ver tools/otdh.py),
e o Canary 3.6.1 nao usa items.otb — resolve `Item::items[id]` direto do
appearances.dat — entao os ids de aparencia do cache entram no OTBM sem
traducao. O resultado abre no Remere's e carrega no servidor.

O que o cache NAO tem, e o .otbm sai sem: contagem/subtipo de item, conteudo de
container, texto de placa, destino de teleporte, casas, spawns, towns e
waypoints. E so a geometria — chao, parede, borda, decoracao.

PENDENCIA — parte das entradas da pilha tem valor >= 0xF000, e NAO SE SABE o que
sao. Elas nao sao id de item: o RubinOT usa o mesmo appearances que nos (um unico
objeto a mais, id 53161), entao id 62xxx nao existe nem do lado deles. Duas
hipoteses ja foram testadas e REPROVADAS: (a) criatura gravada como
0xF000+looktype — cai por formarem corridas de 39 tiles em linha, o que criatura
nao faz; (b) id deslocado de 0xF000 — decodifica para ids de parede plausiveis,
mas o mapa resultante fica cheio de parede que o RubinOT nao usa (verificado em
tela no editor), e a diferenca contra o mapa oficial nao da offset constante.
Por padrao essas entradas ficam de fora; `--decode-bias` liga a hipotese (b).

E o cache so tem o que o cliente JA VIU: area nunca visitada nao esta no
arquivo. O acervo distribuido pelo RubinOT vem pre-populado, mas nao e garantia
de cobertura total — conferir com `otdh.py render` antes de exportar.

Uso:
    python tools/otdh_to_otbm.py --dir "<pasta minimap>" \\
        --bbox 32000 31700 32800 32500 --z 0 15 --out rip.otbm

    # opcional: recusa qualquer id fora do appearances informado (rede de seguranca)
    python tools/otdh_to_otbm.py ... --appearances "client/data/things/1525/appearances-*.dat"
"""

import argparse
import glob
import os
import re
import struct
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from otdh import ENTRY_BIAS, SIDE, decode_entry, index_dir, read_block  # noqa: E402
from automap_colors import fields  # noqa: E402

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD

OTBM_MAP_DATA = 2
OTBM_TILE_AREA = 4
OTBM_TILE = 5
OTBM_ITEM = 6

OTBM_ATTR_DESCRIPTION = 1
OTBM_ATTR_ITEM = 9
OTBM_ATTR_EXT_SPAWN_MONSTER_FILE = 11
OTBM_ATTR_EXT_HOUSE_FILE = 13
OTBM_ATTR_EXT_SPAWN_NPC_FILE = 23
OTBM_ATTR_EXT_ZONE_FILE = 24

# O editor procura os quatro companheiros do mapa e reclama ("Failed to load
# houses/zones/monsters spawns/npcs spawns") se nao achar. O cache do client nao
# tem nada disso, entao os quatro saem vazios — so para o mapa abrir limpo.
COMPANIONS = [
    (OTBM_ATTR_EXT_SPAWN_MONSTER_FILE, "-monster.xml", "monsters"),
    (OTBM_ATTR_EXT_SPAWN_NPC_FILE, "-npc.xml", "npcs"),
    (OTBM_ATTR_EXT_HOUSE_FILE, "-house.xml", "houses"),
    (OTBM_ATTR_EXT_ZONE_FILE, "-zones.xml", "zones"),
]

AREA = 256                       # um TILE_AREA cobre 256x256 tiles

# Cabecalho copiado do server/data-otservbr-global/world/otservbr.otbm, que e o
# mapa que o Canary's Map Editor 4.0.0 abre. Errar isso nao da erro de parse: da
# "The loaded map appears to be a OTBM format that is not supported by the
# editor" antes de ler um tile sequer. O identificador dele e quatro zeros, nao
# "OTBM" — o Canary pula 4 bytes sem olhar, mas o editor confere.
IDENTIFIER = b"\0\0\0\0"
OTBM_VERSION = 4
ITEMS_MAJOR = 4
ITEMS_MINOR = 4


class Writer:
    """Escreve a arvore binaria do OTBM (0xFE inicio, 0xFF fim, 0xFD escape)."""

    def __init__(self, fh):
        self.f = fh

    def raw(self, data):
        self.f.write(data)

    def string(self, text):
        """u16 com o tamanho EM BYTES + o texto.

        Contar em caracteres e o bug obvio: o travessao ocupa 3 bytes em UTF-8,
        entao o tamanho fica curto, o editor le a string cortada e o que sobra
        ele interpreta como atributo — um "Unknown header node." por byte.
        """
        raw = text.encode("utf-8")
        self.props(struct.pack("<H", len(raw)) + raw)

    def props(self, data):
        """Escreve bytes de propriedade ESCAPANDO os marcadores."""
        if b"\xfd" in data or b"\xfe" in data or b"\xff" in data:
            out = bytearray()
            for b in data:
                if b in (ESCAPE, NODE_START, NODE_END):
                    out.append(ESCAPE)
                out.append(b)
            data = bytes(out)
        self.f.write(data)

    def start(self, node_type=None):
        self.f.write(bytes([NODE_START]))
        if node_type is not None:
            self.props(bytes([node_type]))

    def end(self):
        self.f.write(bytes([NODE_END]))


def load_editor_ids(path):
    """Ids do items.xml do editor de mapas (aceita fromid/toid).

    Serve para gerar um mapa que abre limpo NO EDITOR: ele pinta um quadrado
    vermelho solido no lugar de todo item que nao esteja nessa lista
    (map_drawer.cpp, `if (type.id == 0) glBlitSquare(..., *wxRED)`), e o
    quadrado tapa o SQM inteiro.

    Cuidado: a lista dele e menor que o appearances (para no id 44649), entao
    filtrar por aqui joga fora item legitimo do 15.25 que so falta no editor.
    """
    with open(path, encoding="iso-8859-1") as fh:
        raw = fh.read()
    ids = set()
    for m in re.finditer(r"<item\s+([^>]*?)/?>", raw):
        attrs = m.group(1)
        single = re.search(r'\bid="(\d+)"', attrs)
        if single:
            ids.add(int(single.group(1)))
            continue
        lo = re.search(r'\bfromid="(\d+)"', attrs)
        hi = re.search(r'\btoid="(\d+)"', attrs)
        if lo and hi:
            ids.update(range(int(lo.group(1)), int(hi.group(1)) + 1))
    print(f"  {os.path.basename(path)}: {len(ids):,} ids conhecidos pelo editor")
    return ids


def load_known_ids(pattern):
    """Ids de objeto que existem no nosso appearances.dat."""
    matches = glob.glob(pattern)
    if not matches:
        print(f"erro: nenhum appearances em {pattern}", file=sys.stderr)
        sys.exit(1)
    with open(matches[0], "rb") as f:
        data = f.read()
    ids = set()
    for num, val in fields(data):
        if num != 1:
            continue
        for fnum, fval in fields(val):
            if fnum == 1:
                ids.add(fval)
                break
    print(f"  {os.path.basename(matches[0])}: {len(ids):,} objetos conhecidos")
    return ids


def write_companions(path):
    """Cria os quatro XML vazios que o mapa referencia. Nao sobrescreve."""
    base = os.path.splitext(path)[0]
    feitos = []
    for _attr, suffix, root in COMPANIONS:
        companion = base + suffix
        if os.path.exists(companion):
            continue
        with open(companion, "w", encoding="utf-8") as fh:
            fh.write(f'<?xml version="1.0"?>\n<{root}>\n</{root}>\n')
        feitos.append(os.path.basename(companion))
    return feitos


def plan_areas(directory, bbox, zs):
    """{(z, ax, ay): [caminhos]} — que blocos caem em cada TILE_AREA.

    Um bloco tem 64 tiles de lado e comeca sempre em multiplo de 64, e 64 divide
    256, entao bloco nenhum atravessa a fronteira de uma area: cada um cai
    inteiro numa so. Isso e o que deixa a exportacao ser feita area por area,
    sem manter o mapa todo na memoria.
    """
    x0, y0, x1, y1 = bbox
    want = set(zs)
    areas = defaultdict(list)
    for bx, by, bz, path in index_dir(directory):
        if bz not in want:
            continue
        if bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0:
            continue
        areas[(bz, bx // AREA * AREA, by // AREA * AREA)].append(path)
    return areas


def area_tiles(paths, bbox, z, known, stats, bias=False):
    """{(tx, ty): (chao, [itens])} de uma area, lendo so os blocos dela."""
    x0, y0, x1, y1 = bbox
    tiles = {}
    for path in paths:
        try:
            b = read_block(path)
        except (ValueError, OSError) as e:
            print(f"  aviso: {os.path.basename(path)}: {e}", file=sys.stderr)
            continue
        for i, n in enumerate(b.n1):
            if not n:
                continue
            gx, gy = b.x + i % SIDE, b.y + i // SIDE
            if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                continue

            keep = []
            for raw in b.items(i):
                if raw >= ENTRY_BIAS:
                    # NAO SE SABE o que sao estas entradas (ver o docstring).
                    # Por padrao ficam de fora: tratadas como id deslocado elas
                    # enchem o mapa de parede que o RubinOT nao usa.
                    stats["marcados"] += 1
                    if not bias:
                        continue
                it = decode_entry(raw) if bias else raw
                if it == 0:
                    stats["descartados_zero"] += 1
                elif it >= 65536:
                    stats["descartados_grandes"] += 1
                elif known is not None and it not in known:
                    stats["descartados_custom"] += 1
                else:
                    keep.append(it)
            if not keep:
                continue

            ground = decode_entry(b.ground[i]) if bias else b.ground[i]
            if ground and (ground >= 65536
                           or (known is not None and ground not in known)):
                ground = 0
            if ground and keep[0] == ground:
                rest = keep[1:]
            else:
                ground, rest = 0, keep

            tiles[(gx % AREA, gy % AREA)] = (ground, rest)
            stats["tiles"] += 1
            stats["itens"] += len(keep)
    return tiles


def write_otbm(path, areas, bbox, zs, known, width, height, description,
               bias=False):
    """Escreve o OTBM em streaming: uma area por vez, sem acumular o mapa."""
    stats = dict(tiles=0, itens=0, descartados_custom=0, marcados=0,
                 descartados_grandes=0, descartados_zero=0, areas=0)
    total = len(areas)

    with open(path, "wb") as fh:
        w = Writer(fh)
        w.raw(IDENTIFIER)

        w.start(0)                                  # no raiz
        w.props(struct.pack("<IHHII", OTBM_VERSION, width, height,
                            ITEMS_MAJOR, ITEMS_MINOR))

        w.start(OTBM_MAP_DATA)
        w.props(bytes([OTBM_ATTR_DESCRIPTION]))
        w.string(description)
        base = os.path.splitext(os.path.basename(path))[0]
        for attr, suffix, _root in COMPANIONS:
            w.props(bytes([attr]))
            w.string(base + suffix)

        for n, (z, ax, ay) in enumerate(sorted(areas), 1):
            tiles = area_tiles(areas[(z, ax, ay)], bbox, z, known, stats, bias)
            if not tiles:
                continue
            stats["areas"] += 1
            w.start(OTBM_TILE_AREA)
            w.props(struct.pack("<HHB", ax, ay, z))
            for (tx, ty) in sorted(tiles, key=lambda p: (p[1], p[0])):
                ground, rest = tiles[(tx, ty)]
                w.start(OTBM_TILE)
                w.props(struct.pack("<BB", tx, ty))
                if ground:
                    w.props(bytes([OTBM_ATTR_ITEM]) + struct.pack("<H", ground))
                for it in rest:
                    w.start(OTBM_ITEM)
                    w.props(struct.pack("<H", it))
                    w.end()
                w.end()
            w.end()
            if n % 25 == 0 or n == total:
                print(f"  area {n}/{total}  z={z} ({ax},{ay})  "
                      f"{stats['tiles']:,} tiles, {stats['itens']:,} itens",
                      flush=True)

        w.end()                                     # OTBM_MAP_DATA
        w.end()                                     # raiz
    return stats


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dir", required=True, help="pasta com os .otmm do RubinOT")
    ap.add_argument("--bbox", nargs=4, type=int, required=True,
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[0, 15],
                    metavar=("Z0", "Z1"), help="faixa de andares, inclusiva")
    ap.add_argument("--decode-bias", action="store_true",
                    help="inclui as entradas >= 0xF000 tratando-as como 0xF000+id. "
                         "EXPERIMENTAL: enche o mapa de parede errada, nao use "
                         "sem antes descobrir o que essas entradas significam")
    ap.add_argument("--appearances",
                    help="glob do appearances.dat: descarta id que nao existe nele "
                         "(tira o item custom do RubinOT, que nao tem sprite aqui)")
    ap.add_argument("--items-xml",
                    help="items.xml do editor de mapas: descarta tambem o id que "
                         "ELE nao conhece, para o mapa abrir sem SQM vermelho")
    ap.add_argument("--description", default="ripado do cache OTDH do RubinOT",
                    help="texto livre; o tamanho e gravado em bytes, nao chars")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    x0, y0, x1, y1 = args.bbox
    if x0 > x1 or y0 > y1:
        print("erro: bbox invalida", file=sys.stderr)
        return 1
    zs = list(range(args.z[0], args.z[1] + 1))

    known = load_known_ids(args.appearances) if args.appearances else None
    if args.items_xml:
        editor = load_editor_ids(args.items_xml)
        known = editor if known is None else (known & editor)

    bbox = (x0, y0, x1, y1)
    print(f"lendo x {x0}..{x1}  y {y0}..{y1}  z {zs[0]}..{zs[-1]}")
    areas = plan_areas(args.dir, bbox, zs)
    if not areas:
        print("nada encontrado na regiao — confira a bbox com otdh.py regions",
              file=sys.stderr)
        return 1
    print(f"  {sum(len(v) for v in areas.values()):,} blocos em "
          f"{len(areas):,} tile-area(s)")

    width = min(65535, x1 + 1)
    height = min(65535, y1 + 1)
    stats = write_otbm(args.out, areas, bbox, zs, known,
                       width, height, args.description, args.decode_bias)
    if not stats["tiles"]:
        print("nenhum tile sobreviveu aos filtros", file=sys.stderr)
        return 1

    feitos = write_companions(args.out)
    if feitos:
        print(f"  companheiros vazios: {', '.join(feitos)}")

    print(f"  {stats['tiles']:,} tiles, {stats['itens']:,} itens, "
          f"{stats['areas']:,} tile-area(s)")
    if stats["marcados"]:
        print(f"  {stats['marcados']:,} entradas >= 0xF000 ignoradas "
              f"(significado desconhecido; --decode-bias para incluir)")
    if stats["descartados_custom"]:
        print(f"  {stats['descartados_custom']:,} itens descartados "
              f"(id ausente do appearances informado)")
    if stats["descartados_grandes"]:
        print(f"  {stats['descartados_grandes']:,} itens descartados (id >= 65536)")
    if stats["descartados_zero"]:
        print(f"  {stats['descartados_zero']:,} itens descartados (id 0)")
    print(f"  -> {args.out}  ({os.path.getsize(args.out)/1024/1024:.1f} MB, "
          f"cabecalho {width}x{height})")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Importa OBJETOS OFICIAIS de um client Tibia mais novo para o nosso appearances.

Caso de uso (2026-08-25): Thalassara. O Summer Update 2026 (15.30) criou os objetos
54283..54751 e o cache OTDH do RubinOT referencia esses ids oficiais — mas no NOSSO
appearances essa faixa ja esta ocupada pelos customs do RubinOT renumerados pelo
`add_rubinot_items.py` (house items ja vendidos, bloqueadores de Thais). Mover os
nossos custaria migracao de banco/mapa; entao os objetos oficiais novos entram em
IDS NOSSOS (61.000+) e o exporter de OTBM traduz id-oficial -> id-nosso pelo
`map.json` desta ferramenta.

    python tools/add_official_items.py                       # Thalassara (default)
    python tools/add_official_items.py --bbox X0 Y0 X1 Y1    # outra regiao do cache
    python tools/add_official_items.py --id 54700 54701      # ids avulsos
    python tools/otdh_to_otbm.py ... --custom-map tools/official_items/map.json

Fonte: o client oficial instalado (auto-atualizado; hoje 15.32) em
`%LOCALAPPDATA%\\Tibia\\packages\\Tibia\\assets` — appearances + sprite sheets no
mesmo formato CIP dos nossos assets. Nada de DatSpr: a arte sai pixel-perfect.

## Como funciona

- **Objeto**: a mensagem protobuf `object` e copiada BINARIA do dat oficial e
  reescrita em tres pontos so — o `id` (campo 1) e cada `sprite_id` dentro de
  `frame_group.sprite_info` — recomputando os comprimentos. Campos que o nosso
  proto 15.25 nem conhece (flags novas do 15.30+) passam byte a byte: parser de
  protobuf ignora campo desconhecido, entao client e server aceitam.
- **Sprites**: o catalog oficial diz em qual sheet mora cada sprite id e o
  spritetype da a celula (0=32x32, 1=32x64, 2=64x32, 3=64x64). As celulas sao
  recortadas e re-empacotadas em sheets NOSSAS com ids novos na banda 3.000.000+.
- **Idempotente**: mesmo contrato dos outros instaladores — objetos saem do
  appearances por FAIXA DE ID [61.000, 62.000), sheets pelo catalog na banda
  [3.000.000, 4.000.000), e o `map.json` mantem id estavel entre execucoes.

## Faixas (ver tabela no CLAUDE.md)

- objetos: 61.000..61.999 (os gemeos do walkable_twin moram em 60.000+)
- sprites: 3.000.000..3.999.999 (o add_mount.py foi limitado a < 3.000.000 no
  mesmo commit que criou esta ferramenta; antes ele limpava tudo acima de 2M)

Ordem ao reinstalar outfits: este roda por ULTIMO, junto dos demais da cadeia do
CLAUDE.md (o add_outfit.py reescreve o appearances do backup dele e derruba os
blobs anexados pelos outros).
"""

import argparse
import hashlib
import json
import os
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

from otdh import MAX_APPEARANCE_ID, SIDE, index_dir, read_block       # noqa: E402
from add_outfit import (SHEET_SIZE, compress_sheet, decompress_sheet,  # noqa: E402
                        find_client_appearances, to_cip_bmp)

THINGS = os.path.join(REPO, "client", "data", "things", "1525")
CATALOG = os.path.join(THINGS, "catalog-content.json")
SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
STATE = os.path.join(HERE, "official_items")
CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")
OFFICIAL = os.environ.get(
    "TIBIA_OFFICIAL_ASSETS",
    os.path.join(os.environ.get("LOCALAPPDATA", ""), "Tibia", "packages",
                 "Tibia", "assets"))

FIRST_OBJECT_ID = 61_000
LAST_OBJECT_ID = 62_000            # exclusivo
FIRST_SPRITE_ID = 3_000_000
LAST_SPRITE_ID = 4_000_000         # exclusivo
# outfits oficiais 15.30+ entram nos IDS ORIGINAIS: a faixa 1900..2499 e livre
# no nosso dat (oficiais 15.25 param em 1949 sem chegar la, e os customs do
# RubinOT comecam em 2501) — looktype do monstro .lua = id oficial, sem remap
FIRST_OUTFIT_ID = 1_900
LAST_OUTFIT_ID = 2_500             # exclusivo
CELL = 32
# spritetype do catalog -> (largura, altura) da celula em tiles
CELL_OF_TYPE = {0: (1, 1), 1: (1, 2), 2: (2, 1), 3: (2, 2)}

# bbox default: os blocos de Thalassara no cache (ilha inteira, com folga)
DEFAULT_BBOX = (33984, 32384, 34304, 32720)


# ------------------------------------------------------------------ protobuf cru
def varint(b, i):
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 0x7F) << s
        s += 7
        if not c & 0x80:
            return r, i


def wvarint(v):
    out = bytearray()
    while True:
        b = v & 0x7F
        v >>= 7
        if v:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def walk(buf):
    """Itera (campo, wire, valor, bytes_crus_do_registro)."""
    i, n = 0, len(buf)
    while i < n:
        ini = i
        chave, i = varint(buf, i)
        campo, wire = chave >> 3, chave & 7
        if wire == 0:
            val, i = varint(buf, i)
        elif wire == 2:
            ln, i = varint(buf, i)
            val = buf[i:i + ln]
            i += ln
        elif wire == 5:
            val = buf[i:i + 4]
            i += 4
        elif wire == 1:
            val = buf[i:i + 8]
            i += 8
        else:
            raise ValueError(f"wire {wire} no offset {ini}")
        yield campo, wire, val, buf[ini:i]


def object_id(buf):
    for campo, wire, val, _ in walk(buf):
        if campo == 1 and wire == 0:
            return val
    return None


def sprite_ids_of(buf):
    """Todos os sprite_id (frame_group(2) -> sprite_info(3) -> sprite_id(5))."""
    ids = []
    for campo, wire, val, _ in walk(buf):
        if campo == 2 and wire == 2:                       # frame_group
            for c2, w2, v2, _ in walk(val):
                if c2 == 3 and w2 == 2:                    # sprite_info
                    for c3, w3, v3, _ in walk(v2):
                        if c3 == 5 and w3 == 0:            # sprite_id
                            ids.append(v3)
    return ids


def rewrite_object(buf, novo_id, sprite_map):
    """Recopia a mensagem trocando SO o id e os sprite_ids; o resto vai verbatim."""
    def sub_info(info):
        out = bytearray()
        for c, w, v, raw in walk(info):
            if c == 5 and w == 0:
                out += bytes([0x28]) + wvarint(sprite_map[v])   # campo 5, wire 0
            else:
                out += raw
        return bytes(out)

    def sub_group(grupo):
        out = bytearray()
        for c, w, v, raw in walk(grupo):
            if c == 3 and w == 2:
                corpo = sub_info(v)
                out += bytes([0x1A]) + wvarint(len(corpo)) + corpo
            else:
                out += raw
        return bytes(out)

    out = bytearray()
    for c, w, v, raw in walk(buf):
        if c == 1 and w == 0:
            out += bytes([0x08]) + wvarint(novo_id)
        elif c == 2 and w == 2:
            corpo = sub_group(v)
            out += bytes([0x12]) + wvarint(len(corpo)) + corpo
        else:
            out += raw
    return bytes(out)


# ------------------------------------------------------------------ fonte oficial
def official_paths():
    catalog = os.path.join(OFFICIAL, "catalog-content.json")
    if not os.path.exists(catalog):
        sys.exit(f"assets oficiais nao encontrados em {OFFICIAL} "
                 "(defina TIBIA_OFFICIAL_ASSETS)")
    entries = json.load(open(catalog, encoding="utf-8"))
    dat = next(os.path.join(OFFICIAL, e["file"]) for e in entries
               if e.get("type") == "appearances")
    sheets = [e for e in entries if e.get("type") == "sprite"]
    return dat, sheets


def official_objects(dat_path, quer):
    """id -> bytes crus da mensagem `object`, so dos ids pedidos."""
    data = open(dat_path, "rb").read()
    out = {}
    for campo, wire, val, _ in walk(data):
        if campo == 1 and wire == 2:
            oid = object_id(val)
            if oid in quer:
                out[oid] = val
    return out


def official_outfits(dat_path):
    """id -> bytes crus de TODOS os `outfit` (campo 2) do dat oficial."""
    data = open(dat_path, "rb").read()
    out = {}
    for campo, wire, val, _ in walk(data):
        if campo == 2 and wire == 2:
            out[object_id(val)] = val
    return out


def outfit_ids_do_nosso_dat():
    data = open(SERVER_DAT, "rb").read()
    out = set()
    for campo, wire, val, _ in walk(data):
        if campo == 2 and wire == 2:
            out.add(object_id(val))
    return out


class SheetCache:
    """Sheets oficiais decodificadas sob demanda (BMP CIP -> RGBA)."""

    def __init__(self, sheets):
        self.index = sheets
        self.cache = {}

    def entry_of(self, sid):
        for e in self.index:
            if e["firstspriteid"] <= sid <= e["lastspriteid"]:
                return e
        raise KeyError(f"sprite {sid} fora de qualquer sheet do catalog oficial")

    def image_of(self, file):
        img = self.cache.get(file)
        if img is None:
            raw = decompress_sheet(open(os.path.join(OFFICIAL, file), "rb").read())
            off = struct.unpack("<I", raw[10:14])[0]
            w = struct.unpack("<i", raw[18:22])[0]
            h = struct.unpack("<i", raw[22:26])[0]
            if (w, abs(h)) != (SHEET_SIZE, SHEET_SIZE):
                raise ValueError(f"{file}: sheet {w}x{h}, esperado {SHEET_SIZE}")
            px = raw[off:off + w * abs(h) * 4]
            img = Image.frombytes("RGBA", (w, abs(h)), bytes(px), "raw", "BGRA")
            if h > 0:                      # BMP bottom-up
                img = img.transpose(Image.FLIP_TOP_BOTTOM)
            # magenta com alfa 0 e "vazio" por convencao; o alfa ja resolve
            self.cache[file] = img
        return img

    def cell(self, sid):
        """(spritetype, imagem da celula) de um sprite id oficial."""
        e = self.entry_of(sid)
        st = e["spritetype"]
        cw, ch = CELL_OF_TYPE[st][0] * CELL, CELL_OF_TYPE[st][1] * CELL
        cols = SHEET_SIZE // cw
        slot = sid - e["firstspriteid"]
        x, y = (slot % cols) * cw, (slot // cols) * ch
        return st, self.image_of(e["file"]).crop((x, y, x + cw, y + ch))


# ------------------------------------------------------------------ alvo
def ids_da_regiao(bbox, zs):
    """TODOS os ids da regiao (nao so > MAX_APPEARANCE_ID): a CipSoft tambem
    preenche BURACOS do id-space — o 15.30 criou a familia 53.854..54.260 em ids
    que o nosso 15.25 nunca teve. O filtro de 'e novo?' e feito no main, contra
    o conjunto de ids do NOSSO dat."""
    from collections import Counter
    conta = Counter()
    x0, y0, x1, y1 = bbox
    for bx, by, bz, path in index_dir(CACHE):
        if bz not in zs or bx > x1 or bx + SIDE <= x0 or by > y1 or by + SIDE <= y0:
            continue
        b = read_block(path)
        for i in range(SIDE * SIDE):
            gx, gy = b.x + i % SIDE, b.y + i // SIDE
            if not (x0 <= gx <= x1 and y0 <= gy <= y1):
                continue
            for v in b.stack(i):
                if v > 0:
                    conta[v] += 1
    return conta


def ids_do_nosso_dat():
    data = open(SERVER_DAT, "rb").read()
    out = set()
    for campo, wire, val, _ in walk(data):
        if campo == 1 and wire == 2:
            oid = object_id(val)
            if oid is not None:
                out.add(oid)
    return out


def limpar_instalacao_anterior(catalog):
    os.makedirs(STATE, exist_ok=True)
    nossas = [e for e in catalog
              if e.get("type") == "sprite"
              and FIRST_SPRITE_ID <= e.get("firstspriteid", -1) < LAST_SPRITE_ID]
    nomes = {e["file"] for e in nossas}
    folhas = os.path.join(STATE, "sheets.json")
    if os.path.exists(folhas):
        nomes |= set(json.load(open(folhas)))
    for nome in nomes:
        p = os.path.join(THINGS, nome)
        if os.path.exists(p):
            os.remove(p)
    catalog[:] = [e for e in catalog if e not in nossas]


def carregar_mapa():
    caminho = os.path.join(STATE, "map.json")
    if not os.path.exists(caminho):
        return {}
    return {int(k): v for k, v in
            json.load(open(caminho, encoding="utf-8")).items()}


def carregar_outfits():
    caminho = os.path.join(STATE, "outfits.json")
    if not os.path.exists(caminho):
        return set()
    return set(json.load(open(caminho, encoding="utf-8")))


def remover_registros(data, outfits_nossos):
    """Corta objetos [FIRST_OBJECT_ID, LAST_OBJECT_ID) e os outfits da LISTA.

    Outfit NAO sai por faixa: 1943/1944 sao buracos DENTRO do id-space 15.25 e
    a faixa cortaria outfits oficiais vizinhos (1900..1949) que sempre tivemos.
    """
    out = bytearray()
    i, n, cortados = 0, len(data), 0
    while i < n:
        ini = i
        chave, i = varint(data, i)
        campo, wire = chave >> 3, chave & 7
        corpo = None
        if wire == 2:
            ln, i = varint(data, i)
            corpo = data[i:i + ln]
            i += ln
        elif wire == 0:
            _, i = varint(data, i)
        elif wire == 5:
            i += 4
        elif wire == 1:
            i += 8
        else:
            raise ValueError(f"wire {wire} no offset {ini}")
        if corpo and corpo[:1] == b"\x08":
            oid, _ = varint(corpo, 1)
            if campo == 1 and FIRST_OBJECT_ID <= oid < LAST_OBJECT_ID:
                cortados += 1
                continue
            if campo == 2 and oid in outfits_nossos:
                cortados += 1
                continue
        out += data[ini:i]
    return bytes(out), cortados


def anexar(path, novo, outfits_nossos, rotulo):
    data = open(path, "rb").read()
    limpo, cortados = remover_registros(data, outfits_nossos)
    with open(path, "wb") as f:
        f.write(limpo + novo)
    print(f"  {rotulo}: {os.path.getsize(path):,} bytes "
          f"(-{cortados} registros da rodada anterior, +{len(novo):,} bytes)")


# ------------------------------------------------------------------ main
def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bbox", nargs=4, type=int, default=list(DEFAULT_BBOX),
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[0, 15])
    ap.add_argument("--id", nargs="+", type=int, default=[],
                    help="ids oficiais para instalar ALEM dos vistos no cache")
    ap.add_argument("--outfits", action="store_true",
                    help="importa tambem TODO outfit oficial novo (looktype de "
                         "criatura/montaria 15.30+) na faixa livre 1900..2499, "
                         "nos IDS ORIGINAIS")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    dat_oficial, sheets_oficiais = official_paths()
    print(f"fonte oficial: {dat_oficial}")

    print("varrendo o cache ...")
    zs = set(range(a.z[0], a.z[1] + 1))
    conta = ids_da_regiao(tuple(a.bbox), zs)
    nossos = ids_do_nosso_dat()
    # novo = cauda (acima do teto do 15.25, onde o nosso dat tem OUTRA coisa: os
    # customs renumerados do add_rubinot_items) OU buraco (id vago no nosso 15.25
    # que o 15.30 preencheu). Id ja instalado por esta ferramenta reentra pelo
    # map.json; id oficial que o nosso dat ja tem de verdade fica de fora.
    novos_da_regiao = {i for i in conta
                      if i > MAX_APPEARANCE_ID or i not in nossos}
    quer = novos_da_regiao | set(a.id) | set(carregar_mapa())
    print(f"  {len(conta)} ids na regiao; {len(novos_da_regiao)} fora do nosso dat "
          f"({sum(conta[i] for i in novos_da_regiao):,} ocorrencias)"
          + (f" (+{len(a.id)} via --id)" if a.id else ""))

    objetos = official_objects(dat_oficial, quer)
    fora = sorted(quer - set(objetos))
    if fora:
        print(f"  AVISO: {len(fora)} ids nao existem no dat oficial "
              f"(customs do RubinOT?): {fora[:10]}")
    alvos = sorted(objetos)
    if len(alvos) > LAST_OBJECT_ID - FIRST_OBJECT_ID:
        sys.exit(f"{len(alvos)} objetos nao cabem na faixa "
                 f"[{FIRST_OBJECT_ID}, {LAST_OBJECT_ID})")

    # outfits novos (looktypes 15.30+): sempre re-importa os ja gravados no
    # estado; com --outfits soma todo outfit oficial da faixa livre que o nosso
    # dat nao tem
    outfits_estado = carregar_outfits()
    quer_outfits = set(outfits_estado)
    if a.outfits:
        nossos_outfits = outfit_ids_do_nosso_dat() - outfits_estado
        todos_of = official_outfits(dat_oficial)
        quer_outfits |= {i for i in todos_of
                         if FIRST_OUTFIT_ID <= i < LAST_OUTFIT_ID
                         and i not in nossos_outfits}
    roupas = {}
    if quer_outfits:
        roupas = {i: v for i, v in official_outfits(dat_oficial).items()
                  if i in quer_outfits}
        perdidos = sorted(quer_outfits - set(roupas))
        if perdidos:
            print(f"  AVISO: outfits do estado sumiram do dat oficial: {perdidos}")
        print(f"  +{len(roupas)} outfits oficiais "
              f"({min(roupas)}..{max(roupas)})" if roupas else "")

    # 1) sprites oficiais necessarios (dedup global)
    fonte = SheetCache(sheets_oficiais)
    precisa = []                # ordem estavel de alocacao
    visto = set()
    for oid in alvos:
        for sid in sprite_ids_of(objetos[oid]):
            if sid not in visto:
                visto.add(sid)
                precisa.append(sid)
    for oid in sorted(roupas):
        for sid in sprite_ids_of(roupas[oid]):
            if sid not in visto:
                visto.add(sid)
                precisa.append(sid)
    print(f"  {len(alvos)} objetos + {len(roupas)} outfits, "
          f"{len(precisa)} sprites oficiais distintos")

    # 2) recorta e agrupa por spritetype
    por_tipo = {}
    for sid in precisa:
        st, img = fonte.cell(sid)
        por_tipo.setdefault(st, []).append((sid, img))

    # 3) folhas novas + alocacao de ids
    catalog = json.load(open(CATALOG, encoding="utf-8"))
    if not a.dry_run:
        # NUNCA no dry-run: a limpeza APAGA as folhas do disco, e o dry-run sai
        # sem gravar as novas — foi o que deixou catalog/dat apontando para 15
        # arquivos inexistentes em 2026-08-25 (tudo da banda preto no RME)
        limpar_instalacao_anterior(catalog)
    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header_padrao = template[:struct.unpack("<I", template[10:14])[0]]

    proximo = FIRST_SPRITE_ID
    sprite_map = {}             # id oficial -> id nosso
    folhas = []
    for st, fila in sorted(por_tipo.items()):
        w, h = CELL_OF_TYPE[st]
        cw, ch = w * CELL, h * CELL
        colunas, linhas = SHEET_SIZE // cw, SHEET_SIZE // ch
        slots = colunas * linhas
        print(f"  spritetype {st} ({cw}x{ch}): {len(fila)} celulas, "
              f"{slots} por folha")
        for inicio in range(0, len(fila), slots):
            lote = fila[inicio:inicio + slots]
            folha = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, (sid, img) in enumerate(lote):
                folha.paste(img, ((slot % colunas) * cw, (slot // colunas) * ch))
                sprite_map[sid] = proximo + slot
            if not a.dry_run:
                bmp = to_cip_bmp(folha, header_padrao)
                pacote = compress_sheet(bmp)
                nome = f"sprites-{hashlib.sha256(pacote).hexdigest()}.bmp.lzma"
                open(os.path.join(THINGS, nome), "wb").write(pacote)
                folhas.append(nome)
                catalog.append({"type": "sprite", "file": nome,
                                "spritetype": st,
                                "firstspriteid": proximo,
                                "lastspriteid": proximo + slots - 1, "area": 0})
            proximo += slots
    print(f"  {len(folhas)} folhas, sprite ids {FIRST_SPRITE_ID:,}..{proximo - 1:,}")

    # 4) reescreve os objetos com id nosso (estavel via map.json)
    anterior = carregar_mapa()
    mapa = {}
    blob = bytearray()
    livre = max(anterior.values(), default=FIRST_OBJECT_ID - 1) + 1
    for oid in alvos:
        nosso = anterior.get(oid)
        if nosso is None:
            nosso = livre
            livre += 1
        corpo = rewrite_object(objetos[oid], nosso, sprite_map)
        blob += bytes([0x0A]) + wvarint(len(corpo)) + corpo
        mapa[oid] = nosso
    novos = sum(1 for i in mapa if i not in anterior)
    print(f"objetos: {min(mapa.values())}..{max(mapa.values())} "
          f"({novos} novos, {len(mapa) - novos} reaproveitados) "
          f"blob {len(blob):,} bytes")

    # 5) outfits, nos ids ORIGINAIS (campo 2 do Appearances -> chave 0x12)
    for oid in sorted(roupas):
        corpo = rewrite_object(roupas[oid], oid, sprite_map)
        blob += bytes([0x12]) + wvarint(len(corpo)) + corpo
    if roupas:
        print(f"outfits: {min(roupas)}..{max(roupas)} ({len(roupas)}) "
              f"blob total {len(blob):,} bytes")

    if a.dry_run:
        print("(dry-run: nada gravado)")
        return

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    os.makedirs(STATE, exist_ok=True)
    json.dump(folhas, open(os.path.join(STATE, "sheets.json"), "w"))
    open(os.path.join(STATE, "last_blob.bin"), "wb").write(bytes(blob))
    json.dump({str(k): v for k, v in mapa.items()},
              open(os.path.join(STATE, "map.json"), "w"), indent=1)
    json.dump(sorted(roupas), open(os.path.join(STATE, "outfits.json"), "w"))

    print("appearances:")
    outfits_nossos = set(roupas) | outfits_estado
    anexar(find_client_appearances(), bytes(blob), outfits_nossos, "client")
    if os.path.exists(SERVER_DAT):
        anexar(SERVER_DAT, bytes(blob), outfits_nossos, "server")

    print(f"\nmapa id oficial -> id nosso: {os.path.join(STATE, 'map.json')}")
    print("agora: python tools/otdh_to_otbm.py ... --custom-map "
          + os.path.join(STATE, "map.json"))


if __name__ == "__main__":
    main()

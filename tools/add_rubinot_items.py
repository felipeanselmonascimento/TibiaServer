#!/usr/bin/env python3
"""Instala os ITENS CUSTOM do RubinOT no nosso appearances (client + servidor).

Fecha o port de mapa: os tiles do cache deles que apontam para id > 54.266 nao tinham
onde cair aqui, porque a arte so existe no par DatSpr deles. Este script da a cada um
desses itens um id NOSSO (a partir de 54.267), monta as folhas de sprite no formato CIP
e acrescenta o objeto no `appearances.dat` com as mesmas flags — chao, borda, parede,
telhado, cor de minimapa, elevacao, luz, deslocamento e animacao.

    python tools/add_rubinot_items.py --bbox 32256 32000 32511 32511   # Thais
    python tools/otdh_to_otbm.py ... --custom-map tools/rubinot_items/map.json

Depois de rodar: `docker cp` do appearances para o servidor e reiniciar (ver CLAUDE.md);
sem isso o Canary recusa o id e o item some no jogo.

## Como funciona

- **Arte**: os PNGs ja extraidos de `Rubinot*.spr` (RubinOT-Sprites) sao remontados em
  celulas — no DatSpr legado um item 2x2 sao QUATRO sprites de 32x32, no appearances e
  UMA celula de 64x64 (spritetype 3). Por isso a composicao usa a mesma formula de
  indice do client: `(((fase*pz + z)*py + y)*px + x)*layers + l`, e dentro da celula
  `dy*w + dx` ancorado no canto inferior-direito.
- **Flags**: os bytes crus de atributo do dat deles viram campos do AppearanceFlags
  (tabela FLAG_PROTO). E o que faz a peca se comportar como parede (unpass/unmove),
  telhado (top), borda (clip) ou chao (bank).
- **Idempotente**: as folhas da ultima execucao saem pelo `sheets.json`, e os objetos
  saem do appearances por FAIXA DE ID (54.267 ate 59.999) — nunca por casar o blob no
  fim do arquivo, que falhava calado assim que outro instalador anexava depois.
- **Id estavel**: o `map.json` da execucao anterior e reaproveitado, e so item novo
  ganha id novo (no fim da faixa). Sem isso, acrescentar um item no meio empurrava
  todos os ids seguintes e qualquer mapa ja pintado passava a mostrar o item vizinho.
- **Nao orfana**: tudo que ja esta no `map.json` volta para o blob, venha do bbox ou
  nao. O `--id` so serve para ACRESCENTAR item novo; esquece-lo numa rodada seguinte
  nao apaga mais nada. Sem essa regra o item avulso sumia do blob novo, sobrevivia no
  velho (que nao era removido) e — como os sprite ids sao realocados do zero a cada
  rodada — passava a desenhar a arte de OUTRO item: em 2026-08-17 o Mystic Bag virou
  o Roulette Coin, e os sparkles verdes viraram vermelho/ciano/laranja.

Faixa de sprite id: comeca em 500.000 para nao encostar na dos outfits
(`add_outfit.py`, 289.768 ate 417.471 com os 80 outfits de 2026-08-22). O add_outfit.py so apaga folhas abaixo de
500.000, entao os dois convivem — mas se voce reinstalar os outfits, rode este de novo
(ele reescreve o appearances a partir do backup dele).
"""

import argparse
import hashlib
import json
import os
import struct
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                              # noqa: E402
from otdh import MAX_APPEARANCE_ID, SIDE, index_dir, read_block       # noqa: E402
from rubinot_item_sprites import sprite                               # noqa: E402
from add_outfit import (SHEET_SIZE, compress_sheet, decompress_sheet,  # noqa: E402
                        find_client_appearances, to_cip_bmp)

THINGS = os.path.join(REPO, "client", "data", "things", "1525")
CATALOG = os.path.join(THINGS, "catalog-content.json")
SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
PROTOC = os.path.join(REPO, "client", "vcpkg_installed", "windows-release",
                      "x64-windows", "tools", "protobuf", "protoc.exe")
PROTO_DIR = os.path.join(REPO, "server", "src", "protobuf")
STATE = os.path.join(HERE, "rubinot_items")
CACHE = os.environ.get("RUBINOT_MINIMAP",
                       r"C:\Program Files (x86)\RubinOT 2.0\bin\minimap")

FIRST_OBJECT_ID = MAX_APPEARANCE_ID + 1        # 54267
FIRST_SPRITE_ID = 500_000                      # acima da faixa dos outfits
LAST_SPRITE_ID = 900_000                       # onde comeca a faixa das auras
TWIN_FIRST_ID = 60_000                         # faixa do walkable_twin.py
CELL = 32

# celula (largura, altura em tiles) -> spritetype do catalog
SPRITE_TYPE = {(1, 1): 0, (1, 2): 1, (2, 1): 2, (2, 2): 3}

# byte cru de atributo do dat deles -> campo do AppearanceFlags
# (o remapeamento 10.10+ e "raw - 1" para raw > 16; ver tools/rubinot_dat.py)
FLAG_PROTO = {
    0x00: lambda v: f"bank {{ waypoints: {v} }}",
    0x01: lambda v: "clip: true",
    0x02: lambda v: "bottom: true",
    0x03: lambda v: "top: true",
    0x04: lambda v: "container: true",
    0x05: lambda v: "cumulative: true",
    0x06: lambda v: "forceuse: true",
    0x07: lambda v: "multiuse: true",
    0x08: lambda v: f"write {{ max_text_length: {v} }}",
    0x09: lambda v: f"write_once {{ max_text_length_once: {v} }}",
    0x0A: lambda v: "liquidcontainer: true",
    0x0B: lambda v: "liquidpool: true",
    0x0C: lambda v: "unpass: true",
    0x0D: lambda v: "unmove: true",
    0x0E: lambda v: "unsight: true",
    0x0F: lambda v: "avoid: true",
    0x10: lambda v: "no_movement_animation: true",
    0x11: lambda v: "take: true",
    0x12: lambda v: "hang: true",
    0x13: lambda v: "hook { direction: HOOK_TYPE_SOUTH }",
    0x14: lambda v: "hook { direction: HOOK_TYPE_EAST }",
    0x15: lambda v: "rotate: true",
    0x16: lambda v: f"light {{ brightness: {v[0]} color: {v[1]} }}",
    0x17: lambda v: "dont_hide: true",
    0x18: lambda v: "translucent: true",
    0x19: lambda v: f"shift {{ x: {v[0]} y: {v[1]} }}",
    0x1A: lambda v: f"height {{ elevation: {v} }}",
    0x1B: lambda v: "lying_object: true",
    0x1C: lambda v: "animate_always: true",
    0x1D: lambda v: f"automap {{ color: {v} }}",
    0x1E: lambda v: f"lenshelp {{ id: {v} }}",
    0x1F: lambda v: "fullbank: true",
    0x20: lambda v: "ignore_look: true",
    0x21: lambda v: f"clothes {{ slot: {v} }}",
    0x24: lambda v: "wrap: true",
    0x25: lambda v: "unwrap: true",
    0x26: lambda v: "topeffect: true",
    0xFE: lambda v: "usable: true",
}


# ------------------------------------------------------------------ arte
def cell_image(item, fase, z, y, x, camada):
    """Uma celula (w*32 x h*32) montada dos sprites de 32 do dat deles."""
    w, h = item["wh"]
    px, py, pz = item["pat"]
    layers = item["layers"]
    img = Image.new("RGBA", (w * CELL, h * CELL))
    achou = False
    for dy in range(h):
        for dx in range(w):
            i = ((((((fase * pz + z) * py + y) * px + x) * layers + camada) * h + dy)
                 * w + dx)
            if i >= len(item["spr"]):
                continue
            s = sprite(item["spr"][i])
            if s is None:
                continue
            achou = True
            img.paste(s, ((w - 1 - dx) * CELL, (h - 1 - dy) * CELL), s)
    return img if achou else None


def cells_of(item):
    """Celulas na ORDEM que o appearances espera (fase, z, y, x, camada)."""
    px, py, pz = item["pat"]
    out = []
    for fase in range(item["phases"]):
        for z in range(pz):
            for y in range(py):
                for x in range(px):
                    for camada in range(item["layers"]):
                        out.append(cell_image(item, fase, z, y, x, camada))
    return out


# ------------------------------------------------------------------ protobuf
def object_block(oid, item, sprite_ids, origem):
    px, py, pz = item["pat"]
    anim = ""
    if item["phases"] > 1:
        fases = ""
        for i in range(item["phases"]):
            dmin, dmax = (item["durations"][i] if i < len(item["durations"])
                          else (300, 300))
            fases += f"        sprite_phase {{ duration_min: {dmin} duration_max: {dmax} }}\n"
        anim = ("      animation {\n"
                "        default_start_phase: 0\n"
                "        synchronized: true\n"
                "        random_start_phase: false\n"
                "        loop_type: ANIMATION_LOOP_TYPE_INFINITE\n"
                "        loop_count: 0\n"
                + fases +
                "      }\n")
    ids = "".join(f"      sprite_id: {s}\n" for s in sprite_ids)
    flags = []
    for raw, val in sorted(item["attrs"].items()):
        fn = FLAG_PROTO.get(raw)
        if fn:
            flags.append("    " + fn(val))
    nome = item["name"] or f"rubinot {origem}"
    return (
        "object {\n"
        f"  id: {oid}\n"
        "  frame_group {\n"
        "    fixed_frame_group: FIXED_FRAME_GROUP_OBJECT_INITIAL\n"
        "    id: 0\n"
        "    sprite_info {\n"
        f"      pattern_width: {px}\n"
        f"      pattern_height: {py}\n"
        f"      pattern_depth: {pz}\n"
        f"      layers: {item['layers']}\n"
        + ids
        + "      is_opaque: false\n"
        + anim
        + "    }\n"
        "  }\n"
        "  flags {\n" + "\n".join(flags) + ("\n" if flags else "") + "  }\n"
        f'  name: "{nome[:60]}"\n'
        "}\n"
    )


# ------------------------------------------------------------------ alvo
def ids_da_regiao(bbox, zs):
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
                if v > MAX_APPEARANCE_ID:
                    conta[v] += 1
    return conta


def limpar_instalacao_anterior(catalog):
    """Tira do catalog e do disco as folhas da execucao passada.

    A faixa e FECHADA dos dois lados: o `add_aura.py` comeca em 900.000 e o corte
    antigo era so `>= FIRST_SPRITE_ID`, entao toda rodada de itens derrubava as 169
    folhas das auras do catalog (os arquivos ficavam no disco, orfaos, e as auras
    dependiam de alguem rodar o add_aura.py de novo).

    E a lista de arquivos a apagar sai do PROPRIO catalog, nao do `sheets.json`: o
    state file dessincronizava (222 nomes para 391 entradas em 2026-08-18) e o que
    sobrava virava peso morto no manifest do publish.
    """
    os.makedirs(STATE, exist_ok=True)
    nossas = [e for e in catalog
              if e.get("type") == "sprite"
              and FIRST_SPRITE_ID <= e.get("firstspriteid", -1) < LAST_SPRITE_ID]
    folhas = os.path.join(STATE, "sheets.json")
    nomes = {e["file"] for e in nossas}
    if os.path.exists(folhas):
        nomes |= set(json.load(open(folhas)))
    for nome in nomes:
        p = os.path.join(THINGS, nome)
        if os.path.exists(p):
            os.remove(p)
    catalog[:] = [e for e in catalog if e not in nossas]
    blob = os.path.join(STATE, "last_blob.bin")
    return open(blob, "rb").read() if os.path.exists(blob) else b""


def carregar_mapa():
    """map.json da ultima execucao: id do RubinOT (str) -> id nosso."""
    caminho = os.path.join(STATE, "map.json")
    if not os.path.exists(caminho):
        return {}
    return json.load(open(caminho, encoding="utf-8"))


def varint(b, i):
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 0x7F) << s
        s += 7
        if not c & 0x80:
            return r, i


def remover_objetos(data, lo, hi):
    """Corta do appearances todo `object` com lo <= id < hi. Devolve (bytes, quantos).

    Só objetos (campo 1 do Appearances) entram na conta: outfit/effect/missile e os
    blocos que os outros instaladores anexam passam intactos, byte a byte.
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
            raise ValueError(f"wire type {wire} inesperado no offset {ini}")
        if campo == 1 and corpo and corpo[0] == 0x08:      # object { id = ... }
            oid, _ = varint(corpo, 1)
            if lo <= oid < hi:
                cortados += 1
                continue
        out += data[ini:i]
    return bytes(out), cortados


def anexar(path, novo, rotulo):
    """Regrava o blob desta ferramenta cortando por FAIXA DE ID, nao por endswith().

    O corte antigo casava o blob da rodada passada no FIM do arquivo. Bastava outro
    instalador anexar depois para o casamento falhar — em silencio — e o blob velho
    ficava no arquivo. Como os sprite ids sao realocados do zero a cada rodada, um id
    que saisse do map.json sobrevivia no blob velho apontando para a alocacao ANTIGA,
    ou seja, para a arte de OUTRO item: foi assim que o Mystic Bag virou Roulette Coin
    (achado em 2026-08-18, 741 objetos zumbis no arquivo).

    Os gemeos andaveis do `walkable_twin.py` (ids 60.000+) ficam fora da faixa e
    sobrevivem onde estiverem; outfits/auras/monturias nem sao objetos.
    """
    data = open(path, "rb").read()
    limpo, cortados = remover_objetos(data, FIRST_OBJECT_ID, TWIN_FIRST_ID)
    with open(path, "wb") as f:
        f.write(limpo + novo)
    print(f"  {rotulo}: {os.path.getsize(path):,} bytes "
          f"(-{cortados} objetos da rodada anterior, +{len(novo):,} bytes)")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bbox", nargs=4, type=int, required=True,
                    metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--z", nargs=2, type=int, default=[0, 15])
    ap.add_argument("--id", nargs="+", type=int, default=[],
                    help="ids do dat deles para instalar ALEM dos vistos no cache "
                         "(itens que nao aparecem no mapa, ex.: os da Game Store)")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    if not os.path.exists(PROTOC):
        sys.exit(f"protoc nao encontrado em {PROTOC} (compile o client primeiro)")

    print("lendo Rubinot.dat ...")
    _, tab, _ = RD.load()
    zs = set(range(a.z[0], a.z[1] + 1))
    print("varrendo o cache ...")
    conta = ids_da_regiao(tuple(a.bbox), zs)
    alvos = sorted({i for i in conta if i in tab} | {i for i in a.id if i in tab})
    print(f"  {len(alvos):,} itens custom em {sum(conta.values()):,} tiles"
          + (f" (+{len(a.id)} avulsos via --id)" if a.id else ""))

    # NUNCA ORFANAR: quem ja tem id nosso continua no blob, venha do bbox ou nao.
    # Sem isto, o item instalado por --id numa rodada sumia do blob da rodada seguinte
    # (bastava esquecer o --id) e virava objeto zumbi apontando para arte alheia.
    ja_instalados = {int(k) for k in carregar_mapa()}
    faltando = sorted(i for i in ja_instalados - set(alvos) if i in tab)
    if faltando:
        alvos = sorted(set(alvos) | set(faltando))
        print(f"  +{len(faltando)} ja instalados que o bbox/--id nao cobriu "
              f"(vindos do map.json)")

    # PORTA: o cache so tem a versao FECHADA (o cliente nunca viu aberta), mas o
    # Canary abre transformando no par. No dat deles a aberta e o id seguinte, com
    # `usable` + `top`. Sem trazer o par, a porta fica travada no jogo.
    # Ver tools/rubinot_doors.py, que gera a tabela que o custom_door.lua consome.
    portas = 0
    tem = set(alvos)
    for ident in list(alvos):
        it = tab[ident]
        viz = tab.get(ident + 1)
        # `not in tem` (e nao so `not in conta`): a versao aberta de uma porta pode ser
        # a FECHADA de outra, e sem isso ela entrava duas vezes na lista — dois objetos
        # com o mesmo id no appearances.
        if (0xFE in it["attrs"] and 0x0C in it["attrs"] and 0x03 not in it["attrs"]
                and viz and 0xFE in viz["attrs"] and 0x03 in viz["attrs"]
                and ident + 1 not in conta and ident + 1 not in tem):
            alvos.append(ident + 1)
            tem.add(ident + 1)
            portas += 1
    if portas:
        alvos.sort()
        print(f"  +{portas} versoes ABERTAS de porta (nao aparecem no cache)")

    # 1) celulas
    print("montando celulas ...")
    trabalho = []           # (id deles, item, [(tamanho, imagem)])
    sem_arte = []
    for ident in alvos:
        it = tab[ident]
        if tuple(it["wh"]) not in SPRITE_TYPE:
            sem_arte.append((ident, f"tamanho {it['wh']}"))
            continue
        celulas = cells_of(it)
        if all(c is None for c in celulas):
            sem_arte.append((ident, "sem sprite"))
            continue
        trabalho.append((ident, it, celulas))
    print(f"  {len(trabalho):,} itens, "
          f"{sum(len(c) for _, _, c in trabalho):,} celulas "
          f"({len(sem_arte)} descartados)")

    # 2) folhas por spritetype
    catalog = json.load(open(CATALOG, encoding="utf-8"))
    if not a.dry_run:
        # NUNCA no dry-run: a limpeza apaga as folhas do disco e o dry-run sai
        # sem gravar as novas — catalog/dat ficam apontando para arquivo morto
        # (aconteceu com o add_official_items em 2026-08-25)
        limpar_instalacao_anterior(catalog)
    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header_padrao = template[:struct.unpack("<I", template[10:14])[0]]

    por_tipo = {}
    for ident, it, celulas in trabalho:
        por_tipo.setdefault(tuple(it["wh"]), []).append((ident, it, celulas))

    proximo = FIRST_SPRITE_ID
    sprite_de = {}          # (id deles, indice da celula) -> sprite id
    folhas = []
    for wh, itens in sorted(por_tipo.items()):
        w, h = wh
        cw, ch = w * CELL, h * CELL
        colunas, linhas = SHEET_SIZE // cw, SHEET_SIZE // ch
        slots = colunas * linhas
        fila = [(ident, i, img) for ident, it, celulas in itens
                for i, img in enumerate(celulas)]
        print(f"  {w}x{h} (spritetype {SPRITE_TYPE[wh]}): {len(fila):,} celulas, "
              f"{slots} por folha")
        for inicio in range(0, len(fila), slots):
            lote = fila[inicio:inicio + slots]
            folha = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, (ident, i, img) in enumerate(lote):
                if img is not None:
                    folha.paste(img, ((slot % colunas) * cw, (slot // colunas) * ch))
                sprite_de[(ident, i)] = proximo + slot
            if not a.dry_run:
                bmp = to_cip_bmp(folha, header_padrao)
                pacote = compress_sheet(bmp)
                nome = f"sprites-{hashlib.sha256(pacote).hexdigest()}.bmp.lzma"
                open(os.path.join(THINGS, nome), "wb").write(pacote)
                folhas.append(nome)
                catalog.append({"type": "sprite", "file": nome,
                                "spritetype": SPRITE_TYPE[wh],
                                "firstspriteid": proximo,
                                "lastspriteid": proximo + slots - 1, "area": 0})
            proximo += slots
    print(f"  {len(folhas)} folhas, sprite ids {FIRST_SPRITE_ID:,}..{proximo - 1:,}")

    # 3) protobuf
    # ID ESTAVEL: reaproveita o que ja foi atribuido em execucoes anteriores. Sem isto,
    # acrescentar um item no meio empurra todos os ids seguintes — e qualquer mapa ja
    # pintado passa a apontar para o item vizinho (o mapa inteiro sai trocado).
    anterior = {int(k): v for k, v in carregar_mapa().items()}
    mapa = {}
    texto = ""
    livre = max(anterior.values(), default=FIRST_OBJECT_ID - 1) + 1
    for ident, it, celulas in trabalho:
        oid = anterior.get(ident)
        if oid is None:
            oid = livre
            livre += 1
        ids = [sprite_de[(ident, i)] for i in range(len(celulas))]
        texto += object_block(oid, it, ids, ident)
        mapa[ident] = oid
    novos = sum(1 for i in mapa if i not in anterior)
    print(f"objetos: {min(mapa.values()):,}..{max(mapa.values()):,} "
          f"({novos} novos, {len(mapa) - novos} reaproveitados)")

    if a.dry_run:
        print("(dry-run: nada gravado)")
        return

    enc = subprocess.run(
        [PROTOC, f"--proto_path={PROTO_DIR}",
         "--encode=Canary.protobuf.appearances.Appearances", "appearances.proto"],
        input=texto.encode(), capture_output=True)
    if enc.returncode != 0:
        sys.exit("protoc encode falhou:\n" + enc.stderr.decode()[:4000])
    blob = enc.stdout
    print(f"blob protobuf: {len(blob):,} bytes")

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    os.makedirs(STATE, exist_ok=True)
    json.dump(folhas, open(os.path.join(STATE, "sheets.json"), "w"))
    open(os.path.join(STATE, "last_blob.bin"), "wb").write(blob)
    json.dump({str(k): v for k, v in mapa.items()},
              open(os.path.join(STATE, "map.json"), "w"), indent=1)

    print("appearances:")
    anexar(find_client_appearances(), blob, "client")
    if os.path.exists(SERVER_DAT):
        anexar(SERVER_DAT, blob, "server")

    if sem_arte:
        print(f"descartados {len(sem_arte)}: {sem_arte[:6]}")
    print(f"\nmapa id deles -> id nosso: {os.path.join(STATE, 'map.json')}")
    print("agora: python tools/otdh_to_otbm.py ... --custom-map "
          + os.path.join(STATE, "map.json"))


if __name__ == "__main__":
    main()

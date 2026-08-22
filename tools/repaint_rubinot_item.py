#!/usr/bin/env python3
"""Repinta um item OFICIAL nosso com a arte que o RubinOT deu para o MESMO id.

Eles nao so acrescentam item custom (`add_rubinot_items.py`, ids 54.267+): tambem
**trocam a arte de 133 ids oficiais** no `Rubinot.dat`. Sao ~128 arvores/arbustos/
flores (a repaginacao da vegetacao deles) e 5 pecas de loja/UI — `premium scroll`
(14758), `Tibia coins` (22118), `decoration kit` (23398), `gold pouch`/Loot Pouch
(23721) e `Tibia Coin` (37317). Todas moram num bloco no fim do `.spr` deles, sprite
id >= 1.169.000 (uma gold coin normal fica em 552.734) — e e assim que se acha a lista:

    python tools/repaint_rubinot_item.py --listar

Instalar (idempotente; roda quantas vezes quiser):

    python tools/repaint_rubinot_item.py --id 23721
    python tools/repaint_rubinot_item.py --id 23721 --reverter

## Como funciona, e por que NAO e o add_rubinot_items.py

O `add_rubinot_items.py` CRIA objeto novo a partir do zero, com as flags derivadas do
dat deles. Aqui o objeto ja existe e e oficial: ele carrega `market`, `container`,
`cumulative`, `bounding_box_per_direction`, nome, tudo o que o nosso datapack e o
protocolo esperam. Entao a troca e cirurgica — **so o `sprite_info`**:

- `sprite_id` (campo 5) aponta para as folhas novas;
- `animation` (campo 6) sai das fases/duracoes do dat deles (16 quadros no Loot Pouch);
- `pattern_*`/`layers` (campos 1-4) vem do dat deles, porque a arte pode ter tamanho
  diferente da oficial;
- todo o RESTO do objeto (flags, nome, market, bounding box) fica intacto, byte a byte.

Faixa de sprite id: **1.000.000+**, uma banda so desta ferramenta. As outras faixas em
uso sao 289.768-401.143 (`add_outfit.py`/`add_mount.py`), 500.000-899.999
(`add_rubinot_items.py`) e 900.000+ (`add_aura.py`, que poda pelo proprio state e nao
encosta aqui). Nenhum dos tres varre acima de 1.000.000 — foi conferido antes de
escolher a faixa.

O original de cada objeto trocado fica em `tools/rubinot_items/repaint.json`, entao
`--reverter` devolve a arte oficial sem precisar de backup do arquivo inteiro.
"""

import argparse
import base64
import hashlib
import io
import json
import os
import re
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

import rubinot_dat as RD                                              # noqa: E402
from add_rubinot_items import (CELL, SHEET_SIZE, SPRITE_TYPE, THINGS,  # noqa: E402
                               CATALOG, SERVER_DAT, STATE, cells_of, varint)
from add_outfit import (compress_sheet, decompress_sheet,             # noqa: E402
                        find_client_appearances, to_cip_bmp)

FIRST_SPRITE_ID = 1_000_000       # banda so desta ferramenta (ver docstring)
LAST_SPRITE_ID = 1_999_999        # teto da banda: de 2.000.000 pra cima e das
                                  # montarias/pegadas (tools/mounts/add_mount.py).
                                  # Sem esse teto a limpeza daqui levava as folhas
                                  # delas junto — foi o que aconteceu em 2026-08-22
CUSTOM_ART_FROM = 1_169_000       # no .spr DELES, onde comeca o bloco repintado
ESTADO = os.path.join(STATE, "repaint.json")


# ------------------------------------------------------------------ protobuf
def campos(buf):
    """Itera (numero, wire, fatia crua incluindo a chave) do protobuf `buf`."""
    i = 0
    while i < len(buf):
        ini = i
        chave, i = varint(buf, i)
        numero, wire = chave >> 3, chave & 7
        if wire == 2:
            ln, i = varint(buf, i)
            corpo = buf[i:i + ln]
            i += ln
        elif wire == 0:
            valor, i = varint(buf, i)
            corpo = valor
        elif wire == 5:
            corpo = buf[i:i + 4]
            i += 4
        elif wire == 1:
            corpo = buf[i:i + 8]
            i += 8
        else:
            raise ValueError(f"wire type {wire} inesperado")
        yield numero, wire, corpo, buf[ini:i]


def tag(numero, wire):
    return escrever_varint((numero << 3) | wire)


def escrever_varint(v):
    out = bytearray()
    while True:
        b = v & 0x7F
        v >>= 7
        out.append(b | (0x80 if v else 0))
        if not v:
            return bytes(out)


def campo_bytes(numero, corpo):
    return tag(numero, 2) + escrever_varint(len(corpo)) + corpo


def campo_uint(numero, valor):
    return tag(numero, 0) + escrever_varint(valor)


def animacao(item):
    """SpriteAnimation com as fases/duracoes do dat deles."""
    corpo = campo_uint(1, 0)                       # default_start_phase
    corpo += campo_uint(2, 1)                      # synchronized
    corpo += campo_uint(3, 0)                      # random_start_phase
    corpo += campo_uint(4, 0)                      # loop_type = INFINITE (o enum e 0)
    corpo += campo_uint(5, 0)                      # loop_count
    for i in range(item["phases"]):
        dmin, dmax = (item["durations"][i] if i < len(item["durations"])
                      else (300, 300))
        corpo += campo_bytes(6, campo_uint(1, dmin) + campo_uint(2, dmax))
    return corpo


def novo_sprite_info(original, item, sprite_ids):
    """Troca sprite_id/animation/pattern no SpriteInfo, preservando o resto.

    Preservar importa: `bounding_square` e `bounding_box_per_direction` sao o que o
    client usa para nao cortar a arte que passa do tile, e `is_opaque` decide se ele
    pode pular o desenho do que esta atras.
    """
    px, py, pz = item["pat"]
    saida = (campo_uint(1, px) + campo_uint(2, py) + campo_uint(3, pz)
             + campo_uint(4, item["layers"]))
    saida += b"".join(campo_uint(5, s) for s in sprite_ids)
    if item["phases"] > 1:
        saida += campo_bytes(6, animacao(item))
    for numero, _, _, cru in campos(original):
        if numero not in (1, 2, 3, 4, 5, 6):
            saida += cru
    return saida


def repintar_objeto(objeto, item, sprite_ids):
    """Devolve o objeto com o sprite_info do PRIMEIRO frame_group trocado."""
    saida = b""
    trocou = False
    for numero, _, corpo, cru in campos(objeto):
        if numero == 2 and not trocou:                       # frame_group
            fg = b""
            for n2, _, c2, cru2 in campos(corpo):
                if n2 == 3:                                  # sprite_info
                    fg += campo_bytes(3, novo_sprite_info(c2, item, sprite_ids))
                    trocou = True
                else:
                    fg += cru2
            saida += campo_bytes(2, fg)
        else:
            saida += cru
    if not trocou:
        raise ValueError("objeto sem sprite_info")
    return saida


def sprites_de(objeto):
    """sprite ids do primeiro frame_group — serve para saber se ja foi repintado."""
    out = []
    for numero, _, corpo, _ in campos(objeto):
        if numero != 2:
            continue
        for n2, _, c2, _ in campos(corpo):
            if n2 == 3:
                out += [v for n3, w3, v, _ in campos(c2) if n3 == 5 and w3 == 0]
        break
    return out


def objetos(data):
    """[(id, inicio, fim)] de cada `object` do appearances, na ordem do arquivo."""
    out = []
    i = 0
    while i < len(data):
        ini = i
        chave, i = varint(data, i)
        numero, wire = chave >> 3, chave & 7
        if wire == 2:
            ln, i = varint(data, i)
            corpo = data[i:i + ln]
            i += ln
            if numero == 1 and corpo and corpo[0] == 0x08:
                oid, _ = varint(corpo, 1)
                out.append((oid, ini, i))
        elif wire == 0:
            _, i = varint(data, i)
        elif wire == 5:
            i += 4
        elif wire == 1:
            i += 8
        else:
            raise ValueError(f"wire type {wire} inesperado no offset {ini}")
    return out


def trocar_objeto(data, oid, corpo_novo):
    """Reescreve o objeto `oid` no lugar. Ultima ocorrencia vence, que e a que o
    client enxerga quando ha duplicata."""
    achados = [(i, f) for o, i, f in objetos(data) if o == oid]
    if not achados:
        raise ValueError(f"objeto {oid} nao existe no appearances")
    ini, fim = achados[-1]
    return data[:ini] + campo_bytes(1, corpo_novo) + data[fim:]


def objeto_de(data, oid):
    achados = [(i, f) for o, i, f in objetos(data) if o == oid]
    if not achados:
        return None
    ini, fim = achados[-1]
    for numero, _, corpo, _ in campos(data[ini:fim]):
        if numero == 1:
            return corpo
    return None


# ------------------------------------------------------------------ folhas
def montar_folhas(trabalho, catalog, dry_run):
    """Grava as folhas CIP. Devolve {(id, indice da celula): sprite id} e os nomes."""
    template_name = next(n for n in sorted(os.listdir(THINGS))
                         if n.startswith("sprites-") and n.endswith(".bmp.lzma"))
    template = decompress_sheet(open(os.path.join(THINGS, template_name), "rb").read())
    header_padrao = template[:struct.unpack("<I", template[10:14])[0]]

    por_tipo = {}
    for ident, it, celulas in trabalho:
        por_tipo.setdefault(tuple(it["wh"]), []).append((ident, it, celulas))

    proximo = FIRST_SPRITE_ID
    sprite_de, folhas = {}, []
    for wh, itens in sorted(por_tipo.items()):
        w, h = wh
        cw, ch = w * CELL, h * CELL
        colunas, linhas = SHEET_SIZE // cw, SHEET_SIZE // ch
        slots = colunas * linhas
        fila = [(ident, i, img) for ident, it, celulas in itens
                for i, img in enumerate(celulas)]
        print(f"  {w}x{h} (spritetype {SPRITE_TYPE[wh]}): {len(fila):,} celulas")
        for inicio in range(0, len(fila), slots):
            lote = fila[inicio:inicio + slots]
            folha = Image.new("RGBA", (SHEET_SIZE, SHEET_SIZE), (0, 0, 0, 0))
            for slot, (ident, i, img) in enumerate(lote):
                if img is not None:
                    folha.paste(img, ((slot % colunas) * cw, (slot // colunas) * ch))
                sprite_de[(ident, i)] = proximo + slot
            if not dry_run:
                pacote = compress_sheet(to_cip_bmp(folha, header_padrao))
                nome = f"sprites-{hashlib.sha256(pacote).hexdigest()}.bmp.lzma"
                open(os.path.join(THINGS, nome), "wb").write(pacote)
                folhas.append(nome)
                catalog.append({"type": "sprite", "file": nome,
                                "spritetype": SPRITE_TYPE[wh],
                                "firstspriteid": proximo,
                                "lastspriteid": proximo + slots - 1, "area": 0})
            proximo += slots
    return sprite_de, folhas


def ler_estado():
    if os.path.exists(ESTADO):
        return json.load(open(ESTADO, encoding="utf-8"))
    return {"sheets": [], "originais": {}}


def limpar_folhas(estado, catalog):
    for nome in estado.get("sheets", []):
        p = os.path.join(THINGS, nome)
        if os.path.exists(p):
            os.remove(p)
    antigas = set(estado.get("sheets", []))
    catalog[:] = [e for e in catalog
                  if e.get("file") not in antigas
                  and not (FIRST_SPRITE_ID <= e.get("firstspriteid", -1) <= LAST_SPRITE_ID)]


def gravar(path, data, rotulo):
    with open(path, "wb") as f:
        f.write(data)
    print(f"  {rotulo}: {os.path.getsize(path):,} bytes")


def alvos_possiveis(tab):
    return sorted(i for i, it in tab.items()
                  if i <= 54266 and it["spr"] and it["spr"][0] >= CUSTOM_ART_FROM)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--id", nargs="+", type=int, default=[],
                    help="ids oficiais a repintar (o id e o mesmo nos dois lados)")
    ap.add_argument("--listar", action="store_true",
                    help="so lista os ids oficiais que eles repintaram")
    ap.add_argument("--reverter", action="store_true",
                    help="devolve a arte oficial dos ids ja repintados")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    print("lendo Rubinot.dat ...")
    _, tab, _ = RD.load()

    if a.listar:
        nomes = {}
        xml = open(os.path.join(REPO, "server", "data", "items", "items.xml"),
                   encoding="utf-8", errors="replace").read()
        for m in re.finditer(r'<item id="(\d+)"[^>]*name="([^"]*)"', xml):
            nomes.setdefault(int(m.group(1)), m.group(2))
        alvos = alvos_possiveis(tab)
        print(f"{len(alvos)} ids oficiais com arte propria no dat deles:")
        for i in alvos:
            print(f"  {i:>6} {nomes.get(i, '(fora do items.xml)'):<34} "
                  f"{tab[i]['phases']:>3} quadros  {tab[i]['wh']}")
        return

    estado = ler_estado()
    catalog = json.load(open(CATALOG, encoding="utf-8"))
    cli, srv = find_client_appearances(), SERVER_DAT
    dados = {cli: open(cli, "rb").read()}
    if os.path.exists(srv):
        dados[srv] = open(srv, "rb").read()

    if a.reverter:
        if not estado["originais"]:
            sys.exit("nada repintado")
        for oid, b64 in estado["originais"].items():
            corpo = base64.b64decode(b64)
            for p in dados:
                dados[p] = trocar_objeto(dados[p], int(oid), corpo)
            print(f"  {oid}: arte oficial de volta")
        limpar_folhas(estado, catalog)
        if not a.dry_run:
            json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
            for p, d in dados.items():
                gravar(p, d, "client" if p == cli else "server")
            json.dump({"sheets": [], "originais": {}},
                      open(ESTADO, "w", encoding="utf-8"), indent=1)
        return

    # IDEMPOTENTE: repinta sempre o conjunto inteiro (o ja instalado + o novo), porque
    # as folhas sao regravadas do zero e os sprite ids realocados — deixar um objeto de
    # fora e o que fez o Mystic Bag virar Roulette Coin. Ver [[rubinot-itens-custom-port]].
    ids = sorted({int(i) for i in estado["originais"]} | set(a.id))
    if not ids:
        sys.exit("nada a fazer: passe --id (ou --listar para ver os candidatos)")
    fora = [i for i in ids if i not in tab or not tab[i]["spr"]]
    if fora:
        sys.exit(f"sem entrada no dat deles: {fora}")
    magros = [i for i in ids if tab[i]["spr"][0] < CUSTOM_ART_FROM]
    if magros:
        print(f"  AVISO: {magros} usam sprite abaixo de {CUSTOM_ART_FROM:,} "
              f"— provavelmente e a arte OFICIAL, nao uma repintura deles")

    print("montando celulas ...")
    trabalho = []
    for ident in ids:
        it = tab[ident]
        if tuple(it["wh"]) not in SPRITE_TYPE:
            sys.exit(f"{ident}: tamanho {it['wh']} sem spritetype")
        celulas = cells_of(it)
        if all(c is None for c in celulas):
            sys.exit(f"{ident}: nenhum sprite encontrado em RubinOT-Sprites")
        faltando = sum(1 for c in celulas if c is None)
        print(f"  {ident}: {len(celulas)} celulas"
              + (f" ({faltando} sem arquivo de sprite)" if faltando else ""))
        trabalho.append((ident, it, celulas))

    limpar_folhas(estado, catalog)
    sprite_de, folhas = montar_folhas(trabalho, catalog, a.dry_run)

    originais = dict(estado["originais"])
    for ident, it, celulas in trabalho:
        ids_sprite = [sprite_de[(ident, i)] for i in range(len(celulas))]
        original = originais.get(str(ident))
        for p in dados:
            atual = objeto_de(dados[p], ident)
            if atual is None:
                sys.exit(f"{ident}: objeto nao existe em {p}")
            if original is None:
                # GUARDA: se o repaint.json se perder, o objeto lido aqui ja e o
                # REPINTADO — grava-lo como "original" tornaria o --reverter um no-op
                # que mantem a arte deles para sempre. Os sprite ids denunciam.
                if any(s >= FIRST_SPRITE_ID for s in sprites_de(atual)):
                    sys.exit(f"{ident}: ja esta repintado e o original nao esta em "
                             f"{ESTADO} — restaure o arquivo (esta versionado) ou "
                             f"recupere o objeto oficial de um appearances limpo")
                original = base64.b64encode(atual).decode()
            dados[p] = trocar_objeto(dados[p], ident,
                                     repintar_objeto(base64.b64decode(original),
                                                     it, ids_sprite))
        originais[str(ident)] = original
        print(f"  {ident}: {len(ids_sprite)} sprites "
              f"({ids_sprite[0]:,}..{ids_sprite[-1]:,}), {it['phases']} quadros")

    if a.dry_run:
        print("(dry-run: nada gravado)")
        return

    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), indent=2)
    for p, d in dados.items():
        gravar(p, d, "client" if p == cli else "server")
    json.dump({"sheets": folhas, "originais": originais},
              open(ESTADO, "w", encoding="utf-8"), indent=1)
    print(f"\nestado: {ESTADO}")
    print("publicar: docker restart otbr-server-1 (o appearances e bind mount)")


if __name__ == "__main__":
    main()

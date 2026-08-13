#!/usr/bin/env python3
"""Cria um GEMEO ANDAVEL de um item: mesma arte, sem a flag `unpass`.

Para que serve: a Thais do RubinOT deita peca decorativa por cima do chao (o piso dos
guiches de NPC leva o 2187, "artificial tiles"). No appearances oficial esse item tem
`unpass`, e o Canary copia isso para `blockSolid` — entao o NPC nasce preso e fica
estatico (o Naji perdeu os 4 SQM do balcao dele; o Benjamin, os 2). No servidor do
RubinOT aquele tile anda.

Marcar `blocking=false` no items.xml resolveria, mas o 2187 e usado **27.695 vezes** no
resto do mapa (Venore, Ankrahmun, ilhas) como bloqueio de verdade — liberar por id abre
buraco no mundo inteiro. Entao: clona o objeto no appearances com um id novo, identico
byte a byte menos o `unpass`, e troca SO os tiles que precisam andar.

    python tools/walkable_twin.py --id 2187                       # cria/reusa o gemeo
    python tools/walkable_twin.py --id 2187 --patch \\
        --map server/data-otservbr-global/world/otservbr.otbm \\
        --tile 32342,32228,7 --tile 32342,32230,7 ...

Como a arte e a MESMA (o clone aponta para os mesmos sprite_id), nao ha folha nova para
gerar nem manifest para refazer por causa de sprite — mas o appearances muda, entao o
client publicado precisa do arquivo novo.

## Ordem em relacao ao add_rubinot_items.py

Os dois anexam blob ao fim do appearances. Este guarda o proprio em
`tools/rubinot_items/twins_blob.bin` e o retira antes de reescrever, e o
`add_rubinot_items.py` tira este blob antes de mexer no dele e o recoloca no fim — ou
seja, pode rodar os dois em qualquer ordem. Ids dos gemeos comecam em 60.000, bem acima
da faixa dos itens custom (54.267..55.002), para nunca colidirem.
"""

import argparse
import json
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "outfits"))

from add_outfit import find_client_appearances                    # noqa: E402
from otbm_minimap import Reader                                   # noqa: E402

SERVER_DAT = os.path.join(REPO, "server", "data", "items", "appearances.dat")
STATE = os.path.join(HERE, "rubinot_items")
TWINS = os.path.join(STATE, "twins.json")
TWIN_BLOB = os.path.join(STATE, "twins_blob.bin")

FIRST_TWIN_ID = 60_000
F_ID, F_FLAGS = 1, 3            # Appearance.id, Appearance.flags
F_UNPASS = 13                   # AppearanceFlags.unpass


# ------------------------------------------------------------------ protobuf
def varint(v):
    out = bytearray()
    while True:
        b = v & 0x7F
        v >>= 7
        out.append(b | (0x80 if v else 0))
        if not v:
            return bytes(out)


def campos(buf):
    """[(numero, tipo, bytes_do_valor)] na ordem em que aparecem."""
    i, out = 0, []
    while i < len(buf):
        chave, i = leia_varint(buf, i)
        num, tipo = chave >> 3, chave & 7
        if tipo == 0:
            v, j = leia_varint(buf, i)
            out.append((num, tipo, buf[i:j]))
            i = j
        elif tipo == 2:
            n, j = leia_varint(buf, i)
            out.append((num, tipo, buf[j:j + n]))
            i = j + n
        elif tipo == 5:
            out.append((num, tipo, buf[i:i + 4])); i += 4
        elif tipo == 1:
            out.append((num, tipo, buf[i:i + 8])); i += 8
        else:
            raise ValueError(f"wire type {tipo}")
    return out


def leia_varint(buf, i):
    v, s = 0, 0
    while True:
        b = buf[i]; i += 1
        v |= (b & 0x7F) << s
        if not b & 0x80:
            return v, i
        s += 7


def escreva(num, tipo, valor):
    cab = varint((num << 3) | tipo)
    if tipo == 2:
        return cab + varint(len(valor)) + valor
    return cab + valor


def remonta(cs):
    return b"".join(escreva(*c) for c in cs)


# ------------------------------------------------------------------ clone
def acha_objeto(data, ident):
    """Bytes da submensagem do objeto `ident` no appearances (campo 1 da raiz)."""
    for num, tipo, val in campos(data):
        if num != 1 or tipo != 2:
            continue
        for n2, t2, v2 in campos(val):
            if n2 == F_ID and t2 == 0:
                if leia_varint(v2, 0)[0] == ident:
                    return val
                break
    return None


def clone(objeto, novo_id):
    """O mesmo objeto com id novo e SEM unpass."""
    saida = []
    for num, tipo, val in campos(objeto):
        if num == F_ID and tipo == 0:
            saida.append((num, tipo, varint(novo_id)))
        elif num == F_FLAGS and tipo == 2:
            fl = [c for c in campos(val) if c[0] != F_UNPASS]
            saida.append((num, tipo, remonta(fl)))
        else:
            saida.append((num, tipo, val))
    return escreva(1, 2, remonta(saida))


def anexar(path, antigo, novo, rotulo):
    data = open(path, "rb").read()
    if antigo and data.endswith(antigo):
        data = data[:-len(antigo)]
    with open(path, "wb") as f:
        f.write(data + novo)
    print(f"  {rotulo}: {os.path.getsize(path):,} bytes (+{len(novo):,})")


# ------------------------------------------------------------------ mapa
def troca_no_mapa(caminho, alvos, aplicar):
    """Troca o id do item nos tiles pedidos. alvos = {(x,y,z): (de, para)}."""
    d = bytearray(open(caminho, "rb").read())
    r = Reader(bytes(d))
    trocas = []
    i = 4 + 1
    i = r.node_props_end(i + 1); i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == 0xFE:
        i += 1
        if d[i] != 4:
            i = r.skip_node(i + 1); continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if not any(bx <= x < bx + 256 and by <= y < by + 256 and z == bz
                   for x, y, z in alvos):
            i = r.skip_node(i + 1); continue
        i = pe
        while i < len(d) and d[i] == 0xFE:
            i += 1
            if d[i] not in (5, 14):
                i = r.skip_node(i + 1); continue
            tp = r.node_props_end(i + 1)
            tpr = r.unescape(i + 1, tp)
            gx, gy = bx + tpr[0], by + tpr[1]
            quero = alvos.get((gx, gy, bz))
            i = tp
            while i < len(d) and d[i] == 0xFE:
                ini = i; i += 1
                if d[i] == 6 and quero:
                    # o id fica nos 2 primeiros bytes das props, ja fora do escape
                    # (0xFE/0xFD nunca caem ai para os ids em jogo, mas conferimos)
                    a, b = d[i + 1], d[i + 2]
                    if 0xFD not in (a, b) and struct.unpack("<H", bytes((a, b)))[0] == quero[0]:
                        novo = struct.pack("<H", quero[1])
                        if 0xFD in novo or 0xFE in novo or 0xFF in novo:
                            raise SystemExit(f"id {quero[1]} precisa de escape")
                        d[i + 1:i + 3] = novo
                        trocas.append((gx, gy, bz, quero[0], quero[1]))
                i = r.skip_node(ini + 1)
            if i < len(d) and d[i] == 0xFF:
                i += 1
        if i < len(d) and d[i] == 0xFF:
            i += 1
    for t in trocas[:8]:
        print(f"  ({t[0]},{t[1]},{t[2]}): {t[3]} -> {t[4]}")
    if len(trocas) > 8:
        print(f"  ... {len(trocas)} trocas no total")
    if not trocas:
        print("  nenhum tile casou")
        return
    saida = caminho + ".novo"
    open(saida, "wb").write(bytes(d))
    print(f"-> {saida}")
    if aplicar:
        shutil.move(caminho, caminho + ".bak3")
        shutil.move(saida, caminho)
        print("aplicado")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--id", action="append", type=int, required=True,
                    help="id do item a clonar (pode repetir)")
    ap.add_argument("--patch", action="store_true", help="tambem troca no mapa")
    ap.add_argument("--map")
    ap.add_argument("--tile", action="append", default=[], metavar="X,Y,Z")
    ap.add_argument("--tiles-file", help="um X,Y,Z por linha")
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    os.makedirs(STATE, exist_ok=True)
    gemeos = {int(k): v for k, v in json.load(open(TWINS)).items()} \
        if os.path.exists(TWINS) else {}

    cliente = find_client_appearances()
    antigo = open(TWIN_BLOB, "rb").read() if os.path.exists(TWIN_BLOB) else b""
    base = open(cliente, "rb").read()
    if antigo and base.endswith(antigo):
        base = base[:-len(antigo)]

    livre = max(list(gemeos.values()) + [FIRST_TWIN_ID - 1]) + 1
    blob = b""
    for ident in a.id:
        obj = acha_objeto(base, ident)
        if obj is None:
            raise SystemExit(f"item {ident} nao existe no appearances")
        if ident not in gemeos:
            gemeos[ident] = livre
            livre += 1
        blob += clone(obj, gemeos[ident])
        print(f"item {ident} -> gemeo andavel {gemeos[ident]}")

    # os gemeos de execucoes anteriores tambem entram (o blob e reescrito inteiro)
    for ident, oid in gemeos.items():
        if ident in a.id:
            continue
        obj = acha_objeto(base, ident)
        if obj is not None:
            blob += clone(obj, oid)

    json.dump({str(k): v for k, v in gemeos.items()}, open(TWINS, "w"), indent=1)
    open(TWIN_BLOB, "wb").write(blob)
    print("appearances:")
    anexar(cliente, antigo, blob, "client")
    if os.path.exists(SERVER_DAT):
        anexar(SERVER_DAT, antigo, blob, "server")

    if a.patch:
        tiles = list(a.tile)
        if a.tiles_file:
            tiles += [l.strip() for l in open(a.tiles_file) if l.strip()]
        if not a.map or not tiles:
            raise SystemExit("--patch precisa de --map e --tile/--tiles-file")
        alvos = {}
        for t in tiles:
            x, y, z = (int(v) for v in t.split(","))
            for ident in a.id:
                alvos[(x, y, z)] = (ident, gemeos[ident])
        print(f"\nmapa ({len(alvos)} tiles):")
        troca_no_mapa(a.map, alvos, a.aplicar)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Importa a mobilia do RubinOT para dentro das casas, na tabela `tile_store`.

Por que existe: o Canary RECUSA item movivel que venha do `.otbm` dentro de casa —
`io/iomap.cpp` loga "Movable item with ID: X, in house: Y" e nao adiciona. Ele espera
esses itens no banco, porque no jogo eles sao mobilia do DONO, nao conteudo do mapa. E
o que o cache do RubinOT capturou dentro das casas e exatamente isso: o que o jogador
colocou. Entao o lugar certo deles aqui e o `tile_store`.

    python tools/rubinot_house_items.py --dry-run     # mostra o que faria
    python tools/rubinot_house_items.py               # faz backup e aplica

A fonte e o proprio log do servidor: ele lista id, casa e posicao de cada item que
descartou, o que dispensa recalcular qualquer coisa. Rode DEPOIS de subir o servidor
com o mapa novo.

## Formato (io/iomapserialize.cpp)

Uma linha por TILE: `[u16 x][u16 y][u8 z][u32 qtd]` e, por item, `[u16 id][atributos][0x00]`.
Item simples nao tem atributo, entao sao 3 bytes. O `saveTile` monta a lista com
push_front, ou seja grava do topo para a base — este script faz igual.
"""

import argparse
import os
import re
import struct
import subprocess
import sys
from collections import defaultdict, OrderedDict

LINHA = re.compile(r"Movable item with ID: (\d+), in house: (\d+), "
                   r"at position: x (\d+), y (\d+), z (\d+)")
DB = "otbr-db-1"
SERVIDOR = "otbr-server-1"


def sql(comando, entrada=None):
    """Roda SQL no container do banco."""
    cmd = ["docker", "exec", "-i", DB, "sh", "-c",
           f'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" canary {comando}']
    r = subprocess.run(cmd, input=entrada, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"SQL falhou: {r.stderr.strip()[:400]}")
    return r.stdout


def do_log():
    """[(casa, x, y, z, id)] do ULTIMO boot, na ordem de carga (base -> topo).

    So o ultimo: `docker logs` guarda a historia inteira e cada reinicio repete as
    mesmas linhas. Lendo tudo, o mesmo item entrava 2x, 3x... e no jogo aparecia
    empilhado no mesmo SQM.
    """
    r = subprocess.run(["docker", "logs", SERVIDOR], capture_output=True, text=True,
                       errors="ignore")
    texto = r.stdout + r.stderr
    marca = texto.rfind("Canary - Version")          # inicio do ultimo boot
    if marca > 0:
        texto = texto[marca:]
    out = []
    for m in LINHA.finditer(texto):
        ident, casa, x, y, z = (int(g) for g in m.groups())
        out.append((casa, x, y, z, ident))
    return out


ATTR_CONTAINER_ITEMS = 23        # items/items_definitions.hpp


def containers():
    """Ids com a flag `container` no nosso appearances (oficiais + importados)."""
    import glob
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from automap_colors import fields
    caminho = glob.glob(os.path.join(
        os.path.dirname(os.path.abspath(__file__)), "..", "client", "data", "things",
        "1525", "appearances-*.dat"))[0]
    data = open(caminho, "rb").read()
    out = set()
    for num, val in fields(data):
        if num != 1:
            continue
        oid = None
        tem = False
        for fnum, fval in fields(val):
            if fnum == 1:
                oid = fval
            elif fnum == 3:
                for gnum, _ in fields(fval):
                    if gnum == 5:            # AppearanceFlags.container
                        tem = True
        if oid and tem:
            out.add(oid)
    return out


def blob(x, y, z, ids, conteiner):
    """O blob de um tile. Itens do topo para a base, como o saveTile grava.

    Item container precisa do ATTR_CONTAINER_ITEMS: o `unserializeAttr` para nele e
    o `loadContainer` conta os filhos a partir dali. Sem isso o Canary loga
    "Deserialization error for container item" e larga o resto do tile.
    """
    b = struct.pack("<HHBI", x, y, z, len(ids))
    for i in reversed(ids):
        b += struct.pack("<H", i)
        if i in conteiner:
            b += bytes([ATTR_CONTAINER_ITEMS]) + struct.pack("<I", 0)   # vazio
        b += b"\x00"                          # fim de atributos
    return b


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--backup", default=os.path.join(
        os.path.dirname(os.path.abspath(__file__)), "rubinot_items", "tile_store.sql"))
    a = ap.parse_args()

    itens = do_log()
    if not itens:
        sys.exit("nenhum item descartado no log — o servidor foi reiniciado depois "
                 "de aplicar? rode o servidor com o mapa novo e tente de novo")

    tiles = OrderedDict()
    por_casa = defaultdict(int)
    for casa, x, y, z, ident in itens:
        tiles.setdefault((casa, x, y, z), []).append(ident)
        por_casa[casa] += 1
    print(f"{len(itens):,} itens em {len(tiles):,} tiles de {len(por_casa)} casas")
    for casa, n in sorted(por_casa.items(), key=lambda kv: -kv[1])[:6]:
        print(f"  casa {casa}: {n:,} itens")

    casas = sorted(por_casa)
    lista = ",".join(str(c) for c in casas)
    atuais = sql(f'-N -e "SELECT COUNT(*) FROM tile_store WHERE house_id IN ({lista});"')
    print(f"linhas que essas casas ja tem no banco: {atuais.strip()} (serao substituidas)")

    conteiner = containers()
    nc = sum(1 for _, ids in tiles.items() for i in ids if i in conteiner)
    print(f"itens container (levam ATTR_CONTAINER_ITEMS): {nc:,}")
    valores = []
    for (casa, x, y, z), ids in tiles.items():
        valores.append(f"({casa},X'{blob(x, y, z, ids, conteiner).hex()}')")

    if a.dry_run:
        print(f"\n(dry-run) geraria {len(valores):,} linhas. Exemplo:")
        print("  INSERT INTO tile_store (house_id, data) VALUES " + valores[0] + ";")
        return

    os.makedirs(os.path.dirname(a.backup), exist_ok=True)
    print(f"backup -> {a.backup}")
    # --hex-blob e captura em BYTES: a tabela e blob binario e o dump nao decodifica
    # como texto (estoura em UnicodeDecodeError no meio do backup).
    dump = subprocess.run(
        ["docker", "exec", DB, "sh", "-c",
         'mariadb-dump --hex-blob -uroot -p"$MARIADB_ROOT_PASSWORD" canary tile_store'],
        capture_output=True)
    if dump.returncode != 0:
        sys.exit(f"backup falhou: {dump.stderr[:300]!r}")
    with open(a.backup, "wb") as f:
        f.write(dump.stdout)
    print(f"  {len(dump.stdout):,} bytes")

    # O SERVIDOR PRECISA ESTAR PARADO. No shutdown ele roda Map::save(), que faz
    # `DELETE FROM tile_store` e regrava a tabela inteira a partir da memoria — e
    # apaga tudo o que a gente inserir com ele no ar.
    subprocess.run(["docker", "stop", SERVIDOR], capture_output=True)
    print(f"{SERVIDOR} parado (o save de shutdown apagaria o insert)")

    script = [f"DELETE FROM tile_store WHERE house_id IN ({lista});"]
    for i in range(0, len(valores), 200):
        script.append("INSERT INTO tile_store (house_id, data) VALUES "
                      + ",".join(valores[i:i + 200]) + ";")
    sql("", "\n".join(script))
    total = sql('-N -e "SELECT COUNT(*) FROM tile_store;"').strip()
    print(f"{len(valores):,} tiles gravados (tabela agora com {total} linhas)")

    subprocess.run(["docker", "start", SERVIDOR], capture_output=True)
    print(f"{SERVIDOR} subindo — o loadHouseItems le no boot")


if __name__ == "__main__":
    main()

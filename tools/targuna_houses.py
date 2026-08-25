#!/usr/bin/env python3
"""Registra as duas casas oficiais de Targuna no .otbm e no otservbr-house.xml.

Os dados vieram do staticdata.dat do client oficial da CipSoft (secao 4, 995 casas):
"Targuna Cottage 1" (clientid 101, entrada 31966,31911,7) e "Targuna Cottage 2"
(clientid 102, entrada 31940,31886,7), cidade Thais (townid 8 no nosso mapa).
Os tiles de cada casa sairam de flood fill nos predios via ponte do RME
(interior + tiles de porta; a Cottage 1 oficial tem 89 sqm porque inclui um porao
que a replica do RubinOT nao ligou ao predio — aqui ficam os 68 alcancaveis).

    python tools/targuna_houses.py                # dry-run (grava .novo, nao troca)
    python tools/targuna_houses.py --aplicar      # troca (original vira .bak-houses)

No .otbm, cada tile listado vira OTBM_HOUSETILE (type 14: dx dy u32 houseid) e o
item de porta do tile ganha o atributo OTBM_ATTR_HOUSEDOORID (0x0E, u8) — sem ele
o server nao registra a porta na casa e o look diz "You see an open door" em vez
de "Nobody owns this house" (a pendencia conhecida da pintura via editor).
A mesma coordenada pode aparecer em VARIOS nos de area (ver otbm_merge.py) — todas
as ocorrencias sao convertidas. Rodar DEPOIS de salvar o mapa no editor.
"""

import argparse
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from otbm_minimap import Reader                          # noqa: E402

NODE_START, NODE_END, ESCAPE = 0xFE, 0xFF, 0xFD
OTBM_TILE_AREA, OTBM_TILE, OTBM_ITEM, OTBM_HOUSETILE = 4, 5, 6, 14
ATTR_HOUSEDOORID = 0x0E
AREA = 256

MAPA = os.path.join(HERE, "..", "server", "data-otservbr-global", "world",
                    "otservbr.otbm")
HOUSEXML = os.path.join(HERE, "..", "server", "data-otservbr-global", "world",
                        "otservbr-house.xml")

# (houseid, nome, clientid, entry, rent, beds, tiles, portas {(x,y,z): (itemid, doorid)})
# rent/beds/entrada = staticdata oficial; sqm = contagem real dos tiles daqui.
C1_TILES = (
    [(31963, 31911, 7), (31969, 31912, 7)]
    + [(x, y, 7) for x in range(31964, 31969) for y in range(31908, 31915)]
    + [(31966, 31912, 6)]
    + [(x, y, 6) for x in range(31964, 31969) for y in range(31908, 31915)
       if y != 31912]
)
C1_PORTAS = {
    (31963, 31911, 7): (1639, 1),
    (31969, 31912, 7): (1639, 2),
    (31966, 31912, 6): (1641, 3),
}
C2_TILES = (
    [(31938, 31884, 7), (31940, 31889, 7)]
    + [(x, y, 7) for x in range(31937, 31943) for y in range(31881, 31889)
       if y != 31884]
    + [(x, y, 6) for x in range(31937, 31943) for y in range(31885, 31889)]
)
C2_PORTAS = {
    (31938, 31884, 7): (1641, 1),
    (31940, 31889, 7): (1641, 2),
}
CASAS = [
    (3697, "Targuna Cottage 1", 101, (31966, 31911, 7), 300000, 3,
     C1_TILES, C1_PORTAS),
    (3698, "Targuna Cottage 2", 102, (31940, 31886, 7), 250000, 2,
     C2_TILES, C2_PORTAS),
]


def esc(bs):
    corpo = bytearray()
    for x in bs:
        if x in (NODE_START, NODE_END, ESCAPE):
            corpo.append(ESCAPE)
        corpo.append(x)
    return bytes(corpo)


def fim_de_bruto(d, i, n):
    """Posicao logo apos n bytes DESESCAPADOS a partir de i (regiao de props)."""
    while n:
        if d[i] == ESCAPE:
            i += 1
        i += 1
        n -= 1
    return i


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", default=MAPA)
    ap.add_argument("--house-xml", default=HOUSEXML)
    ap.add_argument("--aplicar", action="store_true")
    a = ap.parse_args()

    alvos = {}                      # (x,y,z) -> (houseid, porta ou None)
    for hid, _, _, _, _, _, tiles, portas in CASAS:
        for t in tiles:
            alvos[t] = (hid, portas.get(t))

    d = open(a.map, "rb").read()
    r = Reader(d)
    edicoes = []                    # (ini, fim, substituto)
    convertidos, ja_house, portas_ok = {}, [], []

    i = 4 + 1
    i = r.node_props_end(i + 1); i += 1
    i = r.node_props_end(i + 1)
    while i < len(d) and d[i] == NODE_START:
        i += 1
        if d[i] != OTBM_TILE_AREA:
            i = r.skip_node(i + 1); continue
        pe = r.node_props_end(i + 1)
        p = r.unescape(i + 1, pe)
        bx, by = struct.unpack_from("<HH", p, 0)
        bz = p[4]
        if not any(bx <= x < bx + AREA and by <= y < by + AREA and z == bz
                   for x, y, z in alvos):
            i = r.skip_node(i + 1); continue
        i = pe
        while i < len(d) and d[i] == NODE_START:
            i += 1
            tipo_pos = i
            if d[i] not in (OTBM_TILE, OTBM_HOUSETILE):
                i = r.skip_node(i + 1); continue
            tp = r.node_props_end(i + 1)
            tprops = r.unescape(i + 1, tp)
            gx, gy = bx + tprops[0], by + tprops[1]
            alvo = alvos.get((gx, gy, bz))
            if alvo and d[tipo_pos] == OTBM_TILE:
                hid, porta = alvo
                # 5 -> 14, e o u32 do houseid entra depois de dx,dy
                edicoes.append((tipo_pos, tipo_pos + 1, bytes([OTBM_HOUSETILE])))
                pos_dxdy = fim_de_bruto(d, tipo_pos + 1, 2)
                edicoes.append((pos_dxdy, pos_dxdy, esc(struct.pack("<I", hid))))
                convertidos[(gx, gy, bz)] = hid
                if porta:
                    item_id, door_id = porta
                    j, achou = tp, False
                    while j < len(d) and d[j] == NODE_START:
                        j += 1
                        if d[j] == OTBM_ITEM:
                            ipe = r.node_props_end(j + 1)
                            ip = r.unescape(j + 1, ipe)
                            if struct.unpack_from("<H", ip, 0)[0] == item_id:
                                edicoes.append((ipe, ipe,
                                                esc(bytes([ATTR_HOUSEDOORID,
                                                           door_id]))))
                                achou = True
                        j = r.skip_node(j)
                    if achou:
                        portas_ok.append((gx, gy, bz, item_id, door_id))
                    else:
                        print(f"  ATENCAO: porta {item_id} nao achada em "
                              f"({gx},{gy},{bz}) — salvou o mapa no editor?")
            elif alvo:
                ja_house.append((gx, gy, bz))
            i = r.skip_node(i)
        if i < len(d) and d[i] == NODE_END:
            i += 1

    faltou = set(alvos) - set(convertidos) - set(ja_house)
    for t in sorted(faltou):
        print(f"  ATENCAO: tile {t} nao existe no mapa")
    if ja_house:
        print(f"  {len(ja_house)} tiles ja eram housetile (rodada anterior?)")
    print(f"{len(convertidos)} tiles convertidos, {len(portas_ok)} portas com doorId")
    for gx, gy, gz, iid, did in portas_ok:
        print(f"  porta {iid} em ({gx},{gy},{gz}) doorId={did}")

    if convertidos:
        saida = a.map + ".novo"
        with open(saida, "wb") as f:
            pos = 0
            for ini, fim, sub in sorted(edicoes):
                f.write(d[pos:ini])
                f.write(sub)
                pos = fim
            f.write(d[pos:])
        print(f"-> {saida} ({os.path.getsize(saida) / 1e6:.0f} MB)")
        if a.aplicar:
            shutil.move(a.map, a.map + ".bak-houses")
            shutil.move(saida, a.map)
            print("mapa aplicado")

    # ------------------------------------------------------------ house.xml
    xml = open(a.house_xml, encoding="utf-8").read()
    novas = []
    for hid, nome, cid, entry, rent, beds, tiles, _ in CASAS:
        if f'houseid="{hid}"' in xml or f'clientid="{cid}"' in xml:
            print(f"house.xml ja tem {nome} (houseid {hid})")
            continue
        ex, ey, ez = entry
        novas.append(
            f'\t<house name="{nome}" houseid="{hid}" entryx="{ex}" '
            f'entryy="{ey}" entryz="{ez}" rent="{rent}" townid="8" '
            f'size="{len(tiles)}" clientid="{cid}" beds="{beds}" />\n')
    if novas:
        xml = xml.replace("</houses>", "".join(novas) + "</houses>")
        if a.aplicar:
            with open(a.house_xml, "w", encoding="utf-8", newline="\n") as f:
                f.write(xml)
            print(f"house.xml: +{len(novas)} casas")
        else:
            print(f"house.xml ganharia {len(novas)} casas (dry-run)")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Ajusta atributos de itens no `items.xml` do servidor, por id.

Nasceu de um caso concreto: a Thais do RubinOT usa o item 2187 ("artificial tiles") como
piso decorativo dentro dos guiches de NPC. No appearances oficial ele tem a flag
`unpass`, e o Canary copia isso para `blockSolid` (items.cpp:236) — entao o NPC nao pode
pisar e o servidor o empurra para fora do balcao. No servidor do RubinOT ele nao bloqueia.

O items.xml vence sobre o appearances, e a chave `blocking` cai em
`ItemParse::parseWalk` -> `itemType.blockSolid`:

    python tools/items_xml_set.py --id <item> --attr blocking=false

Isso mexe SO no servidor (o cliente continua desenhando igual) e nao altera o mapa.

**Mas nao serviu para o 2187**, e a licao vale para qualquer item oficial: a chave e
GLOBAL, e o 2187 aparece **27.695 vezes** no resto do otservbr como bloqueio de verdade
(Venore, Ankrahmun, ilhas) — liberar por id abriria buraco no mundo inteiro. Para
destravar so alguns tiles, use `tools/walkable_twin.py`, que clona o objeto no
appearances sem a flag `unpass` e troca o id apenas onde precisa. Este script fica para
os casos em que a mudanca DEVE valer para todas as ocorrencias.
"""

import argparse
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
XML = os.path.join(HERE, "..", "server", "data", "items", "items.xml")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--xml", default=XML)
    ap.add_argument("--id", action="append", type=int, required=True)
    ap.add_argument("--attr", action="append", required=True,
                    metavar="CHAVE=VALOR", help="ex: blocking=false")
    a = ap.parse_args()

    novos = dict(p.split("=", 1) for p in a.attr)
    texto = open(a.xml, encoding="utf-8").read()
    mudou = 0

    for ident in a.id:
        m = re.search(rf'(<item id="{ident}"[^>]*>)(.*?)(</item>)', texto, re.S)
        if m:
            corpo = m.group(2)
            for chave, valor in novos.items():
                linha = f'\t\t<attribute key="{chave}" value="{valor}" />'
                existe = re.search(rf'<attribute key="{chave}" value="[^"]*"\s*/>', corpo)
                if existe:
                    corpo = corpo.replace(existe.group(0), linha.strip())
                else:
                    corpo = corpo.rstrip() + "\n" + linha + "\n\t"
            texto = texto[:m.start()] + m.group(1) + corpo + m.group(3) + texto[m.end():]
            mudou += 1
            print(f"  id {ident}: atualizado {novos}")
        else:
            attrs = "\n".join(f'\t\t<attribute key="{k}" value="{v}" />'
                              for k, v in novos.items())
            bloco = f'\t<item id="{ident}" name="rubinot override">\n{attrs}\n\t</item>\n'
            texto = texto.replace("</items>", bloco + "</items>")
            mudou += 1
            print(f"  id {ident}: entrada criada com {novos}")

    if not mudou:
        print("nada a fazer")
        return
    bak = a.xml + ".bak"
    if not os.path.exists(bak):
        shutil.copy2(a.xml, bak)
        print(f"backup: {bak}")
    with open(a.xml, "w", encoding="utf-8") as f:
        f.write(texto)
    print(f"{mudou} item(ns) gravados em {a.xml}")
    print("agora: docker restart otbr-server-1")


if __name__ == "__main__":
    main()

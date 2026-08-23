#!/usr/bin/env python3
"""Liga/desliga uma flag booleana de um item OFICIAL no appearances.

Nasceu da tocha da Newhaven: `34016`/`34017` vem do client oficial com a flag
`multiuse`, e com ela o clique nao USA o item — o client abre a mira de alvo
("usar com"). Resultado: nao dava para apagar a tocha clicando nela, so mirando
alguma coisa. As tochas classicas (2920/2921) nao tem a flag, e por isso sempre
alternaram no clique simples.

    python tools/items_flag.py --id 34016 34017 --flag multiuse --tirar
    python tools/items_flag.py --id 34016 34017 --flag multiuse --por
    python tools/items_flag.py --id 34017 --listar

Mexe nas DUAS copias (a do client e a do servidor), porque as duas pontas leem o
mesmo arquivo e divergir aqui da bug silencioso: o servidor aceita a acao e o
client nem manda, ou o contrario.

Cirurgico de proposito: reescreve so o sub-campo `flags` do objeto pedido e
copia todo o resto byte a byte — nome, market, sprite_info, bounding box. Nada de
reconstruir o objeto, que e como se perde campo que o protocolo espera.
"""

import argparse
import glob
import os
import shutil

# AppearanceFlags: numero do campo -> nome (os que interessam a um item de uso)
FLAGS = {
    5: "container", 6: "cumulative", 7: "usable", 8: "forceuse", 9: "multiuse",
    13: "unpass", 14: "unmove", 15: "unsight", 16: "avoid", 18: "take",
    22: "rotate", 23: "light", 24: "dont_hide", 33: "ignore_look",
}

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def varint(b, i):
    v = s = 0
    while True:
        x = b[i]
        i += 1
        v |= (x & 0x7F) << s
        if not x & 0x80:
            return v, i
        s += 7


def escrever_varint(v):
    out = bytearray()
    while True:
        b = v & 0x7F
        v >>= 7
        out.append(b | (0x80 if v else 0))
        if not v:
            return bytes(out)


def campos(buf):
    """(numero, wire, corpo, fatia crua com a chave)."""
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
            corpo, i = varint(buf, i)
        elif wire == 5:
            corpo = buf[i:i + 4]; i += 4
        elif wire == 1:
            corpo = buf[i:i + 8]; i += 8
        else:
            raise ValueError(f"wire type {wire} inesperado")
        yield numero, wire, corpo, buf[ini:i]


def campo_bytes(numero, corpo):
    return escrever_varint((numero << 3) | 2) + escrever_varint(len(corpo)) + corpo


def caminhos():
    cliente = glob.glob(os.path.join(RAIZ, "client", "data", "things", "1525",
                                     "appearances-*.dat"))
    servidor = os.path.join(RAIZ, "server", "data", "items", "appearances.dat")
    saida = []
    if cliente:
        saida.append(("client", cliente[0]))
    if os.path.exists(servidor):
        saida.append(("servidor", servidor))
    return saida


def flags_do_objeto(obj):
    for numero, _, corpo, _ in campos(obj):
        if numero == 3:
            return corpo
    return b""


def id_do_objeto(obj):
    for numero, wire, corpo, _ in campos(obj):
        if numero == 1 and wire == 0:
            return corpo
    return None


def editar(data, alvos, campo, por):
    """Devolve (novo_arquivo, {id: mexeu})."""
    saida = bytearray()
    mexidos = {}
    for numero, wire, corpo, cru in campos(data):
        if numero != 1 or wire != 2:
            saida += cru
            continue
        oid = id_do_objeto(corpo)
        if oid not in alvos:
            saida += cru
            continue

        novo_obj = bytearray()
        tinha = False
        for n2, w2, c2, cru2 in campos(corpo):
            if n2 != 3:
                novo_obj += cru2
                continue
            novas_flags = bytearray()
            for n3, _, _, cru3 in campos(c2):
                if n3 == campo:
                    tinha = True
                    continue  # tira a flag
                novas_flags += cru3
            if por and not tinha:
                novas_flags += escrever_varint((campo << 3) | 0) + escrever_varint(1)
            novo_obj += campo_bytes(3, bytes(novas_flags))
        mexidos[oid] = (tinha and not por) or (por and not tinha)
        saida += campo_bytes(1, bytes(novo_obj))
    return bytes(saida), mexidos


def listar(data, alvos):
    for numero, wire, corpo, _ in campos(data):
        if numero != 1 or wire != 2:
            continue
        oid = id_do_objeto(corpo)
        if oid in alvos:
            nomes = []
            for n3, _, _, _ in campos(flags_do_objeto(corpo)):
                nomes.append(FLAGS.get(n3, f"?{n3}"))
            print(f"  {oid}: {', '.join(sorted(set(nomes)))}")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--id", nargs="+", type=int, required=True)
    ap.add_argument("--flag", choices=sorted(set(FLAGS.values())))
    ap.add_argument("--tirar", action="store_true")
    ap.add_argument("--por", action="store_true")
    ap.add_argument("--listar", action="store_true")
    a = ap.parse_args()

    alvos = set(a.id)
    arquivos = caminhos()
    if not arquivos:
        raise SystemExit("appearances nao encontrado")

    if a.listar or not a.flag:
        rotulo, caminho = arquivos[0]
        print(f"flags em {rotulo}:")
        listar(open(caminho, "rb").read(), alvos)
        return

    campo = next(n for n, nome in FLAGS.items() if nome == a.flag)
    if not (a.tirar or a.por):
        raise SystemExit("use --tirar ou --por")

    for rotulo, caminho in arquivos:
        data = open(caminho, "rb").read()
        novo, mexidos = editar(data, alvos, campo, a.por)
        faltando = alvos - set(mexidos)
        if faltando:
            print(f"  {rotulo}: ids nao encontrados: {sorted(faltando)}")
        bak = caminho + ".bak-flag"
        if not os.path.exists(bak):
            shutil.copyfile(caminho, bak)
        with open(caminho, "wb") as f:
            f.write(novo)
        alterados = [i for i, ok in mexidos.items() if ok]
        print(f"  {rotulo}: {len(data):,} -> {len(novo):,} bytes, "
              f"{a.flag} {'removida de' if a.tirar else 'posta em'} {alterados or 'nada (ja estava assim)'}")


if __name__ == "__main__":
    main()

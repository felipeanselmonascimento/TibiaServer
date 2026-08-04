"""
Leitor das unidades de QML compilado (`qv4cdata`) embutidas num binário Qt.

Serve para tirar as MEDIDAS de layout do cliente oficial do Tibia: só parte do
QML dele fica em texto claro no exe; o resto está compilado, e é lá que vivem
as constantes (alturas de barra, margens, tamanhos).

O que é garantido pelo formato (bloco "DO NOT CHANGE" do Qt):
    magic[8]='qv4cdata' | version | qtVersion | sourceTimeStamp | unitSize
O resto do cabeçalho muda entre versões do Qt, então em vez de fixar offsets
este leitor DESCOBRE a tabela de strings: varre o cabeçalho procurando o par
(quantidade, offset) cujo vetor de offsets aponta para strings válidas. Uma
string é [flags=0][int32 tamanho][UTF-16], verificado no binário.

    python tools/qv4dump.py <exe>                # resumo das unidades
    python tools/qv4dump.py <exe> --grep Height  # strings que casam
    python tools/qv4dump.py <exe> --unit TibiaStyle --numbers
"""

import argparse
import math
import re
import struct
import sys

MAGIC = b"qv4cdata"

# Os doubles ficam XORados com esta mascara dentro do QV4::Value (ver
# Unit.constants). Achada resolvendo por valores conhecidos, confere em todas
# as unidades testadas.
NUMBER_MASK = 0x7FF5400000000000

# Constantes inteiras nao sao double: vem marcadas com esta tag nos 32 bits
# altos e o valor cru nos 32 baixos.
INT_TAG = 0x0003C000

BINDING_TYPES = {
    1: "bool", 2: "numero", 3: "string", 4: "null", 5: "traducao",
    6: "traducaoId", 7: "script", 8: "objeto", 9: "anexada", 10: "grupo",
}


class Unit:
    def __init__(self, buf, base):
        self.buf = buf
        self.base = base
        self.version, self.qt_version = struct.unpack_from("<II", buf, base + 8)
        self.size, = struct.unpack_from("<I", buf, base + 24)
        self.data = buf[base:base + self.size]
        self.strings = self._read_strings()

    # ------------------------------------------------------------- strings
    def _string_at(self, off):
        """A entrada da tabela aponta para [int32 tamanho][UTF-16 chars].
        (Conferido no binário: entrada 0x1758 -> tamanho 22 -> chars em 0x175c.)"""
        if off < 8 or off + 4 > len(self.data):
            return None
        size, = struct.unpack_from("<i", self.data, off)
        if not (0 <= size <= 4096):
            return None
        fim = off + 4 + size * 2
        if fim > len(self.data):
            return None
        try:
            return self.data[off + 4:fim].decode("utf-16-le")
        except UnicodeDecodeError:
            return None

    def _read_strings(self):
        """Tabela de strings: campos do cabeçalho +112/+116 (validados), com
        varredura como plano B se a versão do Qt mudar o layout."""
        qtd, off = struct.unpack_from("<II", self.data, 112)
        if 1 <= qtd <= 20000 and 32 <= off < len(self.data) and off + qtd * 4 <= len(self.data):
            entradas = struct.unpack_from(f"<{qtd}I", self.data, off)
            lidas = [self._string_at(e) for e in entradas]
            if sum(1 for s in lidas if s is not None) >= max(4, qtd * 0.8):
                return [s for s in lidas if s is not None]

        melhor = []
        for pos in range(28, min(256, len(self.data) - 8), 4):
            qtd, off = struct.unpack_from("<II", self.data, pos)
            if not (1 <= qtd <= 20000) or not (32 <= off < len(self.data)):
                continue
            if off + qtd * 4 > len(self.data):
                continue
            entradas = struct.unpack_from(f"<{qtd}I", self.data, off)
            achadas, validas = [], 0
            for e in entradas:
                s = self._string_at(e) if e + 8 <= len(self.data) else None
                if s is None:
                    achadas.append(None)
                else:
                    achadas.append(s)
                    validas += 1
            if validas >= max(4, qtd * 0.8) and validas > len(melhor):
                melhor = [s for s in achadas if s is not None]
        return melhor

    # ------------------------------------------------------------- números
    def numbers(self, lo=0.0, hi=4096.0):
        """Doubles alinhados dentro da unidade (é assim que o Qt guarda os
        literais numéricos das bindings)."""
        out, ult = [], -8
        for i in range(0, len(self.data) - 8, 4):
            v, = struct.unpack_from("<d", self.data, i)
            if math.isnan(v) or math.isinf(v):
                continue
            if lo <= v <= hi and v == int(v) and i - ult >= 8:
                out.append((i, int(v)))
                ult = i
        return out

    # ------------------------------------------------------------- funções
    def functions(self):
        """(nome, bytecode). O código fica LOGO DEPOIS do registro da função:
        `codeSize` está em +4 e o registro tem `size` em +0, então o bytecode
        começa em função+size. Descoberto conferindo os vãos entre registros."""
        d = self.data
        qtd, off = struct.unpack_from("<II", d, 120)
        if not (0 < qtd < 20000) or off + qtd * 4 > len(d):
            return []
        out = []
        for fo in struct.unpack_from(f"<{qtd}I", d, off):
            if fo + 12 > len(d):
                continue
            tam, code_size, nome_i = struct.unpack_from("<III", d, fo)
            if fo + tam + code_size > len(d) or code_size > 100000:
                continue
            nome = self.strings[nome_i] if nome_i < len(self.strings) else "?"
            out.append((nome, d[fo + tam: fo + tam + code_size]))
        return out

    def lookups(self):
        """Lookup é UM uint32: tipo = v & 0xF, índice do nome = v >> 4.
        (Conferido: 384 -> tipo 0, nome 24 = 'progressBarSmallHeight'.)"""
        d = self.data
        qtd, off = struct.unpack_from("<II", d, 152)
        if not (0 <= qtd < 20000) or off + qtd * 4 > len(d):
            return []
        out = []
        for i in range(qtd):
            v, = struct.unpack_from("<I", d, off + i * 4)
            nome_i = v >> 4
            out.append((v & 0xF, self.strings[nome_i] if nome_i < len(self.strings) else "?"))
        return out

    def constants(self):
        """Tabela de constantes numericas (cabecalho +168).

        Cada entrada e um QV4::Value de 8 B, e o double vem XORado com
        NUMBER_MASK. A mascara foi achada resolvendo pelo valor conhecido: o
        `hoveredBonusIndex` da RewardWall e -1 e a margem do 1pixel-down-frame
        e 1, o que fixa a mascara -- e ela entao transforma TODAS as outras
        constantes das unidades em numeros redondos (16, 34, 105, 150, 255...).
        """
        d = self.data
        qtd, off = struct.unpack_from("<II", d, 168)
        if not (0 <= qtd < 20000) or off + qtd * 8 > len(d):
            return []
        out = []
        for i in range(qtd):
            v, = struct.unpack_from("<Q", d, off + i * 8)
            if (v >> 32) == INT_TAG:            # inteiro cru nos 32 bits baixos
                out.append(float(struct.unpack("<i", struct.pack("<I", v & 0xFFFFFFFF))[0]))
            else:
                out.append(struct.unpack("<d", struct.pack("<Q", v ^ NUMBER_MASK))[0])
        return out

    # ---------------------------------------------------------------- QML
    def qml_objects(self):
        """Os objetos QML da unidade, com os bindings resolvidos.

        Devolve uma lista de dicts: {'tipo', 'id', 'linha', 'bindings'}, onde
        cada binding e (nome, tipo, valor). E daqui que saem as MEDIDAS: um
        binding de numero guarda o indice na tabela de constantes.
        """
        d = self.data
        qml = struct.unpack_from("<I", d, 244)[0]
        if not (0 < qml < len(d) - 16):
            return []
        qtd, off = struct.unpack_from("<II", d, qml + 8)
        if not (0 < qtd < 20000) or qml + off + qtd * 4 > len(d):
            return []

        consts = self.constants()
        objetos = []
        for oo in struct.unpack_from(f"<{qtd}I", d, qml + off):
            o = qml + oo
            if o + 56 > len(d):
                objetos.append(None)
                continue
            tipo_i, id_i = struct.unpack_from("<II", d, o)
            n_bind = struct.unpack_from("<I", d, o + 44)[0] >> 16
            off_bind = struct.unpack_from("<I", d, o + 48)[0]
            linha = struct.unpack_from("<I", d, o + 56)[0] & 0xFFFFF

            bindings = []
            for b in range(n_bind):
                p = o + off_bind + b * 24
                if p + 24 > len(d):
                    break
                nome_i, flags, valor, extra = struct.unpack_from("<IIII", d, p)
                t = flags >> 16
                nome = self.strings[nome_i] if nome_i < len(self.strings) else "?"
                bindings.append((nome, BINDING_TYPES.get(t, str(t)),
                                 self._binding_value(t, valor, extra, consts)))
            objetos.append({
                "tipo": self.strings[tipo_i] if tipo_i < len(self.strings) else "?",
                "id": self.strings[id_i] if id_i < len(self.strings) else "",
                "linha": linha,
                "bindings": bindings,
            })
        return objetos

    def expr(self, indice):
        """Aproxima a expressao de um binding de script pelo bytecode dela.

        `2e`/`2f` carregam um lookup (comeco de um termo) e `3c`/`3d` acessam
        propriedade (continuam o termo corrente); `02` retorna. Os operadores
        NAO sao reconstruidos -- os termos saem em ordem, que ja basta para
        layout, onde quase tudo e soma. Ex.: a altura do quadro de bonus da
        RewardWall sai como
            restingBonusLayout.height + marginsToContent + topMarginToContent
        """
        fs = self.functions()
        if not (0 <= indice < len(fs)):
            return None
        _, bc = fs[indice]
        lk = self.lookups()

        def nome(i):
            return lk[i][1] if i < len(lk) else "?"

        termos, atual, p = [], [], 0
        while p < len(bc):
            op = bc[p]
            if op in (0x2E, 0x3C) and p + 1 < len(bc):
                alvo, tam = bc[p + 1], 2
            elif op in (0x2F, 0x3D) and p + 4 < len(bc):
                alvo, tam = struct.unpack_from("<I", bc, p + 1)[0], 5
            else:
                p += 1
                continue
            if op in (0x2E, 0x2F):          # novo termo
                if atual:
                    termos.append(".".join(atual))
                atual = [nome(alvo)]
            else:                            # acesso a propriedade
                atual.append(nome(alvo))
            p += tam
        if atual:
            termos.append(".".join(atual))
        return " + ".join(termos)

    def _binding_value(self, t, valor, extra, consts):
        if t == 1:                                   # bool
            return bool(valor)
        if t == 2:                                   # numero: indice na tabela
            return consts[valor] if valor < len(consts) else None
        if t == 3:                                   # string: indice fica em +12
            return self.strings[extra] if extra < len(self.strings) else None
        if t == 4:
            return None
        if t in (5, 6):                              # texto traduzido
            return valor
        return valor                                 # script/objeto: indice

    def name(self):
        """Melhor palpite do arquivo: a primeira string que termina em .qml."""
        for s in self.strings:
            if s.endswith(".qml"):
                return s.split("/")[-1]
        return "?"


def load(path):
    buf = open(path, "rb").read()
    unidades = []
    for m in re.finditer(re.escape(MAGIC), buf):
        base = m.start()
        size, = struct.unpack_from("<I", buf, base + 24)
        if 100 < size < 50_000_000 and base + size <= len(buf):
            unidades.append(Unit(buf, base))
    return unidades


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("exe")
    ap.add_argument("--grep", help="mostra strings que casam com o padrão")
    ap.add_argument("--unit", help="filtra unidades cujo nome/strings contenham isto")
    ap.add_argument("--numbers", action="store_true", help="lista os números da unidade")
    ap.add_argument("--qml", action="store_true",
                    help="lista os objetos QML com os literais resolvidos")
    ap.add_argument("--max", type=float, default=4096.0)
    args = ap.parse_args()

    unidades = load(args.exe)
    print(f"{len(unidades)} unidades  |  Qt "
          f"{(unidades[0].qt_version >> 16) & 0xFF}."
          f"{(unidades[0].qt_version >> 8) & 0xFF}."
          f"{unidades[0].qt_version & 0xFF}"
          f"  |  {sum(u.size for u in unidades) / 1e6:.1f} MB")
    com = sum(1 for u in unidades if u.strings)
    print(f"unidades com tabela de strings lida: {com}/{len(unidades)}")

    alvos = unidades
    if args.unit:
        alvos = [u for u in unidades if any(args.unit.lower() in s.lower() for s in u.strings)]
        print(f"unidades que citam '{args.unit}': {len(alvos)}")

    if args.grep:
        pat = re.compile(args.grep, re.I)
        for u in alvos:
            hits = [s for s in u.strings if pat.search(s)]
            if hits:
                print(f"\n{hex(u.base)}  {u.name()}  ({u.size} B)")
                for h in dict.fromkeys(hits):
                    print("   ", h)

    if args.qml:
        for u in alvos[:5]:
            print(f"\n{hex(u.base)}  {u.name()}")
            for i, obj in enumerate(u.qml_objects()):
                if not obj:
                    continue
                cabeca = f"  [{i:3d}] linha {obj['linha']:4d}  {obj['tipo']}"
                if obj["id"]:
                    cabeca += f"  (id: {obj['id']})"
                print(cabeca)
                for nome, tipo, valor in obj["bindings"]:
                    if tipo in ("numero", "string", "bool"):
                        print(f"          {nome}: {valor}")
                    elif tipo == "script":
                        print(f"          {nome}: {u.expr(valor)}")
                    else:
                        print(f"          {nome}: <{tipo} {valor}>")

    if args.numbers:
        for u in alvos[:5]:
            nums = u.numbers(1, args.max)
            print(f"\n{hex(u.base)}  {u.name()}  strings={len(u.strings)}  números={len(nums)}")
            print("   ", [v for _, v in nums[:60]])


if __name__ == "__main__":
    main()

"""Dicionario offset->propriedade do UIWidgetBuilder do RubinOT.

As telas do RubinOT que nao tem `.otui` (janela de NPC, anuncios, raids) sao montadas
em C++ com um *builder fluente*: `UIWidgetBuilder(tipo, pai)` devolve um descritor, os
metodos encadeados preenchem campos dele, e no fim `build()` (slot 1 da vtable) chama o
`apply()` (slot 2, `0x140bb3020`) que le o descritor e chama os setters de verdade do
UIWidget.

Este script LE esse `apply()` e devolve o mapa `offset do descritor -> propriedade`, que
e' o que o `dump_screen.py` usa para transformar o descritor emulado em OTUI. Assim o
mapa nao e' chute nem tabela fixa: sai do binario e se refaz sozinho se ele atualizar.

Duas rotas dentro do `apply()`, e as duas sao necessarias:

  1. copia direta de campo -- `mov eax,[rsi+OFF]` ; `mov [rcx+WOFF],eax`. O nome vem do
     setter Lua que escreve nesse MESMO `WOFF` (ex.: `[rcx+0x968]` = `setMarginTop`).
  2. chamada de setter -- `mov edx,[rsi+OFF]` ; `call setX`. O nome vem direto da tabela
     de binds.

O nome do setter sai da funcao de registro de binds deles (mesmo par de funcoes que o
`dump_binds.py` usa) -- ver `_tools/LEIA-ME.md`.

Uso:  python builder_map.py            # imprime o mapa
      from builder_map import MAP      # {offset: 'propriedade'}
"""
import os
import re
import sys
import pickle

TOOLS = r'c:\Users\felip\Desktop\RubinOT-Assets\_tools'
sys.path.insert(0, TOOLS)

from xrefidx import D, IMAGEBASE, va2off, cstr, func_bounds, SECS, TEXT  # noqa: E402
import capstone  # noqa: E402

_md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
_md.detail = True

# funcoes de registro de bind (LEIA-ME do acervo)
BIND_RANGES = ((0x140D15A50, 0x140D29018), (0x1408CFED0, 0x1408ED6E4))
APPLY = (0x140BB3020, 0x140BB5550)   # UIWidgetBuilder::apply, vtable slot 2

_CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bindva.pkl')


def bind_names():
    """VA da funcao -> nome do metodo, lido das funcoes de registro de bind."""
    if os.path.exists(_CACHE):
        with open(_CACHE, 'rb') as f:
            return pickle.load(f)

    text_lo = IMAGEBASE + TEXT[1]
    text_hi = text_lo + TEXT[2]
    out = {}
    for a, b in BIND_RANGES:
        off = va2off(a)
        pend = None
        for ins in _md.disasm(D[off:off + (b - a)], a):
            if ins.mnemonic != 'lea':
                continue
            for op in ins.operands:
                if op.type != capstone.x86.X86_OP_MEM or op.mem.base != capstone.x86.X86_REG_RIP:
                    continue
                t = ins.address + ins.size + op.mem.disp
                if text_lo <= t < text_hi:
                    # lea de codigo: e' o ponteiro do metodo do bind anterior
                    if pend:
                        out.setdefault(t, pend)
                        pend = None
                else:
                    s = cstr(t)
                    if s and s.isprintable() and 1 < len(s) < 48 and ' ' not in s:
                        pend = s
    with open(_CACHE, 'wb') as f:
        pickle.dump(out, f)
    return out


def widget_offsets(names):
    """offset do UIWidget -> nome do setter (so' os setters de uma instrucao)."""
    out = {}
    for va, name in names.items():
        if not name.startswith('set'):
            continue
        off = va2off(va)
        if off is None:
            continue
        for ins in _md.disasm(D[off:off + 24], va):
            m = re.match(r'^dword ptr \[rcx \+ (0x[0-9a-f]+)\], (edx|dl|r8d)$', ins.op_str)
            if ins.mnemonic == 'mov' and m:
                out.setdefault(int(m.group(1), 16), name)
            break
    return out


def build_map():
    names = bind_names()
    woff = widget_offsets(names)

    a, b = APPLY
    off = va2off(a)
    out = {}
    pending = []            # offsets do descritor vistos nas ultimas instrucoes
    for ins in _md.disasm(D[off:off + (b - a)], a):
        for m in re.finditer(r'\[rsi \+ (0x[0-9a-f]+)\]', ins.op_str):
            pending.append(int(m.group(1), 16))
        pending = pending[-3:]

        # rota 1: copia direta para um campo do widget
        m = re.match(r'^dword ptr \[rcx \+ (0x[0-9a-f]+)\], eax$', ins.op_str)
        if ins.mnemonic == 'mov' and m and pending:
            nm = woff.get(int(m.group(1), 16))
            if nm:
                out.setdefault(pending[-1], nm)
            continue

        # rota 2: chamada de setter
        if ins.mnemonic == 'call' and ins.operands and ins.operands[0].type == capstone.x86.X86_OP_IMM:
            nm = names.get(ins.operands[0].imm)
            if nm and nm.startswith('set') and pending:
                out.setdefault(pending[-1], nm)
    return out


MAP = build_map()

if __name__ == '__main__':
    for o in sorted(MAP):
        print('0x%03x  %s' % (o, MAP[o]))

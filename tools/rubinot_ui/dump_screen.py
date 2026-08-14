"""Emula no Unicorn uma tela montada em C++ do RubinOT e cospe a arvore de widgets.

Por que emular em vez de ler o bytecode: a tela e' montada por um *builder fluente*
(`UIWidgetBuilder`), entao a arvore nao esta em lugar nenhum de forma legivel -- ela e' o
resultado de 22 KB de chamadas encadeadas, com o aninhamento vindo de PONTEIRO (o pai de
um filho e' o `shared_ptr` que o widget anterior gravou num campo do controlador). Lendo
o disassembly da' para ver as strings; para saber QUEM e' filho de QUEM, e com que
tamanho/margem/ancora, o jeito honesto e' rodar.

Como funciona: mapeia o PE, cria pilha/heap falsos e executa a funcao. Toda chamada que
sai da funcao alvo e' interceptada:

  * `std::string(dst, "txt")`  -> escreve uma std::string MSVC de verdade em dst
                                  (SSO ate' 15 chars) -- os setters leem dela
  * setter de string do builder -> reconhecido pelo padrao `add rcx, OFF` no prologo;
                                  grava o texto no campo OFF do descritor
  * `UIWidgetBuilder(out, tipo, pai)` -> zera um descritor e anota (tipo, pai)
  * ancora (`0x140bb1fd0`, edge no r8d) -> anota (edge, alvo)
  * `build()` (slot 1 da vtable, via CFG dispatch) -> FOTOGRAFA o descritor inteiro e
                                  devolve um id de widget novo
  * qualquer outra -> stub: RAX = ponteiro falso e volta

O descritor e' traduzido para propriedades com o mapa do `builder_map.py`, que tambem sai
do binario (do `apply()`, slot 2 da vtable).

Uso:
    python dump_screen.py                      # janela de NPC (0x14065a720)
    python dump_screen.py 0x1403c6dd0          # outra tela montada em C++
    python dump_screen.py 0x14065a720 --otui   # imprime como OTUI
"""
import re
import sys
import json
import struct

TOOLS = r'c:\Users\felip\Desktop\RubinOT-Assets\_tools'
sys.path.insert(0, TOOLS)

from xrefidx import D, IMAGEBASE, SECS, va2off, cstr, func_bounds  # noqa: E402
from builder_map import MAP as PROP_MAP  # noqa: E402
import capstone  # noqa: E402
from unicorn import (Uc, UC_ARCH_X86, UC_MODE_64, UC_HOOK_CODE, UC_PROT_ALL,  # noqa: E402
                     UcError)
from unicorn.x86_const import (UC_X86_REG_RAX, UC_X86_REG_RCX, UC_X86_REG_RDX,  # noqa: E402
                               UC_X86_REG_R8, UC_X86_REG_R9, UC_X86_REG_RSP,
                               UC_X86_REG_RIP)

_md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
_md.detail = True

# ---- enderecos fixos deste build (LEIA-ME do acervo tem a receita se mudar) ----
NPC_WINDOW = 0x14065A720
STR_CTOR = 0x1403109D0        # std::string(dst, const char*)
BUILDER_NEW = 0x140BB1810     # UIWidgetBuilder(out, tipo, pai)
ANCHOR = 0x140BB1FD0          # addAnchor(this, alvo, edge)
BUILD = 0x140BB56C0           # UIWidgetBuilder::build (slot 1)
VTABLE = 0x142ACC8B0          # vtable de UIWidgetBuilder (achada pelo RTTI)
GUARD_DISPATCH = 0x14231C0E0  # __guard_dispatch_icall_nop -- so' um `jmp rax`
SPTR_MOVE = 0x140345700       # shared_ptr move-assign (guarda o widget no controlador)
CHKSTK = 0x142299070

DESC_SIZE = 0x830             # tamanho do descritor (ultimo campo visto: 0x808)

# regioes falsas
STACK = 0x00007FF000000000
STACK_SZ = 0x400000
HEAP = 0x0000000030000000
HEAP_SZ = 0x1000000
THIS = 0x0000000020000000
THIS_SZ = 0x10000
TRAMP = 0x0000000000010000    # onde os ponteiros indiretos vao parar
FAKE = 0x0000000040000000     # ponteiros inventados (mapeados, para nao faltar pagina)
FAKE_SZ = 0x100000

# Enum de ancora do builder. NAO e' o `Fw::AnchorEdge` do otclient: sai da tabela de
# salto do `apply()` (0x140bb5508), onde cada valor escolhe o par (minha borda, borda do
# alvo) -- iguais nos casos simples -- e os tres ultimos emitem VARIAS ancoras.
EDGES = {1: ('left',), 2: ('right',), 3: ('top',), 4: ('bottom',),
         5: ('horizontalCenter',), 6: ('verticalCenter',),
         7: ('left', 'right', 'top', 'bottom'),
         8: ('left', 'right'),
         9: ('top', 'bottom')}


def _string_setters():
    """VA -> offset, para todo metodo do builder no formato `add rcx, OFF` (setter de string)."""
    out = {}
    for va in _CALL_TARGETS:
        o = va2off(va)
        if o is None:
            continue
        seen_mov = False
        for ins in _md.disasm(D[o:o + 40], va):
            if ins.mnemonic == 'mov' and ins.op_str == 'rbx, rcx':
                seen_mov = True
                continue
            if seen_mov and ins.mnemonic == 'add':
                m = re.match(r'^rcx, (0x[0-9a-f]+)$', ins.op_str)
                if m:
                    out[va] = int(m.group(1), 16)
                break
            if ins.mnemonic in ('call', 'jmp', 'ret'):
                break
    return out


def _anchor_thunks():
    """VA -> edge, para os thunks `mov r8d, N ; jmp ANCHOR`."""
    out = {}
    for va in _CALL_TARGETS:
        o = va2off(va)
        if o is None:
            continue
        ins_list = list(_md.disasm(D[o:o + 16], va))
        if len(ins_list) >= 2 and ins_list[0].mnemonic == 'mov' and \
                ins_list[1].mnemonic == 'jmp' and ins_list[1].operands[0].imm == ANCHOR:
            m = re.match(r'^r8d, (\d+)$', ins_list[0].op_str)
            if m:
                out[va] = int(m.group(1))
    return out


def _leaf_writers():
    """Metodos do builder que so' escrevem campos (`mov [rcx+N], edx`) e voltam.

    Sao os setters "em bloco" (`setPadding` grava os quatro de uma vez). Nao da' para
    stubar por padrao -- nao ha' string envolvida e o offset varia -- entao a saida
    e' deixar rodar de verdade: nao chamam nada, so' mexem no descritor.
    """
    out = set()
    for va in _CALL_TARGETS:
        o = va2off(va)
        if o is None:
            continue
        ok = False
        for ins in _md.disasm(D[o:o + 64], va):
            if ins.mnemonic == 'ret':
                ok = True
                break
            if ins.mnemonic in ('call', 'jmp'):
                break
            if ins.mnemonic == 'mov' and ('[rcx +' in ins.op_str or ins.op_str == 'rax, rcx'):
                continue
            break
        if ok:
            out.add(va)
    return out


def _collect_call_targets(a, b):
    off = va2off(a)
    out = set()
    for ins in _md.disasm(D[off:off + (b - a)], a):
        if ins.mnemonic == 'call' and ins.operands and \
                ins.operands[0].type == capstone.x86.X86_OP_IMM:
            out.add(ins.operands[0].imm)
    return out


class Screen:
    def __init__(self, func_va):
        self.func = func_va
        self.bounds = func_bounds(func_va)
        self.widgets = []           # descritores fotografados, em ordem de build()
        self.builders = {}          # ptr do descritor -> dict em construcao
        self.strings = {}           # ptr -> texto (as std::string temporarias)
        self.widget_ids = {}        # id falso de widget -> indice em self.widgets
        self._next_fake = FAKE
        self._heap = HEAP

    # ---------------- memoria ----------------
    def _alloc(self, n):
        p = self._heap
        self._heap += (n + 0xF) & ~0xF
        return p

    def fake(self):
        self._next_fake += 0x100
        return self._next_fake

    def write_string(self, dst, text):
        """std::string MSVC: buf[16] | ptr, size em +0x10, capacidade em +0x18."""
        b = text.encode('latin1', 'replace')
        if len(b) <= 15:
            self.mu.mem_write(dst, b + b'\0' * (16 - len(b)))
            cap = 15
        else:
            p = self._alloc(len(b) + 1)
            self.mu.mem_write(p, b + b'\0')
            self.mu.mem_write(dst, struct.pack('<Q', p) + b'\0' * 8)
            cap = len(b)
        self.mu.mem_write(dst + 0x10, struct.pack('<QQ', len(b), cap))
        self.strings[dst] = text

    def read_string(self, va):
        """le uma std::string MSVC de volta"""
        raw = self.mu.mem_read(va, 0x20)
        size, cap = struct.unpack_from('<QQ', raw, 0x10)
        if size > 0x1000:
            return None
        if cap > 15:
            ptr = struct.unpack_from('<Q', raw, 0)[0]
            try:
                return bytes(self.mu.mem_read(ptr, size)).decode('latin1')
            except UcError:
                return None
        return bytes(raw[:size]).decode('latin1')

    # ---------------- stubs ----------------
    def _ret(self, rax=None):
        rsp = self.mu.reg_read(UC_X86_REG_RSP)
        ret = struct.unpack('<Q', self.mu.mem_read(rsp, 8))[0]
        self.mu.reg_write(UC_X86_REG_RSP, rsp + 8)
        self.mu.reg_write(UC_X86_REG_RIP, ret)
        if rax is not None:
            self.mu.reg_write(UC_X86_REG_RAX, rax)

    def hook(self, mu, address, size, _user):
        lo, hi = self.bounds
        if lo <= address < hi:
            return

        # o CFG (`call [__guard_dispatch_icall_fptr]`) e' so' um `jmp rax`: deixar
        # correr, senao a chamada virtual do build() seria stubada no trampolim e o
        # widget nunca nasceria
        if address == GUARD_DISPATCH or address in self.leaf_writers:
            return

        rcx = mu.reg_read(UC_X86_REG_RCX)
        rdx = mu.reg_read(UC_X86_REG_RDX)
        r8 = mu.reg_read(UC_X86_REG_R8)

        if address == CHKSTK:                      # preserva RAX (tamanho do frame)
            self._ret(mu.reg_read(UC_X86_REG_RAX))
            return

        if address == STR_CTOR:
            self.write_string(rcx, cstr(rdx) or '')
            self._ret(rcx)
            return

        if address == BUILDER_NEW:
            mu.mem_write(rcx, b'\0' * DESC_SIZE)
            # o descritor tem vtable (o `build()` sai do slot 1) -- zerar o campo 0
            # fazia o `mov rax,[r8+8]` da chamada virtual ler endereco 0
            mu.mem_write(rcx, struct.pack('<Q', VTABLE))
            self.builders[rcx] = {
                'type': self.read_string(rdx),
                'parent': self._parent_of(r8),
                'anchors': [],
            }
            self._ret(rcx)
            return

        if address in self.str_setters:
            off = self.str_setters[address]
            txt = self.read_string(rdx)
            if txt is not None:
                self.write_string(rcx + off, txt)
            self._ret(rcx)
            return

        if address in self.anchor_thunks or address == ANCHOR:
            edge = self.anchor_thunks.get(address, r8)
            b = self.builders.get(rcx)
            if b is not None:
                tgt = self.read_string(rdx)
                for e in EDGES.get(edge, (str(edge),)):
                    b['anchors'].append((e, tgt))
            self._ret(rcx)
            return

        if address == BUILD:
            self._snapshot(rcx, rdx)
            return

        if address == SPTR_MOVE:                   # guarda o widget num campo do controlador
            try:
                mu.mem_write(rcx, bytes(mu.mem_read(rdx, 8)))
            except UcError:
                pass
            self._ret(rcx)
            return

        # stub generico: devolver RCX. O builder e' FLUENTE (todo metodo devolve
        # `this`), entao devolver ponteiro inventado quebrava a corrente -- o metodo
        # seguinte recebia lixo em RCX e escrevia fora do mapa.
        self._ret(rcx)

    def _parent_of(self, ptr):
        """o pai chega como ponteiro para o shared_ptr onde o widget foi guardado"""
        try:
            wid = struct.unpack('<Q', self.mu.mem_read(ptr, 8))[0]
        except UcError:
            return None
        return self.widget_ids.get(wid)

    def _snapshot(self, builder_ptr, out_ptr):
        raw = bytes(self.mu.mem_read(builder_ptr, DESC_SIZE))
        info = self.builders.get(builder_ptr, {})
        w = {
            'type': info.get('type'),
            'parent': info.get('parent'),
            'anchors': info.get('anchors', []),
            'props': self._decode(builder_ptr, raw),
        }
        wid = self.fake()
        self.widget_ids[wid] = len(self.widgets)
        w['_id'] = wid
        self.widgets.append(w)
        self.mu.mem_write(out_ptr, struct.pack('<QQ', wid, 0))
        self._ret(out_ptr)

    def _decode(self, base, raw):
        props = {}
        for off, name in PROP_MAP.items():
            if off + 4 > len(raw) or off in SKIP:
                continue
            if off in STRING_FIELDS:
                s = self.read_string(base + off)
                if s:
                    props[name] = s
            else:
                v = struct.unpack_from('<i', raw, off)[0]
                if v:
                    props[name] = v
        for off, name in BYTE_FIELDS.items():
            if raw[off]:
                props[name] = bool(raw[off])
        for off, name in EXTRA_FIELDS.items():
            s = self.read_string(base + off) if name.endswith('$') else None
            if s:
                props[name[:-1]] = s
            elif not name.endswith('$'):
                v = struct.unpack_from('<i', raw, off)[0]
                if v:
                    props[name] = v
        return props

    # ---------------- execucao ----------------
    def run(self):
        mu = Uc(UC_ARCH_X86, UC_MODE_64)
        self.mu = mu
        img = max(va + max(vs, rs) for _, va, vs, ra, rs in SECS)
        mu.mem_map(IMAGEBASE, (img + 0xFFFFF) & ~0xFFFFF, UC_PROT_ALL)
        for nm, va, vs, ra, rs in SECS:
            if rs:
                mu.mem_write(IMAGEBASE + va, D[ra:ra + rs])
        mu.mem_map(STACK, STACK_SZ, UC_PROT_ALL)
        mu.mem_map(HEAP, HEAP_SZ, UC_PROT_ALL)
        mu.mem_map(THIS, THIS_SZ, UC_PROT_ALL)
        mu.mem_map(TRAMP, 0x1000, UC_PROT_ALL)
        mu.mem_map(FAKE, FAKE_SZ, UC_PROT_ALL)
        mu.mem_write(THIS, b'\0' * THIS_SZ)

        mu.hook_add(UC_HOOK_CODE, self.hook)
        sp = STACK + STACK_SZ - 0x10000
        mu.mem_write(sp, struct.pack('<Q', TRAMP))   # endereco de retorno = trampolim
        mu.reg_write(UC_X86_REG_RSP, sp)
        mu.reg_write(UC_X86_REG_RCX, THIS)
        try:
            mu.emu_start(self.func, TRAMP, 0, 8_000_000)
        except UcError as e:
            print('[emu] parou: %s em %s' % (e, hex(mu.reg_read(UC_X86_REG_RIP))),
                  file=sys.stderr)
        return self.widgets


# campos que sao std::string dentro do descritor (o resto do mapa e' int)
STRING_FIELDS = {0x10, 0x30, 0x88, 0xA8, 0x158, 0x178, 0x198, 0x238}
# campos que o mapa automatico nao separa (par lido junto no apply)
EXTRA_FIELDS = {0x108: 'width', 0x10C: 'height', 0x110: 'x', 0x114: 'y',
                0x178: 'imageSource$', 0x158: 'color$', 0x238: 'style$'}
BYTE_FIELDS = {0x1E0: 'visible', 0x1E1: 'enabled'}
# offsets que o mapa automatico rotula errado por ler o par junto (largura/altura,
# x/y): quem manda sao os EXTRA_FIELDS acima
SKIP = {0x10C, 0x110, 0x168, 0x1E0, 0x1E1}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    va = int(args[0], 0) if args else NPC_WINDOW
    _init(va)
    ws = Screen(va).run()
    print(json.dumps(ws, indent=1, ensure_ascii=False))


def _init(va):
    global _CALL_TARGETS
    fb = func_bounds(va)
    _CALL_TARGETS = _collect_call_targets(*fb)


_CALL_TARGETS = set()

if __name__ == '__main__':
    _init(int(sys.argv[1], 0) if len(sys.argv) > 1 and not sys.argv[1].startswith('--')
          else NPC_WINDOW)
    Screen.str_setters = _string_setters()
    Screen.anchor_thunks = _anchor_thunks()
    Screen.leaf_writers = _leaf_writers()
    ws = Screen(int(sys.argv[1], 0) if len(sys.argv) > 1 and
                not sys.argv[1].startswith('--') else NPC_WINDOW).run()
    print(json.dumps(ws, indent=1, ensure_ascii=False))

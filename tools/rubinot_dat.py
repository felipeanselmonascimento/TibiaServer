#!/usr/bin/env python3
"""Le a secao de ITEM do `Rubinot.dat` (par DatSpr legado do cliente do RubinOT).

Para que serve: o cache de mapa deles (ver tools/otdh.py) guarda em cada tile o **id de
item no vetor do ThingTypeManager**, e esse vetor tem 66.125 entradas vindas deste
arquivo — muito mais que os 42.107 objetos do appearances oficial (id maximo 54.266).
Ou seja, todo id acima de 54.266 que aparece no cache e um **item custom deles**, cuja
arte esta em `Rubinot1..13.spr`. Este modulo da o mapa id -> sprites, que e o que falta
para portar esses tiles.

    python tools/rubinot_dat.py                 # valida e resume
    python tools/rubinot_dat.py --id 62865      # detalha um item
    python tools/rubinot_dat.py --custom        # lista os ids > 54266

O arquivo e AES-256-CBC + zlib (chave na memoria `rubinot-things-cifrados`); a decifra
fica em tools/outfits/fetch_rubinot_exe.py, que este modulo reusa.

## Formato (nao documentado; extraido do binario deles)

Cabecalho: `u32 assinatura, u32 maiorIdDeItem, u16 nOutfits, u16 nEfeitos, u16 nMissiles`
(a docstring do fetch_rubinot_exe le "5x u16" e consome os mesmos 14 B por acidente).
O segundo campo e o MAIOR ID (66.125), nao a contagem: sao 66.026 itens, ids 100..66.125,
e o leitor termina 30 B antes do looktype 2 — que e exatamente o espaco do looktype 1.

Cada ThingType: lista de atributos terminada em 0xFF, depois o bloco geometrico. O
tamanho do payload de cada atributo saiu da tabela de salto do `unserialize` deles em
`0x1407f0c50`:

    1407f0e94  cmp edi, 0x96                            ; attr remapeado
    1407f0eaa  movzx eax, byte [0x1407f2740 + attr]     ; indice
    1407f0eb3  mov ecx, dword [0x1407f2704 + idx*4]     ; offset do caso

Sao 15 casos para 151 atributos: 127 sem payload, um grupo u16, um u32 e os compostos
abaixo (a ordem dos campos e a sequencia de chamadas a getU8/getU16/getU32/getString
`0x140ca0650/0780/08c0/0a30` dentro de cada caso):

    raw 0x22 Market : u16 categoria, u32 tradeAs, u32 showAs, string nome,
                      u8 nVocacoes, nVocacoes x u8, u16 nivel
    raw 0x27 (custom): u8 n, n x (string npc, string cidade, u32, u32, u32, string moeda)
    raw 0x2B (custom): u32 id, string nome
    raw 0x39 (custom): u8 n, n x u8
    raw 0x97 (custom): 8 x u16

Geometria: `u8 w, u8 h, [u8 realSize se w>1 ou h>1], u8 layers, u8 px, u8 py, u8 pz,
u8 extra, u8 nCaixas, nCaixas x 4 B (bounding box por direcao), u8 fases,
[8 B + 8 B por fase se fases>1], w*h*layers*px*py*pz*fases x u32 sprite id`.

ARMADILHA: `r.o += 4 * r.u8()` em Python **perde** o byte lido (o lado esquerdo e
avaliado antes) e desalinha o arquivo inteiro. Ler o contador numa variavel.
"""

import argparse
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "outfits"))

MAX_APPEARANCE_ID = 54266          # maior id de objeto do appearances 15.25
FIRST_ITEM_ID = 100                # `mov edx, 0x64` em 0x1407e34a4

# --- tabela de atributos (bytes CRUS do arquivo) -----------------------------
# remapeamento 10.10+: raw > 16 -> raw - 1; 16 -> NoMoveAnimation; 254 -> Usable;
# 35 -> DefaultAction. Os formatos vem da tabela de salto do unserialize deles.
U16 = "u16"
U32 = "u32"
U16X2 = "u16x2"
U16X8 = "u16x8"
MARKET = "market"
NPCS = "npcs"
IDNAME = "idname"
U8LIST = "u8list"

FORMATO = {
    0x00: U16,    # Ground (speed)
    0x08: U16,    # Writable
    0x09: U16,    # WritableOnce
    0x16: U16X2,  # Light
    0x19: U16X2,  # Displacement
    0x1A: U16,    # Elevation
    0x1D: U16,    # MinimapColor (lido em read_attributes, nao aqui)
    0x1E: U16,    # LensHelp / Cloth
    0x21: U16,
    0x22: MARKET,
    0x23: U16,    # DefaultAction (raw 35 tem remapeamento proprio)
    0x28: U16,
    0x27: NPCS,
    0x2B: IDNAME,
    0x2F: U16,
    0x37: U32,
    0x38: U32,
    0x39: U8LIST,
    0x3A: U16,
    0x3B: "u8",   # caso 0x3a do unserialize deles (0x1407f172f): um getU8.
                  # FALTAVA aqui, e cada ocorrencia desalinhava TODOS os itens
                  # seguintes — o mapa saia com a peca do vizinho em cada tile.
    0x3C: "u8",
    0x3D: U32,
    0x3E: U16X2,
    0x97: U16X8,
}


class Reader:
    __slots__ = ("d", "o")

    def __init__(self, data, o=0):
        self.d, self.o = data, o

    def u8(self):
        v = self.d[self.o]
        self.o += 1
        return v

    def u16(self):
        v = struct.unpack_from("<H", self.d, self.o)[0]
        self.o += 2
        return v

    def u32(self):
        v = struct.unpack_from("<I", self.d, self.o)[0]
        self.o += 4
        return v

    def string(self):
        n = self.u16()
        s = self.d[self.o:self.o + n]
        self.o += n
        return s.decode("latin1")


def read_attributes(r):
    """Consome a lista de atributos.

    Devolve (nome de mercado, lista de NPC, {byte cru: valor}). O valor e True para
    flag sem payload, int para u16/u32 e tupla para os de dois campos (luz,
    deslocamento) — e o que permite reconstruir o item no nosso appearances.
    """
    nome, npcs, attrs = None, [], {}
    while True:
        raw = r.u8()
        if raw == 0xFF:
            return nome, npcs, attrs
        f = FORMATO.get(raw)
        if f is None:
            attrs[raw] = True
            continue                            # atributo sem payload (127 dos 151)
        if f is U16:
            attrs[raw] = r.u16()
        elif f == "u8":
            attrs[raw] = r.u8()
        elif f is U32:
            attrs[raw] = r.u32()
        elif f is U16X2:
            attrs[raw] = (r.u16(), r.u16())
        elif f is U16X8:
            attrs[raw] = True
            for _ in range(8):
                r.u16()
        elif f is U8LIST:
            n = r.u8()
            r.o += n
        elif f is IDNAME:
            attrs[raw] = r.u32()                # id declarado pelo proprio item
            r.string()
        elif f is MARKET:
            r.u16(); r.u32(); r.u32()
            nome = r.string()
            n = r.u8()
            r.o += n
            r.u16()
        elif f is NPCS:
            n = r.u8()
            for _ in range(n):
                npc = r.string()
                city = r.string()
                preco = r.u32()
                r.u32(); r.u32()
                moeda = r.string()
                npcs.append((npc, city, preco, moeda))


def read_item(r):
    nome, npcs, attrs = read_attributes(r)
    w, h = r.u8(), r.u8()
    if not (1 <= w <= 8 and 1 <= h <= 8):
        raise ValueError(f"tamanho {w}x{h}")
    if w > 1 or h > 1:
        r.u8()                                  # realSize
    layers, px, py, pz = r.u8(), r.u8(), r.u8(), r.u8()
    if not (1 <= layers <= 4 and 1 <= px <= 16 and 1 <= py <= 16 and 1 <= pz <= 8):
        raise ValueError(f"padroes {layers} {px} {py} {pz}")
    r.o += 1                                    # byte extra
    ncaixas = r.u8()                            # NAO usar r.o += 4 * r.u8()
    r.o += 4 * ncaixas
    fases = r.u8()
    duracoes = []
    if fases > 1:
        r.o += 8                                # cabecalho do animator (2 B a mais que o otclient)
        duracoes = [(r.u32(), r.u32()) for _ in range(fases)]
    total = w * h * layers * px * py * pz * fases
    spr = list(struct.unpack_from(f"<{total}I", r.d, r.o))
    r.o += 4 * total
    return {"wh": (w, h), "layers": layers, "pat": (px, py, pz), "phases": fases,
            "spr": spr, "name": nome, "npcs": npcs, "attrs": attrs,
            "durations": duracoes,
            "flags": list(attrs), "color": attrs.get(0x1D, 0) or 0}


# bytes CRUS de flag que interessam para posicionar o item no tile (ThingAttr do
# otclient: 0 Ground, 1 GroundBorder/clip, 2 OnBottom, 3 OnTop, 15 NotPathable,
# 12 NotWalkable, 30 FullGround)
FLAG_GROUND, FLAG_BORDER, FLAG_BOTTOM, FLAG_TOP = 0x00, 0x01, 0x02, 0x03
FLAG_NOT_WALKABLE, FLAG_NOT_PATHABLE = 0x0C, 0x0F


FLAG_BLOCK_PROJECTILE = 0x0E


def classify(item):
    """'ground' | 'border' | 'wall' | 'bottom' | 'top' | 'comum'.

    Parede exige BLOQUEAR PROJETIL, nao so ser intransponivel: tocha de parede,
    poste e estatua tambem sao `bottom` + `unpass`, e chamar isso de parede fez o
    mapa parecer cheio de muro no meio da rua (eram as tochas de 2x2 do RubinOT).
    """
    f = set(item["flags"])
    if FLAG_GROUND in f:
        return "ground"
    if FLAG_BORDER in f:
        return "border"
    if FLAG_BOTTOM in f:
        if FLAG_NOT_WALKABLE in f and FLAG_BLOCK_PROJECTILE in f:
            return "wall"
        return "bottom"
    if FLAG_TOP in f:
        return "top"
    return "comum"


def header(data):
    sig, nitens = struct.unpack_from("<II", data, 0)
    noutfits, nefeitos, nmissiles = struct.unpack_from("<3H", data, 8)
    return {"sig": sig, "items": nitens, "outfits": noutfits,
            "effects": nefeitos, "missiles": nmissiles}


def load(path=None, strict=False):
    """Devolve (cabecalho, {id: item}, offset final).

    Os ~115 ultimos itens (id >= 66.110) ainda nao leem: eles ficam nos 30 B finais da
    secao e o layout ali difere (provavelmente frame groups, como creature). Nada que
    interesse ao mapa cai nessa faixa — o maior id custom visto no cache e 65.912 — por
    isso `strict=False` para no primeiro erro em vez de estourar.
    """
    if path is None:
        import fetch_rubinot_exe as F           # noqa: E402
        path = F.decrypt("Rubinot.dat")
    data = open(path, "rb").read()
    h = header(data)
    r = Reader(data, 14)
    tab = {}
    # o campo do cabecalho e o MAIOR ID, nao a contagem: o carregador deles
    # dimensiona o vetor com id+1 e le enquanto `id < vector.size()`, comecando em
    # 100 (0x1407e34a4/0x1407e34c8). Sao 66.026 itens, ids 100..66.125.
    for ident in range(FIRST_ITEM_ID, h["items"] + 1):
        try:
            tab[ident] = read_item(r)
        except Exception:
            if strict:
                raise
            break
    return h, tab, r.o


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dat", help="Rubinot.dat ja decifrado (padrao: decifra sozinho)")
    ap.add_argument("--id", type=int, action="append", help="detalha este id")
    ap.add_argument("--custom", action="store_true", help="lista os ids > 54266")
    ap.add_argument("--json", help="grava a tabela inteira num .json")
    a = ap.parse_args()

    h, tab, fim = load(a.dat)
    print(f"cabecalho: {h['items']:,} itens, {h['outfits']:,} outfits, "
          f"{h['effects']:,} efeitos, {h['missiles']:,} missiles")
    print(f"lidos {len(tab):,} itens (ids {FIRST_ITEM_ID}..{FIRST_ITEM_ID + h['items'] - 1:,}), "
          f"fim da secao em {fim:#x}")

    try:
        import fetch_rubinot_exe as F           # noqa: E402
        alvo = F.CREATURE_SECTION
        print(f"secao de creature em {alvo:#x} -> "
              f"{'BATE' if fim == alvo else f'NAO BATE (delta {fim - alvo:+,})'}")
    except Exception:
        pass

    custom = [i for i in tab if i > MAX_APPEARANCE_ID]
    print(f"itens acima do appearances oficial: {len(custom):,} "
          f"({min(custom) if custom else '-'}..{max(custom) if custom else '-'})")

    for i in a.id or []:
        it = tab.get(i)
        if not it:
            print(f"\nid {i}: nao existe")
            continue
        print(f"\nid {i}: {it['wh'][0]}x{it['wh'][1]} layers={it['layers']} "
              f"pat={it['pat']} fases={it['phases']} nome={it['name']!r}")
        print(f"  sprites ({len(it['spr'])}): {it['spr'][:16]}")
        if it["npcs"]:
            print(f"  vendido por: {it['npcs'][:4]}")

    if a.custom:
        print("\nprimeiros 40 ids custom:")
        for i in sorted(custom)[:40]:
            it = tab[i]
            print(f"  {i}: {it['wh'][0]}x{it['wh'][1]} fases={it['phases']} "
                  f"spr[0]={it['spr'][0] if it['spr'] else '-'} nome={it['name']!r}")

    if a.json:
        json.dump({str(k): {"wh": v["wh"], "pat": v["pat"], "layers": v["layers"],
                            "phases": v["phases"], "spr": v["spr"], "name": v["name"]}
                   for k, v in tab.items()}, open(a.json, "w"))
        print(f"\n-> {a.json}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Gera `webclient/public/data/wheel.json` a partir do modulo da Wheel of Destiny do
client de PC (`client/mods/game_wheel/classes/`).

Por que gerar. As tabelas da roda somam mais de 5 mil linhas de Lua: a geometria dos 36
slots (`buttons.lua`), o que cada slot da' (`bonus.lua`), o grafo de desbloqueio
(`wheelnode.lua`) e os textos de cada perk por vocacao. Transcrever isso a mao seria
retrabalho e envelheceria na primeira mudanca — o mesmo motivo do gen_proficiency_data.py.

    python tools/webclient/gen_wheel_data.py

Saida (JSON):

    slots[36]   : { ring, radius, inner, slice, totalSlice, angle, quadrant, domain,
                    maxPoints, dedication, conviction, modType,
                    connections[], connecteds[] }
    consts      : valores por ponto de cada dedicacao/conviccao, por vocacao
    perks       : nome + descricao dos perks especiais/spells por vocacao
    revelation  : estagios (250/500/1000) e o bonus de damage&healing
    vessels     : os 3 slots de vessel de cada dominio, na ordem de ativacao
    costs       : reveal, switch e enhance (ouro + fragmentos)
"""

from __future__ import annotations

import json
import re
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
MOD = RAIZ / "client" / "mods" / "game_wheel" / "classes"
SAIDA = RAIZ / "webclient" / "public" / "data" / "wheel.json"

#: raio de cada anel, do centro para a borda (buttons.lua)
RAIOS = {"SMALL_CIRCLE": 53, "MEDIUM_CIRCLE": 106, "BIG_MEDIUM_CIRCLE": 160, "LARGE_CIRCLE": 215, "BIG_LARGE_CIRCLE": 261}
#: o anel de cada raio (1 = mais interno)
ANEL = {53: 1, 106: 2, 160: 3, 215: 4, 261: 5}
#: raio interno de cada anel — a fatia e' uma coroa entre os dois
INTERNO = {1: 0, 2: 53, 3: 106, 4: 160, 5: 215}
#: dominio (1..4) de cada quadrante, como o servidor numera
QUADRANTE_DOMINIO = {"top_left": 1, "top_right": 2, "bottom_left": 3, "bottom_right": 4}


def le(nome: str) -> str:
    return (MOD / nome).read_text(encoding="utf-8", errors="replace")


def blocos(texto: str, abre: int) -> list[str]:
    """Fatia os blocos `{...}` de primeiro nivel a partir de um offset, respeitando aninhamento."""
    saida, prof, comeco = [], 0, None
    for i in range(abre, len(texto)):
        c = texto[i]
        if c == "{":
            if prof == 0:
                comeco = i
            prof += 1
        elif c == "}":
            prof -= 1
            if prof == 0 and comeco is not None:
                saida.append(texto[comeco + 1 : i])
                comeco = None
            elif prof < 0:
                break
    return saida


def geometria() -> list[dict]:
    """WheelButtons: raio, fatia e quadrante de cada um dos 36 slots."""
    texto = le("buttons.lua")
    inicio = texto.index("WheelButtons = {")
    entradas = blocos(texto, inicio + len("WheelButtons = "))
    # o primeiro bloco e' a tabela inteira: reabre nele
    entradas = blocos(entradas[0], 0)
    if len(entradas) != 36:
        raise SystemExit(f"esperava 36 slots em buttons.lua, achei {len(entradas)}")
    saida = []
    for corpo in entradas:
        raio_nome = re.search(r"radius\s*=\s*(\w+)", corpo)
        quad = re.search(r"wheel-colors/(\w+)/", corpo)
        if not raio_nome or not quad:
            raise SystemExit("slot sem radius/quadrante em buttons.lua")
        raio = RAIOS[raio_nome.group(1)]
        anel = ANEL[raio]
        saida.append({
            "ring": anel,
            "radius": raio,
            "inner": INTERNO[anel],
            "slice": int(re.search(r"slice\s*=\s*(\d+)", corpo).group(1)),
            "totalSlice": int(re.search(r"totalSlice\s*=\s*(\d+)", corpo).group(1)),
            "angle": int(re.search(r"angle\s*=\s*(\d+)", corpo).group(1)),
            "quadrant": quad.group(1),
        })
    return saida


def bonus() -> list[dict]:
    """WheelBonus: teto de pontos, dedicacao, conviccao, dominio e o modType do vessel."""
    texto = le("bonus.lua")
    inicio = texto.index("WheelBonus = {")
    corpo = blocos(texto, inicio + len("WheelBonus = "))[0]
    entradas = blocos(corpo, 0)
    if len(entradas) != 36:
        raise SystemExit(f"esperava 36 entradas em WheelBonus, achei {len(entradas)}")
    saida = []
    for e in entradas:
        mod = re.search(r"modType\s*=\s*(\d+)", e)
        saida.append({
            "maxPoints": int(re.search(r"maxPoints\s*=\s*(\d+)", e).group(1)),
            "dedication": re.search(r'dedication\s*=\s*"(\w+)"', e).group(1),
            "conviction": re.search(r'conviction\s*=\s*"(\w+)"', e).group(1),
            "domain": int(re.search(r"domain\s*=\s*(\d+)", e).group(1)),
            "modType": int(mod.group(1)) if mod else None,
        })
    return saida


def grafo() -> tuple[dict[int, list[int]], dict[int, list[int]]]:
    """WheelNodes: quem cada slot destrava (`connections`) e quem o destrava (`connecteds`)."""
    texto = le("wheelnode.lua")
    conexoes: dict[int, list[int]] = {}
    conectados: dict[int, list[int]] = {}
    for m in re.finditer(r"WheelNodes\[(\d+)\]\.(connections|connecteds)\s*=\s*\{([^}]*)\}", texto):
        slot = int(m.group(1))
        lista = [int(n) for n in re.findall(r"\d+", m.group(3))]
        (conexoes if m.group(2) == "connections" else conectados)[slot] = lista
    return conexoes, conectados


def constantes() -> dict:
    """WheelConsts: quanto cada ponto rende, por vocacao (a ordem e' K/P/S/D/M)."""
    texto = le("bonus.lua")
    corpo = blocos(texto, texto.index("WheelConsts = {") + len("WheelConsts = "))[0]
    def numero(chave: str) -> float:
        return float(re.search(rf"\b{chave}\s*=\s*([\d.]+)", corpo).group(1))
    vida = [int(n) for n in re.findall(r"\d+", re.search(r"life\s*=\s*\{([^}]*)\}", corpo).group(1))]
    mana = [int(n) for n in re.findall(r"\d+", re.search(r"mana\s*=\s*\{([^}]*)\}", corpo).group(1))]
    return {
        "skill": numero("skill"),
        "lifeleech": numero("lifeleech"),
        "manaleech": numero("manaleech"),
        "mitigation": numero("mitigation"),
        # por vocacao: quanto UM ponto rende de vida/mana/capacidade
        "health": vida,
        "mana": mana,
        "capacity": [5, 4, 2, 2, 5],
    }


def perks() -> dict:
    """Nome e descricao dos perks especiais e das spells, por vocacao (indice 0 = Knight)."""
    texto = le("bonus.lua")
    corpo = blocos(texto, texto.index("WheelConsts = {") + len("WheelConsts = "))[0]
    saida: dict[str, list[dict]] = {}
    for chave in ("special_1", "special_2", "spell_1", "spell_2", "spell_3", "spell_4", "spell_5"):
        m = re.search(rf"\b{chave}\s*=\s*\{{", corpo)
        if not m:
            continue
        lista = blocos(corpo, m.end() - 1)[0]
        entradas = blocos(lista, 0)
        vocacoes = []
        for e in entradas:
            textos = re.findall(r'"((?:[^"\\]|\\.)*)"', e)
            if len(textos) >= 2:
                vocacoes.append({"name": textos[0], "desc": textos[1].encode().decode("unicode_escape")})
        if vocacoes:
            saida[chave] = vocacoes
    return saida


#: as vocacoes na ordem das constantes do mod (o indice 0 e' Knight)
VOCACOES = ["KNIGHT", "PALADIN", "SORCERER", "DRUID", "MONK"]


def convicoes_de_spell() -> dict:
    """
    Nome e linhas de cada perk de spell (`spell_1..spell_5`), por vocacao.

    Eles nao moram numa tabela: sao if/elseif dentro do `getConvictionBonus` do
    bonus.lua, montando string colorida pedaco a pedaco. Aqui se pega, de cada ramo de
    vocacao, os literais na ordem em que entram — o primeiro e' o NOME do perk
    aumentado e o resto sao as linhas de bonus. Os marcadores `²`/`¹` (os
    numerinhos sobrescritos de grau) saem fora.
    """
    texto = le("bonus.lua")
    # o getConvictionBonus e' a funcao que devolve o TEXTO curto da conviccao
    inicio = texto.index('return string.format("+%d Magic Skill Boost"')
    trecho = texto[inicio:]
    fim_bloco = re.compile(r'\n\telseif \w+\.conviction ==|\nend')
    saida: dict[str, list[dict]] = {}
    for chave in ("spell_1", "spell_2", "spell_3", "spell_4", "spell_5"):
        abre = re.search(r'\.conviction == "' + chave + r'" then', trecho)
        if not abre:
            continue
        prox = fim_bloco.search(trecho, abre.end())
        corpo = trecho[abre.end(): prox.start() if prox else len(trecho)]
        ramos = re.split(r"(?:els)?e?if \w+ == (KNIGHT|PALADIN|SORCERER|DRUID|MONK) then", corpo)
        # ramos = [antes, VOCACAO, corpo, VOCACAO, corpo, ...]
        por_vocacao: dict[str, dict] = {}
        for i in range(1, len(ramos) - 1, 2):
            voc, pedaco = ramos[i], ramos[i + 1]
            limpos = []
            for cru in re.findall(r'"((?:[^"\\]|\\.)*)"', pedaco):
                t = cru.encode().decode("unicode_escape", errors="replace")
                # tira os numerinhos sobrescritos de grau e os nomes de cor
                t = re.sub(r"[°-¿]", "", t).strip()
                if t and not t.startswith("#") and t.lower() not in ("white", "green", "red"):
                    limpos.append(t)
            if limpos:
                por_vocacao[voc] = {
                    "name": limpos[0].strip(": \n"),
                    "lines": [x.strip(": \n") for x in limpos[1:] if len(x) > 2],
                }
        if por_vocacao:
            saida[chave] = [por_vocacao.get(v, {"name": "", "lines": []}) for v in VOCACOES]
    return saida


#: chave de VocationSupremeMods (vocacao PROMOVIDA do Canary) -> vocacao da roda (1..5)
VOC_PROMOVIDA = {8: 1, 7: 2, 5: 3, 6: 4, 9: 5}


def entradas_indexadas(corpo: str) -> dict[int, str]:
    """Le uma tabela Lua mista `{[0]={...}, {...}, [33]={...}}` em {indice: corpo}."""
    saida: dict[int, str] = {}
    prox = 1
    i = 0
    while i < len(corpo):
        c = corpo[i]
        if c == "[":
            fecha = corpo.find("]", i)
            miolo = corpo[i + 1 : fecha].strip()
            entre = corpo[fecha : corpo.find("{", fecha)] if corpo.find("{", fecha) != -1 else "x"
            if miolo.isdigit() and entre.strip("] =\n\t") == "":
                abre = corpo.find("{", fecha)
                bloco = blocos(corpo, abre)[0]
                saida[int(miolo)] = bloco
                prox = int(miolo) + 1
                i = abre + len(bloco) + 2
                continue
        if c == "{":
            bloco = blocos(corpo, i)[0]
            saida[prox] = bloco
            prox += 1
            i = i + len(bloco) + 2
            continue
        i += 1
    return saida


def mods() -> dict:
    """
    Nome e valor-base de cada modificador de gema: os basicos (`BasicMods`), os supremos
    por vocacao (`VocationSupremeMods` + `FlatSupremeMods`) e o nome curto que a gema
    mostra (`RegularGemDescription`). Sao eles que dao nome aos graus do workshop.
    """
    texto = le("icons.lua")

    def tabela(nome: str) -> dict[int, str]:
        abre = texto.index(nome + " = {")
        return entradas_indexadas(blocos(texto, abre + len(nome) + 3)[0])

    def campo(corpo: str, chave: str) -> str | None:
        m = re.search(chave + r'\s*=\s*"((?:[^"\\]|\\.)*)"', corpo)
        return m.group(1).encode().decode("unicode_escape") if m else None

    def numero(corpo: str, chave: str) -> float | None:
        m = re.search(chave + r"\s*=\s*([\d.]+)", corpo)
        return float(m.group(1)) if m else None

    basicos = {}
    for i, corpo in tabela("BasicMods").items():
        basicos[i] = {"text": campo(corpo, "tooltip") or "", "base": numero(corpo, "baseI") or 0}

    planos = {}
    for i, corpo in tabela("FlatSupremeMods").items():
        planos[i] = {
            "text": campo(corpo, "tooltip") or "", "desc": campo(corpo, "desc") or "",
            "base": numero(corpo, "baseI") or numero(corpo, "baseII") or 0,
            "type": campo(corpo, "type") or "",
        }

    supremos: dict[str, dict] = {}
    abre = texto.index("VocationSupremeMods = {")
    porvoc = entradas_indexadas(blocos(texto, abre + len("VocationSupremeMods = "))[0])
    for chave, corpo in porvoc.items():
        alvo = VOC_PROMOVIDA.get(chave)
        if not alvo:
            continue
        lista = {}
        for i, entrada in entradas_indexadas(corpo).items():
            lista[i] = {
                "text": campo(entrada, "tooltip") or "", "desc": campo(entrada, "desc") or "",
                "base": numero(entrada, "baseI") or numero(entrada, "baseII") or 0,
                "type": campo(entrada, "type") or "",
            }
        supremos[str(alvo)] = {**planos, **lista}

    # o texto da gema usa `@` e `#` como buracos: o client de PC troca pelos valores
    # (bonus1/bonus2, ou o `step` quando o bonus e' um degrau fixo) ja' com o grade
    gemas = {}
    for i, corpo in tabela("RegularGemDescription").items():
        gemas[i] = {
            "text": campo(corpo, "text") or "",
            "v1": numero(corpo, "bonus1") or numero(corpo, "step") or 0,
            "v2": numero(corpo, "bonus2") or numero(corpo, "step") or 0,
        }
    return {"basicMods": basicos, "supremeMods": supremos, "gemMods": gemas}


def icones() -> dict:
    """
    `WheelIcons[vocacao][slot]`: o recorte do icone de cada uma das 36 fatias, por
    vocacao. `iconRect` aponta na folha `icons-skillwheel-mediumperks` (30x30) e
    `miniIconRect` na `icons-skillwheel-smallperks` (16x16). Sem isso a roda fica so'
    com os quadrantes coloridos — foi o que faltou na primeira versao da tela web.
    """
    texto = le("icons.lua")
    corpo = blocos(texto, texto.index("WheelIcons = {") + len("WheelIcons = "))[0]
    saida: dict[str, list[dict]] = {}
    for voc, chave in enumerate(VOCACOES, start=1):
        m = re.search(r"\[" + chave + r"\]\s*=\s*\{", corpo)
        if not m:
            continue
        lista = blocos(corpo, m.end() - 1)[0]
        fatias = []
        for entrada in blocos(lista, 0):
            icone = re.search(r'iconRect\s*=\s*"([\d ]+)"', entrada)
            mini = re.search(r'miniIconRect\s*=\s*"([\d ]+)"', entrada)
            fatias.append({
                "icon": [int(n) for n in icone.group(1).split()] if icone else [0, 0, 30, 30],
                "mini": [int(n) for n in mini.group(1).split()] if mini else [0, 0, 16, 16],
            })
        if len(fatias) != 36:
            raise SystemExit(f"WheelIcons[{chave}]: esperava 36 icones, achei {len(fatias)}")
        saida[str(voc)] = fatias
    if len(saida) != 5:
        raise SystemExit(f"esperava as 5 vocacoes em WheelIcons, achei {len(saida)}")
    return saida


def main() -> None:
    geo = geometria()
    bon = bonus()
    conexoes, conectados = grafo()
    slots = []
    for i in range(36):
        s = {**geo[i], **bon[i], "slot": i + 1}
        s["connections"] = sorted(conexoes.get(i + 1, []))
        s["connecteds"] = sorted(conectados.get(i + 1, []))
        if QUADRANTE_DOMINIO[s["quadrant"]] != s["domain"]:
            raise SystemExit(f"slot {i+1}: quadrante {s['quadrant']} nao casa com o dominio {s['domain']}")
        slots.append(s)

    total = sum(s["maxPoints"] for s in slots)
    if total != 4000:
        raise SystemExit(f"os 36 slots deveriam somar 4000 pontos, somaram {total}")
    raizes = [s["slot"] for s in slots if not s["connecteds"]]
    if sorted(raizes) != [15, 16, 21, 22]:
        raise SystemExit(f"as raizes deveriam ser 15/16/21/22, sao {raizes}")

    dados = {
        "_gerado": "tools/webclient/gen_wheel_data.py — nao edite a mao",
        "slots": slots,
        "consts": constantes(),
        "perks": {**perks(), **convicoes_de_spell()},
        # estagios de revelation: pontos no dominio -> bonus de damage & healing
        "revelation": {"stages": [250, 500, 1000], "bonus": [4, 9, 20]},
        # os 3 vessels de cada dominio, na ordem em que acendem (de dentro para fora)
        "vessels": {"1": [15, 3, 7], "2": [10, 18, 5], "3": [27, 19, 32], "4": [22, 34, 30]},
        "costs": {
            "reveal": [125000, 1000000, 6000000],
            "switch": [125000, 250000, 500000],
            "enhanceBasic": [[2000000, 5], [5000000, 15], [30000000, 30]],
            "enhanceSupreme": [[5000000, 5], [12500000, 15], [75000000, 30]],
            "gradeScale": [1.10, 1.20, 1.50],
        },
        **mods(),
        "icons": icones(),
        "maxRevealedGems": 225,
    }
    SAIDA.parent.mkdir(parents=True, exist_ok=True)
    SAIDA.write_text(json.dumps(dados, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    kb = SAIDA.stat().st_size / 1024
    print(f"{SAIDA.relative_to(RAIZ)}: {len(slots)} slots, {total} pontos, {len(dados['perks'])} grupos de perk, {kb:.1f} KB")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Gera a tabela de Weapon Proficiency do webclient.

O pacote 0xC4 manda so' o id da ARMA, a experiencia e quais perks estao escolhidos.
O que cada perk faz, quantos niveis a arma tem e as opcoes de cada nivel moram no
CLIENTE (no oficial e no de PC tambem): sao duas fontes, e as duas ja' existem no
repo, entao nada aqui e' digitado a mao.

    appearances.dat  ->  flags.proficiency.proficiency_id de cada objeto
                         (qual arvore a arma usa)
    proficiencies.json -> as arvores: niveis, e os perks de cada nivel

Saida: webclient/public/data/proficiencies.json, compacto e servido sob demanda
(a janela so' busca quando abre).

    python tools/gen_proficiency_data.py [--check]
"""
from __future__ import annotations

import argparse
import glob
import json
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
TABELA = RAIZ / "server/data/items/proficiencies.json"
SAIDA = RAIZ / "webclient/public/data/proficiencies.json"

# numeros de campo do appearances.proto
CAMPO_OBJETO = 1       # Appearances.object
CAMPO_ID = 1           # Appearance.id
CAMPO_FLAGS = 3        # Appearance.flags
CAMPO_PROFICIENCY = 61  # AppearanceFlags.proficiency
CAMPO_PROFICIENCY_ID = 1  # AppearanceFlagProficiency.proficiency_id
CAMPO_VOCACAO = 62      # AppearanceFlags.restrict_to_vocation (repetido)
CAMPO_TIPO_ARMA = 64    # AppearanceFlags.weapon_type
VOCACAO_KNIGHT = 1
ARMA_BESTA = 6


def varint(b: bytes, i: int) -> tuple[int, int]:
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 0x7F) << s
        s += 7
        if not c & 0x80:
            return r, i


def walk(buf: bytes):
    """Itera (campo, wire, valor) de uma mensagem protobuf crua."""
    i, n = 0, len(buf)
    while i < n:
        chave, i = varint(buf, i)
        campo, wire = chave >> 3, chave & 7
        if wire == 0:
            val, i = varint(buf, i)
        elif wire == 2:
            ln, i = varint(buf, i)
            val = buf[i:i + ln]
            i += ln
        elif wire == 5:
            val, i = buf[i:i + 4], i + 4
        elif wire == 1:
            val, i = buf[i:i + 8], i + 8
        else:
            raise ValueError(f"wire {wire} desconhecido")
        yield campo, wire, val


def acha_appearances() -> Path:
    achados = sorted(glob.glob(str(RAIZ / "client/data/things/1525/appearances-*.dat")))
    if not achados:
        sys.exit("appearances-*.dat nao encontrado em client/data/things/1525 (os assets nao sao versionados)")
    return Path(achados[-1])


def armas_com_arvore(caminho: Path) -> dict[int, tuple[int, str]]:
    """id do item -> (arvore, coluna da tabela de experiencia)

    A coluna sai das MESMAS flags que o client de PC le: arma restrita a knight usa
    a coluna "k", besta usa "c", o resto "r" (ProficiencyData.getWeaponProfessionType).
    """
    dados = caminho.read_bytes()
    mapa: dict[int, tuple[int, str]] = {}
    for campo, wire, val in walk(dados):
        if campo != CAMPO_OBJETO or wire != 2:
            continue
        item_id = None
        prof = None
        knight = False
        tipo_arma = 0
        for c2, w2, v2 in walk(val):
            if c2 == CAMPO_ID and w2 == 0:
                item_id = v2
            elif c2 == CAMPO_FLAGS and w2 == 2:
                for c3, w3, v3 in walk(v2):
                    if c3 == CAMPO_PROFICIENCY and w3 == 2:
                        for c4, w4, v4 in walk(v3):
                            if c4 == CAMPO_PROFICIENCY_ID and w4 == 0:
                                prof = v4
                    elif c3 == CAMPO_VOCACAO and w3 == 0 and v3 == VOCACAO_KNIGHT:
                        knight = True
                    elif c3 == CAMPO_TIPO_ARMA and w3 == 0:
                        tipo_arma = v3
        if item_id and prof:
            coluna = "k" if knight else ("c" if tipo_arma == ARMA_BESTA else "r")
            mapa[item_id] = (prof, coluna)
    return mapa


def monta() -> str:
    bruto = json.loads(TABELA.read_text(encoding="utf-8"))
    arvores: dict[str, dict] = {}
    for entrada in bruto:
        pid = entrada.get("ProficiencyId")
        if pid is None:
            continue
        niveis = []
        for nivel in entrada.get("Levels", []):
            perks = []
            for perk in nivel.get("Perks", []):
                # t = tipo do perk, v = valor; os opcionais so' entram quando existem
                compacto = {"t": perk["Type"], "v": perk.get("Value", 0)}
                if "SkillId" in perk:
                    compacto["s"] = perk["SkillId"]
                if "SpellId" in perk:
                    compacto["sp"] = perk["SpellId"]
                if "AugmentType" in perk:
                    compacto["a"] = perk["AugmentType"]
                perks.append(compacto)
            niveis.append(perks)
        arvores[str(pid)] = {"nome": entrada.get("Name", f"#{pid}"), "niveis": niveis}

    itens = armas_com_arvore(acha_appearances())
    sem_arvore = sorted({p for p, _ in itens.values() if str(p) not in arvores})
    saida = {
        "_gerado": "tools/gen_proficiency_data.py — nao editar na mao",
        # id do item -> [arvore, coluna da tabela de experiencia]
        "itens": {str(k): [v[0], v[1]] for k, v in sorted(itens.items())},
        "arvores": arvores,
        # experiencia acumulada para fechar cada nivel, por coluna (const.lua)
        "xp": {
            "c": [600, 8000, 30000, 150000, 650000, 2500000, 10000000, 20000000, 30000000],
            "k": [1250, 20000, 80000, 300000, 1500000, 6000000, 20000000, 40000000, 60000000],
            "r": [1750, 25000, 100000, 400000, 2000000, 8000000, 30000000, 60000000, 90000000],
        },
    }
    if sem_arvore:
        print(f"aviso: {len(sem_arvore)} arvores citadas por item nao existem na tabela: {sem_arvore[:8]}")
    return json.dumps(saida, ensure_ascii=False, separators=(",", ":")) + "\n"


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="so' confere se o arquivo esta' em dia")
    args = ap.parse_args()

    texto = monta()
    dados = json.loads(texto)
    print(f"{len(dados['itens'])} armas, {len(dados['arvores'])} arvores, {len(texto) / 1024:.0f} KB")
    if args.check:
        atual = SAIDA.read_text(encoding="utf-8") if SAIDA.exists() else ""
        if atual != texto:
            sys.exit(f"{SAIDA.relative_to(RAIZ)} desatualizado — rode sem --check")
        print("arquivo em dia")
        return
    SAIDA.parent.mkdir(parents=True, exist_ok=True)
    SAIDA.write_text(texto, encoding="utf-8", newline="\n")
    print(f"escrito em {SAIDA.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()

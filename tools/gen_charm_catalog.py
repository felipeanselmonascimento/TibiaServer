#!/usr/bin/env python3
"""Gera o catalogo de charms do webclient a partir do Lua do SERVIDOR.

O pacote 0xD8 manda so' id/tier/criatura: nome, descricao, chance e preco moram no
cliente (no oficial tambem). Em vez de digitar isso na mao e deixar divergir do que o
charm faz de verdade, a tabela sai de
`server/data/scripts/systems/bestiary_charms.lua`, que e' a fonte da verdade do nosso
servidor.

A traducao e' nossa e mora em TRADUCAO aqui embaixo, presa ao texto INGLES que ela
traduz: se alguem mexer na descricao do Lua, o gerador PARA e avisa, em vez de deixar
o portugues mentindo sobre o efeito novo.

    python tools/gen_charm_catalog.py            # escreve o .ts
    python tools/gen_charm_catalog.py --check    # so' confere (CI/sanidade)

Saida: webclient/src/core/game/charms_data.ts (GERADO, nao editar na mao).
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
LUA = RAIZ / "server/data/scripts/systems/bestiary_charms.lua"
SAIDA = RAIZ / "webclient/src/core/game/charms_data.ts"

# nome do charm -> (descricao INGLESA esperada no Lua, traducao)
TRADUCAO: dict[str, tuple[str, str]] = {
    "Wound": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as physical damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano físico, uma vez.",
    ),
    "Enflame": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as fire damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de fogo, uma vez.",
    ),
    "Poison": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as earth damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de terra, uma vez.",
    ),
    "Freeze": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as ice damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de gelo, uma vez.",
    ),
    "Zap": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as energy damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de energia, uma vez.",
    ),
    "Curse": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as death damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de morte, uma vez.",
    ),
    "Cripple": (
        "Cripples the creature with a certain chance and paralyzes it for 10 seconds.",
        "Aleija a criatura com certa chance e a paralisa por 10 segundos.",
    ),
    "Parry": (
        "Any damage taken is reflected to the aggressor with a certain chance.",
        "Com certa chance, todo o dano que você recebe volta para quem atacou.",
    ),
    "Dodge": (
        "Dodges an attack with a certain chance without taking any damage at all.",
        "Com certa chance, esquiva do ataque e você não recebe dano nenhum.",
    ),
    "Adrenaline Burst": (
        "Bursts of adrenaline enhance your reflexes with a certain chance after you get hit and let you move faster for 10 seconds.",
        "Com certa chance, ao levar um golpe a adrenalina sobe e você anda mais rápido por 10 segundos.",
    ),
    "Numb": (
        "Numbs the creature with a certain chance after its attack and paralyzes the creature for 10 seconds.",
        "Com certa chance, depois do ataque dela, entorpece a criatura e a paralisa por 10 segundos.",
    ),
    "Cleanse": (
        "Cleanses you from within with a certain chance after you get hit and removes one random active negative status effect and temporarily makes you immune against it.",
        "Com certa chance, ao levar um golpe remove uma condição negativa ativa (sorteada) e te deixa imune a ela por um tempo.",
    ),
    "Bless": (
        "Blesses you and reduces skill and xp loss by 10% when killed by the chosen creature.",
        "Reduz em 10% a perda de skill e de experiência quando a criatura escolhida te mata.",
    ),
    "Scavenge": (
        "Enhances your chances to successfully skin/dust a skinnable/dustable creature.",
        "Aumenta a chance de conseguir esfolar ou raspar a criatura.",
    ),
    "Gut": (
        "Gutting the creature yields 20% more creature products.",
        "Estripar a criatura rende 20% mais produtos dela.",
    ),
    "Low Blow": (
        "Adds 8% critical hit chance to attacks with critical hit weapons.",
        "Soma 8% de chance de crítico nos ataques com arma que tem crítico.",
    ),
    "Divine Wrath": (
        "Triggers on a creature with a certain chance and deals 5% of its initial hit points as holy damage once.",
        "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano sagrado, uma vez.",
    ),
    "Vampiric Embrace": (
        "Adds 4% Life Leech to attacks if wearing equipment that provides life leech.",
        "Soma 4% de roubo de vida aos ataques, se você estiver usando equipamento com roubo de vida.",
    ),
    "Void's Call": (
        "Adds 2% Mana Leech to attacks if wearing equipment that provides mana leech.",
        "Soma 2% de roubo de mana aos ataques, se você estiver usando equipamento com roubo de mana.",
    ),
    "Savage Blow": (
        "Adds critical extra damage to attacks with critical hit weapons.",
        "Soma dano extra de crítico nos ataques com arma que tem crítico.",
    ),
    "Fatal Hold": (
        "Prevents creatures from fleeing due to low health for 30 seconds.",
        "Impede por 30 segundos que a criatura fuja quando estiver com pouca vida.",
    ),
    "Void Inversion": (
        "Chance to gain mana instead of losing it when taking Mana Drain damage.",
        "Chance de GANHAR mana em vez de perder quando levar dano de mana drain.",
    ),
    "Carnage": (
        "Killing a monster deals physical damage to others in a small radius.",
        "Matar um monstro causa dano físico nos outros ao redor, num raio pequeno.",
    ),
    "Overpower": (
        "Deals physical damage based on your maximum health.",
        "Causa dano físico com base na sua vida máxima.",
    ),
    "Overflux": (
        "Deals physical damage based on your maximum mana.",
        "Causa dano físico com base na sua mana máxima.",
    ),
}

TIPOS = {"CHARM_OFFENSIVE": "offensive", "CHARM_DEFENSIVE": "defensive", "CHARM_PASSIVE": "passive"}


def limpa(texto: str) -> str:
    """junta a string do Lua: `\\z` come o fim de linha e a indentacao seguinte"""
    texto = re.sub(r"\\z\s*", " ", texto)
    return re.sub(r"\s+", " ", texto).strip()


def le_lua() -> list[dict]:
    fonte = LUA.read_text(encoding="utf-8")
    charms: list[dict] = []
    for bloco in re.finditer(r"\[(\d+)\]\s*=\s*\{(.*?)\n\t\}", fonte, re.S):
        indice, corpo = int(bloco.group(1)), bloco.group(2)

        def campo(nome: str) -> str | None:
            m = re.search(rf"\b{nome}\s*=\s*\"(.*?)\"\s*,\s*\n", corpo, re.S)
            return limpa(m.group(1)) if m else None

        def lista(nome: str) -> list[float]:
            m = re.search(rf"\b{nome}\s*=\s*\{{([^}}]*)\}}", corpo)
            return [float(v) for v in m.group(1).replace(" ", "").split(",") if v] if m else []

        percent = re.search(r"\bpercent\s*=\s*([\d.]+)", corpo)
        charms.append({
            # o Lua indexa de 1 e registra com `createBestiaryCharm(id - 1)`: o id do
            # protocolo (e o nosso) e' o de base ZERO
            "id": indice - 1,
            "name": campo("name"),
            "description": campo("description"),
            "major": "CHARM_MAJOR" in corpo,
            "kind": next((v for k, v in TIPOS.items() if k in corpo), "passive"),
            "percent": float(percent.group(1)) if percent else None,
            "chance": lista("chance"),
            "points": [int(p) for p in lista("points")],
        })
    if not charms:
        sys.exit("nenhum charm lido do Lua — o formato do arquivo mudou?")
    return charms


def monta(charms: list[dict]) -> str:
    linhas = [
        "// GERADO por tools/gen_charm_catalog.py a partir de",
        "// server/data/scripts/systems/bestiary_charms.lua — NAO editar na mao.",
        "//",
        "// O 0xD8 manda so' id/tier/criatura; nome, efeito, chance e preco sao do cliente.",
        "// `points` e' o custo para subir para o tier seguinte: charm points nos MAJOR,",
        "// echoes nos MINOR (IOBestiary::sendBuyCharmRune).",
        "",
        "export interface CharmInfo {",
        "  id: number;",
        "  name: string;",
        "  major: boolean;",
        "  kind: \"offensive\" | \"defensive\" | \"passive\";",
        "  /** em portugues, para a janela */",
        "  description: string;",
        "  /** chance por tier (1..3), em %; alguns charms usam a casa decimal */",
        "  chance: number[];",
        "  /** custo de cada tier: charm points (major) ou echoes (minor) */",
        "  points: number[];",
        "}",
        "",
        "export const CHARMS: CharmInfo[] = [",
    ]
    for c in charms:
        en_lua = c["description"]
        par = TRADUCAO.get(c["name"])
        if par is None:
            sys.exit(f"charm sem traducao: {c['name']} — acrescente em TRADUCAO no gerador")
        en_esperado, pt = par
        if limpa(en_esperado) != en_lua:
            sys.exit(
                f"a descricao de '{c['name']}' mudou no Lua e a traducao ficou para tras:\n"
                f"  Lua:      {en_lua}\n  esperado: {limpa(en_esperado)}\n"
                "Atualize o par em TRADUCAO (ingles novo + portugues novo)."
            )
        chance = ", ".join(f"{v:g}" for v in c["chance"])
        pontos = ", ".join(str(v) for v in c["points"])
        pt_escapado = pt.replace("\\", "\\\\").replace('"', '\\"')
        linhas.append(
            f'  {{ id: {c["id"]}, name: "{c["name"]}", major: {"true" if c["major"] else "false"}, '
            f'kind: "{c["kind"]}", chance: [{chance}], points: [{pontos}], description: "{pt_escapado}" }},'
        )
    linhas += ["];", ""]
    return "\n".join(linhas)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="so' confere se o arquivo gerado esta' em dia")
    args = ap.parse_args()

    charms = le_lua()
    texto = monta(charms)
    if args.check:
        atual = SAIDA.read_text(encoding="utf-8") if SAIDA.exists() else ""
        if atual != texto:
            sys.exit(f"{SAIDA.relative_to(RAIZ)} esta' desatualizado — rode o gerador sem --check")
        print(f"ok: {len(charms)} charms, arquivo em dia")
        return
    SAIDA.write_text(texto, encoding="utf-8", newline="\n")
    print(f"{SAIDA.relative_to(RAIZ)}: {len(charms)} charms")


if __name__ == "__main__":
    main()

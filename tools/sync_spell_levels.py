#!/usr/bin/env python3
"""Sincroniza o `level` do dataset de spells do client com o datapack do server.

O `client/modules/gamelib/spells.lua` (SpellInfo) veio da era 8.x e nunca
acompanhou o datapack: o exemplo que denunciou foi o Flame Strike — level 8 no
dataset, level 14 no server. O game_infobanner usa esse `level` como gate dos
banners "New Spell Unlocked" (altar de vocacao e level up) e do auto-insert no
actionbar, entao a divergencia anunciava magia que o servidor recusa castar.

Fonte da verdade: os `spell:level(N)` de server/data/scripts/spells/ e
server/data-otservbr-global/scripts/ (casados por `spell:words`, com fallback
pelo `spell:name`). So o campo `level` e tocado; sem `--aplicar` apenas relata.

    python tools/sync_spell_levels.py            # dry-run, mostra o diff
    python tools/sync_spell_levels.py --aplicar
"""

import argparse
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CLIENT_SPELLS = RAIZ / "client" / "modules" / "gamelib" / "spells.lua"
SERVER_DIRS = [
    RAIZ / "server" / "data" / "scripts" / "spells",
    RAIZ / "server" / "data-otservbr-global" / "scripts",
]

RE_WORDS = re.compile(r'spell:words\("([^"]+)"\)')
RE_NAME = re.compile(r'spell:name\("([^"]+)"\)')
RE_LEVEL = re.compile(r"spell:level\((\d+)\)")


def carregar_server():
    por_words = {}
    por_nome = {}
    for base in SERVER_DIRS:
        if not base.is_dir():
            continue
        for arquivo in base.rglob("*.lua"):
            texto = arquivo.read_text(encoding="utf-8", errors="ignore")
            m_level = RE_LEVEL.search(texto)
            if not m_level:
                continue
            level = int(m_level.group(1))
            m_words = RE_WORDS.search(texto)
            m_nome = RE_NAME.search(texto)
            if m_words:
                words = m_words.group(1).strip().lower()
                if words in por_words and por_words[words] != level:
                    print(f"AVISO: words duplicadas '{words}' com levels "
                          f"{por_words[words]} e {level} ({arquivo.name}); mantendo o primeiro")
                else:
                    por_words.setdefault(words, level)
            if m_nome:
                por_nome.setdefault(m_nome.group(1).strip().lower(), level)
    return por_words, por_nome


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--aplicar", action="store_true", help="grava o spells.lua do client")
    args = parser.parse_args()

    por_words, por_nome = carregar_server()
    if not por_words:
        sys.exit("nenhum spell do server encontrado — caminho errado?")
    print(f"server: {len(por_words)} spells por words, {len(por_nome)} por nome")

    linhas = CLIENT_SPELLS.read_text(encoding="utf-8").splitlines(keepends=True)

    entrada_re = re.compile(r'^\t\t\["(.+)"\] = \{')
    fim_re = re.compile(r"^\t\t\},")
    words_re = re.compile(r'^\t\t\twords = "([^"]*)"')
    level_re = re.compile(r"^\t\t\tlevel = (\d+)(,?)\s*$")

    nome_atual = None
    words_atual = None
    linha_level = None
    level_atual = None
    ajustes = []
    sem_correspondencia = []

    def fechar_entrada():
        nonlocal nome_atual, words_atual, linha_level, level_atual
        if nome_atual and linha_level is not None:
            alvo = None
            if words_atual and words_atual.lower() in por_words:
                alvo = por_words[words_atual.lower()]
            elif nome_atual.lower() in por_nome:
                alvo = por_nome[nome_atual.lower()]
            if alvo is None:
                sem_correspondencia.append(nome_atual)
            elif alvo != level_atual:
                ajustes.append((linha_level, nome_atual, level_atual, alvo))
        nome_atual, words_atual, linha_level, level_atual = None, None, None, None

    for i, linha in enumerate(linhas):
        m = entrada_re.match(linha)
        if m:
            fechar_entrada()
            nome_atual = m.group(1)
            continue
        if nome_atual is None:
            continue
        if fim_re.match(linha):
            fechar_entrada()
            continue
        m = words_re.match(linha)
        if m:
            words_atual = m.group(1)
            continue
        m = level_re.match(linha)
        if m:
            linha_level = i
            level_atual = int(m.group(1))
    fechar_entrada()

    for _, nome, de, para in sorted(ajustes, key=lambda a: a[1]):
        print(f"  {nome}: {de} -> {para}")
    print(f"{len(ajustes)} level(s) divergentes; "
          f"{len(sem_correspondencia)} entrada(s) sem par no server (intocadas)")

    if not args.aplicar:
        print("dry-run: nada gravado (use --aplicar)")
        return

    for indice, _, _, para in ajustes:
        linhas[indice] = re.sub(r"level = \d+", f"level = {para}", linhas[indice])
    CLIENT_SPELLS.write_text("".join(linhas), encoding="utf-8")
    print(f"gravado: {CLIENT_SPELLS}")


if __name__ == "__main__":
    main()

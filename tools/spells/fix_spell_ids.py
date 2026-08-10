"""Preenche o `spell:id()` que falta nos scripts de magia do servidor.

Sintoma: a Spell List do client mostra so' parte das magias da vocacao. O
`ProtocolGame::sendBasicData` (server/src/server/network/protocol/protocolgame.cpp)
so' manda magia com `getSpellId() > 0`:

    if (spell && spell->getSpellId() > 0) validSpells.emplace_back(spell);

e 44 dos 200 scripts de `data/scripts/spells/` nunca chamam `spell:id(...)` — entre
eles as 33 de conjurar runa do druida. Sem id elas nao entram no pacote e o client
nem sabe que existem; nao adianta filtro nenhum na janela.

O id certo e' o do client: `client/modules/gamelib/spells.lua` tem a tabela oficial
(`SpellInfo.Default`), com `words` e `id` de cada magia. A ponte e' as PALAVRAS, que
sao iguais dos dois lados.

    python tools/spells/fix_spell_ids.py            # mostra o que faria
    python tools/spells/fix_spell_ids.py --write    # grava

Depois: `docker restart otbr-server-1` (o datapack e' bind mount).
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CLIENT_TABLE = REPO / "client" / "modules" / "gamelib" / "spells.lua"
SPELL_DIR = REPO / "server" / "data" / "scripts" / "spells"

WORDS_RE = re.compile(r'spell:words\(\s*"([^"]+)"')
ID_RE = re.compile(r'spell:id\((\d+)\)')
NAME_RE = re.compile(r'spell:name\(\s*"([^"]+)"')


def client_ids() -> dict[str, int]:
    """words -> id, lido do SpellInfo do client, um BLOCO por vez.

    Por blocos de proposito: varrer o arquivo procurando `words` e pegar o `id`
    mais proximo casa entradas vizinhas se alguma nao tiver o campo, e o erro sai
    silencioso — id errado, que e' pior do que id nenhum.
    """
    text = CLIENT_TABLE.read_text(encoding="utf-8-sig")
    ids: dict[str, int] = {}

    for block in re.split(r'\n\t\t\["', text)[1:]:
        w = re.search(r'words\s*=\s*"([^"]+)"', block)
        i = re.search(r'\bid\s*=\s*(\d+)', block)
        if not w or not i:
            continue

        sid = int(i.group(1))
        if sid > 0:
            ids[w.group(1).strip().lower()] = sid

    return ids


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true", help="grava as alteracoes")
    args = ap.parse_args()

    if not CLIENT_TABLE.is_file() or not SPELL_DIR.is_dir():
        print("caminhos do repo nao encontrados", file=sys.stderr)
        return 1

    ids = client_ids()
    print(f"tabela do client: {len(ids)} magias com id\n")

    added = corrected = missing = 0
    for path in sorted(SPELL_DIR.rglob("*.lua")):
        src = path.read_text(encoding="utf-8", errors="ignore")

        if "spell:register()" not in src:
            continue

        words_m = WORDS_RE.search(src)
        if not words_m:
            continue

        words = words_m.group(1).strip().lower()
        sid = ids.get(words)
        rel = path.relative_to(SPELL_DIR)
        id_m = ID_RE.search(src)

        if not sid:
            if not id_m:
                name_m = NAME_RE.search(src)
                print(f"-- {rel}: sem id na tabela do client (words={words!r}, "
                      f"name={name_m.group(1) if name_m else '?'})")
                missing += 1
            continue

        if id_m:
            atual = int(id_m.group(1))
            if atual == sid:
                continue

            # id errado e' pior do que id nenhum: o client mostra o icone, o nome e a
            # descricao de OUTRA magia (o Ice Burst e o Terra Burst estavam trocados)
            print(f"!! {rel}: id {atual} -> {sid} ({words})")
            new = src[:id_m.start()] + f"spell:id({sid})" + src[id_m.end():]
            corrected += 1
        else:
            # o id entra logo depois das palavras, que e' onde os outros scripts poem
            line_end = src.index("\n", words_m.start())
            new = src[:line_end + 1] + f"spell:id({sid})\n" + src[line_end + 1:]
            print(f"OK {rel}: id {sid} ({words})")
            added += 1

        if args.write:
            path.write_text(new, encoding="utf-8")

    print(f"\n{added} id atribuido, {corrected} id corrigido, {missing} sem correspondencia")
    if not args.write:
        print("(simulacao — rodar com --write para gravar)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

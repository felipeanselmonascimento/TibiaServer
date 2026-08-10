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
ID_RE = re.compile(r'spell:id\(')
REGISTER_RE = re.compile(r'^spell:register\(\)', re.M)
NAME_RE = re.compile(r'spell:name\(\s*"([^"]+)"')


def client_ids() -> dict[str, int]:
    """words -> id, lido do bloco SpellInfo.Default do client."""
    text = CLIENT_TABLE.read_text(encoding="utf-8-sig")
    ids: dict[str, int] = {}

    # cada entrada tem words e id no mesmo bloco; varrer em pares por proximidade
    for m in re.finditer(r'words\s*=\s*"([^"]+)"(.{0,400}?)id\s*=\s*(\d+)', text, re.S):
        words, _, sid = m.group(1), m.group(2), int(m.group(3))
        ids.setdefault(words.strip().lower(), sid)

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

    fixed = missing = 0
    for path in sorted(SPELL_DIR.rglob("*.lua")):
        src = path.read_text(encoding="utf-8", errors="ignore")

        if "spell:register()" not in src or ID_RE.search(src):
            continue

        words_m = WORDS_RE.search(src)
        if not words_m:
            continue

        words = words_m.group(1).strip().lower()
        sid = ids.get(words)
        rel = path.relative_to(SPELL_DIR)

        if not sid:
            name_m = NAME_RE.search(src)
            print(f"-- {rel}: sem id na tabela do client (words={words!r}, "
                  f"name={name_m.group(1) if name_m else '?'})")
            missing += 1
            continue

        # o id entra logo depois das palavras, que e' onde os outros scripts poem
        new = src[:words_m.end()] + src[words_m.end():]
        line_end = new.index("\n", words_m.start())
        new = new[:line_end + 1] + f"spell:id({sid})\n" + new[line_end + 1:]

        print(f"OK {rel}: id {sid} ({words})")
        fixed += 1

        if args.write:
            path.write_text(new, encoding="utf-8")

    print(f"\n{fixed} com id atribuido, {missing} sem correspondencia")
    if not args.write:
        print("(simulacao — rodar com --write para gravar)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

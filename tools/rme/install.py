"""Copia claude_bridge.lua do repo para a pasta scripts/ do editor de mapas.

    python tools/rme/install.py

Sobrescreve a copia instalada -- a fonte da verdade e sempre a do repo.
O caminho do editor pode ser trocado com a variavel RME_EDITOR_DIR.
"""
from __future__ import annotations

import filecmp
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bridge  # noqa: E402

SOURCE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "claude_bridge.lua")


def main() -> int:
    editor = os.environ.get("RME_EDITOR_DIR", bridge.DEFAULT_EDITOR_DIR)
    scripts = os.path.join(editor, "scripts")
    if not os.path.isdir(scripts):
        print(f"pasta de scripts nao encontrada: {scripts}", file=sys.stderr)
        print("aponte o editor com RME_EDITOR_DIR=<pasta do canary-map-editor>", file=sys.stderr)
        return 1

    dest = os.path.join(scripts, "claude_bridge.lua")
    if os.path.exists(dest) and filecmp.cmp(SOURCE, dest, shallow=False):
        print(f"ja atualizado: {dest}")
        return 0

    shutil.copy2(SOURCE, dest)
    print(f"instalado: {dest}")
    print("no editor: Scripts -> Claude Bridge -> Run (ou duplo-clique na lista)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

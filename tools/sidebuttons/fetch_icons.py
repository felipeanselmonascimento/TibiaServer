"""Recupera os icones dos botoes laterais (painel direito) do acervo do RubinOT.

O `game_sidebuttons` monta um botao por widget habilitado em
`data/json/default-options.json` e pede a arte em `/images/topbuttons/<nome>.png`.
Nenhum desses 28 arquivos veio no port: `data/images/topbuttons/` ainda e' a pasta do
mehah, com outra convencao de nome (`skills.png`, `battle.png`...). Sem a textura o
botao existe e funciona, mas desenha nada — o painel direito fica com um vazio no
lugar de Skills, Battle, VIP, Prey, Analytics, Cyclopedia e companhia.

De onde vem: `Desktop\RubinOT-Images\_unnamed\`, o despejo do `rtc_dump.py`
(receita em `RubinOT-Assets\_tools\LEIA-ME.md`). Eles cairam em `_unnamed` porque o
`rtc_dump` so' nomeia o que acha como string literal nos arquivos deles, e esses
caminhos sao montados em runtime (`tr("/images/topbuttons/%s.png", nome)`) — o nome
nunca aparece inteiro em lugar nenhum.

A ponte e' o hash do indice do RTC (o `key()` do `rtc_dump.py`, sem o FNV final que o
`rtc_hash.py` aplica): calcula-se o hash de `topbuttons/<nome>.png` e ele casa com o
`dat05_<hash>_20x40.png` do despejo. Os 20x40 sao os dois estados (normal/apertado)
empilhados, que e' o que o estilo UISideButton recorta.

    python tools/sidebuttons/fetch_icons.py

"""

from __future__ import annotations

import json
import os
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OPTIONS_JSON = REPO / "client" / "data" / "json" / "default-options.json"
DEST = REPO / "client" / "data" / "images" / "topbuttons"
DUMP = Path(r"C:\Users\felip\Desktop\RubinOT-Images\_unnamed")

M64 = 0xFFFFFFFFFFFFFFFF


def rtc_index_key(path: str) -> int:
    """Hash do indice do RTC — o `key()` do _tools/rtc_dump.py."""
    h = 0x9E3779B185EBCA87
    for ch in path.replace("\\", "/").lower():
        h = ((h ^ ord(ch)) * 0xC2B2AE3D27D4EB4F) & M64
        h ^= h >> 33
    h = (h * 0x165667B19E3779F9) & M64
    h ^= h >> 29
    return h


def wanted_names() -> list[str]:
    opts = json.loads(OPTIONS_JSON.read_text(encoding="utf-8"))
    buttons = opts["controlButtonsOptions"]
    return list(buttons["enabledButtons"]) + list(buttons["disabledButtons"])


def index_dump() -> dict[str, Path]:
    by_hash: dict[str, Path] = {}
    for f in DUMP.iterdir():
        parts = f.name.split("_")
        if len(parts) >= 3:
            by_hash.setdefault(parts[1], f)
    return by_hash


def main() -> int:
    if not DUMP.is_dir():
        print(f"despejo do RubinOT nao encontrado: {DUMP}", file=sys.stderr)
        print("rodar antes o _tools/rtc_dump.py do RubinOT-Assets", file=sys.stderr)
        return 1

    by_hash = index_dump()
    DEST.mkdir(parents=True, exist_ok=True)

    found = missing = 0
    for name in wanted_names():
        src = by_hash.get("%016x" % rtc_index_key(f"topbuttons/{name}.png"))
        if not src:
            print(f"-- {name}: sem correspondente no despejo")
            missing += 1
            continue

        shutil.copyfile(src, DEST / f"{name}.png")
        print(f"OK {name}.png <- {src.name}")
        found += 1

    print(f"\n{found} instalados, {missing} sem arte")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

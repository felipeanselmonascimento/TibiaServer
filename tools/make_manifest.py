#!/usr/bin/env python3
"""Gera o manifest.json que o updater do launcher consome.

Varre os arquivos distribuiveis do client (exe, init.lua, data/, modules/,
mods/), calcula o SHA256 de cada um e escreve client/manifest.json. O launcher
baixa esse manifest, compara com os arquivos locais e busca so o que mudou.

Uso:
    python tools/make_manifest.py                # usa <repo>/client
    python tools/make_manifest.py --client DIR --output ARQ
"""

import argparse
import hashlib
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

# O que o player precisa para rodar o jogo. Tudo fora desta lista (src/,
# build/, vcpkg_installed/...) e coisa de desenvolvimento e fica de fora.
# boot.epk/assets.epk = containers cifrados (camadas 1b/3) que substituem
# modules/, mods/ e a maior parte de data/ na publicacao; modules/mods so
# existem em dev. assets.epk so abre com a chave remota do login server.
INCLUDE = ["otclient.exe", "Elysera.bin", "init.lua", "otclientrc.lua",
           "boot.epk", "assets.epk", "data", "modules", "mods"]

# Nunca distribuir: logs, simbolos de debug, o proprio manifest e os arquivos
# de repo que documentam pastas de assets nao-versionadas (data/things e
# data/sounds tem .gitignore/README.md que pegavam carona no pacote).
EXCLUDE_SUFFIXES = {".log", ".pdb"}
EXCLUDE_NAMES = {"manifest.json", ".gitignore", "README.md"}

# Pastas que existem so para ferramenta local. `things/rme` e uma junction para
# things/1525 (o editor de mapas le os assets por ela) — sem esta excecao o rglob
# entra pela junction e o manifest sai com TODOS os assets duplicados: medido,
# 18.299 arquivos / 478 MB no lugar de 11.512 / 350 MB.
# `data/changelog` e o feed das patch notes: o mod busca por HTTP do proprio
# updates server e o JSON e editavel no VPS sem publish — se entrar no manifest,
# editar la quebra o SHA256 do updater (download em loop de validacao).
EXCLUDE_DIRS = {"data/things/rme", "data/changelog"}


def sha256_of(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def _fora(root: Path, f: Path) -> bool:
    rel = f.relative_to(root).as_posix()
    return any(rel.startswith(d + "/") for d in EXCLUDE_DIRS)


def iter_files(root: Path):
    for item in INCLUDE:
        p = root / item
        if p.is_file():
            yield p
        elif p.is_dir():
            yield from sorted(f for f in p.rglob("*")
                              if f.is_file() and not _fora(root, f))


def main() -> int:
    repo = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--client", type=Path, default=repo / "client")
    ap.add_argument("--output", type=Path, default=None,
                    help="padrao: <client>/manifest.json")
    args = ap.parse_args()

    root = args.client.resolve()
    if not (root / "init.lua").exists():
        print(f"erro: {root} nao parece ser a pasta do client (sem init.lua)", file=sys.stderr)
        return 1
    output = args.output or root / "manifest.json"

    files = []
    total = 0
    for f in iter_files(root):
        if f.suffix.lower() in EXCLUDE_SUFFIXES or f.name in EXCLUDE_NAMES:
            continue
        size = f.stat().st_size
        files.append({
            "path": f.relative_to(root).as_posix(),
            "size": size,
            "sha256": sha256_of(f),
        })
        total += size

    manifest = {
        "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "files": files,
    }
    output.write_text(json.dumps(manifest, indent=1) + "\n", encoding="utf-8")
    print(f"{output}: {len(files)} arquivos, {total / 1024 / 1024:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())

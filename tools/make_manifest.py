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
INCLUDE = ["otclient.exe", "Elysera.bin", "init.lua", "otclientrc.lua", "data", "modules", "mods"]

# Nunca distribuir: logs, simbolos de debug e o proprio manifest.
EXCLUDE_SUFFIXES = {".log", ".pdb"}
EXCLUDE_NAMES = {"manifest.json"}


def sha256_of(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def iter_files(root: Path):
    for item in INCLUDE:
        p = root / item
        if p.is_file():
            yield p
        elif p.is_dir():
            yield from sorted(f for f in p.rglob("*") if f.is_file())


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

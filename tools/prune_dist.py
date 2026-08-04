#!/usr/bin/env python3
"""Remove da pasta publicada tudo que nao esta no manifest.

Roda no VPS depois do publish: sobra de publicacao anterior (ex.: um binario
antigo sem as protecoes) continuaria publica e utilizavel.

    python3 prune_dist.py /opt/tibiaserver/client-dist
"""

import json
import os
import sys

# arquivos que nao entram no manifest mas devem ficar
EXTRA_KEEP = {"manifest.json", "ElyseraLauncher.zip"}


def main() -> int:
    root = sys.argv[1] if len(sys.argv) > 1 else "/opt/tibiaserver/client-dist"
    manifest = os.path.join(root, "manifest.json")
    if not os.path.exists(manifest):
        print(f"erro: {manifest} nao encontrado", file=sys.stderr)
        return 1

    with open(manifest, encoding="utf-8") as f:
        keep = {os.path.join(root, e["path"]) for e in json.load(f)["files"]}
    keep |= {os.path.join(root, n) for n in EXTRA_KEEP}

    removed = []
    for dirpath, _, names in os.walk(root):
        for name in names:
            path = os.path.join(dirpath, name)
            if path not in keep:
                os.remove(path)
                removed.append(os.path.relpath(path, root))

    print(f"removidos {len(removed)} arquivo(s) fora do manifest")
    for r in removed[:10]:
        print(f"  {r}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

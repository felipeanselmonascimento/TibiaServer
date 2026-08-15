#!/usr/bin/env python3
"""Espelha as imagens da Game Store do RubinOT para server/store-images/.

O servidor de imagens da loja deles e um repo PUBLICO no GitHub
(Imagens404/seekanddestroy, pasta R/store) — e o proprio client deles baixa de
raw.githubusercontent.com (da para ver nas descricoes do mod game_store, que
referenciam esse repo). Estrutura:

    R/store/13/   icones da arvore de categorias (o client pede "13/<icone>")
    R/store/32/   icones intermediarios (historico/summary)
    R/store/64/   icones de produto (o client pede "64/<icone>")
    R/store/*.png banners da Home

O nginx de updates (compose, porta 8090) monta server/store-images em /store, e o
config-overrides.lua aponta coinImagesURL para http://127.0.0.1:8090/store/.
A pasta NAO e versionada (server/.gitignore): este script e a fonte da verdade.

Uso:
    python tools/store/fetch_rubinot_store_images.py            # baixa o tarball
    python tools/store/fetch_rubinot_store_images.py --tarball caminho.tar.gz
"""

import argparse
import io
import sys
import tarfile
import urllib.request
from pathlib import Path

REPO_TARBALL = "https://codeload.github.com/Imagens404/seekanddestroy/tar.gz/refs/heads/main"
STORE_PREFIX = "/R/store/"
REPO_ROOT = Path(__file__).resolve().parents[2]
DEST = REPO_ROOT / "server" / "store-images"


def baixar_tarball() -> bytes:
    print(f"baixando {REPO_TARBALL} (pode demorar, ~centenas de MB)...")
    request = urllib.request.Request(REPO_TARBALL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request) as response:
        return response.read()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tarball", help="tarball ja baixado do repo (senao baixa da rede)")
    args = parser.parse_args()

    data = Path(args.tarball).read_bytes() if args.tarball else baixar_tarball()

    extraidos = 0
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tar:
        for member in tar:
            if not member.isfile():
                continue
            # nome vem como "seekanddestroy-main/R/store/64/x.png"
            idx = member.name.find(STORE_PREFIX)
            if idx < 0:
                continue
            rel = member.name[idx + len(STORE_PREFIX):]
            if not rel or rel.endswith("index.html"):
                continue

            destino = DEST / rel
            destino.parent.mkdir(parents=True, exist_ok=True)
            extracted = tar.extractfile(member)
            if extracted is None:
                continue
            destino.write_bytes(extracted.read())
            extraidos += 1

    print(f"{extraidos} arquivos em {DEST}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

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
    python tools/store/fetch_rubinot_store_images.py --normalizar-apenas

## Por que existe a normalizacao (2026-08-22)

No repo deles ha arquivo com extensao .png que na verdade e GIF ou JPEG — o
`Hireling_Dragon.png` (Dragon Dress) e GIF89a, e sao 28 no total. O loader de
imagem do client so le PNG de verdade: com um desses a oferta aparece com a
CAIXA VAZIA no jogo, sem erro nenhum no log. Como a oferta de vestido de
hireling (e a de cama, e toda que cai em SHOW_NONE no convertType do servidor)
so tem a imagem baixada para desenhar — nao ha fallback para o sprite do item —
a oferta fica simplesmente em branco.

Entao todo arquivo .png que nao comeca com a assinatura PNG e reconvertido aqui
(primeiro quadro, no caso de GIF animado). O nome nao muda: e o catalogo do
servidor que manda o nome, e ele veio do RubinOT.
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
PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
OVERRIDES = REPO_ROOT / "tools" / "store" / "overrides"


def baixar_tarball() -> bytes:
    print(f"baixando {REPO_TARBALL} (pode demorar, ~centenas de MB)...")
    request = urllib.request.Request(REPO_TARBALL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request) as response:
        return response.read()


def normalizar(pasta: Path) -> int:
    """Converte para PNG de verdade todo .png que nao e PNG (ver docstring)."""
    from PIL import Image

    convertidos = 0
    for caminho in sorted(pasta.rglob("*.png")):
        dados = caminho.read_bytes()
        if dados.startswith(PNG_MAGIC):
            continue
        try:
            with Image.open(io.BytesIO(dados)) as im:
                formato = im.format
                im.seek(0)                      # GIF/APNG animado: fica no 1o quadro
                im.convert("RGBA").save(caminho, "PNG")
        except Exception as erro:
            print(f"  NAO CONVERTIDO {caminho.relative_to(pasta)}: {erro}")
            continue
        print(f"  {caminho.relative_to(pasta)}: {formato} -> PNG")
        convertidos += 1
    return convertidos


def aplicar_overrides() -> int:
    """Copia tools/store/overrides/ por cima do espelho.

    E onde mora arte NOSSA que precisa conviver com o espelho deles — hoje o
    e_logo.png, o "E" da Elysera que substituiu o "R" do RubinOT no icone da
    categoria Elysera Special (tools/branding/make_store_logo.py). Sem esta
    copia, espelhar de novo apagaria o arquivo e a categoria ficaria sem icone.
    """
    if not OVERRIDES.is_dir():
        return 0
    copiados = 0
    for origem in sorted(OVERRIDES.rglob("*")):
        if not origem.is_file():
            continue
        destino = DEST / origem.relative_to(OVERRIDES)
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_bytes(origem.read_bytes())
        print(f"  {destino.relative_to(DEST)}")
        copiados += 1
    return copiados


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tarball", help="tarball ja baixado do repo (senao baixa da rede)")
    parser.add_argument("--normalizar-apenas", action="store_true",
                        help="so conserta o formato do que ja esta no espelho")
    args = parser.parse_args()

    if not args.normalizar_apenas:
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

    print("normalizando formato:")
    print(f"{normalizar(DEST)} arquivo(s) convertido(s) para PNG")
    print("arte nossa por cima:")
    print(f"{aplicar_overrides()} arquivo(s) copiado(s) de {OVERRIDES}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

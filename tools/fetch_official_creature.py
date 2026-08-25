#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Busca uma criatura OFICIAL da CipSoft no TibiaWiki (fandom) e salva a ficha + arte.

Irmão dos `outfits/fetch_rubinot*.py`, só que para monstro oficial: quando a CipSoft
lança criatura nova (update mais novo que os nossos assets 15.25), não há de onde
baixar `.lua` — o que existe público é o TibiaWiki. Este script junta numa pasta
tudo que se consegue de lá:

  - a arte (todos os GIFs/PNGs da própria criatura que a página usa)
  - a ficha parseada do Infobox (hp, exp, elementos, habilidades, loot...)
  - o wikitext cru (fonte da verdade para montar o .lua depois)

Uso:
    python tools/fetch_official_creature.py "Phosphorus" ["Phosphorus (Final)" ...] \
        [--dest C:\\Users\\felip\\Desktop]

Cada criatura vira uma subpasta `<dest>/<slug>/`. Sem --dest, salva no Desktop.

ARMADILHAS (aprendidas nas rodadas de Newhaven/Targuna):
  - O fandom devolve 402 pro WebFetch/urllib pelado; o `api.php` responde numa boa
    com User-Agent de navegador. NUNCA raspar o HTML: `action=parse` dá o wikitext.
  - A lista de imagens da página (`prop=images`) traz TAMBÉM os efeitos das cenas
    de habilidade (Fire Effect, missiles...) — filtrar pelo prefixo do nome da
    criatura, senão a pasta enche de lixo.
  - Arte do wiki é RENDER, não sprite: serve para VER o bicho e casar looktype
    depois. Sprite de verdade de update > 15.25 exige assets de client mais novo.
"""

import argparse
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://tibia.fandom.com/api.php"
UA = (
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/126.0 Safari/537.36"
)


def api(params: dict) -> dict:
    params = dict(params, format="json")
    url = API + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode("utf-8"))


def baixar(url: str, destino: Path) -> None:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60) as r:
        destino.write_bytes(r.read())


def parse_infobox(wikitext: str) -> dict:
    """Extrai os campos `| chave = valor` do Infobox Creature (nível 1 de chaves)."""
    ficha = {}
    # corpo do infobox: do `{{Infobox Creature` até o fecho no mesmo nível
    m = re.search(r"\{\{Infobox Creature", wikitext)
    if not m:
        return ficha
    i, depth = m.start(), 0
    for j in range(i, len(wikitext) - 1):
        if wikitext[j : j + 2] == "{{":
            depth += 1
        elif wikitext[j : j + 2] == "}}":
            depth -= 1
            if depth == 0:
                break
    corpo = wikitext[i : j + 2]
    # divide nos `|` de nível 1 (fora de {{...}} e [[...]])
    depth = 0
    campos, atual = [], []
    for k, ch in enumerate(corpo):
        par = corpo[k : k + 2]
        if par in ("{{", "[["):
            depth += 1
        elif par in ("}}", "]]"):
            depth -= 1
        if ch == "|" and depth == 1:
            campos.append("".join(atual))
            atual = []
        else:
            atual.append(ch)
    campos.append("".join(atual))
    for campo in campos[1:]:
        if "=" not in campo:
            continue
        chave, _, valor = campo.partition("=")
        chave, valor = chave.strip(), valor.strip()
        if chave and valor and not chave.startswith(("List", "GetValue")):
            ficha[chave] = valor
    return ficha


def imagens_da_criatura(page: str, nome: str) -> list[str]:
    """Arquivos de imagem da página que são DA criatura (prefixo do nome)."""
    d = api({"action": "parse", "page": page, "prop": "images"})
    todas = d.get("parse", {}).get("images", [])
    alvo = nome.lower().replace(" ", "_")
    proprias = []
    for f in todas:
        base = f.lower().replace(" ", "_")
        if base.startswith(alvo) and base.endswith((".gif", ".png", ".jpg")):
            proprias.append(f)
    return proprias


def url_do_arquivo(nome_arquivo: str) -> str | None:
    d = api(
        {
            "action": "query",
            "titles": f"File:{nome_arquivo}",
            "prop": "imageinfo",
            "iiprop": "url",
        }
    )
    for page in d.get("query", {}).get("pages", {}).values():
        info = page.get("imageinfo")
        if info:
            return info[0]["url"]
    return None


def slug(nome: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", nome.lower()).strip("_")


def buscar(nome: str, dest: Path) -> bool:
    print(f"== {nome}")
    d = api({"action": "parse", "page": nome, "prop": "wikitext"})
    if "parse" not in d:
        print(f"   página não encontrada no wiki: {d.get('error', {}).get('info', '?')}")
        return False
    wikitext = d["parse"]["wikitext"]["*"]
    pasta = dest / slug(nome)
    pasta.mkdir(parents=True, exist_ok=True)

    (pasta / "wikitext.json").write_text(
        json.dumps({"title": nome, "wikitext": wikitext}, ensure_ascii=False, indent=1),
        encoding="utf-8",
    )

    ficha = parse_infobox(wikitext)
    linhas = [f"{nome}  (TibiaWiki, ficha oficial)", "=" * 50]
    for chave, valor in ficha.items():
        valor_limpo = re.sub(r"\s+", " ", valor)
        if len(valor_limpo) > 400:
            valor_limpo = valor_limpo[:400] + " [...]"
        linhas.append(f"{chave:16} = {valor_limpo}")
    (pasta / "ficha.txt").write_text("\n".join(linhas) + "\n", encoding="utf-8")
    print(f"   ficha: {len(ficha)} campos (hp={ficha.get('hp', '?')} exp={ficha.get('exp', '?')})")

    for arquivo in imagens_da_criatura(nome, nome):
        url = url_do_arquivo(arquivo)
        if not url:
            print(f"   sem url: {arquivo}")
            continue
        destino = pasta / arquivo.replace(" ", "_")
        baixar(url, destino)
        print(f"   arte: {destino.name} ({destino.stat().st_size} bytes)")
    return True


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("nomes", nargs="+", help='nome exato da página no TibiaWiki, ex. "Phosphorus"')
    ap.add_argument(
        "--dest",
        default=str(Path.home() / "Desktop"),
        help="pasta-mãe de saída (padrão: Desktop)",
    )
    args = ap.parse_args()
    dest = Path(args.dest)
    ok = sum(buscar(n, dest) for n in args.nomes)
    print(f"\n{ok}/{len(args.nomes)} criaturas salvas em {dest}")
    return 0 if ok == len(args.nomes) else 1


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Baixa da TibiaWiki os gifs de monstro que faltam no acervo do MyAAC.

O box "Boosted" do site (template elysera) mostra o gif do boss/criatura do
dia a partir de /var/www/html/images/monsters/<nomeminusculosemespacos>.gif.
O MyAAC traz ~406 gifs; os bosses do bosstiary em geral NAO estao la (ex.:
Deathstrike). Este script:

  1. varre o datapack atras dos monstros com bloco bestiary/bosstiary
     (sao os unicos que o sorteio do boosted usa);
  2. pula o que ja existe (lista do acervo + o que ja baixamos);
  3. baixa o resto da TibiaWiki (fandom, com fallback tibiawiki.dev) para
     server/docker/quickstart/myaac/monsters/ — o Dockerfile copia essa
     pasta por cima do acervo na build da imagem.

Uso:
  docker exec otbr-myaac-1 sh -c "ls /var/www/html/images/monsters" > acervo.txt
  python tools/site/fetch_monster_gifs.py --acervo acervo.txt

Idempotente: rodar de novo so busca o que ainda falta. Bicho custom (RubinOT)
nao existe na wiki — fica no icone SVG de fallback do template, por desenho.
"""

import argparse
import pathlib
import re
import sys
import time
import urllib.parse
import urllib.request

REPO = pathlib.Path(__file__).resolve().parents[2]
MONSTER_DIR = REPO / "server" / "data-otservbr-global" / "monster"
OUT_DIR = REPO / "server" / "docker" / "quickstart" / "myaac" / "monsters"

UA = {"User-Agent": "Mozilla/5.0 (ElyseraSite; +https://elysera.online)"}

# nome no datapack -> nome do arquivo na wiki (variantes/aliases)
ALIASES = {
    "Blue Butterfly": "Butterfly (Blue)",
    "Pink Butterfly": "Butterfly (Pink)",
    "Purple Butterfly": "Butterfly (Purple)",
    "Red Butterfly": "Butterfly (Red)",
    "Yellow Butterfly": "Butterfly (Yellow)",
    "Brown Horse": "Horse (Brown)",
    "Grey Horse": "Horse (Grey)",
    "Gaz'Haragoth": "Gaz'haragoth",
    "Irgix The Flimsy": "Irgix the Flimsy",
    "Raging mage": "Raging Mage",
    "Eradicator2": "Eradicator",
    "Goshnar's Megalomania Blue": "Goshnar's Megalomania",
    "Goshnar's Megalomania Green": "Goshnar's Megalomania",
    "Nomad Blue": "Nomad (Blue)",
    "Nomad Female": "Nomad (Female)",
}


def norm(name: str) -> str:
    """Convencao do acervo do MyAAC: minusculo, so letras/digitos."""
    return re.sub(r"[^a-z0-9]", "", name.lower())


def collect_names():
    names = set()
    for lua in MONSTER_DIR.rglob("*.lua"):
        try:
            text = lua.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        if not re.search(r"bestiary|bosstiary", text, re.IGNORECASE):
            continue
        m = re.search(r'createMonsterType\("([^"]+)"\)', text)
        if m:
            names.add(m.group(1))
    return sorted(names)


def fetch(url: str):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.read()


def resolve_urls(names):
    """Resolve File:<Nome>.gif -> URL no static.wikia via api.php (50 por
    chamada). O Special:FilePath e as paginas normais levam 403 do
    anti-bot do fandom, mas o api.php e o static.wikia respondem."""
    import json
    urls = {}
    batch = 50
    for i in range(0, len(names), batch):
        chunk = names[i:i + batch]
        titles = "|".join(f"File:{ALIASES.get(n, n)}.gif" for n in chunk)
        q = urllib.parse.urlencode({
            "action": "query", "titles": titles,
            "prop": "imageinfo", "iiprop": "url", "format": "json",
        })
        try:
            data = json.loads(fetch(f"https://tibia.fandom.com/api.php?{q}"))
        except Exception as exc:
            print(f"  api.php falhou no lote {i//batch}: {exc}")
            continue
        # normalized: o MediaWiki pode ajustar o titulo (espacos, caixa).
        # Mapeia titulo-enviado -> url e dai de volta pro nome do DATAPACK
        # (que pode diferir do titulo por causa dos ALIASES).
        denorm = {e["to"]: e["from"] for e in data.get("query", {}).get("normalized", [])}
        by_sent_title = {}
        for page in data.get("query", {}).get("pages", {}).values():
            info = page.get("imageinfo")
            if not info:
                continue
            title = page.get("title", "")
            by_sent_title[denorm.get(title, title)] = info[0]["url"]
        for n in chunk:
            sent = f"File:{ALIASES.get(n, n)}.gif"
            if sent in by_sent_title:
                urls[n] = by_sent_title[sent]
        time.sleep(0.5)
    return urls


def try_download(url: str):
    # sem format=original o static.wikia converte para WebP (RIFF) por padrao
    sep = "&" if "?" in url else "?"
    try:
        data = fetch(url + sep + "format=original")
        return data if data[:3] == b"GIF" else None
    except Exception:
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--acervo", required=True, help="lista (um por linha) do images/monsters do MyAAC")
    ap.add_argument("--aplicar", action="store_true", help="sem esta flag so lista o que falta")
    args = ap.parse_args()

    have = {pathlib.Path(l.strip()).stem for l in open(args.acervo, encoding="utf-8") if l.strip()}
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    have |= {p.stem for p in OUT_DIR.glob("*.gif")}

    names = collect_names()
    missing = [n for n in names if norm(n) not in have]
    print(f"{len(names)} monstros com bestiary/bosstiary; {len(missing)} sem gif no acervo")
    if not args.aplicar:
        for n in missing:
            print("  falta:", n)
        return

    urls = resolve_urls(missing)
    print(f"api.php resolveu {len(urls)}/{len(missing)} urls")
    ok = fail = 0
    for i, name in enumerate(missing, 1):
        data = try_download(urls[name]) if name in urls else None
        if data:
            (OUT_DIR / f"{norm(name)}.gif").write_bytes(data)
            ok += 1
        else:
            fail += 1
            print(f"  sem gif na wiki: {name}")
        if i % 50 == 0:
            print(f"  ... {i}/{len(missing)} ({ok} ok)")
        time.sleep(0.2)  # educacao com o static.wikia
    print(f"baixados {ok}, sem fonte {fail} -> {OUT_DIR}")


if __name__ == "__main__":
    sys.exit(main())

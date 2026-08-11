#!/usr/bin/env python3
"""Aplica uma página custom do site (corpo em HTML) no banco do MyAAC.

As páginas criadas pelo admin do MyAAC (ex.: downloads) moram na tabela
myaac_pages, não em arquivo — este script deixa o repo como fonte da verdade:

    python tools/apply_myaac_page.py downloads

lê server/docker/quickstart/myaac/pages/<nome>.body.html, remove o comentário
de cabeçalho (anotação do repo, não vai para o site), grava em
myaac_pages.body (name=<nome>) e limpa o cache do MyAAC.

Local por padrão (containers otbr-db-1/otbr-myaac-1). Para o VPS, rodar lá
dentro com os mesmos containers (o script só usa docker exec).
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

PAGES_DIR = Path(__file__).resolve().parent.parent / "server" / "docker" / "quickstart" / "myaac" / "pages"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("name", help="nome da página em myaac_pages (ex.: downloads)")
    parser.add_argument("--db-container", default="otbr-db-1")
    parser.add_argument("--web-container", default="otbr-myaac-1")
    parser.add_argument("--db-user", default="canary")
    parser.add_argument("--db-password", default="canary")
    parser.add_argument("--db-name", default="canary")
    args = parser.parse_args()

    body_file = PAGES_DIR / f"{args.name}.body.html"
    if not body_file.exists():
        print(f"erro: {body_file} nao existe", file=sys.stderr)
        return 1

    body = body_file.read_text(encoding="utf-8")
    # o comentário de cabeçalho é anotação do repo, não conteúdo do site
    body = re.sub(r"\A\s*<!--.*?-->\s*", "", body, count=1, flags=re.S)

    escaped = body.replace("\\", "\\\\").replace("'", "\\'")
    sql = f"UPDATE myaac_pages SET body = '{escaped}' WHERE name = '{args.name}';SELECT ROW_COUNT();"

    result = subprocess.run(
        [
            "docker", "exec", "-i", args.db_container,
            "mariadb", "--default-character-set=utf8mb4",
            f"-u{args.db_user}", f"-p{args.db_password}", args.db_name,
            "-N", "-e", sql,
        ],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        return 1

    # ROW_COUNT() = 0 também cobre "página não existe" (UPDATE não cria)
    rows = result.stdout.strip().splitlines()
    if not rows or rows[-1] == "0":
        exists = subprocess.run(
            [
                "docker", "exec", "-i", args.db_container,
                "mariadb", f"-u{args.db_user}", f"-p{args.db_password}", args.db_name,
                "-N", "-e", f"SELECT COUNT(*) FROM myaac_pages WHERE name = '{args.name}';",
            ],
            capture_output=True,
            text=True,
        )
        if exists.stdout.strip() == "0":
            print(f"erro: pagina '{args.name}' nao existe em myaac_pages (crie pelo admin)", file=sys.stderr)
            return 1
        print("aviso: body identico ao que ja estava no banco")

    subprocess.run(
        [
            "docker", "exec", args.web_container,
            "sh", "-c", "find /var/www/html/system/cache -type f ! -name index.html -delete",
        ],
        check=False,
    )

    print(f"ok: '{args.name}' atualizada ({len(body)} bytes) e cache limpo")
    return 0


if __name__ == "__main__":
    sys.exit(main())

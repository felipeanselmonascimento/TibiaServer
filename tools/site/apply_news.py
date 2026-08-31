#!/usr/bin/env python3
"""Aplica o corpo de uma noticia do site (myaac_news) a partir do repo.

As noticias do MyAAC moram na tabela myaac_news, nao em arquivo — este script
deixa o repo como fonte da verdade, igual ao tools/apply_myaac_page.py faz com
as paginas:

    python tools/site/apply_news.py launch --id 1 --title "..." --date hoje

le server/docker/quickstart/myaac/news/<nome>.body.html, remove o comentario de
cabecalho (anotacao do repo, nao vai para o site) e grava em myaac_news.body.

Local por padrao (containers otbr-db-1/otbr-myaac-1). Para o VPS, rodar la
dentro (o script so usa docker exec) — e la a senha do banco NAO e a default
do dev, entao passar --db-password com a do server/docker/.env de producao:

    ssh root@<vps> 'cd /opt/tibiaserver && python3 tools/site/apply_news.py launch --db-password "<senha do .env>"'

O deploy pelo Actions leva os GIFs e o template (git pull + build da imagem do
MyAAC), mas NAO o corpo da noticia: ele mora no banco e so entra por aqui.
"""

import argparse
import re
import subprocess
import sys
import time
from pathlib import Path

# Uma copia solta do script (ex.: /tmp no VPS, extraida com git show) nao tem
# repo em volta: ali NEWS_DIR fica None e o corpo so entra por --body-file.
_HERE = Path(__file__).resolve()
NEWS_DIR = (
    _HERE.parents[2] / "server" / "docker" / "quickstart" / "myaac" / "news"
    if len(_HERE.parents) > 2 else None
)


def sql_escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace("'", "\\'")


def mariadb(args, sql: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [
            "docker", "exec", "-i", args.db_container,
            "mariadb", "--default-character-set=utf8mb4",
            f"-u{args.db_user}", f"-p{args.db_password}", args.db_name,
            "-N", "-e", sql,
        ],
        capture_output=True,
        text=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("name", help="nome do arquivo em quickstart/myaac/news (ex.: launch)")
    parser.add_argument("--id", type=int, default=1, help="id da linha em myaac_news")
    parser.add_argument("--title", help="troca tambem o titulo (max 100 chars)")
    parser.add_argument("--date", help="'hoje' para carimbar agora, ou um epoch")
    parser.add_argument("--create", action="store_true",
                        help="cria a linha em myaac_news se o --id ainda nao existir (exige --title)")
    parser.add_argument("--body-file",
                        help="le o corpo deste caminho em vez de quickstart/myaac/news/<name>.body.html "
                             "(no VPS da para aplicar sem mexer na working tree: "
                             "git fetch && git show origin/main:<caminho> > /tmp/x.html)")
    parser.add_argument("--db-container", default="otbr-db-1")
    parser.add_argument("--web-container", default="otbr-myaac-1")
    parser.add_argument("--db-user", default="canary")
    parser.add_argument("--db-password", default="canary")
    parser.add_argument("--db-name", default="canary")
    args = parser.parse_args()

    if args.body_file:
        body_file = Path(args.body_file)
    elif NEWS_DIR is None:
        print("erro: fora do repo o corpo so entra por --body-file", file=sys.stderr)
        return 1
    else:
        body_file = NEWS_DIR / f"{args.name}.body.html"
    if not body_file.exists():
        print(f"erro: {body_file} nao existe", file=sys.stderr)
        return 1

    body = body_file.read_text(encoding="utf-8")
    body = re.sub(r"\A\s*<!--.*?-->\s*", "", body, count=1, flags=re.S)

    if args.create:
        exists = mariadb(args, f"SELECT id FROM myaac_news WHERE id = {args.id};")
        if not exists.stdout.strip():
            if not args.title:
                print("erro: --create exige --title", file=sys.stderr)
                return 1
            # type=1/category=2 sao os mesmos da noticia de estreia (news normal na home)
            created = mariadb(args, (
                "INSERT INTO myaac_news (id, title, body, type, date, category, player_id) VALUES "
                f"({args.id}, '{sql_escape(args.title)}', '', 1, {int(time.time())}, 2, 0);"
            ))
            if created.returncode != 0:
                print(created.stderr, file=sys.stderr)
                return 1
            print(f"ok: linha {args.id} criada em myaac_news")

    sets = [f"body = '{sql_escape(body)}'"]
    if args.title:
        if len(args.title) > 100:
            print("erro: titulo passa de 100 chars (limite da coluna)", file=sys.stderr)
            return 1
        sets.append(f"title = '{sql_escape(args.title)}'")
    if args.date:
        stamp = int(time.time()) if args.date == "hoje" else int(args.date)
        sets.append(f"date = {stamp}")

    result = mariadb(args, f"UPDATE myaac_news SET {', '.join(sets)} WHERE id = {args.id};")
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        return 1

    check = mariadb(args, f"SELECT LENGTH(body), title FROM myaac_news WHERE id = {args.id};")
    if not check.stdout.strip():
        print(f"erro: noticia id={args.id} nao existe em myaac_news", file=sys.stderr)
        return 1

    subprocess.run(
        [
            "docker", "exec", args.web_container,
            "sh", "-c", "find /var/www/html/system/cache -type f ! -name index.html -delete",
        ],
        check=False,
    )

    size, title = check.stdout.strip().split("\t", 1)
    print(f"ok: noticia {args.id} '{title}' atualizada ({size} bytes) e cache limpo")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Compila os .lua de uma pasta de staging para BYTECODE LuaJIT (camada 2 da
proteção do client).

Distribuir bytecode em vez de fonte: `luajit -b` já entrega o dump SEM nomes de
local/upvalue nem info de linha (o `-g` é que os manteria), então o fonte some e
os decompiladores públicos de LuaJIT (imaturos; unluac/luadec nem miram LuaJIT)
não têm o que mastigar. O runtime carrega bytecode de forma transparente:
`luaL_loadbuffer` detecta o header `\x1bLJ` e não recompila nada.

ARMADILHA de compatibilidade: bytecode LuaJIT é amarrado à versão/bitness/flags
do build. Este script usa o `luajit.exe` do MESMO vcpkg que linka o client
(vcpkg_installed/.../tools/luajit), então o dump é garantido carregável. Se o
port do LuaJIT no vcpkg mudar, rebuildar client E republicar juntos.

Roda DENTRO do publish_client.ps1, sobre o staging, ANTES do --encrypt. Cada
arquivo é compilado para um .tmp, VERIFICADO (`luajit -bl` relê o bytecode) e só
então substitui o original. Falhou em compilar ou verificar? Mantém o fonte e
loga — nada quebra em silêncio.

  python tools/compile_bytecode.py --staging <dir> [--luajit <exe>] [--strict]
"""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

# .lua que NÃO devem virar bytecode: são lidos como TEXTO/dados, não executados.
# (por enquanto vazio; preencher se algum .lua for template/config lido cru.)
EXCLUDE_NAMES: set[str] = set()

LJ_BYTECODE_MAGIC = b"\x1bLJ"


def find_luajit(explicit: str | None, repo: Path) -> Path:
    if explicit:
        p = Path(explicit)
        if not p.is_file():
            sys.exit(f"luajit informado não existe: {p}")
        return p
    # procura o tool do vcpkg_installed do client (mesmo build que linka o exe)
    client = repo / "client"
    candidates = list(client.glob("vcpkg_installed/**/tools/luajit/luajit.exe"))
    if not candidates:
        candidates = list(client.glob("vcpkg_installed/**/tools/luajit/luajit"))
    if not candidates:
        sys.exit(
            "luajit.exe não encontrado em client/vcpkg_installed — "
            "buildar o client primeiro (cmake --build --preset windows-release) "
            "ou passar --luajit <caminho>"
        )
    # prefere o release
    candidates.sort(key=lambda p: ("release" not in str(p).lower(), str(p)))
    return candidates[0]


def compile_one(luajit: Path, src: Path) -> tuple[bool, str]:
    """Compila src para bytecode in-place. Retorna (ok, motivo)."""
    tmp = src.with_suffix(src.suffix + ".bctmp")
    try:
        # -b: dump de bytecode (default já é stripped; -g é que manteria debug)
        r = subprocess.run(
            [str(luajit), "-b", str(src), str(tmp)],
            capture_output=True, text=True,
        )
        if r.returncode != 0:
            return False, f"compile falhou: {r.stderr.strip() or r.stdout.strip()}"

        data = tmp.read_bytes()
        if not data.startswith(LJ_BYTECODE_MAGIC):
            return False, "saída não tem header LuaJIT (\\x1bLJ)"

        # verificação: relê o bytecode (-bl lista; falha se o dump for inválido)
        v = subprocess.run(
            [str(luajit), "-bl", str(tmp)],
            capture_output=True, text=True,
        )
        if v.returncode != 0:
            return False, f"verificação (-bl) falhou: {v.stderr.strip()}"

        os.replace(tmp, src)
        return True, "ok"
    finally:
        if tmp.exists():
            try:
                tmp.unlink()
            except OSError:
                pass


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--staging", required=True, help="pasta de staging do publish")
    ap.add_argument("--luajit", help="caminho do luajit.exe (default: do vcpkg do client)")
    ap.add_argument("--strict", action="store_true",
                    help="aborta (exit 1) se QUALQUER arquivo falhar")
    args = ap.parse_args()

    staging = Path(args.staging)
    if not staging.is_dir():
        sys.exit(f"staging não é diretório: {staging}")

    repo = Path(__file__).resolve().parent.parent
    luajit = find_luajit(args.luajit, repo)
    print(f"[bytecode] usando {luajit}")

    lua_files = sorted(staging.rglob("*.lua"))
    print(f"[bytecode] {len(lua_files)} arquivos .lua no staging")

    compiled = skipped = failed = 0
    failures: list[str] = []
    for src in lua_files:
        if src.name in EXCLUDE_NAMES:
            skipped += 1
            print(f"[bytecode] SKIP (excluído): {src.relative_to(staging)}")
            continue
        ok, reason = compile_one(luajit, src)
        if ok:
            compiled += 1
        else:
            failed += 1
            rel = src.relative_to(staging)
            failures.append(f"{rel}: {reason}")
            print(f"[bytecode] MANTÉM FONTE: {rel} -- {reason}")

    print(f"[bytecode] compilados={compiled} pulados={skipped} falhas={failed}")
    if failures:
        print("[bytecode] --- arquivos mantidos como fonte ---")
        for f in failures:
            print(f"  {f}")

    if failed and args.strict:
        print("[bytecode] --strict: abortando por causa das falhas")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Cliente da ponte com o canary map editor (Remere's).

O claude_bridge.lua roda dentro do editor e faz poll de claude_inbox.json; a
resposta sai em claude_outbox.json.

Onde esses arquivos caem depende do editor: app.storage monta o caminho como
SCRIPT_DIR .. "/" .. nome, mas SCRIPT_DIR nunca e atribuido no fonte (so lido,
lua_api_app.cpp:424), entao vale o fallback "." -- o diretorio de trabalho do
processo. Por isso aqui a gente sonda os candidatos em vez de fixar um caminho.

Uso direto:
    python tools/rme/bridge.py ping
    python tools/rme/bridge.py brushes '{"filter":"grass"}'
    python tools/rme/bridge.py apply_brush '{"brush":"grass","x":1000,"y":1000,"z":7,"w":8,"h":8}'
"""
from __future__ import annotations

import json
import os
import sys
import time

DEFAULT_EDITOR_DIR = r"C:\Users\felip\Desktop\RemeresMapEditor\canary-map-editor-v4.0-windows"

INBOX_NAME = "claude_inbox.json"
OUTBOX_NAME = "claude_outbox.json"

_resolved: str | None = None


def candidates() -> list[str]:
    """Pastas onde a ponte pode ter deixado os arquivos, da mais provavel para a menos."""
    forced = os.environ.get("RME_BRIDGE_DIR")
    if forced:
        return [forced]
    root = os.environ.get("RME_EDITOR_DIR", DEFAULT_EDITOR_DIR)
    return [root, os.path.join(root, "scripts")]


def _write_inbox(directory: str, payload: str, tries: int = 12) -> bool:
    """Grava o comando. Tenta de novo em falha transitoria.

    O os.replace bate em PermissionError quando o Lua esta lendo o arquivo no
    mesmo instante. Desistir na primeira falha fazia o cliente descartar a pasta
    boa e ficar falando sozinho com a outra ate estourar o timeout.
    """
    path = os.path.join(directory, INBOX_NAME)
    tmp = path + ".%d.tmp" % os.getpid()
    for n in range(tries):
        try:
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(payload)
            os.replace(tmp, path)      # troca atomica: o Lua nunca le meio arquivo
            return True
        except OSError:
            time.sleep(0.05 * (n + 1))
    return False


def _read_outbox(directory: str, seq: int):
    try:
        with open(os.path.join(directory, OUTBOX_NAME), encoding="utf-8") as f:
            resp = json.load(f)
    except (OSError, json.JSONDecodeError):
        return None
    return resp if resp.get("seq") == seq else None


def send(op: str, args: dict | None = None, timeout: float = 30.0) -> dict:
    """Manda um comando e devolve a resposta. Levanta TimeoutError se a ponte nao responder."""
    global _resolved

    seq = int(time.time() * 1000)
    payload = json.dumps({"seq": seq, "op": op, "args": args or {}})
    targets = [_resolved] if _resolved else candidates()

    written = [d for d in targets if _write_inbox(d, payload)]
    if not written:
        raise TimeoutError(f"nenhuma pasta gravavel entre {targets}")

    deadline = time.time() + timeout
    while time.time() < deadline:
        for directory in written:
            resp = _read_outbox(directory, seq)
            if resp is not None:
                if _resolved != directory:
                    _resolved = directory
                    for other in written:      # nao deixa inbox orfao nas outras
                        if other != directory:
                            try:
                                os.remove(os.path.join(other, INBOX_NAME))
                            except OSError:
                                pass
                return resp
        time.sleep(0.05)

    raise TimeoutError(
        f"sem resposta para {op!r} em {timeout:g}s. Sondei: {written}. "
        "A ponte esta rodando? No editor: Scripts -> Claude Bridge -> Run (ou duplo-clique)."
    )


def call(op: str, args: dict | None = None, timeout: float = 30.0) -> dict:
    """Como send(), mas levanta RuntimeError quando a ponte devolve erro."""
    resp = send(op, args, timeout)
    if not resp.get("ok"):
        raise RuntimeError(resp.get("error", "erro desconhecido"))
    return resp.get("result", {})


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    args = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
    try:
        resp = send(sys.argv[1], args)
    except TimeoutError as exc:
        print(exc, file=sys.stderr)
        return 2
    print(json.dumps(resp, ensure_ascii=False, indent=1))
    return 0 if resp.get("ok") else 1


if __name__ == "__main__":
    sys.exit(main())

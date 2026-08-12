"""Servidor MCP (stdio) que expoe o editor de mapas como ferramentas.

Sem dependencia externa: JSON-RPC 2.0 em linhas, igual aos outros tools/ do repo.
Toda chamada vai para o claude_bridge.lua rodando dentro do editor -- ver
tools/rme/bridge.py para como os dois se acham.

Registrado em .mcp.json na raiz do repo.
"""
from __future__ import annotations

import json
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bridge  # noqa: E402

DEFAULT_PROTOCOL = "2024-11-05"

_INT = {"type": "integer"}


def _region(extra: dict | None = None, required: list[str] | None = None) -> dict:
    props = {"x": _INT, "y": _INT, "z": _INT, "w": _INT, "h": _INT}
    props.update(extra or {})
    return {
        "type": "object",
        "properties": props,
        "required": required or ["x", "y", "z", "w", "h"],
    }


TOOLS = [
    {
        "name": "rme_ping",
        "description": "Confirma que a ponte esta viva. Devolve versao do editor, se ha mapa aberto e a lista de comandos disponiveis.",
        "inputSchema": {"type": "object", "properties": {}},
        "op": "ping",
    },
    {
        "name": "rme_map_info",
        "description": "Nome, arquivo, dimensoes e contagem de tiles do mapa aberto.",
        "inputSchema": {"type": "object", "properties": {}},
        "op": "map_info",
    },
    {
        "name": "rme_read_region",
        "description": "Le uma regiao retangular. Devolve, para cada tile que existe, o id do ground, os ids dos itens empilhados, se bloqueia e o id da casa. Max 4096 tiles.",
        "inputSchema": _region(),
        "op": "read_region",
    },
    {
        "name": "rme_brushes",
        "description": "Lista nomes de brush, opcionalmente filtrando por substring. Atencao: a listagem nao e exaustiva -- o campo exists diz se o filtro resolve como brush mesmo sem aparecer na lista.",
        "inputSchema": {
            "type": "object",
            "properties": {"filter": {"type": "string"}, "limit": _INT},
        },
        "op": "brushes",
    },
    {
        "name": "rme_apply_brush",
        "description": "Pinta um retangulo com um brush (pelo nome) e, por padrao, roda borderize no anel em volta. Entra como uma transacao unica: Ctrl+Z desfaz tudo.",
        "inputSchema": _region(
            {"brush": {"type": "string"}, "borderize": {"type": "boolean"}},
            ["brush", "x", "y", "z", "w", "h"],
        ),
        "op": "apply_brush",
    },
    {
        "name": "rme_borderize",
        "description": "Recalcula as bordas automaticas dos tiles existentes numa regiao, sem pintar nada.",
        "inputSchema": _region(),
        "op": "borderize",
    },
    {
        "name": "rme_add_item",
        "description": "Coloca um item por id num tile (cria o tile se nao existir). Item de chao vira o ground.",
        "inputSchema": {
            "type": "object",
            "properties": {"x": _INT, "y": _INT, "z": _INT, "id": _INT},
            "required": ["x", "y", "z", "id"],
        },
        "op": "add_item",
    },
    {
        "name": "rme_camera",
        "description": "Centraliza a visao do editor numa posicao, para o humano ver o que foi mexido.",
        "inputSchema": {
            "type": "object",
            "properties": {"x": _INT, "y": _INT, "z": _INT},
            "required": ["x", "y", "z"],
        },
        "op": "camera",
    },
    {
        "name": "rme_logs",
        "description": "Ultimas linhas de log da ponte. O painel de Scripts do editor so mostra print quando o script termina, e a ponte nao termina -- entao o log sai por aqui.",
        "inputSchema": {"type": "object", "properties": {"lines": _INT}},
        "op": "logs",
    },
    {
        "name": "rme_eval",
        "description": "Executa Lua arbitrario dentro do editor e devolve o valor. Serve para usar partes da API que ainda nao viraram ferramenta, e para redefinir ops.* em runtime sem reabrir o script.",
        "inputSchema": {
            "type": "object",
            "properties": {"code": {"type": "string"}},
            "required": ["code"],
        },
        "op": "eval",
    },
    {
        "name": "rme_stop",
        "description": "Encerra o loop da ponte dentro do editor.",
        "inputSchema": {"type": "object", "properties": {}},
        "op": "stop",
    },
]

BY_NAME = {t["name"]: t for t in TOOLS}


def _public(tool: dict) -> dict:
    return {k: v for k, v in tool.items() if k != "op"}


def call_tool(name: str, args: dict) -> dict:
    tool = BY_NAME.get(name)
    if not tool:
        return {"content": [{"type": "text", "text": f"ferramenta desconhecida: {name}"}], "isError": True}
    try:
        result = bridge.call(tool["op"], args, timeout=120.0)
        text = json.dumps(result, ensure_ascii=False, indent=1)
        return {"content": [{"type": "text", "text": text}]}
    except (TimeoutError, RuntimeError) as exc:
        return {"content": [{"type": "text", "text": str(exc)}], "isError": True}


def handle(msg: dict):
    method = msg.get("method")
    mid = msg.get("id")

    if method == "initialize":
        version = msg.get("params", {}).get("protocolVersion")
        return {
            "protocolVersion": version if isinstance(version, str) else DEFAULT_PROTOCOL,
            "capabilities": {"tools": {}},
            "serverInfo": {"name": "rme", "version": "1.0.0"},
        }
    if method == "tools/list":
        return {"tools": [_public(t) for t in TOOLS]}
    if method == "tools/call":
        params = msg.get("params", {})
        return call_tool(params.get("name", ""), params.get("arguments") or {})
    if method == "ping":
        return {}
    if mid is None:
        return None                      # notificacao (ex. notifications/initialized)
    raise LookupError(f"metodo nao suportado: {method}")


def main() -> int:
    out = sys.stdout
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except json.JSONDecodeError:
            continue

        mid = msg.get("id")
        try:
            result = handle(msg)
        except Exception as exc:                       # noqa: BLE001 - nunca derrubar o servidor
            if mid is not None:
                resp = {"jsonrpc": "2.0", "id": mid, "error": {"code": -32603, "message": str(exc)}}
                out.write(json.dumps(resp, ensure_ascii=False) + "\n")
                out.flush()
            continue

        if mid is None:
            continue                                   # notificacao nao responde
        out.write(json.dumps({"jsonrpc": "2.0", "id": mid, "result": result}, ensure_ascii=False) + "\n")
        out.flush()
    return 0


if __name__ == "__main__":
    sys.exit(main())

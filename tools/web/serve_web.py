#!/usr/bin/env python3
"""Servidor local da fase 0 do client web (build Emscripten do otclient).

Duas coisas que o browser exige e a stack local nao tem:

1. Pagina estatica com isolamento cross-origin (COOP/COEP) — a build usa
   pthreads + PROXY_TO_PTHREAD, que precisam de SharedArrayBuffer, e o browser
   so libera isso com `Cross-Origin-Opener-Policy: same-origin` +
   `Cross-Origin-Embedder-Policy: require-corp`.
2. Ponte WebSocket -> TCP para o game server: o Canary fala TCP puro e o
   browser so fala WebSocket. O client em Emscripten liga em
   `ws(s)://<externaladdress>:443` (protocolgame.cpp troca 7172 por 443), com
   subprotocolo "binary"; aqui o 443 e' a ponte, que abre o TCP 7172 e copia
   bytes nos dois sentidos, sem olhar o conteudo (XTEA/RSA passam intactos).

Tudo stdlib (http.server + socket + RFC 6455 na mao) para nao depender de pip.

    python tools/web/serve_web.py --root client/build-emscripten-web
    # pagina: http://127.0.0.1:8096/otclient.html
    # ponte:  ws://127.0.0.1:443  ->  tcp 127.0.0.1:7172
"""
import argparse
import base64
import hashlib
import os
import socket
import struct
import sys
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

WS_GUID = b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


# ---------------------------------------------------------------- estatico --
class IsolatedHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".data": "application/octet-stream",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".json": "application/json",
    }

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "cross-origin")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):  # menos ruido: so o que nao for 200/304
        if args and str(args[1]) not in ("200", "304", "206"):
            sys.stderr.write("[http] %s %s\n" % (self.address_string(), fmt % args))


# ------------------------------------------------------------------ ponte --
def _recv_exact(sock, n):
    buf = b""
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("socket fechado")
        buf += chunk
    return buf


def _ws_handshake(client):
    data = b""
    while b"\r\n\r\n" not in data:
        chunk = client.recv(4096)
        if not chunk:
            raise ConnectionError("handshake truncado")
        data += chunk
    head = data.split(b"\r\n\r\n", 1)[0].decode("latin-1")
    headers = {}
    for line in head.split("\r\n")[1:]:
        if ":" in line:
            k, v = line.split(":", 1)
            headers[k.strip().lower()] = v.strip()
    key = headers.get("sec-websocket-key")
    if not key:
        client.sendall(b"HTTP/1.1 400 Bad Request\r\n\r\n")
        raise ConnectionError("sem Sec-WebSocket-Key (nao e' websocket)")
    accept = base64.b64encode(hashlib.sha1(key.encode() + WS_GUID).digest()).decode()
    resp = (
        "HTTP/1.1 101 Switching Protocols\r\n"
        "Upgrade: websocket\r\n"
        "Connection: Upgrade\r\n"
        f"Sec-WebSocket-Accept: {accept}\r\n"
    )
    protos = [p.strip() for p in headers.get("sec-websocket-protocol", "").split(",") if p.strip()]
    if protos:
        resp += f"Sec-WebSocket-Protocol: {protos[0]}\r\n"
    resp += "\r\n"
    client.sendall(resp.encode())
    return headers


def _ws_read_frame(sock):
    """Devolve (opcode, payload) de um frame do cliente (sempre mascarado)."""
    b1, b2 = _recv_exact(sock, 2)
    opcode = b1 & 0x0F
    masked = b2 & 0x80
    length = b2 & 0x7F
    if length == 126:
        length = struct.unpack("!H", _recv_exact(sock, 2))[0]
    elif length == 127:
        length = struct.unpack("!Q", _recv_exact(sock, 8))[0]
    mask = _recv_exact(sock, 4) if masked else None
    payload = _recv_exact(sock, length) if length else b""
    if mask:
        payload = bytes(c ^ mask[i % 4] for i, c in enumerate(payload))
    return opcode, payload


def _ws_frame(opcode, payload):
    head = bytes([0x80 | opcode])
    n = len(payload)
    if n < 126:
        head += bytes([n])
    elif n < 65536:
        head += bytes([126]) + struct.pack("!H", n)
    else:
        head += bytes([127]) + struct.pack("!Q", n)
    return head + payload


def _pump_tcp_to_ws(tcp, ws, tag):
    try:
        while True:
            data = tcp.recv(65536)
            if not data:
                break
            ws.sendall(_ws_frame(0x2, data))
    except OSError:
        pass
    finally:
        try:
            ws.sendall(_ws_frame(0x8, struct.pack("!H", 1000)))
        except OSError:
            pass
        _close(ws)
        sys.stderr.write(f"[ws] {tag} game server fechou\n")


def _close(s):
    try:
        s.shutdown(socket.SHUT_RDWR)
    except OSError:
        pass
    try:
        s.close()
    except OSError:
        pass


def _bridge(client, addr, target):
    tag = f"{addr[0]}:{addr[1]}"
    tcp = None
    try:
        headers = _ws_handshake(client)
        tcp = socket.create_connection(target)
        tcp.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        sys.stderr.write(f"[ws] {tag} -> tcp {target[0]}:{target[1]} (proto={headers.get('sec-websocket-protocol', '-')})\n")
        threading.Thread(target=_pump_tcp_to_ws, args=(tcp, client, tag), daemon=True).start()
        while True:
            opcode, payload = _ws_read_frame(client)
            if opcode in (0x1, 0x2):  # texto/binario: tudo vira bytes pro TCP
                tcp.sendall(payload)
            elif opcode == 0x9:  # ping
                client.sendall(_ws_frame(0xA, payload))
            elif opcode == 0x8:  # close
                break
            # 0xA pong e 0x0 continuacao: ignorados (o client nao fragmenta)
    except (OSError, ConnectionError) as e:
        sys.stderr.write(f"[ws] {tag} {e}\n")
    finally:
        if tcp:
            _close(tcp)
        _close(client)
        sys.stderr.write(f"[ws] {tag} encerrada\n")


def serve_bridge(bind, port, target):
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((bind, port))
    srv.listen(16)
    sys.stderr.write(f"[ws] ponte ws://{bind}:{port} -> tcp://{target[0]}:{target[1]}\n")
    while True:
        client, addr = srv.accept()
        client.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        threading.Thread(target=_bridge, args=(client, addr, target), daemon=True).start()


# ------------------------------------------------------------------- main --
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", required=True, help="pasta com otclient.html/.js/.wasm/.data")
    ap.add_argument("--bind", default="0.0.0.0", help="interface (0.0.0.0 para testar do iPhone na mesma rede)")
    ap.add_argument("--http-port", type=int, default=8096)
    ap.add_argument("--ws-port", type=int, default=443, help="porta da ponte (o client liga em 443)")
    ap.add_argument("--game", default="127.0.0.1:7172", help="host:porta TCP do game server")
    args = ap.parse_args()

    if not os.path.isdir(args.root):
        sys.exit(f"pasta nao existe: {args.root}")
    host, port = args.game.rsplit(":", 1)
    target = (host, int(port))

    threading.Thread(target=serve_bridge, args=(args.bind, args.ws_port, target), daemon=True).start()

    httpd = ThreadingHTTPServer((args.bind, args.http_port), partial(IsolatedHandler, directory=args.root))
    sys.stderr.write(f"[http] http://127.0.0.1:{args.http_port}/otclient.html  (root={os.path.abspath(args.root)})\n")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()

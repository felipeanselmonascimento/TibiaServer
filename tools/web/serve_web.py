#!/usr/bin/env python3
"""Servidor local do client web (build Emscripten do otclient) — uma origem so'.

O browser exige:

1. Pagina com isolamento cross-origin (COOP/COEP) — a build usa pthreads +
   PROXY_TO_PTHREAD, que precisam de SharedArrayBuffer, e o browser so' libera isso em
   CONTEXTO SEGURO: localhost, ou https. Num telefone na rede local so' https serve.
2. Tudo que a pagina toca vem da MESMA origem (sem mixed content, sem CORS):
     /login          -> login-server        http://127.0.0.1:8088/login
     /updates/...    -> nginx updates       http://127.0.0.1:8090/...
     /gauth/...      -> gauth (Google)      http://127.0.0.1:8093/...
     /game           -> ponte WebSocket->TCP do game server (127.0.0.1:7172)
   O client em Emscripten liga o jogo em ws(s)://<origem da pagina>/game
   (webconnection.cpp) e le TIBIASERVER_LOGIN_URL/UPDATE_URL/GAUTH_URL do ENV que o
   dev.html preenche com location.origin (tools/web/build_web.py). Em producao o Caddy
   faz exatamente este mapa.

Tudo stdlib (http.server + ssl + http.client + RFC 6455 na mao), sem pip.

    python tools/web/serve_web.py --make-certs        # CA + cert (openssl) em tools/web/certs/
    python tools/web/serve_web.py --root client/build-emscripten-web            # http://127.0.0.1:8096
    python tools/web/serve_web.py --root client/build-emscripten-web --tls      # https://<ip-do-pc>:8096

iPhone: instalar tools/web/certs/rootCA.pem (AirDrop/e-mail -> Ajustes -> Perfil ->
Instalar; depois Ajustes > Geral > Sobre > Ajustes de Confianca de Certificado -> ligar)
e abrir https://<ip-do-pc>:8096/dev.html no Safari. iOS 17+.
"""
import argparse
import base64
import hashlib
import http.client
import os
import socket
import ssl
import struct
import subprocess
import sys
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

WS_GUID = b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
CERT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "certs")

# rotas de reverse proxy: prefixo da pagina -> (host, porta, prefixo removido?)
PROXIES = {
    "/login": ("127.0.0.1", 8088, False),
    "/updates/": ("127.0.0.1", 8090, True),
    "/gauth/": ("127.0.0.1", 8093, True),
}
GAME_TARGET = ("127.0.0.1", 7172)
THINGS_DIR = None            # pasta com os assets 15.25 crus (folhas .lzma etc.), servida em /things/1525/
MOUNTS = {}                  # "/beta" -> pasta estatica extra (o client web nativo em TS, build com base /beta/)
THINGS_PREFIX = "/things/1525/"


# ---------------------------------------------------------------- handler --
class WebHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".data": "application/octet-stream",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".json": "application/json",
    }
    protocol_version = "HTTP/1.1"

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "cross-origin")
        if not getattr(self, "_immutable", False):
            self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):  # menos ruido: so' o que nao for 2xx/304
        if args and str(args[1])[:1] not in ("2", "3"):
            sys.stderr.write("[http] %s %s\n" % (self.address_string(), fmt % args))

    # -- despacho ------------------------------------------------------------
    def _route(self):
        path = self.path.split("?", 1)[0]
        if THINGS_DIR and path.startswith(THINGS_PREFIX) and self.command in ("GET", "HEAD"):
            self._serve_things(path[len(THINGS_PREFIX):])
            return True
        if path == "/game" and "websocket" in self.headers.get("Upgrade", "").lower():
            self._game_bridge()
            return True
        for prefix, root in MOUNTS.items():
            if (path == prefix or path.startswith(prefix + "/")) and self.command in ("GET", "HEAD"):
                self._serve_mount(prefix, root, path)
                return True
        for prefix, (host, port, strip) in PROXIES.items():
            if path == prefix or path.startswith(prefix) or (not prefix.endswith("/") and path.startswith(prefix + "?")):
                self._proxy(host, port, strip, prefix)
                return True
        return False

    def _serve_mount(self, prefix, root, path):
        # pasta estatica num subcaminho: /beta -> /beta/index.html; arquivo com hash = cache longo
        rel = path[len(prefix):].lstrip("/") or "index.html"
        full = os.path.normpath(os.path.join(root, rel))
        if not full.startswith(os.path.normpath(root)) or os.path.isdir(full):
            full = os.path.join(root, "index.html")
        if not os.path.isfile(full):
            self.send_error(404, "File not found")
            return
        self._immutable = "/assets/" in path or "/webassets/sheets/" in path
        ctype = self.guess_type(full)
        with open(full, "rb") as f:
            data = f.read()
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        if self._immutable:
            self.send_header("Cache-Control", "public, max-age=31536000, immutable")
        self.end_headers()
        if self.command == "GET":
            self.wfile.write(data)

    def list_directory(self, path):
        # sem listagem de diretorio (a raiz mostrava os arquivos do pacote)
        self.send_error(404, "File not found")
        return None

    def do_GET(self):
        # raiz = o jogo (autostart)
        if self.path in ("/", ""):
            self.path = "/dev.html"
        if not self._route():
            super().do_GET()

    def do_HEAD(self):
        if not self._route():
            super().do_HEAD()

    def do_POST(self):
        if not self._route():
            self.send_error(405)

    def do_OPTIONS(self):
        if not self._route():
            self.send_response(204)
            self.end_headers()

    # -- assets lazy (nome com hash -> cache imutavel) ---------------------------
    def _serve_things(self, name):
        if "/" in name or name.startswith(".") or not name:
            self.send_error(404)
            return
        full = os.path.join(THINGS_DIR, name)
        if not os.path.isfile(full):
            self.send_error(404)
            return
        size = os.path.getsize(full)
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(size))
        self.send_header("Cache-Control", "public, max-age=31536000, immutable")
        self._immutable = True
        self.end_headers()
        if self.command == "HEAD":
            return
        with open(full, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)

    # -- reverse proxy ---------------------------------------------------------
    def _proxy(self, host, port, strip, prefix):
        target_path = self.path[len(prefix) - 1:] if strip else self.path
        if strip and not target_path.startswith("/"):
            target_path = "/" + target_path
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else None
        headers = {k: v for k, v in self.headers.items()
                   if k.lower() not in ("host", "connection", "accept-encoding", "keep-alive", "transfer-encoding")}
        headers["Host"] = f"{host}:{port}"
        headers["X-Forwarded-Proto"] = "https" if isinstance(self.connection, ssl.SSLSocket) else "http"
        try:
            conn = http.client.HTTPConnection(host, port, timeout=30)
            conn.request(self.command, target_path, body=body, headers=headers)
            resp = conn.getresponse()
            data = resp.read()
        except OSError as e:
            self.send_error(502, f"upstream {host}:{port}: {e}")
            return
        self.send_response(resp.status, resp.reason)
        for k, v in resp.getheaders():
            if k.lower() in ("transfer-encoding", "connection", "content-length", "keep-alive",
                             "access-control-allow-origin", "cross-origin-resource-policy"):
                continue
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)
        conn.close()

    # -- ponte WebSocket -> TCP ------------------------------------------------
    def _game_bridge(self):
        key = self.headers.get("Sec-WebSocket-Key")
        if not key:
            self.send_error(400, "sem Sec-WebSocket-Key")
            return
        accept = base64.b64encode(hashlib.sha1(key.encode() + WS_GUID).digest()).decode()
        protos = [p.strip() for p in self.headers.get("Sec-WebSocket-Protocol", "").split(",") if p.strip()]
        resp = ("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                f"Sec-WebSocket-Accept: {accept}\r\n")
        if protos:
            resp += f"Sec-WebSocket-Protocol: {protos[0]}\r\n"
        resp += "\r\n"
        self.wfile.write(resp.encode())
        self.wfile.flush()
        self.close_connection = True
        tag = f"{self.client_address[0]}:{self.client_address[1]}"
        bridge(self.connection, tag, GAME_TARGET)


def _recv_exact(sock, n):
    buf = b""
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("socket fechado")
        buf += chunk
    return buf


def _ws_read_frame(sock):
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


def _close(s):
    for fn in (lambda: s.shutdown(socket.SHUT_RDWR), s.close):
        try:
            fn()
        except OSError:
            pass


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


def bridge(client, tag, target):
    """client: socket ja' com o handshake feito (pode ser SSLSocket)."""
    tcp = None
    try:
        tcp = socket.create_connection(target)
        tcp.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        client.settimeout(None)
        sys.stderr.write(f"[ws] {tag} -> tcp {target[0]}:{target[1]}\n")
        threading.Thread(target=_pump_tcp_to_ws, args=(tcp, client, tag), daemon=True).start()
        while True:
            opcode, payload = _ws_read_frame(client)
            if opcode in (0x1, 0x2):
                tcp.sendall(payload)
            elif opcode == 0x9:
                client.sendall(_ws_frame(0xA, payload))
            elif opcode == 0x8:
                break
    except (OSError, ConnectionError) as e:
        sys.stderr.write(f"[ws] {tag} {e}\n")
    finally:
        if tcp:
            _close(tcp)
        _close(client)
        sys.stderr.write(f"[ws] {tag} encerrada\n")


# ------------------------------------------------------------------ certs --
def make_certs(ips):
    """CA propria + certificado do servidor (openssl). O iPhone precisa confiar na CA."""
    os.makedirs(CERT_DIR, exist_ok=True)
    ca_key, ca_pem = os.path.join(CERT_DIR, "rootCA-key.pem"), os.path.join(CERT_DIR, "rootCA.pem")
    key, csr, crt = (os.path.join(CERT_DIR, n) for n in ("server-key.pem", "server.csr", "server.pem"))
    sans = ",".join(["DNS:localhost"] + [f"IP:{ip}" for ip in ips])
    ext = os.path.join(CERT_DIR, "san.cnf")
    with open(ext, "w") as f:
        f.write(f"subjectAltName={sans}\nextendedKeyUsage=serverAuth\nbasicConstraints=CA:FALSE\n")
    if not os.path.exists(ca_pem):
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", ca_key, "-out", ca_pem,
                        "-days", "3650", "-subj", "/CN=Elysera Dev CA"], check=True)
    subprocess.run(["openssl", "req", "-newkey", "rsa:2048", "-nodes", "-keyout", key, "-out", csr,
                    "-subj", "/CN=elysera-dev"], check=True)
    subprocess.run(["openssl", "x509", "-req", "-in", csr, "-CA", ca_pem, "-CAkey", ca_key, "-CAcreateserial",
                    "-out", crt, "-days", "825", "-extfile", ext], check=True)
    os.remove(csr)
    print(f"ok: {crt} (SAN {sans})\nCA para o iPhone: {ca_pem}")


def lan_ips():
    ips = set()
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            ip = info[4][0]
            if not ip.startswith("127."):
                ips.add(ip)
    except OSError:
        pass
    return sorted(ips)


# ------------------------------------------------------------------- main --
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", help="pasta com otclient.html/.js/.wasm/.data")
    ap.add_argument("--bind", default="0.0.0.0")
    ap.add_argument("--port", type=int, default=8096)
    ap.add_argument("--tls", action="store_true", help="https com tools/web/certs/server.pem")
    ap.add_argument("--game", default="127.0.0.1:7172", help="host:porta TCP do game server")
    ap.add_argument("--login", default="127.0.0.1:8088", help="upstream de /login (login-server)")
    ap.add_argument("--updates", default="127.0.0.1:8090", help="upstream de /updates/ (nginx updates)")
    ap.add_argument("--gauth", default="127.0.0.1:8093", help="upstream de /gauth/ (gauth)")
    ap.add_argument("--things-dir", default=None, help="pasta data/things/1525 crua, servida em /things/1525/ (assets lazy)")
    ap.add_argument("--mount", action="append", default=[], metavar="/PREFIXO=PASTA", help="pasta estatica extra num subcaminho (ex.: /beta=webclient/dist)")
    ap.add_argument("--make-certs", action="store_true", help="gera CA + certificado (openssl) e sai")
    ap.add_argument("--ip", action="append", help="IP extra no certificado (repetivel); padrao: IPs da maquina")
    args = ap.parse_args()

    if args.make_certs:
        make_certs(["127.0.0.1"] + (args.ip or lan_ips()))
        return
    if not args.root or not os.path.isdir(args.root):
        sys.exit("--root obrigatorio (pasta com o build)")
    def hp(v):
        h, p = v.rsplit(":", 1)
        return h, int(p)
    global GAME_TARGET, THINGS_DIR
    GAME_TARGET = hp(args.game)
    THINGS_DIR = args.things_dir
    for m in args.mount:
        prefix, root = m.split("=", 1)
        MOUNTS["/" + prefix.strip("/")] = os.path.abspath(root)
    PROXIES["/login"] = (*hp(args.login), False)
    PROXIES["/updates/"] = (*hp(args.updates), True)
    PROXIES["/gauth/"] = (*hp(args.gauth), True)

    httpd = ThreadingHTTPServer((args.bind, args.port), partial(WebHandler, directory=args.root))
    httpd.daemon_threads = True
    scheme = "http"
    if args.tls:
        crt, key = os.path.join(CERT_DIR, "server.pem"), os.path.join(CERT_DIR, "server-key.pem")
        if not os.path.exists(crt):
            sys.exit("sem certificado: rode --make-certs antes")
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(crt, key)
        httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)
        scheme = "https"
    hosts = ["127.0.0.1"] + (lan_ips() if args.bind == "0.0.0.0" else [])
    for h in hosts:
        sys.stderr.write(f"[http] {scheme}://{h}:{args.port}/dev.html\n")
    sys.stderr.write(f"[ws] /game -> tcp://{GAME_TARGET[0]}:{GAME_TARGET[1]}  | proxies: {', '.join(PROXIES)}" + (f" | mounts: {MOUNTS}" if MOUNTS else "") + "\n")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()

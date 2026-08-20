"""Elysera gauth — login social (Google OAuth) para o client do jogo.

Fluxo (contrato herdado do client_login do RubinOT, ver
client/modules/client_login/entergame.lua):

  1. O client gera um state ("google_" + md5) e abre o navegador em
     GET /webservices/gauth/login?state=S  -> redirect para o consent do Google
  2. O client fica pollando GET /webservices/gauth/check?session=S a cada 1s;
     enquanto o jogador nao termina, respondemos {"pending": true}
  3. O Google volta em GET /webservices/gauth/callback?code&state; trocamos o
     code pelo id_token, extraimos o e-mail, achamos/criamos a conta e geramos
     um token de login (account_gtokens, hash sha256 no banco)
  4. O check passa a responder {"success": true, "account": {email, ptoken,
     gtoken}} (uma vez so; a linha e apagada). O client entao faz o POST de
     login normal com password=ptoken — o NOSSO login-server (fork em
     login-server/) valida o token na account_gtokens quando o sha1 da senha
     nao casa.

Recuperacao de senha (o "Account Lost" do site aponta para ca — sem SMTP):

  GET  /webservices/gauth/recover      -> state gerado AQUI (nao vem de fora),
                                          redirect para o consent do Google
  GET  /webservices/gauth/callback     -> state "recover_*": acha a conta do
                                          e-mail verificado (NUNCA cria), emite
                                          um token de reset de uso unico (so o
                                          sha256 vai pro banco, TTL 10 min) e
                                          rende o formulario de senha nova
  POST /webservices/gauth/recover/set  -> valida token+senha, grava sha1 na
                                          accounts e DERRUBA account_sessions e
                                          account_gtokens da conta (sessoes e
                                          tokens antigos morrem na hora)

As tabelas sao criadas aqui mesmo no boot (CREATE TABLE IF NOT EXISTS) para
nao mexer na numeracao de migrations do Canary — funciona igual no VPS.

Modo dev (NUNCA ligar em producao): GAUTH_DEV_FAKE_EMAIL=<email> pula o Google
e autentica esse e-mail direto — e' o que o teste E2E local usa.
"""

import base64
import hashlib
import html
import json
import logging
import os
import re
import secrets
import time

import pymysql
import requests
from flask import Flask, jsonify, redirect, request

logging.basicConfig(level=logging.INFO, format="%(asctime)s [gauth] %(levelname)s %(message)s")
log = logging.getLogger(__name__)

app = Flask(__name__)

DB = {
    "host": os.environ.get("MYSQL_HOST", "127.0.0.1"),
    "port": int(os.environ.get("MYSQL_PORT", "3306")),
    "user": os.environ.get("MYSQL_USER", "canary"),
    "password": os.environ.get("MYSQL_PASS", "canary"),
    "database": os.environ.get("MYSQL_DBNAME", "canary"),
}

# URL publica deste servico (base dos redirects do OAuth). Em producao o Caddy
# encaminha login.elysera.online/webservices/gauth/* para ca.
PUBLIC_URL = os.environ.get("GAUTH_PUBLIC_URL", "http://127.0.0.1:8093").rstrip("/")
GOOGLE_CLIENT_ID = os.environ.get("GAUTH_GOOGLE_CLIENT_ID", "")
GOOGLE_CLIENT_SECRET = os.environ.get("GAUTH_GOOGLE_CLIENT_SECRET", "")
TOKEN_TTL_DAYS = int(os.environ.get("GAUTH_TOKEN_TTL_DAYS", "30"))
AUTO_CREATE = os.environ.get("GAUTH_AUTO_CREATE", "1") not in ("0", "false", "")
DEV_FAKE_EMAIL = os.environ.get("GAUTH_DEV_FAKE_EMAIL", "")

SESSION_TTL_SECONDS = 900  # state pendente vale 15 min
STATE_RE = re.compile(r"^[A-Za-z]+_[0-9a-fA-F]{16,64}$")

# Reset de senha: token de uso unico, vida curta de proposito (o jogador acabou
# de sair do consent do Google — 10 min e' folga de sobra).
RECOVER_TTL_SECONDS = 600
RECOVER_TOKEN_RE = re.compile(r"^[0-9a-f]{64}$")

# Login do SITE via Google ("Sign in with Google" da pagina de login do MyAAC):
# apos o consent, o gauth emite um token de uso unico e devolve o navegador
# para esta URL do site (pagina gauth-login.php, que valida o token direto no
# banco compartilhado e cria a sessao do MyAAC). Vida curtissima: o redirect
# e' imediato.
SITE_LOGIN_URL = os.environ.get(
    "GAUTH_SITE_LOGIN_URL", "http://127.0.0.1:8080/?subtopic=gauth-login"
)
SITE_LOGIN_TTL_SECONDS = 120
PASSWORD_MIN, PASSWORD_MAX = 8, 64

GOOGLE_AUTH_URL = "https://accounts.google.com/o/oauth2/v2/auth"
GOOGLE_TOKEN_URL = "https://oauth2.googleapis.com/token"

RESULT_PAGE = """<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>Elysera</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  body {{ background: #12100d; color: #e8dcc0; font-family: Georgia, serif;
         display: flex; align-items: center; justify-content: center;
         min-height: 100vh; margin: 0; text-align: center; }}
  .card {{ background: #1d1a14; border: 1px solid #3a3225; border-radius: 8px;
           padding: 40px 48px; max-width: 420px; }}
  h1 {{ color: #d4af37; font-size: 1.5em; margin: 0 0 12px; }}
  p {{ margin: 6px 0; line-height: 1.5; }}
  .muted {{ color: #8d8064; font-size: 0.9em; }}
</style></head><body><div class="card">
<h1>{title}</h1><p>{message}</p>
<p class="muted">{hint}</p>
</div></body></html>"""

# Formulario de senha nova. O token de reset vai so no campo hidden (nunca em
# URL — nao vaza por Referer nem historico) e tambem faz o papel do CSRF: e'
# imprevisivel, de uso unico e amarrado a UMA conta.
RECOVER_FORM_PAGE = """<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>Elysera — nova senha</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  body {{ background: #12100d; color: #e8dcc0; font-family: Georgia, serif;
         display: flex; align-items: center; justify-content: center;
         min-height: 100vh; margin: 0; text-align: center; }}
  .card {{ background: #1d1a14; border: 1px solid #3a3225; border-radius: 8px;
           padding: 40px 48px; max-width: 420px; }}
  h1 {{ color: #d4af37; font-size: 1.5em; margin: 0 0 12px; }}
  p {{ margin: 6px 0; line-height: 1.5; }}
  .muted {{ color: #8d8064; font-size: 0.9em; }}
  .error {{ color: #d9534f; margin: 10px 0; }}
  input[type=password] {{ display: block; width: 100%; box-sizing: border-box;
    margin: 8px 0; padding: 10px; background: #12100d; color: #e8dcc0;
    border: 1px solid #3a3225; border-radius: 4px; font-size: 1em; }}
  button {{ margin-top: 12px; padding: 10px 28px; background: #d4af37;
    color: #12100d; border: 0; border-radius: 4px; font-size: 1em;
    font-family: inherit; cursor: pointer; }}
</style></head><body><div class="card">
<h1>Definir nova senha</h1>
<p>Conta de <b>{email}</b></p>
{error}
<form method="post" action="/webservices/gauth/recover/set" autocomplete="off">
  <input type="hidden" name="token" value="{token}">
  <input type="password" name="password" placeholder="Nova senha"
         minlength="{pw_min}" maxlength="{pw_max}" required autocomplete="new-password" autofocus>
  <input type="password" name="confirm" placeholder="Repita a senha"
         minlength="{pw_min}" maxlength="{pw_max}" required autocomplete="new-password">
  <button type="submit">Salvar senha</button>
</form>
<p class="muted">Minimo de {pw_min} caracteres. Ao salvar, as sessoes antigas
da conta sao desconectadas.</p>
</div></body></html>"""


def db():
    return pymysql.connect(**DB, autocommit=True, charset="utf8mb4")


def ensure_tables():
    ddl = [
        """CREATE TABLE IF NOT EXISTS `account_gtokens` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `account_id` INT UNSIGNED NOT NULL,
            `token` CHAR(64) NOT NULL,
            `provider` VARCHAR(16) NOT NULL DEFAULT 'google',
            `created` BIGINT NOT NULL,
            `expires` BIGINT NOT NULL,
            PRIMARY KEY (`id`),
            UNIQUE KEY `token` (`token`),
            KEY `account_id` (`account_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""",
        """CREATE TABLE IF NOT EXISTS `gauth_sessions` (
            `state` VARCHAR(96) NOT NULL,
            `status` VARCHAR(8) NOT NULL DEFAULT 'pending',
            `email` VARCHAR(255) NULL,
            `token` CHAR(64) NULL,
            `error` VARCHAR(255) NULL,
            `created` BIGINT NOT NULL,
            PRIMARY KEY (`state`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""",
        # tokens de reset de senha — `token` guarda o sha256 do valor real, que
        # so existe no formulario do jogador (vazamento do banco nao da reset)
        """CREATE TABLE IF NOT EXISTS `gauth_recover` (
            `token` CHAR(64) NOT NULL,
            `account_id` INT UNSIGNED NOT NULL,
            `email` VARCHAR(255) NOT NULL,
            `created` BIGINT NOT NULL,
            PRIMARY KEY (`token`),
            KEY `account_id` (`account_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""",
        # tokens do login do site via Google — mesmo modelo do gauth_recover
        # (sha256 no banco), consumidos pela pagina gauth-login.php do MyAAC
        """CREATE TABLE IF NOT EXISTS `gauth_sitelogin` (
            `token` CHAR(64) NOT NULL,
            `account_id` INT UNSIGNED NOT NULL,
            `created` BIGINT NOT NULL,
            PRIMARY KEY (`token`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""",
    ]
    for attempt in range(30):
        try:
            with db() as conn, conn.cursor() as cur:
                for stmt in ddl:
                    cur.execute(stmt)
            log.info("tabelas account_gtokens/gauth_sessions ok")
            return
        except pymysql.err.OperationalError as exc:
            log.warning("banco ainda nao respondeu (%s), tentativa %d/30", exc, attempt + 1)
            time.sleep(2)
    raise RuntimeError("banco indisponivel apos 60s")


def cleanup(cur):
    now = int(time.time())
    cur.execute("DELETE FROM gauth_sessions WHERE created < %s", (now - SESSION_TTL_SECONDS,))
    cur.execute("DELETE FROM account_gtokens WHERE expires < %s", (now,))
    cur.execute("DELETE FROM gauth_recover WHERE created < %s", (now - RECOVER_TTL_SECONDS,))
    try:
        cur.execute("DELETE FROM gauth_sitelogin WHERE created < %s", (now - SITE_LOGIN_TTL_SECONDS,))
    except pymysql.err.ProgrammingError:
        pass  # tabela nasce no ensure_tables do proximo boot


def page(title, message, hint=""):
    return RESULT_PAGE.format(title=title, message=message, hint=hint)


def html_response(body, status=200):
    """Resposta HTML do fluxo de recuperacao: nada em cache (o formulario
    carrega um token de uso unico), sem Referer, sem frame e CSP fechada —
    as paginas nao tem script nenhum, entao default-src 'none' custa zero."""
    resp = app.make_response((body, status))
    resp.headers["Cache-Control"] = "no-store"
    resp.headers["X-Content-Type-Options"] = "nosniff"
    resp.headers["X-Frame-Options"] = "DENY"
    resp.headers["Referrer-Policy"] = "no-referrer"
    resp.headers["Content-Security-Policy"] = (
        "default-src 'none'; style-src 'unsafe-inline'; "
        "base-uri 'none'; form-action 'self'; frame-ancestors 'none'"
    )
    return resp


def render_recover_form(email, token, error=""):
    body = RECOVER_FORM_PAGE.format(
        email=html.escape(email),
        token=html.escape(token),
        error=f'<p class="error">{html.escape(error)}</p>' if error else "",
        pw_min=PASSWORD_MIN,
        pw_max=PASSWORD_MAX,
    )
    return html_response(body)


def fail_session(cur, state, error):
    cur.execute(
        "UPDATE gauth_sessions SET status='error', error=%s WHERE state=%s",
        (error[:255], state),
    )


def sanitize_account_name(email):
    base = re.sub(r"[^a-z0-9]", "", email.split("@", 1)[0].lower())[:24] or "player"
    return base


def find_account(cur, email):
    cur.execute("SELECT id FROM accounts WHERE email = %s ORDER BY id LIMIT 1", (email,))
    row = cur.fetchone()
    return row[0] if row else None


def find_or_create_account(cur, email):
    """Devolve (account_id, criada_agora) ou (None, False) se nao pode criar."""
    account_id = find_account(cur, email)
    if account_id is not None:
        return account_id, False
    if not AUTO_CREATE:
        return None, False
    # Conta nova: senha aleatoria (o jogador entra via Google; pode definir uma
    # senha depois pelo /recover, que valida a posse do e-mail no Google).
    password_sha1 = hashlib.sha1(secrets.token_bytes(32)).hexdigest()
    name = sanitize_account_name(email)
    for attempt in range(20):
        candidate = name if attempt == 0 else f"{name}{secrets.randbelow(10000)}"
        cur.execute("SELECT 1 FROM accounts WHERE name = %s", (candidate,))
        if cur.fetchone():
            continue
        cur.execute(
            "INSERT INTO accounts (name, password, email, creation) VALUES (%s, %s, %s, %s)",
            (candidate, password_sha1, email, int(time.time())),
        )
        log.info("conta criada via google: id=%s name=%s email=%s", cur.lastrowid, candidate, email)
        return cur.lastrowid, True
    return None, False


def issue_token(cur, account_id):
    token = secrets.token_hex(32)
    now = int(time.time())
    cur.execute(
        "INSERT INTO account_gtokens (account_id, token, provider, created, expires) VALUES (%s, %s, 'google', %s, %s)",
        (account_id, hashlib.sha256(token.encode()).hexdigest(), now, now + TOKEN_TTL_DAYS * 86400),
    )
    return token


def issue_recover_token(cur, account_id, email):
    token = secrets.token_hex(32)
    cur.execute(
        "INSERT INTO gauth_recover (token, account_id, email, created) VALUES (%s, %s, %s, %s)",
        (hashlib.sha256(token.encode()).hexdigest(), account_id, email, int(time.time())),
    )
    return token


def start_sitelogin(cur, email):
    """Pos-Google do "Sign in with Google" do site: acha/cria a conta, emite
    token de uso unico e manda o navegador de volta ao site — a pagina
    gauth-login.php valida o token no banco compartilhado e cria a sessao."""
    account_id, created = find_or_create_account(cur, email)
    if account_id is None:
        return html_response(page(
            "Login indisponivel",
            "O login via Google esta desligado neste servidor.",
            "Entre com e-mail e senha pelo site.",
        ), 503)
    raw = secrets.token_hex(32)
    cur.execute(
        "INSERT INTO gauth_sitelogin (token, account_id, created) VALUES (%s, %s, %s)",
        (hashlib.sha256(raw.encode()).hexdigest(), account_id, int(time.time())),
    )
    log.info("sitelogin: account_id=%s (%s) criada_agora=%s", account_id, email, created)
    sep = "&" if "?" in SITE_LOGIN_URL else "?"
    return redirect(f"{SITE_LOGIN_URL}{sep}token={raw}")


def start_signup(cur, email):
    """Pos-Google do "Criar com Google" do site: acha OU cria a conta do
    e-mail provado e rende o mesmo formulario de definir senha. Para e-mail
    que ja tem conta o fluxo degrada para o reset — inofensivo, o dono provou
    a posse do e-mail no Google do mesmo jeito."""
    account_id, created = find_or_create_account(cur, email)
    if account_id is None:
        return html_response(page(
            "Cadastro indisponivel",
            "A criacao de contas via Google esta desligada neste servidor.",
            "Crie a conta pelo formulario do site.",
        ), 503)
    token = issue_recover_token(cur, account_id, email)
    log.info("signup: account_id=%s (%s) criada_agora=%s", account_id, email, created)
    return render_recover_form(email, token)


def start_recovery(cur, email):
    """Pos-Google do reset: acha a conta (NUNCA cria) e rende o formulario."""
    account_id = find_account(cur, email)
    if account_id is None:
        # aqui pode dizer a verdade: quem chegou provou no Google que e' o
        # dono DESTE e-mail — nao e' oraculo de enumeracao de contas
        return html_response(page(
            "Conta nao encontrada",
            f"Nenhuma conta usa o e-mail {html.escape(email)}.",
            "Confira se logou com a conta Google certa.",
        ), 404)
    token = issue_recover_token(cur, account_id, email)
    log.info("recover: token de reset emitido para account_id=%s (%s)", account_id, email)
    return render_recover_form(email, token)


def complete_session(cur, state, email):
    """Acha/cria a conta do e-mail, emite token e marca a sessao como ok."""
    account_id, _created = find_or_create_account(cur, email)
    if account_id is None:
        fail_session(cur, state, "No account is registered for %s." % email)
        return False
    token = issue_token(cur, account_id)
    cur.execute(
        "UPDATE gauth_sessions SET status='ok', email=%s, token=%s WHERE state=%s",
        (email, token, state),
    )
    return True


@app.before_request
def _log_request():
    # o waitress nao tem access log; sem isto o diagnostico fica cego
    log.info("%s %s", request.method, request.full_path)


@app.get("/healthz")
def healthz():
    return {"ok": True}


@app.get("/webservices/gauth/login")
def gauth_login():
    state = request.args.get("state", "")
    if not STATE_RE.match(state):
        return page("Algo deu errado", "Pedido de login invalido.", "Tente de novo pelo client."), 400
    with db() as conn, conn.cursor() as cur:
        cleanup(cur)
        cur.execute(
            "REPLACE INTO gauth_sessions (state, status, created) VALUES (%s, 'pending', %s)",
            (state, int(time.time())),
        )
        # O botao Discord do client usa os MESMOS endpoints com state
        # "discord_..." — enquanto so o Google existe, devolve um erro honesto
        # (o polling do client mostra a mensagem) em vez de abrir o consent
        # do provedor errado.
        if not state.startswith("google_"):
            fail_session(cur, state, "This sign-in method is not available yet.")
            return page(
                "Ainda nao disponivel",
                "Esse metodo de login ainda nao esta disponivel no Elysera.",
                "Use o login com Google ou e-mail e senha.",
            ), 501
        if DEV_FAKE_EMAIL:
            log.warning("MODO DEV: autenticando %s sem Google (state=%s)", DEV_FAKE_EMAIL, state)
            ok = complete_session(cur, state, DEV_FAKE_EMAIL)
            return page(
                "Autenticado (DEV)" if ok else "Falhou (DEV)",
                f"{DEV_FAKE_EMAIL} — modo de desenvolvimento, sem Google.",
                "Volte ao jogo.",
            )
    if not GOOGLE_CLIENT_ID:
        return page(
            "Login Google indisponivel",
            "O servidor ainda nao esta configurado para login com Google.",
            "Use e-mail e senha na tela de login.",
        ), 503
    params = {
        "client_id": GOOGLE_CLIENT_ID,
        "redirect_uri": f"{PUBLIC_URL}/webservices/gauth/callback",
        "response_type": "code",
        "scope": "openid email",
        "state": state,
        "prompt": request.args.get("prompt", "select_account"),
    }
    return redirect(GOOGLE_AUTH_URL + "?" + requests.compat.urlencode(params))


@app.get("/webservices/gauth/recover")
def gauth_recover():
    """Recuperacao de senha ("Account Lost" do site e "Forgot password" do
    client). O state e' gerado AQUI — nao se aceita state de fora, entao nao
    existe fixacao: ninguem consegue registrar um pedido de reset pendente com
    um valor que ja conheca."""
    # ?mode=signup = "Criar com Google" do site: mesmo consent, mas o pos-Google
    # cria a conta se o e-mail ainda nao tem uma (find_or_create, igual ao login
    # do client). O modo viaja no PREFIXO do state — que continua gerado aqui.
    mode = request.args.get("mode", "")
    if mode not in ("signup", "sitelogin"):
        mode = "recover"
    state = mode + "_" + secrets.token_hex(16)
    starters = {"signup": start_signup, "sitelogin": start_sitelogin, "recover": start_recovery}
    with db() as conn, conn.cursor() as cur:
        cleanup(cur)
        if DEV_FAKE_EMAIL:
            log.warning("MODO DEV: %s de %s sem Google", mode, DEV_FAKE_EMAIL)
            return starters[mode](cur, DEV_FAKE_EMAIL)
        if not GOOGLE_CLIENT_ID:
            return html_response(page(
                "Recuperacao indisponivel",
                "O servidor ainda nao esta configurado para login com Google.",
                "Fale com o suporte do Elysera.",
            ), 503)
        cur.execute(
            "INSERT INTO gauth_sessions (state, status, created) VALUES (%s, 'pending', %s)",
            (state, int(time.time())),
        )
    params = {
        "client_id": GOOGLE_CLIENT_ID,
        "redirect_uri": f"{PUBLIC_URL}/webservices/gauth/callback",
        "response_type": "code",
        "scope": "openid email",
        "state": state,
        "prompt": "select_account",
    }
    return redirect(GOOGLE_AUTH_URL + "?" + requests.compat.urlencode(params))


@app.get("/webservices/gauth/callback")
def gauth_callback():
    state = request.args.get("state", "")
    code = request.args.get("code", "")
    oauth_error = request.args.get("error", "")
    if not STATE_RE.match(state):
        return page("Algo deu errado", "Resposta de login invalida."), 400
    with db() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT status, created FROM gauth_sessions WHERE state = %s", (state,)
        )
        row = cur.fetchone()
        if not row or row[0] != "pending" or row[1] < time.time() - SESSION_TTL_SECONDS:
            return page("Sessao expirada", "Este pedido de login nao vale mais.", "Tente de novo pelo client."), 410
        if oauth_error:
            fail_session(cur, state, "Google sign-in was cancelled.")
            return page("Login cancelado", "Voce cancelou o login com Google.", "Pode fechar esta janela.")
        try:
            resp = requests.post(
                GOOGLE_TOKEN_URL,
                data={
                    "code": code,
                    "client_id": GOOGLE_CLIENT_ID,
                    "client_secret": GOOGLE_CLIENT_SECRET,
                    "redirect_uri": f"{PUBLIC_URL}/webservices/gauth/callback",
                    "grant_type": "authorization_code",
                },
                timeout=15,
            )
            resp.raise_for_status()
            data = resp.json()
            id_token = data["id_token"]
            # payload do JWT: veio direto do token endpoint do Google via TLS
            # (com client_secret), entao a assinatura ja esta implicitamente
            # garantida — a doc do Google dispensa reverificar nesse caso. Ainda
            # assim conferimos aud/iss/exp/email_verified. Checagem por `if`
            # explicito de proposito: com `assert` o Python em -O removeria a
            # validacao inteira em silencio.
            payload_b64 = id_token.split(".")[1]
            payload = json.loads(base64.urlsafe_b64decode(payload_b64 + "=" * (-len(payload_b64) % 4)))
            if payload.get("aud") != GOOGLE_CLIENT_ID:
                raise ValueError("aud mismatch: %r" % payload.get("aud"))
            if payload.get("iss") not in ("https://accounts.google.com", "accounts.google.com"):
                raise ValueError("iss mismatch: %r" % payload.get("iss"))
            if int(payload.get("exp", 0)) < int(time.time()):
                raise ValueError("id_token expired")
            email = str(payload.get("email", "")).lower()
            if not email:
                raise ValueError("no email claim")
            if not payload.get("email_verified", False):
                fail_session(cur, state, "Google account e-mail is not verified.")
                return page("E-mail nao verificado", "Sua conta Google nao tem e-mail verificado."), 403
        except Exception as exc:  # noqa: BLE001 — qualquer falha vira erro de login
            log.error("callback state=%s: %s", state, exc)
            fail_session(cur, state, "Google authentication failed.")
            return page("Algo deu errado", "Nao foi possivel completar o login com Google.", "Tente de novo pelo client."), 502
        if state.startswith(("recover_", "signup_", "sitelogin_")):
            # reset de senha / signup / login do site: ninguem polla estes
            # states — a sessao ja cumpriu o papel (amarrar o consent ao
            # pedido) e morre aqui
            cur.execute("DELETE FROM gauth_sessions WHERE state = %s", (state,))
            if state.startswith("signup_"):
                return start_signup(cur, email)
            if state.startswith("sitelogin_"):
                return start_sitelogin(cur, email)
            return start_recovery(cur, email)
        if complete_session(cur, state, email):
            return page("Tudo certo!", f"Autenticado como {html.escape(email)}.", "Volte ao jogo — o login continua sozinho.")
        return page("Conta nao encontrada", f"Nenhuma conta usa o e-mail {html.escape(email)}.", "Crie uma conta no site primeiro."), 404


def password_problem(password, confirm, email):
    """Devolve a mensagem de erro, ou None se a senha serve."""
    if len(password) < PASSWORD_MIN:
        return f"A senha precisa de pelo menos {PASSWORD_MIN} caracteres."
    if len(password) > PASSWORD_MAX:
        return f"A senha pode ter no maximo {PASSWORD_MAX} caracteres."
    if any(ord(c) < 32 or ord(c) == 127 for c in password):
        return "A senha tem caracteres invalidos."
    if password.lower() == email.lower():
        return "A senha nao pode ser o proprio e-mail."
    if password != confirm:
        return "As senhas nao conferem."
    return None


@app.post("/webservices/gauth/recover/set")
def gauth_recover_set():
    raw_token = request.form.get("token", "")
    password = request.form.get("password", "")
    confirm = request.form.get("confirm", "")
    if not RECOVER_TOKEN_RE.match(raw_token):
        return html_response(page("Pedido invalido", "Este pedido de troca de senha nao vale."), 400)
    token_hash = hashlib.sha256(raw_token.encode()).hexdigest()
    with db() as conn, conn.cursor() as cur:
        cleanup(cur)  # tambem expira tokens de reset velhos — dai o SELECT ja nao acha
        cur.execute(
            "SELECT account_id, email FROM gauth_recover WHERE token = %s", (token_hash,)
        )
        row = cur.fetchone()
        if not row:
            return html_response(page(
                "Pedido expirado",
                "Este pedido de troca de senha expirou ou ja foi usado.",
                "Comece de novo pelo Account Lost do site.",
            ), 410)
        account_id, email = row
        problem = password_problem(password, confirm, email)
        if problem:
            # o token continua valido (dentro do TTL) para o jogador corrigir
            return render_recover_form(email, raw_token, problem)
        cur.execute(
            "UPDATE accounts SET password = %s WHERE id = %s",
            (hashlib.sha1(password.encode("utf-8")).hexdigest(), account_id),
        )
        # invalida TUDO que dava acesso com a credencial antiga: os outros
        # pedidos de reset pendentes, os tokens Google e as sessoes do jogo
        cur.execute("DELETE FROM gauth_recover WHERE account_id = %s", (account_id,))
        cur.execute("DELETE FROM account_gtokens WHERE account_id = %s", (account_id,))
        try:
            cur.execute("DELETE FROM account_sessions WHERE account_id = %s", (account_id,))
        except pymysql.err.ProgrammingError as exc:
            # tabela so nasce no primeiro login em modo session — sem ela nao
            # ha sessao nenhuma para derrubar
            log.warning("account_sessions indisponivel no reset de %s: %s", account_id, exc)
        log.info("recover: senha redefinida para account_id=%s (%s)", account_id, email)
    return html_response(page(
        "Senha alterada!",
        "Sua nova senha ja vale no jogo e no site.",
        "As sessoes antigas da conta foram desconectadas. Pode fechar esta janela.",
    ))


@app.get("/webservices/gauth/check")
def gauth_check():
    state = request.args.get("session", "")
    if not STATE_RE.match(state):
        return jsonify({"success": False, "error": "Invalid session."})
    with db() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT status, email, token, error, created FROM gauth_sessions WHERE state = %s",
            (state,),
        )
        row = cur.fetchone()
        if not row or row[4] < time.time() - SESSION_TTL_SECONDS:
            return jsonify({"success": False, "error": "Unknown or expired session."})
        status, email, token, error, _created = row
        if status == "pending":
            return jsonify({"pending": True})
        cur.execute("DELETE FROM gauth_sessions WHERE state = %s", (state,))
        if status == "ok":
            return jsonify({
                "success": True,
                "account": {"email": email, "ptoken": token, "gtoken": token},
            })
        return jsonify({"success": False, "error": error or "Google authentication failed."})


ensure_tables()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("GAUTH_PORT", "8093")))

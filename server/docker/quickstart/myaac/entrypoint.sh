#!/usr/bin/env bash
set -euo pipefail

: "${CANARY_DB_HOST:=db}"
: "${CANARY_DB_PORT:=3306}"
: "${CANARY_DB_NAME:=canary}"
: "${CANARY_DB_USER:=canary}"
: "${CANARY_DB_PASSWORD:=canary}"
: "${CANARY_SERVER_NAME:=OpenTibiaBR Canary}"
: "${CANARY_SERVER_IP:=127.0.0.1}"
: "${CANARY_SERVER_LOCATION:=BRA}"
: "${CANARY_LOGIN_PORT:=7171}"
: "${CANARY_GAME_PORT:=7172}"
: "${CANARY_STATUS_PORT:=7173}"
: "${CANARY_STATUS_TIMEOUT:=5000}"
: "${CANARY_DATA_PACK:=data-otservbr-global}"

escape_lua() {
	printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

require_uint() {
	local name="$1"
	local value="$2"
	if [[ ! "$value" =~ ^[0-9]+$ ]]; then
		echo "Invalid ${name}: '${value}'. Use only unsigned integer values." >&2
		exit 1
	fi
}

require_uint "CANARY_DB_PORT" "$CANARY_DB_PORT"
require_uint "CANARY_LOGIN_PORT" "$CANARY_LOGIN_PORT"
require_uint "CANARY_GAME_PORT" "$CANARY_GAME_PORT"
require_uint "CANARY_STATUS_PORT" "$CANARY_STATUS_PORT"
require_uint "CANARY_STATUS_TIMEOUT" "$CANARY_STATUS_TIMEOUT"

mkdir -p /canary/data/XML
cat > /canary/config.lua <<EOF
serverName = "$(escape_lua "$CANARY_SERVER_NAME")"
ip = "$(escape_lua "$CANARY_SERVER_IP")"
loginProtocolPort = ${CANARY_LOGIN_PORT}
gameProtocolPort = ${CANARY_GAME_PORT}
statusProtocolPort = ${CANARY_STATUS_PORT}
statusTimeout = ${CANARY_STATUS_TIMEOUT}
-- Igual ao jogo de verdade: o config-overrides.lua do game server poe
-- worldType = "no-pvp" (Optional PVP) por cima do default — o site tem
-- que mostrar o mesmo.
worldType = "no-pvp"
dataPackDirectory = "$(escape_lua "$CANARY_DATA_PACK")"
mysqlHost = "$(escape_lua "$CANARY_DB_HOST")"
mysqlPort = ${CANARY_DB_PORT}
mysqlUser = "$(escape_lua "$CANARY_DB_USER")"
mysqlPass = "$(escape_lua "$CANARY_DB_PASSWORD")"
mysqlDatabase = "$(escape_lua "$CANARY_DB_NAME")"
passwordType = "sha1"
EOF

cat > /canary/data/XML/vocations.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<vocations>
	<vocation id="0" name="None" fromvoc="0" />
	<vocation id="1" name="Sorcerer" fromvoc="1" />
	<vocation id="2" name="Druid" fromvoc="2" />
	<vocation id="3" name="Paladin" fromvoc="3" />
	<vocation id="4" name="Knight" fromvoc="4" />
	<vocation id="5" name="Master Sorcerer" fromvoc="1" />
	<vocation id="6" name="Elder Druid" fromvoc="2" />
	<vocation id="7" name="Royal Paladin" fromvoc="3" />
	<vocation id="8" name="Elite Knight" fromvoc="4" />
	<vocation id="9" name="Monk" fromvoc="9" />
	<vocation id="10" name="Exalted Monk" fromvoc="9" />
</vocations>
EOF

cat > /canary/data/XML/groups.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<groups>
	<group id="1" name="player" access="0" maxdepotitems="0" maxvipentries="0" />
	<group id="6" name="god" access="1" maxdepotitems="0" maxvipentries="200" />
</groups>
EOF

# Bug do MyAAC: o setting numerico core.status_port e validado com
# isset($settingPort[0]), que so funciona para string — o valor int cai no
# fallback 7171 e o site mostra "Server Offline" para sempre.
sed -i 's/if(isset($settingPort\[0\])) {/if(!empty($settingPort)) {/' /var/www/html/system/status.php

# Ajustes do site do Elysera no template tibiacom (idempotentes, reaplicados a
# cada boot — o MyAAC vive dentro da imagem, editar por docker exec se perde na
# recriacao do container).
TIBIACOM=/var/www/html/templates/tibiacom
# A faixa "by CipSoft" do logo (#LogoLink, 50x14 invisivel no canto do topo) e
# um mailto: para core.mail_address — abre o "Selecione um app" do Windows.
# Nao ha e-mail de contato aqui, entao vira imagem morta: sem onClick, sem cursor.
sed -i '/id="LogoLink"/ s/ onClick="[^"]*"//' "${TIBIACOM}/index.php"
sed -i '/#LeftArtwork #LogoLink {/,/}/{/cursor: pointer;/d}' "${TIBIACOM}/basic.css"

# "Account Lost" com DUAS vias: a stock exige core.mail_enabled e sem isso so
# mostra "Contact with admin". A versao do Elysera oferece (1) reset via Google
# (gauth /recover — prova a posse do e-mail no proprio Google, sem SMTP) e
# (2) o fluxo classico por e-mail/recovery key do MyAAC quando o mailing esta
# configurado (bootstrap.php aplica MYAAC_MAIL_*/MYAAC_SMTP_* do env).
# Reescrita a cada boot, igual aos ajustes acima.
: "${GAUTH_RECOVER_URL:=http://127.0.0.1:8093/webservices/gauth/recover}"
cat > /var/www/html/system/pages/account/lost.php <<'EOF'
<?php
/**
 * Lost account — Elysera: reset via Google (gauth) + fluxo classico do MyAAC.
 * Substituida pelo entrypoint do container; a original so tinha a via SMTP.
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Lost Account';
$url = htmlspecialchars('__GAUTH_RECOVER_URL__', ENT_QUOTES);
// Visual: classes .si-* do elysera-ui.css (padrao das paginas custom do site).
// NAO usar class="TableContainer" aqui: no CSS do tibiacom ela e' feita para
// tabelas e zera o font-size — o texto ficava ilegivel (visto no live 2026-08-20)
$g = '<span style="background:#fff;border-radius:3px;padding:3px 4px;display:inline-block;line-height:0;vertical-align:-5px;margin-right:9px">'
   . '<svg width="16" height="16" viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/></svg></span>';
// ?v=filemtime: cache-bust do Cloudflare (max-age 4h) a cada rebuild da imagem
echo '<link rel="stylesheet" href="/elysera-ui.css?v=' . @filemtime('/var/www/html/elysera-ui.css') . '">
<div class="si-wrap">
<div class="si-panel">
  <div class="si-head">Recupera&ccedil;&atilde;o r&aacute;pida</div>
  <div class="si-body">
    <p style="margin: 0 0 12px 0;"><b>Sua conta usa um e-mail do Google (Gmail)?</b>
    Recupere na hora: voc&ecirc; entra com a conta Google do e-mail cadastrado e define
    uma senha nova &mdash; sem esperar e-mail de confirma&ccedil;&atilde;o.</p>
    <p class="si-center" style="margin: 0;"><a class="si-btn" href="' . $url . '">' . $g . 'Recuperar com Google</a></p>
  </div>
</div>';
if (setting('core.mail_enabled')) {
	echo '<div class="si-panel">
  <div class="si-head">Ou use o m&eacute;todo cl&aacute;ssico</div>
  <div class="si-body si-classic">
    <p style="margin: 0 0 10px 0;">C&oacute;digo enviado ao e-mail da conta, ou recovery key:</p>';
	$twig->display('account/lost/form.html.twig');
	echo '</div>
</div>
</div>';
} else {
	echo '<p class="si-muted">Se o e-mail da sua conta
	n&atilde;o for uma conta Google, fale com o suporte.</p>
</div>';
}
EOF
sed -i "s|__GAUTH_RECOVER_URL__|${GAUTH_RECOVER_URL}|" /var/www/html/system/pages/account/lost.php

# "Criar com Google" do Create Account (template elysera): mesmo endpoint do
# recover com ?mode=signup — o gauth cria a conta se o e-mail nao tiver uma.
ELY_CREATE_TWIG=/var/www/html/templates/elysera/account.create.html.twig
if [ -f "$ELY_CREATE_TWIG" ]; then
	sed -i "s|__GAUTH_SIGNUP_URL__|${GAUTH_RECOVER_URL}?mode=signup|" "$ELY_CREATE_TWIG"
fi

# "Entrar com Google" do login do site: mesmo endpoint com ?mode=sitelogin —
# o gauth volta com token de uso unico pro gauth-login.php criar a sessao.
ELY_LOGIN_TWIG=/var/www/html/templates/elysera/account.login.html.twig
if [ -f "$ELY_LOGIN_TWIG" ]; then
	sed -i "s|__GAUTH_SITELOGIN_URL__|${GAUTH_RECOVER_URL}?mode=sitelogin|" "$ELY_LOGIN_TWIG"
fi

php /usr/local/bin/myaac-bootstrap.php
chown -R www-data:www-data /var/www/html/config.local.php /var/www/html/system/cache /var/www/html/system/logs /var/www/html/system/php_sessions

exec "$@"

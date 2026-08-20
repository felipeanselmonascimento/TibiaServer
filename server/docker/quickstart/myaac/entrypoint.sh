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
worldType = "pvp"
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
// NAO usar class="TableContainer" aqui: no CSS do tibiacom ela e' feita para
// tabelas e zera o font-size — o texto ficava ilegivel (visto no live 2026-08-20)
echo '<div style="padding: 12px 15px; margin-bottom: 12px; border: 1px solid #5a2800; border-radius: 3px; background-color: rgba(255, 255, 255, 0.35); font-size: 10pt; color: #5a2800;">
<p><b>Sua conta usa um e-mail do Google (Gmail)?</b> Recupere na hora: voc&ecirc;
entra com a conta Google do e-mail cadastrado e define uma senha nova &mdash;
sem esperar e-mail de confirma&ccedil;&atilde;o.</p>
<p style="margin-top: 10px;"><a href="' . $url . '"><b>&raquo; Recuperar com Google</b></a></p>
</div>';
if (setting('core.mail_enabled')) {
	echo '<p style="margin: 10px 0;"><b>Ou use o m&eacute;todo cl&aacute;ssico</b>
	(c&oacute;digo enviado ao seu e-mail, ou recovery key):</p>';
	$twig->display('account/lost/form.html.twig');
} else {
	echo '<p style="font-size: 9pt; color: #777;">Se o e-mail da sua conta
	n&atilde;o for uma conta Google, fale com o suporte.</p>';
}
EOF
sed -i "s|__GAUTH_RECOVER_URL__|${GAUTH_RECOVER_URL}|" /var/www/html/system/pages/account/lost.php

php /usr/local/bin/myaac-bootstrap.php
chown -R www-data:www-data /var/www/html/config.local.php /var/www/html/system/cache /var/www/html/system/logs /var/www/html/system/php_sessions

exec "$@"

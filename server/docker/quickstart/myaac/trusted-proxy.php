<?php

declare(strict_types=1);

/**
 * Roda antes de qualquer pagina do MyAAC (auto_prepend_file).
 *
 * O MyAAC identifica o visitante por $_SERVER['REMOTE_ADDR'] — e um unico
 * ponto, get_browser_real_ip() em system/compat/base.php. Atras do Caddy esse
 * valor e o IP do container do proxy, igual para todo mundo, o que desliga na
 * pratica tres protecoes que dependem do IP: o cooldown de criacao de conta
 * por IP, o ban de IP por brute force de login e o registro de IP nas contas e
 * posts do forum (que ficam todos com o mesmo endereco inutil).
 *
 * A correcao e reescrever REMOTE_ADDR a partir do X-Real-IP, mas so quando a
 * conexao vem da rede interna do compose. A cadeia de confianca inteira:
 *
 *   visitante -> Cloudflare -> Caddy -> este container
 *
 *   - o Caddy so aceita CF-Connecting-IP vindo das faixas do Cloudflare
 *     (trusted_proxies no Caddyfile) e escreve o resultado em X-Real-IP;
 *   - a porta deste container e publicada em 127.0.0.1, entao o Caddy e o
 *     unico que fala com ele;
 *   - e mesmo assim so aceitamos o header se REMOTE_ADDR for de rede privada.
 *
 * Header forjado por quem vem de fora nao sobrevive a nenhuma dessas etapas.
 * Sem X-Real-IP (o caso do dev local, sem Caddy na frente) nada muda.
 */

/** Faixas privadas: a rede do compose, o loopback e ULA de IPv6. */
const ELYSERA_TRUSTED_PROXY_CIDRS = [
	'127.0.0.0/8',
	'10.0.0.0/8',
	'172.16.0.0/12',
	'192.168.0.0/16',
	'::1/128',
	'fc00::/7',
];

function elysera_ip_in_cidr(string $ip, string $cidr): bool
{
	$parts = explode('/', $cidr, 2);
	$subnet = @inet_pton($parts[0]);
	$address = @inet_pton($ip);

	// Comprimentos diferentes = familias diferentes (v4 contra v6).
	if ($subnet === false || $address === false || strlen($subnet) !== strlen($address)) {
		return false;
	}

	$bits = isset($parts[1]) ? (int) $parts[1] : strlen($address) * 8;
	if ($bits < 0 || $bits > strlen($address) * 8) {
		return false;
	}

	$wholeBytes = intdiv($bits, 8);
	if ($wholeBytes > 0 && strncmp($address, $subnet, $wholeBytes) !== 0) {
		return false;
	}

	$restBits = $bits % 8;
	if ($restBits === 0) {
		return true;
	}

	$mask = ~((1 << (8 - $restBits)) - 1) & 0xFF;
	return (ord($address[$wholeBytes]) & $mask) === (ord($subnet[$wholeBytes]) & $mask);
}

function elysera_is_trusted_proxy(string $ip): bool
{
	foreach (ELYSERA_TRUSTED_PROXY_CIDRS as $cidr) {
		if (elysera_ip_in_cidr($ip, $cidr)) {
			return true;
		}
	}

	return false;
}

(static function (): void {
	$remote = $_SERVER['REMOTE_ADDR'] ?? '';
	if ($remote === '' || !elysera_is_trusted_proxy($remote)) {
		return;
	}

	$forwarded = trim($_SERVER['HTTP_X_REAL_IP'] ?? '');
	if ($forwarded !== '' && filter_var($forwarded, FILTER_VALIDATE_IP) !== false) {
		$_SERVER['REMOTE_ADDR'] = $forwarded;
	}

	// O TLS termina no Caddy, entao o PHP nao sabe sozinho que a sessao esta
	// em HTTPS e manda o PHPSESSID sem a flag Secure. No dev local (HTTP puro)
	// isso nao dispara — marcar Secure ali quebraria o login.
	if (strtolower($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https') {
		$_SERVER['HTTPS'] = 'on';
		ini_set('session.cookie_secure', '1');
	}
})();

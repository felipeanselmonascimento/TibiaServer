<?php
/**
 * gauth-login — desembarque do "Sign in with Google" do site (2026-08-20).
 * O gauth (apos o consent) grava um token de uso unico em gauth_sitelogin
 * (sha256 no banco compartilhado) e redireciona para ca com o valor cru.
 * Aqui: valida, consome (DELETE antes de qualquer coisa) e cria a sessao do
 * MyAAC do mesmo jeito que o login por senha (system/pages/account/login.php).
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Login';

$fail = function ($why) {
	echo '<p>' . $why . '</p><p><a href="' . getLink('account/manage') . '">Voltar ao login</a></p>';
};

$raw = $_GET['token'] ?? '';
if (!preg_match('/^[0-9a-f]{64}$/', $raw)) {
	$fail('Pedido de login inválido.');
	return;
}

$hash = hash('sha256', $raw);
$row = false;
try {
	$row = $db->query('SELECT `account_id`, `created` FROM `gauth_sitelogin` WHERE `token` = ' . $db->quote($hash))->fetch();
	// uso unico: some do banco mesmo se a validacao abaixo reprovar
	$db->exec('DELETE FROM `gauth_sitelogin` WHERE `token` = ' . $db->quote($hash));
} catch (Throwable $e) {
	// tabela ainda nao existe (gauth nunca bootou nesta base)
}

if (!$row || (int)$row['created'] < time() - 120) {
	$fail('Este pedido de login expirou. Tente de novo.');
	return;
}

$account = new OTS_Account();
$account->load((int)$row['account_id']);
if (!$account->isLoaded()) {
	$fail('Conta não encontrada.');
	return;
}

// mesma sequencia do login por senha; a session 'password' guarda o HASH
// armazenado (e' com ele que o login.php revalida a cada request)
session_regenerate_id();
setSession('account', $account->getId());
setSession('password', $account->getPassword());
setSession('remember_me', true);
$account->setCustomField('web_lastlogin', time());

header('Location: ' . getLink('account/manage'));
exit;

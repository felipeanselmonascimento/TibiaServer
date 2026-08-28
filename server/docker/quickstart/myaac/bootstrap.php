<?php

declare(strict_types=1);

function env_value(string $name, string $default = ''): string
{
	$value = getenv($name);
	return $value === false || $value === '' ? $default : $value;
}

function wait_for_database(): PDO
{
	$host = env_value('CANARY_DB_HOST', 'db');
	$port = env_value('CANARY_DB_PORT', '3306');
	$name = env_value('CANARY_DB_NAME', 'canary');
	$user = env_value('CANARY_DB_USER', 'canary');
	$password = env_value('CANARY_DB_PASSWORD', 'canary');
	$dsn = "mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4";

	for ($attempt = 1; $attempt <= 90; ++$attempt) {
		try {
			return new PDO($dsn, $user, $password, [
				PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
				PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
			]);
		} catch (Throwable $error) {
			echo "Waiting for database ({$attempt}/90): {$error->getMessage()}\n";
			sleep(2);
		}
	}

	throw new RuntimeException('Database did not become available.');
}

function table_exists(PDO $pdo, string $table): bool
{
	$statement = $pdo->prepare(
		'SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?'
	);
	$statement->execute([$table]);
	return (int)$statement->fetchColumn() > 0;
}

function column_exists(PDO $pdo, string $table, string $column): bool
{
	$statement = $pdo->prepare(
		'SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?'
	);
	$statement->execute([$table, $column]);
	return (int)$statement->fetchColumn() > 0;
}

function add_column_if_missing(PDO $pdo, string $table, string $column, string $definition): void
{
	if (!table_exists($pdo, $table) || column_exists($pdo, $table, $column)) {
		return;
	}

	$pdo->exec("ALTER TABLE `{$table}` ADD `{$column}` {$definition}");
}

function wait_for_canary_schema(PDO $pdo): void
{
	for ($attempt = 1; $attempt <= 90; ++$attempt) {
		if (table_exists($pdo, 'accounts') && table_exists($pdo, 'players')) {
			return;
		}

		echo "Waiting for Canary schema ({$attempt}/90)\n";
		sleep(2);
	}

	throw new RuntimeException('Canary schema was not created before MyAAC setup.');
}

function execute_sql_script(PDO $pdo, string $sql): void
{
	$statement = '';
	$quote = null;
	$escaped = false;
	$lineComment = false;
	$blockComment = false;
	$length = strlen($sql);

	for ($index = 0; $index < $length; ++$index) {
		$char = $sql[$index];
		$next = $index + 1 < $length ? $sql[$index + 1] : '';

		if ($lineComment) {
			if ($char === "\n") {
				$lineComment = false;
			}
			continue;
		}

		if ($blockComment) {
			if ($char === '*' && $next === '/') {
				$blockComment = false;
				++$index;
			}
			continue;
		}

		if ($quote !== null) {
			$statement .= $char;
			if ($escaped) {
				$escaped = false;
			} elseif ($char === '\\') {
				$escaped = true;
			} elseif ($char === $quote) {
				$quote = null;
			}
			continue;
		}

		if ($char === '-' && $next === '-' && ($index + 2 >= $length || ctype_space($sql[$index + 2]))) {
			$lineComment = true;
			++$index;
			continue;
		}

		if ($char === '#') {
			$lineComment = true;
			continue;
		}

		if ($char === '/' && $next === '*') {
			$blockComment = true;
			++$index;
			continue;
		}

		if ($char === "'" || $char === '"' || $char === '`') {
			$quote = $char;
			$statement .= $char;
			continue;
		}

		if ($char === ';') {
			$trimmed = trim($statement);
			if ($trimmed !== '') {
				$pdo->exec($trimmed);
			}
			$statement = '';
			continue;
		}

		$statement .= $char;
	}

	$trimmed = trim($statement);
	if ($trimmed !== '') {
		$pdo->exec($trimmed);
	}
}

function write_myaac_config(): void
{
	$serverPath = env_value('MYAAC_SERVER_PATH', '/canary/');
	if (!str_ends_with($serverPath, '/')) {
		$serverPath .= '/';
	}

	$config = [
		'env' => 'prod',
		'server_path' => $serverPath,
		'site_url' => rtrim(env_value('MYAAC_SITE_URL', 'http://localhost:8080'), '/') . '/',
		'database_overwrite' => true,
		'database_type' => 'mysql',
		'database_host' => env_value('CANARY_DB_HOST', 'db'),
		'database_port' => env_value('CANARY_DB_PORT', '3306'),
		'database_user' => env_value('CANARY_DB_USER', 'canary'),
		'database_password' => env_value('CANARY_DB_PASSWORD', 'canary'),
		'database_name' => env_value('CANARY_DB_NAME', 'canary'),
		'database_encryption' => 'sha1',
		'gzip_output' => false,
		'cache_engine' => 'auto',
		'cache_prefix' => 'myaac_docker_',
		'database_auto_migrate' => true,
	];

	$content = "<?php\n";
	$content .= "\$config['installed'] = true;\n";
	foreach ($config as $key => $value) {
		$content .= "\$config['{$key}'] = " . var_export($value, true) . ";\n";
	}

	if (file_put_contents('/var/www/html/config.local.php', $content) === false) {
		throw new RuntimeException('Could not write /var/www/html/config.local.php.');
	}
}

function import_myaac_schema(PDO $pdo): void
{
	if (table_exists($pdo, 'myaac_account_actions')) {
		echo "MyAAC schema already exists.\n";
		return;
	}

	echo "Importing MyAAC schema...\n";
	$schema = file_get_contents('/var/www/html/install/includes/schema.sql');
	if ($schema === false) {
		throw new RuntimeException('Could not read MyAAC schema.sql.');
	}

	execute_sql_script($pdo, $schema);
}

function myaac_database_version(): int
{
	$common = file_get_contents('/var/www/html/common.php');
	if ($common === false || !preg_match('/const\s+DATABASE_VERSION\s*=\s*(\d+);/', $common, $matches)) {
		throw new RuntimeException('Could not detect MyAAC DATABASE_VERSION.');
	}

	return (int)$matches[1];
}

function set_myaac_database_version(PDO $pdo): void
{
	$version = (string)myaac_database_version();
	$statement = $pdo->prepare(
		'INSERT INTO myaac_config (`name`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)'
	);
	$statement->execute(['database_version', $version]);
}

function myaac_quickstart_installed(PDO $pdo): bool
{
	if (!table_exists($pdo, 'myaac_config')) {
		return false;
	}

	$statement = $pdo->prepare('SELECT `value` FROM myaac_config WHERE `name` = ? LIMIT 1');
	$statement->execute(['docker_quickstart_installed']);
	return $statement->fetchColumn() !== false;
}

function ensure_canary_myaac_columns(PDO $pdo): void
{
	add_column_if_missing($pdo, 'accounts', 'key', "VARCHAR(64) NOT NULL DEFAULT '' AFTER `email`");
	add_column_if_missing($pdo, 'accounts', 'created', "INT(11) NOT NULL DEFAULT 0 AFTER `key`");
	add_column_if_missing($pdo, 'accounts', 'rlname', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `created`");
	add_column_if_missing($pdo, 'accounts', 'location', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `rlname`");
	add_column_if_missing($pdo, 'accounts', 'country', "VARCHAR(3) NOT NULL DEFAULT '' AFTER `location`");
	add_column_if_missing($pdo, 'accounts', 'web_lastlogin', "INT(11) NOT NULL DEFAULT 0 AFTER `country`");
	add_column_if_missing($pdo, 'accounts', 'web_flags', "INT(11) NOT NULL DEFAULT 0 AFTER `web_lastlogin`");
	add_column_if_missing($pdo, 'accounts', 'email_verified', "TINYINT(1) NOT NULL DEFAULT 0 AFTER `web_flags`");
	add_column_if_missing($pdo, 'accounts', 'email_new', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `email_verified`");
	add_column_if_missing($pdo, 'accounts', 'email_new_time', "INT(11) NOT NULL DEFAULT 0 AFTER `email_new`");
	add_column_if_missing($pdo, 'accounts', 'email_code', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `email_new_time`");
	add_column_if_missing($pdo, 'accounts', 'email_next', "INT(11) NOT NULL DEFAULT 0 AFTER `email_code`");
	add_column_if_missing($pdo, 'accounts', 'premium_points', "INT(11) NOT NULL DEFAULT 0 AFTER `email_next`");

	add_column_if_missing($pdo, 'players', 'created', 'INT(11) NOT NULL DEFAULT 0');
	if (!column_exists($pdo, 'players', 'deletion')) {
		add_column_if_missing($pdo, 'players', 'deleted', 'TINYINT(1) NOT NULL DEFAULT 0');
	}
	add_column_if_missing($pdo, 'players', 'hide', 'TINYINT(1) NOT NULL DEFAULT 0');
	add_column_if_missing($pdo, 'players', 'comment', "VARCHAR(5000) NOT NULL DEFAULT ''");

	if (table_exists($pdo, 'guilds')) {
		add_column_if_missing($pdo, 'guilds', 'motd', "VARCHAR(255) NOT NULL DEFAULT ''");
		add_column_if_missing($pdo, 'guilds', 'description', "VARCHAR(5000) NOT NULL DEFAULT ''");
		add_column_if_missing($pdo, 'guilds', 'logo_name', "VARCHAR(255) NOT NULL DEFAULT 'default.gif'");
	}
}

function finish_myaac_install(PDO $pdo): void
{
	global $cache, $config, $db, $eloquentConnection, $hooks, $locale, $ots, $twig;

	if (myaac_quickstart_installed($pdo)) {
		echo "MyAAC quickstart already installed.\n";
		return;
	}

	require_once '/var/www/html/common.php';
	require_once SYSTEM . 'functions.php';
	require_once BASE . 'install/includes/locale.php';
	require_once SYSTEM . 'init.php';

	$adminAccount = env_value('MYAAC_ADMIN_ACCOUNT', 'myaacadmin');
	$adminEmail = env_value('MYAAC_ADMIN_EMAIL', 'admin@localhost.local');
	$adminPassword = env_value('MYAAC_ADMIN_PASSWORD', 'admin123');
	$adminPlayer = env_value('MYAAC_ADMIN_PLAYER', 'MyAAC Admin');

	$groups = new OTS_Groups_List();
	$highestGroupId = max(1, (int)$groups->getHighestId());
	$account = new OTS_Account();
	$account->find($adminAccount);

	if (!$account->isLoaded()) {
		$account->create($adminAccount);
	}

	$account->setPassword(encrypt($adminPassword));
	$account->setEMail($adminEmail);
	$account->save();
	$account->setCustomField('created', time());
	$account->setCustomField('web_flags', FLAG_ADMIN + FLAG_SUPER_ADMIN);
	$account->setCustomField('country', 'br');
	$account->setCustomField('email_verified', 1);

	if ($GLOBALS['db']->hasColumn('accounts', 'group_id')) {
		$account->setCustomField('group_id', $highestGroupId);
	}

	if ($GLOBALS['db']->hasColumn('accounts', 'type')) {
		$account->setCustomField('type', 6);
	}

	if ($GLOBALS['db']->hasTable('players')) {
		$player = new OTS_Player();
		$player->find($adminPlayer);

		if (!$player->isLoaded()) {
			$player->setName($adminPlayer);
			$player->setAccountId($account->getId());
			$player->setGroupId($highestGroupId);
			$player->save();
		} else {
			$player->setAccountId($account->getId());
			$player->save();
		}
	}

	require BASE . 'install/includes/import_base_data.php';

	if (function_exists('clearCache')) {
		clearCache();
	}

	foreach ([17, 20, 22, 27, 30, 31, 45] as $migration) {
		$path = SYSTEM . "migrations/{$migration}.php";
		if (is_file($path)) {
			require $path;
			if (isset($up) && is_callable($up)) {
				$up();
			}
			unset($up);
		}
	}

	if (class_exists(\MyAAC\Models\FAQ::class) && \MyAAC\Models\FAQ::count() === 0) {
		\MyAAC\Models\FAQ::create([
			'question' => 'What is this?',
			'answer' => 'This is a Canary quickstart website powered by MyAAC.',
		]);
	}

	if (class_exists(\MyAAC\Models\News::class) && \MyAAC\Models\News::count() === 0) {
		\MyAAC\Models\News::create([
			'type' => 1,
			'date' => time(),
			'category' => 2,
			'title' => 'Canary Docker quickstart',
			'body' => 'Your local Canary server is ready to use.',
			'player_id' => 0,
			'comments' => 'https://docs.opentibiabr.com/',
			'hide' => 0,
		]);
	}

	$settings = \MyAAC\Settings::getInstance();
	$settings->updateInDatabase('core', 'anonymous_usage_statistics', 'false');
	$settings->updateInDatabase('core', 'date_timezone', env_value('MYAAC_TIMEZONE', 'America/Fortaleza'));
	$settings->updateInDatabase('core', 'client', env_value('MYAAC_CLIENT_VERSION', '1513'));

	$statement = $pdo->prepare(
		'INSERT INTO myaac_config (`name`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)'
	);
	$statement->execute(['docker_quickstart_installed', date(DATE_ATOM)]);
}

// Settings do TibiaServer reaplicadas a cada boot (idempotente, mesmo espirito
// do config-overrides.lua do server): o repo e a fonte da verdade, mudanca feita
// so no admin panel para essas chaves e sobrescrita na proxima recriacao.
function apply_tibiaserver_settings(PDO $pdo): void
{
	$overrides = [
		// Layout do site. Producao ja rodava no tibiacom (trocado a mao no admin
		// panel) enquanto o local ficava no kathrine, o default do MyAAC — dava
		// pra mexer no site local sem ver o que o jogador ve. Env-driven desde
		// 2026-08-20: o template novo "elysera" entra primeiro no local
		// (MYAAC_TEMPLATE=elysera no .env local); o VPS segue no tibiacom ate
		// o corte do redesign.
		['core', 'template', env_value('MYAAC_TEMPLATE', 'tibiacom')],
		// Onde o site bate pra ler o status do servidor. Sem isso ele cai no
		// `ip` do config.lua, que e o IP *publico* (CANARY_SERVER_IP) — e no
		// local isso e 127.0.0.1, ou seja o proprio container do MyAAC: status
		// sempre "OFFLINE". Falar com o servico da rede do compose funciona nos
		// dois ambientes e nao depende de hairpin NAT no VPS.
		['core', 'status_ip', env_value('MYAAC_STATUS_IP', 'server')],
		// As imagens de item sao NOSSAS (tools/site/make_item_images.py extrai do
		// appearances.dat para images/items/<id>.png). O quickstart do MyAAC
		// aponta essa setting para o item-images.ots.me, que nao tem os ids do
		// 15.25 nem os custom do Elysera: o equipamento da ficha do personagem
		// vinha todo como imagem quebrada com o id no alt.
		['core', 'item_images_url', 'images/items/'],
		['core', 'item_images_extension', '.png'],
		// E a figura do personagem sai do nosso /outfit.php: ele desenha os
		// outfits custom do Elysera (2501+) com a arte local e repassa os
		// oficiais para o servico publico, que e o default do MyAAC.
		['core', 'outfit_images_url', '/outfit.php'],
		// E em que porta. O default do MyAAC pra essa setting e 7171 (a porta de
		// login), e o patch do !empty() no status.php faz esse default ganhar do
		// 7173 lido do config.lua — resultado: o site pergunta o status pra uma
		// porta que nao fala o protocolo de status, e mostra "OFFLINE" com o
		// servidor no ar. Fixar aqui deixa as duas pontas concordando.
		['core', 'status_port', env_value('CANARY_STATUS_PORT', '7173')],
		// Forum embutido DESLIGADO (default do MyAAC e' "site"): nao usamos, e
		// com ele ligado toda noticia ganha um "Comment on this news" que cai
		// em "Thread with this ID does not exists".
		['core', 'forum', ''],
		// Pagina "quem esta online": datacenter real (default do MyAAC era
		// Poland - Warsaw) e sem a legenda de skulls/frags (mundo Optional
		// PVP nao tem frag count na pratica).
		['core', 'online_datacenter', 'Brasil - São Paulo'],
		['core', 'online_skulls', 'false'],
		// Visitante nao pode trocar o template via URL (?template=...). Ja
		// estava assim em producao (setado no admin panel); fixado pra paridade.
		['core', 'template_allow_change', 'false'],
		// Create Account estilo RubinOT (2026-08-20): a conta E' o e-mail
		// (o game login ja autentica por e-mail; o client tambem), sem campo
		// de pais e sem criar personagem no cadastro — o personagem nasce
		// depois, no gerenciamento da conta (as settings de town/vocation
		// abaixo continuam valendo la).
		['core', 'account_login_by_email', 'true'],
		['core', 'account_create_character_create', 'false'],
		['core', 'account_country', 'false'],
		// Personagem novo nasce na NEWHAVEN (town 33), a ilha de iniciante do
		// update 15.12 — a Dawnport foi aposentada, como no Tibia oficial. O
		// MyAAC sobrescreve o town_id do sample com essa setting na criacao.
		['core', 'character_towns', '33'],
		// UM sample so, e SEM vocacao: a classe e escolhida dentro da ilha, no
		// altar de vocacao. Com um unico item o CreateCharacter.php nem mostra
		// o seletor (so pergunta quando count() > 1) e le a chave 0 — por isso
		// a chave TEM que ser 0.
		['core', 'character_samples', "0=Newhaven Sample"],
		// Mailing: liga a via classica do Account Lost (codigo por e-mail) para
		// conta cujo e-mail nao e Google — o reset via gauth nao passa por aqui.
		// Desligado por padrao; producao liga no .env do VPS com SMTP real
		// (Gmail = senha de app de https://myaccount.google.com/apppasswords;
		// com Gmail o mail_address DEVE ser o proprio endereco autenticado,
		// senao o Google reescreve/derruba por DMARC).
		['core', 'mail_enabled', env_value('MYAAC_MAIL_ENABLED', 'false')],
		['core', 'mail_address', env_value('MYAAC_MAIL_ADDRESS', 'no-reply@elysera.online')],
		// 1 = SMTP; 0 = mail() do PHP, que nao existe neste container
		['core', 'mail_option', env_value('MYAAC_MAIL_OPTION', '1')],
		['core', 'smtp_host', env_value('MYAAC_SMTP_HOST', '')],
		['core', 'smtp_port', env_value('MYAAC_SMTP_PORT', '587')],
		['core', 'smtp_auth', env_value('MYAAC_SMTP_AUTH', 'true')],
		['core', 'smtp_user', env_value('MYAAC_SMTP_USER', '')],
		['core', 'smtp_pass', env_value('MYAAC_SMTP_PASS', '')],
		// 0 = none / 1 = ssl / 2 = tls (Gmail na 587 = tls)
		['core', 'smtp_security', env_value('MYAAC_SMTP_SECURITY', '2')],
		['core', 'mail_signature_plain', "--\nElysera\nhttps://elysera.online"],
		['core', 'mail_signature_html', 'Elysera<br/><a href="https://elysera.online">elysera.online</a>'],
	];

	$select = $pdo->prepare('SELECT id FROM myaac_settings WHERE `name` = ? AND `key` = ? LIMIT 1');
	$update = $pdo->prepare('UPDATE myaac_settings SET `value` = ? WHERE id = ?');
	$insert = $pdo->prepare('INSERT INTO myaac_settings (`name`, `key`, `value`) VALUES (?, ?, ?)');

	foreach ($overrides as [$plugin, $key, $value]) {
		$select->execute([$plugin, $key]);
		$id = $select->fetchColumn();
		if ($id === false) {
			$insert->execute([$plugin, $key, $value]);
		} else {
			$update->execute([$value, (int)$id]);
		}
	}

	// Settings ficam em cache — purgar para a mudanca valer ja neste boot.
	foreach (glob('/var/www/html/system/cache/myaac_docker_*') ?: [] as $cacheFile) {
		@unlink($cacheFile);
	}

	// Os samples nao podem ter itens: o MyAAC copia player_items na criacao E o
	// send_first_items.lua do Canary da o mesmo set no primeiro login — o novato
	// nascia com tudo em dobro (a copia do sample equipada + o set do script na
	// backpack). Fonte unica = o script do Canary (que tambem cobre Monk).
	// Mantem so o pid 11 (store inbox).
	$pdo->exec(
		'DELETE pi FROM player_items pi JOIN players p ON p.id = pi.player_id ' .
		"WHERE p.name IN ('Rook Sample', 'Sorcerer Sample', 'Druid Sample', 'Paladin Sample', 'Knight Sample', 'Monk Sample') " .
		'AND pi.pid <> 11'
	);

	// O 'Newhaven Sample' so nasce do schema.sql NOVO (id 8). Banco criado antes
	// dele — o do VPS e' um — nao tem a linha, e a criacao de personagem morre no
	// site com "Wrong characters configuration ... Character to copy: Newhaven
	// Sample doesn't exist" (o MyAAC copia o sample nomeado em character_samples,
	// setting que este mesmo arquivo escreve logo acima). Cria se faltar, com id
	// automatico para nao brigar com os ids ja usados no banco de producao. Os
	// valores sao os mesmos do schema.sql: level 2 sem vocacao, town 33
	// (Newhaven), soul 100 e cap 608.
	$pdo->exec(
		'INSERT INTO players (`name`, `group_id`, `account_id`, `level`, `vocation`, `health`, ' .
		'`healthmax`, `experience`, `lookbody`, `lookfeet`, `lookhead`, `looklegs`, `looktype`, ' .
		'`maglevel`, `mana`, `manamax`, `manaspent`, `town_id`, `conditions`, `cap`, `sex`, ' .
		'`skill_club`, `skill_club_tries`, `skill_sword`, `skill_sword_tries`, `skill_axe`, ' .
		'`skill_axe_tries`, `skill_dist`, `skill_dist_tries`, `soul`) ' .
		"SELECT 'Newhaven Sample', 1, 1, 2, 0, 155, 155, 100, 113, 115, 95, 39, 129, 0, 60, 60, 0, " .
		"33, '', 608, 1, 10, 0, 10, 0, 10, 0, 10, 0, 100 FROM DUAL " .
		"WHERE NOT EXISTS (SELECT 1 FROM (SELECT id FROM players WHERE `name` = 'Newhaven Sample') x)"
	);

	// O sample nao pode aparecer no site como se fosse jogador. O GOD ja sai pelo
	// group_id (setting core.highscores_groups_hidden); o Newhaven Sample tem
	// group_id 1, entao a saida e a lista de ids core.highscores_ids_hidden — que
	// vem do MyAAC com "1, 2, 3, 4, 5, 6" (ids dos samples de um banco stock) e
	// nao acerta o nosso, cujo id muda de banco para banco (189 local, 198 VPS).
	// Por isso resolvemos pelo NOME aqui, a cada boot.
	$sampleId = $pdo->query("SELECT id FROM players WHERE `name` = 'Newhaven Sample' LIMIT 1")->fetchColumn();
	if ($sampleId !== false) {
		$select->execute(['core', 'highscores_ids_hidden']);
		$id = $select->fetchColumn();
		$atual = $id === false ? '1, 2, 3, 4, 5, 6' :
			$pdo->query('SELECT `value` FROM myaac_settings WHERE id = ' . (int)$id)->fetchColumn();
		$ids = array_filter(array_map('trim', explode(',', (string)$atual)), 'strlen');
		if (!in_array((string)$sampleId, $ids, true)) {
			$ids[] = (string)$sampleId;
			$valor = implode(', ', $ids);
			if ($id === false) {
				$insert->execute(['core', 'highscores_ids_hidden', $valor]);
			} else {
				$update->execute([$valor, (int)$id]);
			}
			// o highscores guarda a pagina em cache — purgar de novo, o purge do
			// bloco de settings la em cima ja passou.
			foreach (glob('/var/www/html/system/cache/*') ?: [] as $cacheFile) {
				if (!str_ends_with($cacheFile, 'index.html')) {
					@unlink($cacheFile);
				}
			}
		}
	}

	// Personagem novo comeca no level 2, nao 1 (mesma progressao sem vocacao do
	// Rook Sample: +5 hp/mana e +10 cap por level, exp 100). O schema.sql ja traz
	// o sample assim, mas banco existente (local/VPS) precisa deste ajuste.
	$pdo->exec(
		"UPDATE players SET level = 2, experience = 100, health = 155, healthmax = 155, " .
		"mana = 60, manamax = 60, cap = 410 WHERE name = 'Newhaven Sample' AND level < 2"
	);

	// Paridade RubinOT no nascimento (2026-08-23): soul cheio (100, como no
	// oficial — a coluna ficava no DEFAULT 0 porque o INSERT dos samples nao a
	// escrevia) e cap 608 no Newhaven Sample, para sobrar ~385 oz livres com o
	// kit inicial (~223 oz com corda e pa). O schema.sql novo ja traz os dois;
	// banco existente (local/VPS) e ajustado aqui.
	$pdo->exec(
		"UPDATE players SET soul = 100 WHERE name IN ('Rook Sample', 'Sorcerer Sample', " .
		"'Druid Sample', 'Paladin Sample', 'Knight Sample', 'Monk Sample', 'Newhaven Sample') AND soul < 100"
	);
	$pdo->exec("UPDATE players SET cap = 608 WHERE name = 'Newhaven Sample' AND cap < 608");
	// Personagens reais ja nascidos na ilha (town 33) e ainda sem vocacao ganham
	// o mesmo ajuste. O cap e absoluto (608 no level 2, +10 por level sem
	// vocacao = 588 + 10*level), entao rodar em todo boot nao acumula.
	$pdo->exec(
		'UPDATE players SET soul = 100 WHERE vocation = 0 AND town_id = 33 AND group_id = 1 AND soul < 100'
	);
	$pdo->exec(
		'UPDATE players SET cap = 588 + 10 * level WHERE vocation = 0 AND town_id = 33 AND group_id = 1 AND cap < 588 + 10 * level'
	);
}

chdir('/var/www/html');
write_myaac_config();

$pdo = wait_for_database();
wait_for_canary_schema($pdo);
import_myaac_schema($pdo);
ensure_canary_myaac_columns($pdo);
set_myaac_database_version($pdo);
finish_myaac_install($pdo);
apply_tibiaserver_settings($pdo);
echo "MyAAC quickstart is ready.\n";

<?php
/**
 * Template Elysera — layout aprovado no canvas "Site Elysera" (2026-08-20).
 * Esqueleto de portal OT: fundo ilustrado, logo central, 3 colunas
 * (menu pergaminho / conteudo / boosted+status+top5) e rodape mapa do site.
 * So paginas que EXISTEM no nosso MyAAC entram no menu.
 */
defined('MYAAC') or die('Direct access not allowed!');

global $db;

// ===== menu (estatico de proposito: e a lista do que temos) =====
$elyMenus = [
	// Caixa NEWS vazia a pedido do Felipe (2026-09-14): a caixa continua no
	// menu lateral, sem item dentro (a logo ja leva para as noticias).
	'News' => [],
	'Conta' => [
		['Gerenciar conta', 'account/manage'],
		['Criar conta', 'account/create'],
		// 'footer': fora do menu lateral (a caixa de LOGIN acima ja cobre — o
		// "Esqueceu a senha?" mora no form de entrar), mas segue no mapa do
		// site do rodape, como no RubinOT.
		['Recuperar conta', 'account/lost', 'footer'],
	],
	'Biblioteca' => [
		['Server Info', 'ots-info'],
		['Downloads', 'downloads'],
		['Regras', 'rules'],
	],
	'Comunidade' => [
		['Personagens', 'characters'],
		['Quem está online', 'online'],
		['Highscores', 'highscores'],
		['Últimas mortes', 'last-kills'],
		// Guilds e Casas saem do menu a pedido do Felipe (2026-08-28) — as
		// paginas continuam de pe, so nao estao mais na navegacao.
	],
	'Suporte' => [
		['Equipe', 'team'],
	],
];

$elyActive = defined('PAGE') ? PAGE : '';

// ===== dados do rail (todas guardadas: sem banco, o layout sobrevive) =====
$elyOnline = null; $elyTop5 = []; $elyBoostCreature = null; $elyBoostBoss = null; $elyRecord = null;
try { $elyOnline = (int)$db->query('SELECT COUNT(*) FROM `players_online`')->fetchColumn(); } catch (Throwable $e) {}
try {
	// as colunas de look sao o que monta o retrato pelo /outfit.php (o mesmo
	// renderizador das listas de online, highscores e equipe)
	// O sample da criacao de personagem (Newhaven Sample) nao e jogador: fica de
	// fora do Top 5 como o GOD fica (esse sai pelo group_id < 2). No highscores
	// do MyAAC quem o esconde e core.highscores_ids_hidden, escrito pelo
	// bootstrap.php — la o id e resolvido pelo nome, que muda de banco a banco.
	$elyTop5 = $db->query("SELECT `name`, `level`, `vocation`, `looktype`, `lookaddons`, `lookhead`, `lookbody`, `looklegs`, `lookfeet` FROM `players` WHERE `deletion` = 0 AND `group_id` < 2 AND `name` <> 'Newhaven Sample' ORDER BY `level` DESC, `experience` DESC LIMIT 5")->fetchAll(PDO::FETCH_ASSOC);
} catch (Throwable $e) {}
try { $elyBoostCreature = $db->query('SELECT `boostname` FROM `boosted_creature` LIMIT 1')->fetchColumn(); } catch (Throwable $e) {}
try { $elyBoostBoss = $db->query('SELECT `boostname` FROM `boosted_boss` LIMIT 1')->fetchColumn(); } catch (Throwable $e) {}
try { $elyRecord = $db->query("SELECT `value` FROM `server_config` WHERE `config` = 'players_record'")->fetchColumn(); } catch (Throwable $e) {}

// gif do bicho no acervo do MyAAC (images/monsters/, nome minusculo sem
// espacos: "Energy Elemental" -> energyelemental.gif). Nem todo boss tem gif
// (ex.: Deathstrike) — sem arquivo, o slot cai no icone SVG.
function ely_monster_gif($name) {
	if (!$name) return null;
	$file = preg_replace('/[^a-z]/', '', strtolower($name)) . '.gif';
	$root = rtrim($_SERVER['DOCUMENT_ROOT'] ?? '/var/www/html', '/');
	$path = $root . '/images/monsters/' . $file;
	if (!is_file($path)) return null;
	// ?v=filemtime: o Cloudflare cacheia imagem por horas — sem isso a troca
	// de um gif (ex.: os animados de 2026-08-20) fica presa no edge
	return 'images/monsters/' . $file . '?v=' . @filemtime($path);
}
$elyBoostBossGif = ely_monster_gif($elyBoostBoss);
$elyBoostCreatureGif = ely_monster_gif($elyBoostCreature);

// URL do retrato de um personagem, no mesmo renderizador que o resto do site usa
function ely_outfit_url(array $p) {
	return '/outfit.php?id=' . (int)$p['looktype'] . '&addons=' . (int)($p['lookaddons'] ?? 0)
		. '&head=' . (int)$p['lookhead'] . '&body=' . (int)$p['lookbody']
		. '&legs=' . (int)$p['looklegs'] . '&feet=' . (int)$p['lookfeet'];
}

function ely_box_head($title) {
	echo '<div class="ely-box-head"><span class="t">' . $title . '</span><i class="d"></i><i class="e"></i></div>';
}

// O $title vem do system/pages/*.php do MyAAC, sempre em ingles, e o menu do
// site e em portugues — a caixa dizia "WHO IS ONLINE?" debaixo de "Quem esta
// online". So as paginas que aparecem no menu precisam de traducao; o resto
// segue com o titulo original.
function ely_title($title) {
	static $map = [
		'Who is online?' => 'Quem está online',
		'Characters' => 'Personagens',
		'Character Search' => 'Personagens',
		'Highscores' => 'Highscores',
		'Latest Deaths' => 'Últimas mortes',
		'Last Kills' => 'Últimas mortes',
		'Account Management' => 'Minha conta',
		'Create Character' => 'Criar personagem',
		'Delete Character' => 'Deletar personagem',
		'Change Password' => 'Trocar senha',
		'Change Email' => 'Trocar e-mail',
		'Change Email Address' => 'Trocar e-mail',
		'Change Information' => 'Alterar dados',
		'Change Public Information' => 'Alterar dados',
		'Change Info' => 'Alterar dados',
		'Change E-Mail' => 'Trocar e-mail',
		'Edit Character Information' => 'Editar personagem',
		'Change Comment' => 'Editar personagem',
		'Create Account' => 'Criar conta',
		'Account Lost' => 'Recuperar conta',
		'Lost Account' => 'Recuperar conta',
		'Logout' => 'Saiu da conta',
		'Register Account' => 'Registrar conta',
		'Generate recovery key' => 'Registrar conta',
		'Guilds' => 'Guilds',
		'Houses' => 'Casas',
		'Downloads' => 'Downloads',
		'Rules' => 'Regras',
		'Team' => 'Equipe',
		'Support in game' => 'Equipe',
		'Latest News' => 'Últimas notícias',
	];
	return $map[$title] ?? $title;
}
?>
<!DOCTYPE html>
<html lang="pt-BR">
<head>
	<?php echo template_place_holder('head_start'); ?>
	<meta charset="utf-8">
	<meta name="viewport" content="width=1280">
	<title><?php echo isset($title) ? escapeHtml(ely_title($title)) . ' - ' : ''; ?>Elysera</title>
	<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cinzel:wght@600;700;900&display=swap">
	<link rel="shortcut icon" href="<?php echo $template_path; ?>/images/favicon.ico" type="image/x-icon">
	<link rel="icon" href="<?php echo $template_path; ?>/images/favicon-32.png" type="image/png" sizes="32x32">
	<?php // ?v=filemtime: Cloudflare cacheia .css por horas (mesma armadilha do elysera-ui.css) ?>
	<link href="<?php echo $template_path; ?>/elysera.css?v=<?php echo @filemtime(__DIR__ . '/elysera.css'); ?>" rel="stylesheet" type="text/css">
	<?php echo template_place_holder('head_end'); ?>
</head>
<body>
<?php echo template_place_holder('body_start'); ?>

<!-- fundo ilustrado (rascunho vetorial; a arte final entra aqui) -->
<svg class="ely-scene" width="100%" height="100%" viewBox="0 0 1600 900" preserveAspectRatio="xMidYMax slice">
	<ellipse cx="240" cy="120" rx="150" ry="38" fill="#ffffff" opacity=".55"/>
	<ellipse cx="360" cy="150" rx="110" ry="30" fill="#ffffff" opacity=".45"/>
	<ellipse cx="1320" cy="90" rx="170" ry="40" fill="#ffffff" opacity=".5"/>
	<ellipse cx="1180" cy="130" rx="110" ry="28" fill="#ffffff" opacity=".4"/>
	<path d="M0 560 L180 380 L320 520 L470 340 L640 560 L800 420 L980 570 L1160 360 L1330 540 L1480 400 L1600 540 L1600 700 L0 700 Z" fill="#6f8fae" opacity=".5"/>
	<path d="M0 640 L220 480 L400 620 L610 460 L820 650 L1040 500 L1260 640 L1440 520 L1600 630 L1600 780 L0 780 Z" fill="#5a7a96" opacity=".55"/>
	<path d="M0 760 C 300 700 500 740 800 760 C 1100 780 1350 720 1600 760 L1600 900 L0 900 Z" fill="#5f8a52" opacity=".6"/>
	<path d="M120 760 L200 620 L280 760 Z" fill="#2e4f8a" opacity=".75"/>
	<rect x="196" y="600" width="8" height="60" fill="#5a4326" opacity=".8"/>
	<path d="M204 604 L258 616 L204 630 Z" fill="#b33a2e" opacity=".9"/>
	<path d="M1330 760 L1410 620 L1490 760 Z" fill="#2e4f8a" opacity=".75"/>
	<rect x="1406" y="600" width="8" height="60" fill="#5a4326" opacity=".8"/>
	<path d="M1414 604 L1468 616 L1414 630 Z" fill="#b33a2e" opacity=".9"/>
</svg>

<div class="ely-page">

	<!-- logo central: o brasao oficial (tools/branding/elysera_crest.png) ja
	     traz o nome — dispensa o texto ELYSERA que existia aqui -->
	<div class="ely-logo" onclick="window.location='<?php echo getLink('news'); ?>'">
		<img src="<?php echo $template_path; ?>/images/logo.png" alt="Elysera" style="width: 196px; height: auto; filter: drop-shadow(0 6px 14px rgba(0,0,0,.45));">
	</div>

	<div class="ely-cols">

		<!-- ==== coluna esquerda ==== -->
		<div class="ely-left">

			<div class="ely-box">
				<?php ely_box_head($logged ? 'Minha conta' : 'Login'); ?>
				<div style="padding: 14px; display: flex; flex-direction: column; gap: 10px;">
					<?php if ($logged): ?>
						<a class="ely-btn-blue" href="<?php echo getLink('account/manage'); ?>">Gerenciar conta</a>
						<a class="ely-btn-tan" href="<?php echo getLink('account/logout'); ?>">Sair</a>
					<?php else: ?>
						<a class="ely-btn-blue" href="<?php echo getLink('account/manage'); ?>">Entrar</a>
						<a class="ely-btn-tan" href="<?php echo getLink('account/create'); ?>">Criar conta</a>
					<?php endif; ?>
				</div>
			</div>

			<a class="ely-download" href="<?php echo getLink('downloads'); ?>">
				<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.4"><path d="M12 3v12M6 11l6 5 6-5"/><path d="M4 20h16"/></svg>
				Baixar o launcher
			</a>

			<?php foreach ($elyMenus as $catName => $items): ?>
			<?php if ($catName === 'Conta') continue; // a caixa de LOGIN acima ja cobre (Entrar/Gerenciar + Criar conta); a categoria segue no rodape ?>
			<div class="ely-box">
				<?php ely_box_head($catName); ?>
				<div class="ely-menu">
					<?php foreach ($items as $it):
						if (isset($it[2]) && $it[2] === 'footer') continue; // so no rodape
						$on = ($elyActive === $it[1]) || ($it[1] === 'news' && $elyActive === 'news')
							|| ($it[1] !== 'news' && strpos($it[1], '/') === false && strpos($elyActive, $it[1] . '/') === 0)
							|| ($it[1] === 'account/manage' && strpos($elyActive, 'account/') === 0 && !in_array($elyActive, ['account/create', 'account/lost']));
					?>
					<a href="<?php echo getLink($it[1]); ?>"<?php echo $on ? ' class="on"' : ''; ?>>&#8250; &nbsp;<?php echo $it[0]; ?></a>
					<?php endforeach; ?>
				</div>
			</div>
			<?php endforeach; ?>
		</div>

		<!-- ==== coluna central ==== -->
		<div class="ely-center">

			<div class="ely-topbar">
				<a href="<?php echo getLink('downloads'); ?>"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#ffb72d" stroke-width="2.2"><path d="M12 3v12M6 11l6 5 6-5"/><path d="M4 20h16"/></svg> Download</a>
				<a href="<?php echo getLink('online'); ?>"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#7ec46a" stroke-width="2.2"><circle cx="9" cy="8" r="3.4"/><path d="M3.5 19c.6-3.2 2.8-5 5.5-5s4.9 1.8 5.5 5"/><circle cx="17" cy="9" r="2.6"/><path d="M15.5 14.4c2.3.2 4 1.7 4.5 4.1"/></svg>
					<?php if ($elyOnline !== null): ?><span class="num"><?php echo $elyOnline; ?></span>&nbsp;Online<?php else: ?>Quem está online<?php endif; ?></a>
				<span style="margin-left: auto; display: inline-flex; align-items: center;">
					<span style="width: 26px; height: 17px; border-radius: 2px; overflow: hidden; display: inline-block; border: 1px solid rgba(255,255,255,.35);"><svg width="26" height="17" viewBox="0 0 26 17"><rect width="26" height="17" fill="#009c3b"/><path d="M13 2 L24 8.5 L13 15 L2 8.5 Z" fill="#ffdf00"/><circle cx="13" cy="8.5" r="3.4" fill="#002776"/></svg></span>
				</span>
			</div>

			<div class="ely-box">
				<?php ely_box_head(isset($title) && $title !== '' ? escapeHtml(ely_title($title)) : 'Notícias'); ?>
				<div class="ely-content-body">
					<?php echo template_place_holder('center_top') . $content; ?>
				</div>
			</div>
		</div>

		<!-- ==== coluna direita ==== -->
		<div class="ely-right">

			<div class="ely-box">
				<?php ely_box_head('Boosted'); ?>
				<div class="ely-boost">
					<div class="slot">
						<div class="frame"><?php if ($elyBoostBossGif): ?><img src="<?php echo BASE_URL . $elyBoostBossGif; ?>" alt="<?php echo escapeHtml($elyBoostBoss); ?>" style="max-width: 64px; max-height: 64px; image-rendering: pixelated;"><?php else: ?><svg width="40" height="40" viewBox="0 0 40 40"><circle cx="20" cy="16" r="9" fill="#5a4326"/><path d="M11 15 L6 8 M29 15 L34 8" stroke="#5a4326" stroke-width="3" stroke-linecap="round"/><circle cx="16.5" cy="15" r="2" fill="#ffb72d"/><circle cx="23.5" cy="15" r="2" fill="#ffb72d"/><path d="M12 28 C14 24 26 24 28 28 L27 34 H13 Z" fill="#5a4326"/></svg><?php endif; ?></div>
						<b>BOSS</b>
						<span class="nm"><?php echo $elyBoostBoss ? escapeHtml($elyBoostBoss) : 'do dia'; ?></span>
					</div>
					<div class="slot">
						<div class="frame"><?php if ($elyBoostCreatureGif): ?><img src="<?php echo BASE_URL . $elyBoostCreatureGif; ?>" alt="<?php echo escapeHtml($elyBoostCreature); ?>" style="max-width: 64px; max-height: 64px; image-rendering: pixelated;"><?php else: ?><svg width="40" height="40" viewBox="0 0 40 40"><path d="M20 6 C28 6 32 14 30 22 C29 28 25 33 20 34 C15 33 11 28 10 22 C8 14 12 6 20 6 Z" fill="#4a6a3a"/><circle cx="16" cy="17" r="2" fill="#ffb72d"/><circle cx="24" cy="17" r="2" fill="#ffb72d"/><path d="M15 25 C17 27 23 27 25 25" stroke="#2c3f22" stroke-width="2" fill="none" stroke-linecap="round"/></svg><?php endif; ?></div>
						<b>CRIATURA</b>
						<span class="nm"><?php echo $elyBoostCreature ? escapeHtml($elyBoostCreature) : 'do dia'; ?></span>
					</div>
				</div>
			</div>

			<div class="ely-box">
				<?php ely_box_head('Status'); ?>
				<?php $elyUp = !isset($status['online']) || $status['online']; ?>
				<div class="ely-status">
					<div class="hero <?php echo $elyUp ? 'up' : 'down'; ?>">
						<i></i>
						<div>
							<b><?php echo $elyOnline !== null ? (int)$elyOnline : ($elyUp ? 'Online' : 'Offline'); ?></b>
							<span><?php echo $elyOnline !== null ? ((int)$elyOnline === 1 ? 'jogador online' : 'jogadores online') : 'estado do servidor'; ?></span>
						</div>
					</div>
					<div class="ely-kv">
						<div class="row"><span class="k">Mundo</span><b>Elysera</b></div>
						<div class="row"><span class="k">PvP</span><b>Optional</b></div>
						<?php if ($elyRecord): ?><div class="row"><span class="k">Recorde</span><b><?php echo (int)$elyRecord; ?></b></div><?php endif; ?>
						<?php // globalServerSaveTime do config.lua do jogo = 06:00 UTC
						      // (container em UTC) = 03h00 de Brasília. Se mudar lá, mudar aqui. ?>
						<div class="row"><span class="k">Server save</span><b>03h00</b></div>
					</div>
				</div>
			</div>

			<?php if (!empty($elyTop5)): ?>
			<div class="ely-box">
				<?php ely_box_head('Top 5'); ?>
				<div class="ely-top5">
					<?php $i = 0; $elyVocs = config('vocations'); foreach ($elyTop5 as $p): $i++; ?>
					<div class="row">
						<span class="rk r<?php echo $i; ?>"><?php echo $i; ?></span>
						<span class="pic"><img src="<?php echo ely_outfit_url($p); ?>" alt="" loading="lazy" onerror="this.style.visibility='hidden'"></span>
						<span class="nm">
							<a href="<?php echo getLink('characters'); ?>/<?php echo urlencode($p['name']); ?>"><?php echo escapeHtml($p['name']); ?></a>
							<small><?php echo escapeHtml($elyVocs[$p['vocation']] ?? ''); ?></small>
						</span>
						<span class="lvl"><?php echo (int)$p['level']; ?></span>
					</div>
					<?php endforeach; ?>
				</div>
			</div>
			<?php endif; ?>
		</div>
	</div>

	<!-- ==== rodape ==== -->
	<div class="ely-footer">
		<div class="ely-footer-grid">
			<?php foreach ($elyMenus as $catName => $items): if (!$items) continue; ?>
			<div class="col">
				<div class="h"><?php echo mb_strtoupper($catName); ?></div>
				<?php foreach ($items as $it): ?><a href="<?php echo getLink($it[1]); ?>"><?php echo $it[0]; ?></a><?php endforeach; ?>
			</div>
			<?php endforeach; ?>
		</div>
		<div class="ely-footer-strip">
			<span>Elysera <?php echo date('Y'); ?> &copy;</span>
			<span><span class="ely-dot"></span><?php echo template_footer(); ?></span>
		</div>
	</div>
</div>

<?php echo template_place_holder('body_end'); ?>
</body>
</html>

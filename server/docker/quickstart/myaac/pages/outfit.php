<?php
/**
 * Renderizador de outfit do Elysera — vive na RAIZ do site (/outfit.php), fora
 * do roteador do MyAAC, porque e a URL que a setting core.outfit_images_url
 * monta: <url>?id=..&addons=..&head=..&body=..&legs=..&feet=..
 *
 * O renderizador publico que o MyAAC usa por padrao (outfit-images.ots.me) so
 * conhece os looktypes oficiais: quem estivesse com um outfit do Elysera
 * (2501+) aparecia como imagem quebrada na ficha do personagem e na lista de
 * quem esta online. Aqui a arte custom e desenhada local (as tiras vem de
 * tools/site/make_outfit_art.py) e o resto e repassado para o servico externo,
 * que continua atendendo os oficiais.
 *
 * O tingimento e o mesmo que o client faz: a mascara marca cabeca (amarelo),
 * corpo (vermelho), pernas (verde) e pes (azul), e o pixel base e MULTIPLICADO
 * pela cor da regiao. A tabela de cores e a portagem literal de
 * Outfit::getColor (client/src/client/outfit.cpp) — 133 cores em HSI.
 */

const OUTFIT_DIR = __DIR__ . '/images/outfits/';
const OUTFIT_FALLBACK = 'https://outfit-images.ots.me/latest/outfit.php';

/** Cor N da paleta de outfit do Tibia (0..132). Ver outfit.cpp. */
function outfit_palette(int $color): array
{
	$steps = 19;      // HSI_H_STEPS
	$values = 7;      // HSI_SI_VALUES
	if ($color < 0 || $color >= $steps * $values) {
		$color = 0;
	}

	$loc1 = 0.0;
	$loc2 = 0.0;
	$loc3 = 0.0;
	if ($color % $steps != 0) {
		$loc1 = ($color % $steps) * 1.0 / 18.0;
		$loc2 = 1.0;
		$loc3 = 1.0;
		switch (intdiv($color, $steps)) {
			case 0: $loc2 = 0.25; $loc3 = 1.00; break;
			case 1: $loc2 = 0.25; $loc3 = 0.75; break;
			case 2: $loc2 = 0.50; $loc3 = 0.75; break;
			case 3: $loc2 = 0.667; $loc3 = 0.75; break;
			case 4: $loc2 = 1.00; $loc3 = 1.00; break;
			case 5: $loc2 = 1.00; $loc3 = 0.75; break;
			case 6: $loc2 = 1.00; $loc3 = 0.50; break;
		}
	} else {
		$loc3 = 1 - (float)$color / $steps / $values;
	}

	if ($loc3 == 0) {
		return [0, 0, 0];
	}
	if ($loc2 == 0) {
		$v = (int)($loc3 * 255);
		return [$v, $v, $v];
	}

	$red = 0.0; $green = 0.0; $blue = 0.0;
	if ($loc1 < 1.0 / 6.0) {
		$red = $loc3;
		$blue = $loc3 * (1 - $loc2);
		$green = $blue + ($loc3 - $blue) * 6 * $loc1;
	} elseif ($loc1 < 2.0 / 6.0) {
		$green = $loc3;
		$blue = $loc3 * (1 - $loc2);
		$red = $green - ($loc3 - $blue) * (6 * $loc1 - 1);
	} elseif ($loc1 < 3.0 / 6.0) {
		$green = $loc3;
		$red = $loc3 * (1 - $loc2);
		$blue = $red + ($loc3 - $red) * (6 * $loc1 - 2);
	} elseif ($loc1 < 4.0 / 6.0) {
		$blue = $loc3;
		$red = $loc3 * (1 - $loc2);
		$green = $blue - ($loc3 - $red) * (6 * $loc1 - 3);
	} elseif ($loc1 < 5.0 / 6.0) {
		$blue = $loc3;
		$green = $loc3 * (1 - $loc2);
		$red = $green + ($loc3 - $green) * (6 * $loc1 - 4);
	} else {
		$red = $loc3;
		$green = $loc3 * (1 - $loc2);
		$blue = $red - ($loc3 - $green) * (6 * $loc1 - 5);
	}
	return [(int)($red * 255), (int)($green * 255), (int)($blue * 255)];
}

/**
 * Recorta no conteudo e devolve a imagem, liberando a memoria do GD.
 */
function outfit_output($img): void
{
	$w = imagesx($img);
	$h = imagesy($img);
	$box = null;
	for ($y = 0; $y < $h; $y++) {
		for ($x = 0; $x < $w; $x++) {
			if (((imagecolorat($img, $x, $y) >> 24) & 0x7F) === 127) {
				continue;
			}
			$box = $box === null ? [$x, $y, $x, $y]
				: [min($box[0], $x), min($box[1], $y), max($box[2], $x), max($box[3], $y)];
		}
	}
	if ($box !== null) {
		$crop = imagecrop($img, ['x' => $box[0], 'y' => $box[1],
			'width' => $box[2] - $box[0] + 1, 'height' => $box[3] - $box[1] + 1]);
		if ($crop !== false) {
			imagedestroy($img);
			$img = $crop;
			imagesavealpha($img, true);
		}
	}
	imagepng($img);
	imagedestroy($img);
}

/**
 * Busca o outfit no servico publico, recorta e guarda em disco.
 *
 * O cache e por consulta inteira (looktype + addons + as quatro cores), entao
 * um outfit so e baixado uma vez. Se o servico nao responder, cai no 302 de
 * antes — e marca a falha por 10 minutos, senao cada visita a lista de online
 * paga o tempo de espera de novo.
 */
function outfit_proxy_remote(): void
{
	$query = $_SERVER['QUERY_STRING'] ?? '';
	$url = OUTFIT_FALLBACK . ($query !== '' ? '?' . $query : '');
	$dir = sys_get_temp_dir() . '/elysera-outfits';
	$hit = $dir . '/' . md5($query) . '.png';
	$down = $dir . '/.unreachable';

	if (is_file($hit)) {
		header('Content-Type: image/png');
		header('Cache-Control: public, max-age=86400');
		readfile($hit);
		return;
	}

	if (is_file($down) && filemtime($down) > time() - 600) {
		header('Location: ' . $url, true, 302);
		return;
	}

	$raw = @file_get_contents($url, false, stream_context_create([
		'http' => ['timeout' => 3, 'header' => "User-Agent: Elysera

"],
	]));
	if ($raw === false || $raw === '') {
		@mkdir($dir, 0775, true);
		@touch($down);
		header('Location: ' . $url, true, 302);
		return;
	}

	$img = @imagecreatefromstring($raw);
	if ($img === false) {
		header('Location: ' . $url, true, 302);
		return;
	}
	// o servico devolve PNG de PALETA com cor transparente: em imagem indexada o
	// imagecolorat devolve o indice, nao o ARGB, e o recorte enxergaria a
	// imagem inteira como opaca
	if (function_exists('imagepalettetotruecolor')) {
		imagepalettetotruecolor($img);
	}
	imagealphablending($img, false);
	imagesavealpha($img, true);

	ob_start();
	outfit_output($img);
	$png = ob_get_clean();

	@mkdir($dir, 0775, true);
	@file_put_contents($hit, $png);
	@unlink($down);

	header('Content-Type: image/png');
	header('Cache-Control: public, max-age=86400');
	echo $png;
}

$id = (int)($_GET['id'] ?? 0);
$base_file = OUTFIT_DIR . $id . '_base.png';
$mask_file = OUTFIT_DIR . $id . '_mask.png';

if ($id <= 0 || !is_file($base_file) || !is_file($mask_file)) {
	// Looktype oficial (ou sem arte nossa): a figura vem do servico publico —
	// mas passa por aqui em vez de ser um 302 seco, para sair RECORTADA como as
	// nossas. O que ele devolve e um quadro de 64 com o boneco encostado no
	// canto inferior-direito (a posicao na tile); sem o recorte, a mesma caixa
	// do site mostra o custom grande e o oficial pequeno e torto.
	outfit_proxy_remote();
	exit;
}

$addons = max(0, min(3, (int)($_GET['addons'] ?? 0)));
$colors = [
	'head' => outfit_palette((int)($_GET['head'] ?? 0)),
	'body' => outfit_palette((int)($_GET['body'] ?? 0)),
	'legs' => outfit_palette((int)($_GET['legs'] ?? 0)),
	'feet' => outfit_palette((int)($_GET['feet'] ?? 0)),
];

// O navegador guarda a figura: ela so muda se o jogador trocar de outfit, e ai
// muda a URL inteira (todos os parametros entram na chave). O mtime DESTE
// arquivo entra junto de proposito — sem ele, mudar o desenho (foi o caso do
// recorte no conteudo) deixava o mundo inteiro com a versao velha por um dia.
$etag = '"' . md5("$id-$addons-" . json_encode($colors)
	. '-' . filemtime($base_file) . '-' . filemtime(__FILE__)) . '"';
header('Content-Type: image/png');
header('Cache-Control: public, max-age=86400');
header('ETag: ' . $etag);
if (($_SERVER['HTTP_IF_NONE_MATCH'] ?? '') === $etag) {
	http_response_code(304);
	exit;
}

$base = imagecreatefrompng($base_file);
$mask = imagecreatefrompng($mask_file);
$side = (int)(imagesx($base) / 3);      // a tira tem as 3 camadas de addon

$out = imagecreatetruecolor($side, $side);
imagealphablending($out, false);
imagesavealpha($out, true);
imagefilledrectangle($out, 0, 0, $side, $side, imagecolorallocatealpha($out, 0, 0, 0, 127));

// camada 0 = corpo, 1 e 2 = as pecas de addon empilhadas por cima
$layers = [0];
if ($addons & 1) { $layers[] = 1; }
if ($addons & 2) { $layers[] = 2; }

foreach ($layers as $layer) {
	$off = $layer * $side;
	for ($y = 0; $y < $side; $y++) {
		for ($x = 0; $x < $side; $x++) {
			$px = imagecolorat($base, $off + $x, $y);
			if ((($px >> 24) & 0x7F) === 127) {
				continue;                       // vazio: nao apaga o que ja esta
			}
			$r = ($px >> 16) & 0xFF;
			$g = ($px >> 8) & 0xFF;
			$b = $px & 0xFF;

			$mk = imagecolorat($mask, $off + $x, $y);
			if ((($mk >> 24) & 0x7F) !== 127) {
				$mr = ($mk >> 16) & 0xFF;
				$mg = ($mk >> 8) & 0xFF;
				$mb = $mk & 0xFF;
				$tint = null;
				if ($mr === 255 && $mg === 255 && $mb === 0)      { $tint = $colors['head']; }
				elseif ($mr === 255 && $mg === 0 && $mb === 0)     { $tint = $colors['body']; }
				elseif ($mr === 0 && $mg === 255 && $mb === 0)     { $tint = $colors['legs']; }
				elseif ($mr === 0 && $mg === 0 && $mb === 255)     { $tint = $colors['feet']; }
				if ($tint !== null) {
					$r = (int)($r * $tint[0] / 255);
					$g = (int)($g * $tint[1] / 255);
					$b = (int)($b * $tint[2] / 255);
				}
			}
			imagesetpixel($out, $x, $y, imagecolorallocatealpha($out, $r, $g, $b, ($px >> 24) & 0x7F));
		}
	}
}

// A arte e ancorada no canto inferior-direito do quadro de 64 (e a posicao do
// personagem na tile), entao o PNG cru sai com o boneco no canto e um vazio
// enorme em cima e a esquerda. Recortar no conteudo deixa a figura centrada em
// qualquer moldura do site — o mesmo tratamento vale para a arte do servico
// publico (ver outfit_proxy_remote).
outfit_output($out);
imagedestroy($base);
imagedestroy($mask);

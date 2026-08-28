/*
 * Validacao do nome de personagem do Elysera — substitui o tools/check_name.js
 * do MyAAC, que so valida no blur, escreve as mensagens em ingles e troca a
 * arte de um ok.gif/nok.gif (um X vermelho em fundo escuro) que fica solto
 * embaixo do campo.
 *
 * Aqui a checagem acontece enquanto se digita (com folga de 450 ms e trava de
 * 1,1 s por pedido, a mesma do MyAAC para nao inundar o servidor), o campo
 * muda de cor e a mensagem vira uma linha com ponto colorido. As mensagens do
 * tools/validate.php sao em ingles: as conhecidas viram portugues pela tabela
 * abaixo, e o que nao casar aparece como veio (nunca fica sem resposta).
 *
 * Servido em /tools/elysera-checkname.js pelo Dockerfile do MyAAC.
 */
(function () {
	'use strict';

	var input = document.getElementById('character_name');
	var box = document.getElementById('character_error');
	if (!input || !box) {
		return;
	}

	var MIN_INTERVAL = 1100;   // trava anti-flood, igual a do check_name.js
	var DEBOUNCE = 450;

	// pedaco da mensagem do validate.php -> texto nosso. A comparacao e por
	// trecho porque algumas trazem o limite no meio ("Min. length <b>4</b>").
	var PT = [
		['too short', 'Nome curto demais.'],
		['too long', 'Nome comprido demais.'],
		['invalid letters', 'Use apenas letras de A a Z e espaço.'],
		['no double spaces', 'Formato inválido: só letras de A a Z, sem espaço duplo.'],
		['capital letter at the beginning', 'A primeira letra precisa ser maiúscula.'],
		['first letter of a name has to be a capital', 'A primeira letra precisa ser maiúscula.'],
		['capital letters are only allowed', 'Maiúscula só no começo de cada palavra.'],
		['only one letter', 'Cada palavra precisa de mais de uma letra.'],
		['without vowels', 'Toda palavra precisa de uma vogal.'],
		['illegal space', 'Espaço em lugar inválido.'],
		['blocked words', 'Esse nome tem palavras bloqueadas.'],
		['illegal words', 'Esse nome tem palavras proibidas.'],
		['same as server name', 'O nome não pode ser o do servidor.'],
		['already exist', 'Já existe um personagem com esse nome.'],
		['namelocked', 'Esse nome está travado.'],
		['monster name', 'O nome não pode conter nome de criatura.'],
		['spell name', 'O nome não pode conter nome de magia.'],
		['NPC name', 'O nome não pode conter nome de NPC.'],
		['name is invalid', 'Nome inválido.'],
		['enter character name', 'Digite o nome do personagem.'],
		['enter a name', 'Digite o nome do personagem.']
	];

	function translate(html) {
		var plain = html.replace(/<[^>]*>/g, '');
		for (var i = 0; i < PT.length; i++) {
			if (plain.toLowerCase().indexOf(PT[i][0].toLowerCase()) !== -1) {
				return PT[i][1];
			}
		}
		return plain;
	}

	function render(state, text) {
		box.className = 'cc-msg ' + state;
		box.textContent = text;
		input.className = state === 'bad' ? 'bad' : (state === 'good' ? 'good' : '');
	}

	var timer = null;
	var lastSend = 0;
	var pending = 0;

	function check() {
		var name = input.value.trim();
		if (!name) {
			render('', '');
			return;
		}

		var now = Date.now();
		if (now - lastSend < MIN_INTERVAL) {
			schedule(MIN_INTERVAL - (now - lastSend));
			return;
		}
		lastSend = now;

		render('wait', 'conferindo…');
		var token = ++pending;
		fetch('tools/validate.php?name=' + encodeURIComponent(name), { credentials: 'same-origin' })
			.then(function (r) { return r.json(); })
			.then(function (data) {
				if (token !== pending) {
					return;             // resposta de uma digitada antiga
				}
				if (data && typeof data.success !== 'undefined') {
					render('good', 'Nome disponível.');
				} else if (data && data.error) {
					render('bad', translate(String(data.error)));
				} else {
					render('', '');
				}
			})
			.catch(function () {
				if (token === pending) {
					render('', '');     // sem rede: o servidor valida no envio
				}
			});
	}

	function schedule(delay) {
		clearTimeout(timer);
		timer = setTimeout(check, delay);
	}

	input.addEventListener('input', function () { schedule(DEBOUNCE); });
	input.addEventListener('blur', function () { schedule(0); });
	if (input.value.trim()) {
		check();
	}
})();

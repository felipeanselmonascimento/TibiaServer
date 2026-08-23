-- Chegada na Newhaven. Personagem novo nasce no templo da ilha (town 33) sem
-- vocacao; aqui ele e posto na praia, que e onde o naufrago acorda no oficial.
--
-- O gatilho e a VOCACAO, nao o town: assim um personagem antigo que por algum
-- motivo esteja com town Newhaven e ja tenha vocacao nao e arrastado para a
-- praia a cada login.

local newhavenLogin = CreatureEvent("NewhavenLogin")

function newhavenLogin.onLogin(player)
	if not Newhaven.isIslander(player) then
		return true
	end

	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.Citizen) < 1 then
		player:teleportTo(Newhaven.beachPosition)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 1)
		-- "Alternative Controls": a dica de como andar, na chegada. Vai pelo
		-- 0xDC do protocolo (sendTutorial), nao por opcode custom — o client
		-- desenha em modules/game_tutorialhint. Um addEvent porque no instante
		-- do onLogin o mapa ainda nao foi mandado e a janela abriria antes de o
		-- jogador ver onde esta.
		addEvent(function(playerId)
			local target = Player(playerId)
			if target then
				target:sendTutorial(1)
			end
		end, 1500, player:getId())
	end

	-- A morte na ilha volta para a praia enquanto nao ha vocacao; sem vocacao
	-- nao ha templo que faca sentido.
	player:registerEvent("NewhavenDeath")
	-- Recebe a escolha da janela de vocacao (opcode 117). Sem este registro o
	-- servidor ignora o "pick|N" do client em silencio.
	player:registerEvent("NewhavenVocation")

	-- Rede de seguranca: se a escolha de vocacao aconteceu mas o kit nao saiu
	-- (desconexao no meio, bag cheia), ele sai no proximo login.
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.NONE then
		Newhaven.giveStarterItems(player)
	elseif player:getStorageValue(Storage.Quest.U15_12.Newhaven.TutorialHunting) >= 1 then
		-- Rede de seguranca da ESCOLHA: ja pisou no altar (a storage acima e
		-- posta la) mas caiu/errou com a janela aberta — sem isto ele relogava
		-- no templo sem vocacao e sem janela, preso no lvl 2. Reabre no login.
		-- O atraso e o mesmo motivo do sendTutorial acima: no onLogin o client
		-- ainda esta montando a tela e o opcode chegaria antes do modulo.
		addEvent(function(playerId)
			local target = Player(playerId)
			if target and Newhaven.isIslander(target) then
				NewhavenOpenVocationWindow(target)
			end
		end, 2000, player:getId())
	end

	return true
end

newhavenLogin:register()

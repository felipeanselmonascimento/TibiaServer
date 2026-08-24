-- Hint de vocacao da Newhaven: na PRIMEIRA vez que o personagem sai de area de
-- protecao depois de ter classe, o client abre a arte da vocacao dele (mesma
-- janela do "Alternative Controls", modules/game_tutorialhint). E como no
-- RubinOT: dispara ao cruzar a borda da PZ da vila, uma unica vez.
--
-- O transporte e o proprio protocolo (player:sendTutorial -> 0xDC). Os ids
-- sao NOSSOS (30..34), de proposito fora da numeracao das artes oficiais:
-- o id 3 ja e usado pelo movements_tutorial_hunting (dica de caca, tile no
-- caminho dos goblins) e reaproveita-lo aqui fez a "arte do knight" abrir
-- para um sorcerer que pisou la — colisao descoberta em 2026-08-24.

local HINT_BY_VOCATION = {
	[VOCATION.BASE_ID.KNIGHT] = 30,
	[VOCATION.BASE_ID.PALADIN] = 31,
	[VOCATION.BASE_ID.SORCERER] = 32,
	[VOCATION.BASE_ID.DRUID] = 33,
	[VOCATION.BASE_ID.MONK] = 34,
}

local callback = EventCallback("NewhavenVocationHintOnChangeZone")

function callback.playerOnChangeZone(player, zone)
	if not player or zone == ZONE_PROTECTION then
		return
	end

	-- So morador da ilha e so quem ja escolheu classe (sem classe o lookup
	-- devolve nil e nada acontece — o naufrago recem-chegado nao ve hint).
	local hint = HINT_BY_VOCATION[player:getVocation():getBaseId()]
	if not hint or not Newhaven.isIslander(player) then
		return
	end

	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.VocationHint) == 1 then
		return
	end

	player:setStorageValue(Storage.Quest.U15_12.Newhaven.VocationHint, 1)
	player:sendTutorial(hint)
end

callback:register()

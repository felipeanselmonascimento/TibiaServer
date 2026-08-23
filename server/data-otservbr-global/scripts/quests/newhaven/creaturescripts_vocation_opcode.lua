-- Escolha de vocacao da Newhaven: o lado servidor da janela do client
-- (modules/game_vocationselection, opcode estendido 117).
--
--   S->C  "show"                    abre a janela
--   C->S  "pick|<vocationBaseId>"   a escolha do jogador
--
-- O client so PERGUNTA. Quem valida e' aqui: sem isto, qualquer um mandaria
-- "pick|4" a qualquer momento e viraria Knight de graca no meio do continente.

local OPCODE = 117

-- As cinco do client 15.25. Chave = o que o client manda; valor = id de vocacao.
local PERMITIDAS = {
	[VOCATION.BASE_ID.SORCERER] = true,
	[VOCATION.BASE_ID.DRUID] = true,
	[VOCATION.BASE_ID.PALADIN] = true,
	[VOCATION.BASE_ID.KNIGHT] = true,
	[VOCATION.BASE_ID.MONK] = true,
}

local function enviar(player, texto)
	-- NetworkMessage cru em vez de Player:sendExtendedOpcode: o helper recusa
	-- quando o client se apresenta com OS de cliente oficial, que e' o que o
	-- nosso launcher faz (mesmo motivo do loot_pouch e do huntfinder).
	local msg = NetworkMessage()
	msg:addByte(0x32) -- GameServerExtendedOpcode
	msg:addByte(OPCODE)
	msg:addString(texto, "newhaven - vocation window")
	msg:sendToPlayer(player)
	msg:delete()
end

-- Global de proposito: e' como um revscript chama o outro (o movement do altar
-- precisa disparar a janela, e nao ha require entre eles).
function NewhavenOpenVocationWindow(player)
	if not player or player:getVocation():getBaseId() ~= VOCATION.BASE_ID.NONE then
		return false
	end
	enviar(player, "show")
	return true
end

function NewhavenCloseVocationWindow(player)
	if player then
		enviar(player, "hide")
	end
end

local vocationOpcode = CreatureEvent("NewhavenVocation")

function vocationOpcode.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return true
	end

	local escolha = tonumber(string.match(buffer or "", "^pick|(%d+)$"))
	if not escolha or not PERMITIDAS[escolha] then
		return true
	end

	-- So quem ainda nao tem vocacao, e so na ilha. As duas condicoes importam:
	-- a primeira impede trocar de classe depois, a segunda impede escolher de
	-- qualquer lugar do mundo.
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.NONE then
		return true
	end
	if not Newhaven.isIslander(player) then
		return true
	end

	player:setVocation(escolha)
	player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 1)
	-- A roupa vem junto da classe: o sample nasce de Hunter e ficaria assim para
	-- sempre. Antes do kit, para o jogador ver a troca acontecer de uma vez.
	Newhaven.applyVocationLook(player)
	Newhaven.giveStarterItems(player)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
		string.format("You are now a %s. Reach level %d and take the ferry to the mainland.",
			player:getVocation():getName(), Newhaven.minLevelToLeave))
	return true
end

vocationOpcode:register()

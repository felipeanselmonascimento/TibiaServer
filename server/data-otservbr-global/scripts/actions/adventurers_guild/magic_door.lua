-- Porta magica da Adventurers' Guild <-> a casa a oeste de Thais.
--
-- O script original separava as duas pontas pelo ID do item: a 17318 (lado da
-- guild) gravava a storage e mandava para dentro da casa, e a 17319 (lado da
-- casa) lia a storage para devolver o jogador ao salao. Com o salao importado do
-- RubinOT o 17318 sumiu do mapa (varredura em x 32000..32600 / y 32100..32600 nao
-- acha nenhum) e as DUAS portas sao 17319 — entao a marca nunca era gravada e
-- quem vinha da guild caia no vaivem dentro/fora. Agora o que separa e' a
-- POSICAO da porta usada.
local GUILD_DOOR = Position(32194, 32324, 6) -- porta no salao da guild
local GUILD_CARPET = Position(32196, 32307, 6) -- tapete vermelho, chegada do salao
local HOUSE_INSIDE = Position(32292, 32293, 7)
local HOUSE_OUTSIDE = Position(32297, 32293, 7)

local magicDoor = Action()

function magicDoor.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local playerPos, destination = player:getPosition()

	if item.itemid == 17318 or item:getPosition() == GUILD_DOOR then
		-- entrando pela guild: marca de onde veio, para a porta da casa saber
		-- devolver o jogador ao tapete em vez de solta-lo do lado de fora
		player:setStorageValue(Storage.Quest.U9_80.AdventurersGuild.MagicDoor, 1)
		destination = HOUSE_INSIDE
	else
		if player:getStorageValue(Storage.Quest.U9_80.AdventurersGuild.MagicDoor) == 1 then
			player:setStorageValue(Storage.Quest.U9_80.AdventurersGuild.MagicDoor, -1)
			destination = GUILD_CARPET
		elseif playerPos.x == 32293 then
			destination = HOUSE_OUTSIDE -- de dentro para fora
		else
			destination = HOUSE_INSIDE -- de fora para dentro
		end
	end

	player:teleportTo(destination)
	playerPos:sendMagicEffect(CONST_ME_TELEPORT)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

magicDoor:id(17318, 17319)
magicDoor:register()

-- Volta o jogador para o templo da cidade de onde ele usou a adventurer's stone
-- (a storage guarda o townId); sem storage, cai no templo da cidade dele.
local function leaveGuild(creature, position)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local townId = player:getStorageValue(Storage.Quest.U9_80.AdventurersGuild.Stone)
	local destination = townId ~= -1 and Town(townId):getTemplePosition() or player:getTown():getTemplePosition()

	player:setStorageValue(Storage.Quest.U9_80.AdventurersGuild.Stone, -1)
	player:teleportTo(destination)
	position:sendMagicEffect(CONST_ME_TELEPORT)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

local adventurersGuild = MoveEvent()

function adventurersGuild.onStepIn(creature, item, position, fromPosition)
	return leaveGuild(creature, position)
end

adventurersGuild:type("stepin")
adventurersGuild:aid(4253)
adventurersGuild:register()

-- Saida da guild hall importada do RubinOT (2026-09-02): os dois "fog portal"
-- (33006) do salao nao trazem action id do cache, entao registram por posicao.
local adventurersGuildExit = MoveEvent()

function adventurersGuildExit.onStepIn(creature, item, position, fromPosition)
	return leaveGuild(creature, position)
end

adventurersGuildExit:type("stepin")
adventurersGuildExit:position(Position(32205, 32304, 5), Position(32206, 32304, 5))
adventurersGuildExit:register()

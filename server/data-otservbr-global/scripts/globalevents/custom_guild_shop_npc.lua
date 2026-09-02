-- Coloca a "Vendinha do ZE" atras do balcao do salao da guild.
--
-- Nao da' para usar o spawn do otservbr-npc.xml: o tile (32187, 32311, 6) tem o
-- item 2187 ("artificial tiles"), que o appearances marca unpass -> blockSolid.
-- No boot o SpawnNpc usa internalPlaceCreature(..., extendedPos = true,
-- forced = false), entao o NPC seria jogado para ate' 2 SQMs de distancia e,
-- com walkRadius 0, nunca voltaria. O Game.createNpc aceita force e poe no tile
-- exato — que e' o que se quer: NPC atras do balcao, jogador do outro lado.
local npcName = "Vendinha do ZE"
local npcPosition = Position(32187, 32311, 6)

local guildShopNpc = GlobalEvent("GuildHallShopNpc")

function guildShopNpc.onStartup()
	local npc = Npc(npcName)
	if npc then
		npc:remove()
	end

	npc = Game.createNpc(npcName, npcPosition, false, true)
	if not npc then
		logger.warn("[GuildHallShopNpc] nao consegui criar o npc {} em {}", npcName, npcPosition:toString())
		return true
	end

	npc:setDirection(DIRECTION_NORTH)
	npc:setMasterPos(npcPosition)
	return true
end

guildShopNpc:register()

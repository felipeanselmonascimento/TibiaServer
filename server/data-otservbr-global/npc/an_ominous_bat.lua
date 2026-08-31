-- Bloody Tusks Quest (Summer Update 2025): o morcego que chama o jogador ao tumulo em Edron.
-- Falas da TibiaWiki; logica de storage do crystalserver adaptada ao nosso esquema (U15_10).
local internalNpcName = "An Ominous Bat"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 122,
}

npcConfig.flags = {
	floorchange = false,
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

local BloodyTusks = Storage.Quest.U15_10.BloodyTusks

local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end

	if player:getLevel() < 250 or player:getStorageValue(BloodyTusks.Questline) > 0 then
		npcHandler:say("<the bat just glares at you>", npc, creature)
	else
		npcHandler:say("The grave is calling you!", npc, creature)
		player:setStorageValue(BloodyTusks.Questline, 1)
		player:setStorageValue(BloodyTusks.IntoTheGrave, 1)
	end

	npcHandler:resetNpc(creature)
	return false
end

npcHandler:setMessage(MESSAGE_WALKAWAY, "<the bat just glares at you>")
npcHandler:setMessage(MESSAGE_FAREWELL, "<the bat just glares at you>")

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

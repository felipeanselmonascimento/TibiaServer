-- Bloody Tusks Quest (Summer Update 2025): o ghoul serviçal na sala do tumulo de Edron.
-- A TibiaWiki nao tem transcricao dele — falas minimas de ambiente (PLACEHOLDER).
local internalNpcName = "Ghouliver"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 18,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Ghouliver. The mistress gave me that name. She finds it funny." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I serve the {mistress}. I fetch, I dig, I ... tidy up." })
keywordHandler:addKeyword({ "mistress" }, StdModule.say, { npcHandler = npcHandler, text = "Anaztassja Moroia. Speak to her, not to me. She does not like to be kept waiting." })
keywordHandler:addKeyword({ "anaztassja" }, StdModule.say, { npcHandler = npcHandler, text = "The mistress is right there. Do not make her wait." })
keywordHandler:addKeyword({ "vladrukh" }, StdModule.say, { npcHandler = npcHandler, text = "<Ghouliver hisses> Orcs. Orcs that bite. The mistress wants them gone." })

npcHandler:setMessage(MESSAGE_GREET, "<Ghouliver stares at you with empty eye sockets> ... Hello.")
npcHandler:setMessage(MESSAGE_FAREWELL, "<Ghouliver shuffles back into the shadows>")
npcHandler:setMessage(MESSAGE_WALKAWAY, "<Ghouliver shuffles back into the shadows>")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

local internalNpcName = "Rosina"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- Outfit do crystalserver (zimbadev/crystalserver)
npcConfig.outfit = {
	lookType = 140,
	lookHead = 78,
	lookBody = 39,
	lookLegs = 39,
	lookFeet = 95,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "New here? Ask me anything about Newhaven.", yell = false },
	{ text = "Lost, adventurer? I can help.", yell = false },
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

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am the guide of Newhaven. Ask me about the {village}, the {hunt}, the {citizens} or how to {leave}." })
keywordHandler:addKeyword({ "village" }, StdModule.say, { npcHandler = npcHandler, text = "Newhaven is where every adventurer begins. A shop, a bank, a guard at the gate - everything you need to take your first steps." })
keywordHandler:addAliasKeyword({ "newhaven" })
keywordHandler:addKeyword({ "hunt" }, StdModule.say, { npcHandler = npcHandler, text = "North of the gate lie the hunting grounds: goblins of the {Muglex Clan} on one side, restless dead on the other. Start small." })
keywordHandler:addAliasKeyword({ "hunting" })
keywordHandler:addAliasKeyword({ "monster" })
keywordHandler:addKeyword({ "muglex" }, StdModule.say, { npcHandler = npcHandler, text = "Goblins, and organised ones. {Gustavo} pays for thinning them out." })
keywordHandler:addKeyword({ "dead" }, StdModule.say, { npcHandler = npcHandler, text = "Corrupted ghosts and skeletons walk the eastern ground. Bring a blessing of patience - and a weapon that hits them." })
keywordHandler:addKeyword({ "citizen" }, StdModule.say, { npcHandler = npcHandler, text = "{Avriel} sells equipment, {Flavius} keeps the bank, {Viola} teaches spells, {Gustavo} guards the gate and {Anna} sails the ferry." })
keywordHandler:addAliasKeyword({ "citizens" })
keywordHandler:addAliasKeyword({ "people" })
keywordHandler:addKeyword({ "avriel" }, StdModule.say, { npcHandler = npcHandler, text = "The shopkeeper. Weapons, armor, potions - and he buys what you loot." })
keywordHandler:addKeyword({ "flavius" }, StdModule.say, { npcHandler = npcHandler, text = "The banker. Deposit your gold before you go north; the dead do not give refunds." })
keywordHandler:addKeyword({ "viola" }, StdModule.say, { npcHandler = npcHandler, text = "She teaches the first spells. Everyone should at least learn {light}." })
keywordHandler:addKeyword({ "gustavo" }, StdModule.say, { npcHandler = npcHandler, text = "The guard at the main gate. He has a task for you, if you can handle goblins." })
keywordHandler:addKeyword({ "anna" }, StdModule.say, { npcHandler = npcHandler, text = "The captain at the docks. She takes you to the continent once you reach level 8." })
keywordHandler:addKeyword({ "leave" }, StdModule.say, { npcHandler = npcHandler, text = "Reach level 8 and talk to {Anna} at the docks. But be sure: once you sail, you can never come back to Newhaven." })
keywordHandler:addAliasKeyword({ "level" })
keywordHandler:addKeyword({ "seagull" }, StdModule.say, { npcHandler = npcHandler, text = "The bird on the islet? Some say it answers questions. I say it is a bird." })
keywordHandler:addKeyword({ "help" }, StdModule.say, { npcHandler = npcHandler, text = "Ask me about the {village}, the {hunt}, the {citizens} or how to {leave} the island." })

npcHandler:setMessage(MESSAGE_GREET, "Welcome to Newhaven, |PLAYERNAME|! I am the guide here - ask me about the {village}, the {hunt} or the {citizens}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good luck, |PLAYERNAME|. You will need a little of it.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good luck out there.")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

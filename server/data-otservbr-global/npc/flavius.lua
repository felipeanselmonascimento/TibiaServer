local internalNpcName = "Flavius"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

npcConfig.outfit = {
	lookType = 129,
	lookHead = 114,
	lookBody = 94,
	lookLegs = 96,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

-- as tres falas sao as documentadas no wiki para ele
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Deposit your money here!", yell = false },
	{ text = "Deposit your money here in the safety of the Tibian Bank!", yell = false },
	{ text = "Any questions about the functions of your bank account? Feel free to ask me for help!", yell = false },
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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	npc:parseBank(message, npc, creature, npcHandler)
	npc:parseGuildBank(message, npc, creature, playerId, npcHandler)
	npc:parseBankMessages(message, npc, creature, npcHandler)
	return true
end

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am the banker of Newhaven. Everything you deposit here you can withdraw in any other city of Tibia." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "A quiet place to start. Deposit your gold before you head north - the goblins up there have no respect for private property." })
keywordHandler:addKeyword({ "goblin" }, StdModule.say, { npcHandler = npcHandler, text = "The Muglex Clan. Talk to {Gustavo} at the gate if you feel brave." })
keywordHandler:addKeyword({ "gustavo" }, StdModule.say, { npcHandler = npcHandler, text = "The guard at the main gate. He keeps the goblins away from our doors." })

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the bank of Newhaven, |PLAYERNAME|. Would you like to {deposit} or {withdraw} money?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye and good business, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye and good business.")
npcHandler:setCallback(CALLBACK_GREET, NpcBankGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

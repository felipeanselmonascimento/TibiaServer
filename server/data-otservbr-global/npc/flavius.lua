local internalNpcName = "Flavius"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Outfit do crystalserver (zimbadev/crystalserver)
npcConfig.outfit = {
	lookType = 132,
	lookHead = 39,
	lookBody = 44,
	lookLegs = 49,
	lookFeet = 76,
	lookAddons = 1,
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

-- Falas oficiais (TibiaWiki, Flavius/Transcripts), verbatim — inclusive o
-- "I`m" com crase da CipSoft. A resposta de "helmet" ficou de fora (reacao ao
-- capacete da quest das minas, nao keyword solto). As palavras do BANCO
-- (deposit/withdraw/balance/transfer/change) nao viram keyword: quem as trata
-- e o parseBank do callback.
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My {name} is {Flavius}, how may I assist you today?" })
keywordHandler:addKeyword({ "flavius" }, StdModule.say, { npcHandler = npcHandler, text = "Mhm?" })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I`m the banker here in {Newhaven}. It's my {job} to manage your bank account and change currencies. Though I may also help with questions you might have." })
keywordHandler:addKeyword({ "mission" }, StdModule.say, { npcHandler = npcHandler, text = "I'm just a banker, ask around maybe someone else could need your help." })
keywordHandler:addAliasKeyword({ "quest" })
keywordHandler:addKeyword({ "anna" }, StdModule.say, { npcHandler = npcHandler, text = "She often travels to the mainland for supplies. I bet she can help you once you've reached level 8. You can find her at the ferry house just west of here." })
keywordHandler:addKeyword({ "avriel" }, StdModule.say, { npcHandler = npcHandler, text = "{Avriel} runs a small shop here in the village. You can buy useful things for your adventures, but also sell things you might not need any longer. You will find his shop in the south of the village." })
keywordHandler:addKeyword({ "gustavo" }, StdModule.say, { npcHandler = npcHandler, text = "Ah, my good friend {Gustavo}, he's keeping us safe from the north part of this {island}. It can get pretty dangerous out there." })
keywordHandler:addKeyword({ "viola" }, StdModule.say, { npcHandler = npcHandler, text = "She's a well-read woman who knows a thing or two about magic. Maybe she can teach you a few spells. She might also have a small task for you. I've heard she's missing one of her books." })
keywordHandler:addKeyword({ "tim" }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the guard from {Thais}? I heard {Gustavo} talking about their ongoing friendship despite being apart." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "{Thais} is our beautiful capital, ruled by our beloved king Tibianus III." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "I heard the {name} refers to older {time}s, where the economy was thriving much more than it does today." })
keywordHandler:addKeyword({ "island" }, StdModule.say, { npcHandler = npcHandler, text = "If you enjoy the life outside of busy cities, you've come to the right place." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "Our dearest King Tibianus, maybe someday I will be able to meet his highness. He resides at his castle in {Thais}." })
keywordHandler:addAliasKeyword({ "tibianus" })
keywordHandler:addKeyword({ "mines" }, StdModule.say, { npcHandler = npcHandler, text = { "Ever since the mining industry left our beautiful village, the mines have been haunted. I'd rather stay away from any kind of danger. But I heard {Viola} could need your help, adventurer.", "Though if you're really interested, I have the feeling these {news} could spark interest again ..." } })
keywordHandler:addKeyword({ "news" }, StdModule.say, { npcHandler = npcHandler, text = { "What news?!", "Oh I remember, that rockslide, right?", "At night time, just a few days ago ... There was a loud bang. Turns out that a weird explosion revealed a yet unknown part of the mines.", "But I'll tell you nothing will get me to visit it first!" } })
-- "It is exactly <time>." — dinamico, mesmo esquema do Avriel/Viola
keywordHandler:addKeyword({ "time" }, function(npc, player, message, keywords, parameters, node)
	if not npcHandler:checkInteraction(npc, player) then
		return false
	end
	npcHandler:say("It is exactly " .. getFormattedWorldTime() .. ".", npc, player)
	return true
end, {})

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the Tibian bank, young adventurer! Deposit your gold or withdraw your money from your bank account. Remember to deposit all of your gold before you leave here. I can also explain the functions of your bank account to you.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Goodbye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Goodbye.")
npcHandler:setCallback(CALLBACK_GREET, NpcBankGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

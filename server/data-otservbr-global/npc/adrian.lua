local internalNpcName = "Adrian"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Homem grisalho de casaco roxo (gif do TibiaWiki); citizen com cores
-- aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 128,
	lookHead = 96,
	lookBody = 88,
	lookLegs = 116,
	lookFeet = 95,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

-- Falas padrao de banker da CipSoft (as mesmas do Flavius)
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

-- O wiki nao tem transcript do Adrian (NPC 15.24) — keywords minimas nossas,
-- no molde do Flavius de Newhaven. As palavras do BANCO (deposit/withdraw/
-- balance/transfer/change) nao viram keyword: quem as trata e o parseBank.
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My {name} is {Adrian}, how may I assist you today?" })
keywordHandler:addKeyword({ "adrian" }, StdModule.say, { npcHandler = npcHandler, text = "Mhm?" })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I`m the banker here on {Targuna}. It's my {job} to manage your bank account and change currencies. Though I may also help with questions you might have." })
keywordHandler:addKeyword({ "mission" }, StdModule.say, { npcHandler = npcHandler, text = "I'm just a banker. But {Lizzie}, {Sterling} and {Emiliana} could use a helping hand, from what I hear." })
keywordHandler:addAliasKeyword({ "quest" })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "She researches the old ruins here on the island. Lately she seemed quite worried — maybe you should talk to her, she's just south of the temple." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "An old sailor at the west shore, always together with his turtle Matilda." })
keywordHandler:addKeyword({ "emiliana" }, StdModule.say, { npcHandler = npcHandler, text = "She lives in the house with the training dummy. I don't ask what she keeps upstairs, and she doesn't ask about my vault. A fair deal." })
keywordHandler:addKeyword({ "camilla" }, StdModule.say, { npcHandler = npcHandler, text = "{Camilla} keeps her office above the depot. She keeps track of everything that happens on {Targuna}." })
keywordHandler:addKeyword({ "aurelia" }, StdModule.say, { npcHandler = npcHandler, text = "{Aurelia} runs the shop here. You can buy useful things for your adventures, but also sell things you might not need any longer." })
keywordHandler:addKeyword({ "indigo" }, StdModule.say, { npcHandler = npcHandler, text = "{Captain Indigo} sails to {Thais} from the pier. The passage costs 5,000 gold — or a {sail pass}, if you happen to find one." })
keywordHandler:addAliasKeyword({ "captain" })
keywordHandler:addKeyword({ "sail pass" }, StdModule.say, { npcHandler = npcHandler, text = "A free ticket to {Thais}. The creatures in and around {Targuna} sometimes carry one — keep your eyes open." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "A fine island to start a life — or a bank account." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "{Thais} is our beautiful capital, ruled by our beloved king Tibianus III." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "Our dearest King Tibianus. He resides at his castle in {Thais}." })
keywordHandler:addAliasKeyword({ "tibianus" })
-- "It is exactly <time>." — dinamico, mesmo esquema dos NPCs de Newhaven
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

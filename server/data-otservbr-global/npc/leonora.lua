local internalNpcName = "Leonora"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 3

-- Mulher de vestido branco, capa vermelha e tiara (gif do TibiaWiki);
-- noblewoman com cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 140,
	lookHead = 115,
	lookBody = 0,
	lookLegs = 113,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

-- O wiki nao tem transcript nem job da Leonora (NPC 15.24) — dialogo minimo
-- nosso, no papel de guia da ilha (a exemplo da Rosina em Newhaven).
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Leonora. Welcome to {Targuna}, adventurer." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I keep an eye on newcomers and point them the right way. Ask me for a {hint} if you're lost." })
keywordHandler:addKeyword({ "hint" }, StdModule.say, { npcHandler = npcHandler, text = "Talk to {Lizzie} south of the temple if you want to make yourself useful. {Aurelia} sells gear, {Adrian} keeps your gold safe, and {Captain Indigo} sails to {Thais} from the pier." })
keywordHandler:addKeyword({ "mission" }, StdModule.say, { npcHandler = npcHandler, text = "Not from me — but {Lizzie}, {Sterling} and {Emiliana} could use a helping hand." })
keywordHandler:addAliasKeyword({ "quest" })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "She researches the old ruins here. You'll find her just south of the temple." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "An old sailor at the west shore, always together with his turtle Matilda." })
keywordHandler:addKeyword({ "emiliana" }, StdModule.say, { npcHandler = npcHandler, text = "She lives in the house with the training dummy. Strange lights come out of there at night ..." })
keywordHandler:addKeyword({ "camilla" }, StdModule.say, { npcHandler = npcHandler, text = "Our mayor. Her office is above the depot." })
keywordHandler:addKeyword({ "aurelia" }, StdModule.say, { npcHandler = npcHandler, text = "{Aurelia} runs the shop here. Weapons, potions, runes — everything an adventurer needs." })
keywordHandler:addKeyword({ "adrian" }, StdModule.say, { npcHandler = npcHandler, text = "Our banker. Deposit your gold with him before you sail off." })
keywordHandler:addKeyword({ "indigo" }, StdModule.say, { npcHandler = npcHandler, text = "{Captain Indigo} sails to {Thais} — for 5,000 gold, or a {sail pass}." })
keywordHandler:addAliasKeyword({ "captain" })
keywordHandler:addKeyword({ "sail pass" }, StdModule.say, { npcHandler = npcHandler, text = "A free ticket to {Thais}. The creatures in and around {Targuna} sometimes carry one." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "Our island. Small, sunny, and with more secrets than you'd expect." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "The capital. When you're strong enough, {Captain Indigo} will take you there." })
-- "It is exactly <time>." — dinamico, mesmo esquema dos NPCs de Newhaven
keywordHandler:addKeyword({ "time" }, function(npc, player, message, keywords, parameters, node)
	if not npcHandler:checkInteraction(npc, player) then
		return false
	end
	npcHandler:say("It is exactly " .. getFormattedWorldTime() .. ".", npc, player)
	return true
end, {})

npcHandler:setMessage(MESSAGE_GREET, "Welcome to Targuna, |PLAYERNAME|! Need a {hint} to find your way around?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Safe travels!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Safe travels!")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

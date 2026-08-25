-- Anna, a capita da balsa Newhaven -> Targuna (wiki: "Anna can transport players
-- from Newhaven to Targuna once they reach level 8"). Transcript oficial do
-- TibiaWiki (Anna/Transcripts, 15.12); so a linha da Rosina foi adaptada ao nosso
-- mundo (a nossa Rosina e a guia da vila, nao a dona de guesthouse do oficial).
-- Viagem gratuita, exigencia de level 8 via StdModule.travel (parameters.level).

local internalNpcName = "Anna"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

-- Outfit do crystalserver (zimbadev/crystalserver)
npcConfig.outfit = {
	lookType = 1576,
	lookHead = 114,
	lookBody = 71,
	lookLegs = 71,
	lookFeet = 66,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_SAILOR

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Ready for a passage to the continent?", yell = false },
	{ text = "No fear! This ferry will take you safely to the island Targuna.", yell = false },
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

local TARGUNA_DOCK = Position(31938, 31929, 7)

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My full name is Anna Maria Mauricia, but you may call me just Anna." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I'm offering a ferry service to the island {Targuna}." })
keywordHandler:addKeyword({ "mainland" }, StdModule.say, { npcHandler = npcHandler, text = "You chose a peaceful world. Not much danger from other adventurers. Just beware the monsters. Ask me for a {passage} if you're interested." })
keywordHandler:addAliasKeyword({ "continent" })
keywordHandler:addKeyword({ "island" }, StdModule.say, { npcHandler = npcHandler, text = "Back when the mines were still full of ores, our island used to be a much busier place. Workers, suppliers and travelers from all over Tibia began visiting our small village." })
keywordHandler:addAliasKeyword({ "newhaven" })
keywordHandler:addKeyword({ "avriel" }, StdModule.say, { npcHandler = npcHandler, text = "Avriel runs a small shop here in the village. You can buy useful things there, but you can also sell things you no longer need. You will find his shop right south of the ferry house." })
keywordHandler:addKeyword({ "flavius" }, StdModule.say, { npcHandler = npcHandler, text = "He runs the small bank in this village. You can find him over there in the house." })
keywordHandler:addKeyword({ "gustavo" }, StdModule.say, { npcHandler = npcHandler, text = "He is a capable fighter and keeps our village safe from the Muglex Clan goblins." })
keywordHandler:addKeyword({ "rosina" }, StdModule.say, { npcHandler = npcHandler, text = "Rosina is the guide of our village. If you feel lost, she is the one to ask." })
keywordHandler:addKeyword({ "viola" }, StdModule.say, { npcHandler = npcHandler, text = "Viola is a good friend of mine, she knows a thing or two about magic and literature. I heard she's missing a book, maybe you could help her out." })
keywordHandler:addKeyword({ "tim" }, StdModule.say, { npcHandler = npcHandler, text = "He is a friend of our guard {Gustavo} but he lives in the capital {Thais}." })
keywordHandler:addKeyword({ "ben" }, StdModule.say, { npcHandler = npcHandler, text = "Hmm, no one in the village has that name. Oh wait... {Gustavo} mentioned it once." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "This small island is highly recommendable for inexperienced and first-time adventurers. It's not far from the city {Thais}, too. I can take you there if you like. Ask me for a {passage} if you're interested." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = { "Thais is actually the oldest city in Tibia. But be careful on those streets, there are bandits everywhere. ...", "It might be better if I take you to {Targuna}. Ask me for a {passage} if you're interested." } })

local passageKeyword = keywordHandler:addKeyword({ "passage" }, StdModule.say, { npcHandler = npcHandler, text = "I'm offering a ferry service to the island Targuna, are you interested?" })
-- Nao usa StdModule.travel: a partida e DEFINITIVA e o modulo so teleporta.
-- Sem o setTown a morte devolvia o viajante ao templo da ILHA ("no way back"
-- furado). A town Targuna (34, templo 31935,31926,6 — ponto escolhido pelo
-- Felipe no RME) foi injetada no .otbm com tools/otbm_add_town.py; e a saida
-- fecha a missao Welcome to Newhaven (Citizen 1 -> 2).
passageKeyword:addChildKeyword({ "yes" }, function(npc, creature, message, keywords, parameters, node)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if player:getLevel() < 8 then
		npcHandler:say("You must reach level 8 before I can let you go there.", npc, creature)
		return true
	end

	if player:isPzLocked() then
		npcHandler:say("First get rid of those blood stains! You are not going to ruin my vehicle!", npc, creature)
		return true
	end

	npcHandler:removeInteraction(npc, creature)
	npcHandler:say("No fear! This ferry will take you safely to Targuna. Set the sails!", npc, creature)

	player:setTown(Town(TOWNS_LIST.TARGUNA))
	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.Citizen) == 1 then
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 2)
	end

	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(TARGUNA_DOCK)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	return true
end, {})
passageKeyword:addChildKeyword({ "no" }, StdModule.say, { npcHandler = npcHandler, text = "You want to stay here for a little longer? All right, return if you are ready for a {passage}.", reset = true })

npcHandler:setMessage(MESSAGE_GREET, "Hello, my friend. Do you seek {passage} to the island Targuna?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Take care!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Take care!")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

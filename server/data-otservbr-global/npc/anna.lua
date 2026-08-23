local internalNpcName = "Anna"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

npcConfig.outfit = {
	lookType = 139,
	lookHead = 114,
	lookBody = 88,
	lookLegs = 95,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- falas documentadas no wiki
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

-- DESVIO DO OFICIAL, de proposito: la a travessia leva a Targuna (regiao 526 do
-- indice do client, conteudo 15.12) e o Monk vai para Blue Valley. Nenhuma das
-- duas existe no nosso mapa — Blue Valley esta em TOWNS_LIST mas nao tem town no
-- .otbm. Entao o barco desembarca no cais de Thais, que e o destino que a propria
-- pagina da ilha descreve ("a boat that sails most vocations to Thais peninsula").
-- Quando Targuna/Blue Valley existirem aqui, e so trocar o destino.
local travelKeyword = keywordHandler:addKeyword({ "thais" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "Do you want to sail to the continent? The passage is free, but I only take adventurers of level 8 or higher. And remember: there is no way back to Newhaven.",
})
-- Nao usa StdModule.travel: a partida e DEFINITIVA e o modulo so teleporta.
-- Sem o setTown a morte devolvia o viajante ao templo da ILHA ("no way back"
-- furado); e a saida fecha a missao Welcome to Newhaven (Citizen 1 -> 2).
travelKeyword:addChildKeyword({ "yes" }, function(npc, creature, message, keywords, parameters, node)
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
	npcHandler:say("Set the sails! And good luck out there.", npc, creature)

	player:setTown(Town(TOWNS_LIST.THAIS))
	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.Citizen) == 1 then
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 2)
	end

	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(Position(32310, 32210, 6))
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	return true
end, {})
travelKeyword:addChildKeyword({ "no" }, StdModule.say, { npcHandler = npcHandler, text = "Then take your time. The sea is not going anywhere.", reset = true })
keywordHandler:addAliasKeyword({ "continent" })
keywordHandler:addAliasKeyword({ "passage" })
keywordHandler:addAliasKeyword({ "mainland" })
keywordHandler:addAliasKeyword({ "targuna" })

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am the captain of the ferry. When you reach level 8 I can take you to the {continent}." })
keywordHandler:addKeyword({ "ship" }, StdModule.say, { npcHandler = npcHandler, text = "She is small, but she has crossed worse seas than this one. Ask me for a {passage}." })
keywordHandler:addAliasKeyword({ "boat" })
keywordHandler:addAliasKeyword({ "ferry" })
keywordHandler:addKeyword({ "level" }, StdModule.say, { npcHandler = npcHandler, text = "Level 8. Below that the mainland eats you alive, and I do not carry corpses." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "A good place to learn. But nobody stays here forever - and nobody comes back." })
keywordHandler:addKeyword({ "back" }, StdModule.say, { npcHandler = npcHandler, text = "There is no way back. Once you sail, Newhaven is behind you for good." })

npcHandler:setMessage(MESSAGE_GREET, "Ahoy, |PLAYERNAME|! Looking for a {passage} to the continent?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Fair winds, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Fair winds.")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

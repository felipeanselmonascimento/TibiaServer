local internalNpcName = "Lizzie"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 4

-- Moca de robe verde-oliva com capuz (gif do TibiaWiki); druid feminina com
-- cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 148,
	lookHead = 39,
	lookBody = 121,
	lookLegs = 121,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_QUEST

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

-- Missao "An Ancient Enemy" da Targuna Quest. Falas oficiais (TibiaWiki,
-- Targuna Quest/Spoiler), verbatim. A escada do templo que ela marca no mapa:
local ENTRADA_TEMPLO = Position(31936, 31863, 7)
local STORAGE = Storage.Quest.U15_12.Targuna.AncientEnemy

local function greetCallback(npc, creature)
	local player = Player(creature)
	local estado = player:getStorageValue(STORAGE)
	if estado == 1 or estado == 2 then
		npcHandler:setMessage(MESSAGE_GREET, "There you are! How's our mission doing?")
	elseif estado >= 3 then
		-- pos-quest: sem transcript oficial; minima nossa
		npcHandler:setMessage(MESSAGE_GREET, "Hey there, adventurer!")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Hey there. I need your help urgently, we have to {save} Targuna!")
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local estado = player:getStorageValue(STORAGE)

	if MsgContains(message, "save") or MsgContains(message, "mission") or MsgContains(message, "help") then
		if estado >= 3 then
			-- pos-quest, minima nossa (derivada da fala oficial)
			npcHandler:say("Thank you again for putting an end to that lizard clan. If you're in for more trouble, talk to Sterling and Emiliana.", npc, creature)
		elseif estado == 2 then
			npcHandler:say({
				"Thank you for finally putting an end to this ancient lizard clan hidden inside the temple here on Targuna. ...",
				"Make sure to visit Camilla at her office, if you haven't already. And if you're in for more trouble then I'd suggest talking to Sterling and Emiliana.",
			}, npc, creature)
			player:setStorageValue(STORAGE, 3)
		elseif estado == 1 then
			-- em andamento: sem transcript oficial; minima nossa
			npcHandler:say("The lizards won't wait for us! I've marked the temple entrance on your map — it's to the north.", npc, creature)
			player:addMapMark(ENTRADA_TEMPLO, MAPMARK_EXCLAMATION, "Hidden Lizard Temple")
		else
			npcHandler:say({
				"Finally! I need your help here adventurer. ...",
				"My research suggests there is an ancient lizard group, which poses a real threat to us here on Targuna. We need to put a stop to that NOW! Are you ready?",
			}, npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		end
		return true
	end

	if npcHandler:getTopic(player:getId()) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"I finally found someone to help me, seriously thank you! ...",
				"Though we must start now, the lizards won't wait for us! I've marked the temple entrance on your map.",
			}, npc, creature)
			player:setStorageValue(STORAGE, 1)
			player:addMapMark(ENTRADA_TEMPLO, MAPMARK_EXCLAMATION, "Hidden Lizard Temple")
		else
			-- recusa: sem transcript oficial; minima nossa
			npcHandler:say("Please come back when you're ready. Targuna needs you!", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas, apontando para a missao)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I'm Lizzie. I research the ruins here on Targuna." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I'm a researcher. My studies led me to an ancient lizard group hiding here — we have to {save} Targuna!" })
keywordHandler:addKeyword({ "research" }, StdModule.say, { npcHandler = npcHandler, text = "My research suggests there is an ancient lizard group, which poses a real threat to us here on Targuna." })
keywordHandler:addKeyword({ "lizard" }, StdModule.say, { npcHandler = npcHandler, text = "An ancient lizard clan hides inside the temple ruins north of here. We need to put a stop to that!" })
keywordHandler:addKeyword({ "temple" }, StdModule.say, { npcHandler = npcHandler, text = "The temple entrance is down a staircase to the north. Watch your step in there." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "Our island. And I intend to keep it safe — will you help me {save} it?" })
keywordHandler:addKeyword({ "camilla" }, StdModule.say, { npcHandler = npcHandler, text = "Camilla's office is above the depot. She keeps track of everything that happens on Targuna." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "Sterling is at the west side of the island, with his turtle Matilda." })
keywordHandler:addKeyword({ "emiliana" }, StdModule.say, { npcHandler = npcHandler, text = "Emiliana lives in the house with the training dummy. Strange things happen around that portal of hers..." })

npcHandler:setMessage(MESSAGE_FAREWELL, "Take care, adventurer!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Take care!")
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

local internalNpcName = "Camilla"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Mulher de cabelo castanho, blusa azul e capa (gif do TibiaWiki); noblewoman
-- com cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 140,
	lookHead = 78,
	lookBody = 105,
	lookLegs = 116,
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

-- Prefeita de Targuna (wiki: Mayor Of Targuna). Fecha a missao "An Ancient
-- Enemy" da Lizzie: 2 platinum coins + 1500 xp. Falas oficiais do spoiler.
local STORAGE = Storage.Quest.U15_12.Targuna.AncientEnemy
local PLATINUM_ID = 3035
local RECOMPENSA_EXP = 1500

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local estado = player:getStorageValue(STORAGE)

	if MsgContains(message, "mission") then
		if estado == 3 then
			npcHandler:say({
				"What mission? The hidden temple?! Ohh my, they were hiding inside the temple ruins on Targuna? How many you say?! How could we be so blind ... ...",
				"Now tell me |PLAYERNAME|, did you put an end to their commander?",
			}, npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		elseif estado >= 4 then
			npcHandler:say("Thank you again for dealing with those lizards, |PLAYERNAME|. Targuna won't forget it.", npc, creature)
		else
			-- fora do fluxo: fala minima nossa
			npcHandler:say("Everything that happens on this island crosses my desk sooner or later. If something's amiss, {Lizzie} usually knows first.", npc, creature)
		end
		return true
	end

	if npcHandler:getTopic(player:getId()) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Ohh ... Wow, these lizards ... I'm glad you could put an end to it, I don't want to think about what could've happened if this problem had gone under our radar. ...",
				"Thank you! There's a gift as a sign of gratitude for all you've done. I'm sure you'll find some interesting things in Aurelia's shop.",
			}, npc, creature)
			player:addItem(PLATINUM_ID, 2)
			player:addExperience(RECOMPENSA_EXP, true)
			player:setStorageValue(STORAGE, 4)
		else
			npcHandler:say("Then finish the job first, adventurer. That commander must not survive.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Camilla, mayor of {Targuna}. My office is always open to helpful adventurers." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I'm the mayor of this island. Paperwork, mostly — and lately, lizard problems. Ask about the {mission} if Lizzie sent you." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "A young settlement with a big future — as long as we keep it safe." })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "Our researcher. If she warns about something, take it seriously." })
keywordHandler:addKeyword({ "aurelia" }, StdModule.say, { npcHandler = npcHandler, text = "{Aurelia} runs the shop downstairs of the hill. I'm sure you'll find some interesting things there." })
keywordHandler:addKeyword({ "adrian" }, StdModule.say, { npcHandler = npcHandler, text = "Our banker. Keep your gold with him, the roads are safer that way." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "The capital keeps an eye on us, and {Captain Indigo} keeps the connection from the pier." })

npcHandler:setMessage(MESSAGE_GREET, "Greetings my friend!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, and thank you for your service to Targuna!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

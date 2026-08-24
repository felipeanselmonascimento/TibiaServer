local internalNpcName = "Sterling"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Marinheiro velho de chapeu e roupas verde-oliva (gif do TibiaWiki); citizen
-- com cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 128,
	lookHead = 96,
	lookBody = 121,
	lookLegs = 119,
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

-- Missao "A Long Lost Treasure" (lvl 10). Falas oficiais (TibiaWiki, Targuna
-- Quest/Spoiler), verbatim. A Matilda leva a Aragonia por dialogo (PROVISORIO:
-- no oficial o jogador senta na tartaruga da praia; quando esse action existir,
-- a viagem sai daqui).
local STORAGE = Storage.Quest.U15_12.Targuna.LongLostTreasure
local MAPA_ID = 53158 -- old treasure map
local X_DO_TESOURO = Position(31948, 31924, 7) -- 124.204,124.180 do spoiler
local ARAGONIA_PRAIA = Position(33479, 32734, 7) -- chegada oficial da Matilda
local RECOMPENSA_EXP = 3000

local function greetCallback(npc, creature)
	local player = Player(creature)
	local estado = player:getStorageValue(STORAGE)
	if estado == 2 then
		npcHandler:setMessage(MESSAGE_GREET, "Ahoyyy there, back from your {quest} I see.")
	elseif estado == 1 then
		-- em andamento: sem transcript oficial; minima nossa
		npcHandler:setMessage(MESSAGE_GREET, "Ahoyyy! How's the hunt on Aragonia going? {Matilda} can take you there whenever you're ready.")
	elseif estado >= 3 then
		npcHandler:setMessage(MESSAGE_GREET, "Ahoyyy there, adventurer!")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Ahoyyy there, you might be just who I'm looking for. I need some help on an {adventure} ...")
	end
	return true
end

local function viajar(npc, creature)
	local player = Player(creature)
	if player:isPzLocked() then
		npcHandler:say("First get rid of those blood stains! Matilda is a sensitive soul.", npc, creature)
		return
	end
	npcHandler:removeInteraction(npc, creature)
	npcHandler:say("Hold on tight and enjoy the ride - free of charge of course!", npc, creature)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(ARAGONIA_PRAIA)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local estado = player:getStorageValue(STORAGE)

	if MsgContains(message, "adventure") or MsgContains(message, "mission") or (MsgContains(message, "quest") and estado < 2) then
		if estado >= 3 then
			npcHandler:say("You already found the treasure spot, adventurer. Or did you lose your shovel?", npc, creature)
		elseif estado == 2 then
			npcHandler:say("So, did Morla hand you anything for your service? Tell me about your {quest}.", npc, creature)
		elseif estado == 1 then
			npcHandler:say("Take care of those pirates and collect Morla's tortoise eggs. {Matilda} takes you to Aragonia whenever you want.", npc, creature)
		elseif player:getLevel() < 10 then
			-- requisito do wiki; fala minima nossa
			npcHandler:say("You look a bit green for this adventure, friend. Come back once you've reached level 10.", npc, creature)
		else
			npcHandler:say({
				"I do have something that's been bothering me as of late. On the closest island, Aragonia, some pirates crash landed. ...",
				"Ever since they arrived, these pirates have been wreaking havoc on the surrounding islands and capturing wild turtles, including Targuna itself. Could you help me and this island by taking care of this threat with that?",
			}, npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		end
		return true
	end

	if MsgContains(message, "quest") and estado == 2 then
		npcHandler:say({
			"Oh, would you look at that, you really helped us out here. I'm glad to see you alive and well! ...",
			"Did Morla hand you anything for your service?",
		}, npc, creature)
		npcHandler:setTopic(player:getId(), 2)
		return true
	end

	if MsgContains(message, "matilda") or MsgContains(message, "aragonia") or MsgContains(message, "travel") then
		if estado >= 1 then
			npcHandler:say("Just sit down on the back of my turtle Matilda here and enjoy the ride. Ready to go?", npc, creature)
			npcHandler:setTopic(player:getId(), 3)
		else
			npcHandler:say("Matilda only carries friends of mine. Help me with my {adventure} first!", npc, creature)
		end
		return true
	end

	local topic = npcHandler:getTopic(player:getId())
	if topic == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say("Thank you adventurer! In order to travel to Aragonia just sit down on the back of my turtle Matilda here and enjoy the ride - free of charge of course!", npc, creature)
			player:setStorageValue(STORAGE, 1)
			player:setStorageValue(Storage.Quest.U15_12.Targuna.LongLostPirates, 0)
		else
			npcHandler:say("Suit yourself. The pirates won't leave on their own, though ...", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	elseif topic == 2 then
		if MsgContains(message, "yes") then
			if player:getItemCount(MAPA_ID) >= 1 then
				player:removeItem(MAPA_ID, 1)
				npcHandler:say({
					"Thank you for bringing me that map. If I see that correctly the X that marks the spot seems to be here on Targuna. ...",
					"Let me mark it for you, don't wait too long to grab it. I'd be a shame if you were too late ...",
				}, npc, creature)
				player:setStorageValue(STORAGE, 3)
				player:addExperience(RECOMPENSA_EXP, true)
				player:addMapMark(X_DO_TESOURO, MAPMARK_SHOVEL, "X marks the spot")
			else
				-- sem o mapa na mochila; fala minima nossa
				npcHandler:say("Hm, you don't seem to carry Morla's map with you. Go grab it, I'll wait.", npc, creature)
			end
		else
			npcHandler:say("Then go back to Morla, she surely has something for you.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	elseif topic == 3 then
		if MsgContains(message, "yes") then
			viajar(npc, creature)
		else
			npcHandler:say("No rush, Matilda isn't going anywhere.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Sterling's the name, sailing's the game. Though these days {Matilda} does the swimming for me." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "An old sailor with an old turtle and an eye on a certain {adventure}." })
keywordHandler:addKeyword({ "pirate" }, StdModule.say, { npcHandler = npcHandler, text = "They crash landed on Aragonia and have been wreaking havoc ever since. Ask me about my {adventure} if you want to help." })
keywordHandler:addKeyword({ "morla" }, StdModule.say, { npcHandler = npcHandler, text = "The wise old tortoise of Aragonia. You'll find her in the cave at the south of the island." })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "She researches the old ruins here. You'll find her just south of the temple." })
keywordHandler:addKeyword({ "emiliana" }, StdModule.say, { npcHandler = npcHandler, text = "She lives in the house with the training dummy. Strange lights come out of there at night ..." })

npcHandler:setMessage(MESSAGE_FAREWELL, "Fair winds, adventurer!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Fair winds!")
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

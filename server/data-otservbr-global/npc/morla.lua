local internalNpcName = "Morla"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Morla e uma tartaruga (gif do TibiaWiki) — looktype da Tortoise.
npcConfig.outfit = {
	lookType = 197,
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

-- Parte da missao "A Long Lost Treasure". Falas oficiais (TibiaWiki, Targuna
-- Quest/Spoiler), verbatim. Exige 20 piratas mortos + 10 tortoise eggs — os
-- dois por CONTADOR em storage (os ovos sao coletados por "use" nos itens do
-- mapa, actions_tortoise_eggs.lua, como no crystalserver).
local STORAGE = Storage.Quest.U15_12.Targuna.LongLostTreasure
local ABATES = Storage.Quest.U15_12.Targuna.LongLostPirates
local OVOS = Storage.Quest.U15_12.Targuna.TargunaEggs
local MAPA_ID = 53158 -- old treasure map
local ALVO_PIRATAS = 20
local ALVO_OVOS = 10
local TARGUNA_PRAIA = Position(31925, 31907, 7) -- chegada oficial da tartaruga

local function greetCallback(npc, creature)
	local player = Player(creature)
	local estado = player:getStorageValue(STORAGE)
	if estado == 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh hello, I wasn't expecting anyone so soon ... What has Sterling told you? Ask me about my {mission}.")
	else
		-- fora da missao: sem transcript oficial; minima nossa
		npcHandler:setMessage(MESSAGE_GREET, "Oh hello, adventurer. These old bones have seen calmer days ...")
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local estado = player:getStorageValue(STORAGE)

	if MsgContains(message, "mission") then
		if estado == 1 then
			npcHandler:say({
				"Yes, I indeed have a mission for you though I bet Sterling might have already told you about it. ...",
				"Please take care of these pirates and collect and save my eggs around the island, did you already complete your objective?",
			}, npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		elseif estado >= 2 then
			npcHandler:say("Thank you again for saving my eggs, adventurer. Sterling can help you with that map.", npc, creature)
		else
			npcHandler:say("Talk to Sterling on Targuna first, dear. He knows about my troubles.", npc, creature)
		end
		return true
	end

	-- PROVISORIO: no oficial a volta e pela tartaruga marinha da praia; enquanto
	-- o action nao existe, a Morla mesma leva de volta.
	if MsgContains(message, "targuna") or MsgContains(message, "back") then
		npcHandler:say("Want a ride back to Targuna? My cousin owes me a favor. Just say {yes}.", npc, creature)
		npcHandler:setTopic(player:getId(), 2)
		return true
	end

	local topic = npcHandler:getTopic(player:getId())
	if topic == 1 then
		if MsgContains(message, "yes") then
			local abates = math.max(player:getStorageValue(ABATES), 0)
			local ovos = math.max(player:getStorageValue(OVOS), 0)
			if abates >= ALVO_PIRATAS and ovos >= ALVO_OVOS then
				player:addItem(MAPA_ID, 1)
				player:setStorageValue(STORAGE, 2)
				npcHandler:say({
					"Thank you so much for taking care of these pirates and collecting these precious eggs. Here take this as a sign of gratitude, I found it laying around in the sand near a rock, it might be useful once you've decrypted it. ...",
					"I bet Sterling can help you with that, now go and see where this map leads you, take care adventurer |PLAYERNAME|!",
				}, npc, creature)
			else
				-- progresso: fala minima nossa
				npcHandler:say(string.format("Not yet, dear. You've dealt with %d of %d pirates and rescued %d of my %d eggs.", math.min(abates, ALVO_PIRATAS), ALVO_PIRATAS, math.min(ovos, ALVO_OVOS), ALVO_OVOS), npc, creature)
			end
		else
			npcHandler:say("Then hurry, my eggs won't survive these pirates for long!", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	elseif topic == 2 then
		if MsgContains(message, "yes") then
			npcHandler:removeInteraction(npc, creature)
			npcHandler:say("Hold on tight, dear!", npc, creature)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:teleportTo(TARGUNA_PRAIA)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		else
			npcHandler:say("As you wish, the cave is safe enough.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I am Morla, caretaker of this island's tortoises." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I look after the tortoises of Aragonia — or I did, until these {pirates} showed up." })
keywordHandler:addKeyword({ "pirate" }, StdModule.say, { npcHandler = npcHandler, text = "They crash landed here and started capturing my poor tortoises. Someone has to stop them — ask me about my {mission}." })
keywordHandler:addKeyword({ "egg" }, StdModule.say, { npcHandler = npcHandler, text = "My precious eggs are scattered around the island. Please gather them before the pirates do." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "A good friend of us tortoises. His Matilda is my cousin, you know." })

npcHandler:setMessage(MESSAGE_FAREWELL, "Take care, adventurer!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Take care!")
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

local internalNpcName = "Gustavo, The Guard"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 155
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Outfit do crystalserver (zimbadev/crystalserver)
npcConfig.outfit = {
	lookType = 134,
	lookHead = 95,
	lookBody = 0,
	lookLegs = 96,
	lookFeet = 116,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_QUEST

-- as quatro falas sao as documentadas no wiki para ele
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Hey there, young adventurer! Need a hint?", yell = false },
	{ text = "Bloody goblins!", yell = false },
	{ text = "Long live the king!", yell = false },
	{ text = "Those bloody goblins are too close to the village for my liking.", yell = false },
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

local ALVO = 20 -- Muglex Clan Footman + Assassin somados, como no oficial
local RECOMPENSA_EXP = 800
-- Guardian Ring oficial (52732): a arte SEMPRE esteve no appearances 15.25 —
-- o comentario antigo dizendo que nao existia envelheceu; registrado no
-- items.xml em 2026-08-23 junto com o resto da Newhaven Quest.
local RECOMPENSA_ITEM = 52732

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local estado = player:getStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTask)
	local abates = math.max(player:getStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTaskCount), 0)

	if MsgContains(message, "task") or MsgContains(message, "mission") or MsgContains(message, "muglex") then
		if estado == 2 then
			npcHandler:say("You already did your part, |PLAYERNAME|. The village sleeps better because of you.", npc, creature)
		elseif estado == 1 then
			if abates >= ALVO then
				npcHandler:say("Twenty of them! You have my thanks - and your reward.", npc, creature)
				player:addExperience(RECOMPENSA_EXP, true)
				player:addItem(RECOMPENSA_ITEM, 1)
				player:setStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTask, 2)
			else
				npcHandler:say(string.format("Keep going. You have killed %d of the %d goblins I asked for.", abates, ALVO), npc, creature)
			end
		else
			npcHandler:say("The Muglex Clan camps north of the gate and they grow bolder every week. Kill 20 of their footmen and assassins and I will make it worth your while. Do you accept?", npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		end
		return true
	end

	if npcHandler:getTopic(player:getId()) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say("Good. Head north through the gate. Come back to me when you have killed 20 of them.", npc, creature)
			player:setStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTask, 1)
			player:setStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTaskCount, 0)
		else
			npcHandler:say("Suit yourself. The gate is right there when you change your mind.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I guard the main gate of Newhaven. Beyond it the {goblins} are waiting - and I have a {task} for anyone brave enough." })
keywordHandler:addKeyword({ "goblin" }, StdModule.say, { npcHandler = npcHandler, text = "The Muglex Clan. Footmen and assassins, and they camp far too close to the village. Ask me about my {task}." })
keywordHandler:addKeyword({ "hint" }, StdModule.say, { npcHandler = npcHandler, text = "Never fight what you cannot outrun. Buy a weapon from {Avriel}, deposit your gold with {Flavius}, and ask {Rosina} if you are lost." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "Long live the king! Newhaven is small, but it is his soil all the same." })
keywordHandler:addKeyword({ "north" }, StdModule.say, { npcHandler = npcHandler, text = "Through the gate lie the hunting grounds. Go there to learn - carefully." })
keywordHandler:addKeyword({ "gate" }, StdModule.say, { npcHandler = npcHandler, text = "The gate behind me leads to the hunting grounds. The western one stays shut until you reach level 8." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "A quiet village, and I intend to keep it that way." })

npcHandler:setMessage(MESSAGE_GREET, "Hey there, |PLAYERNAME|! Need a {hint}, or are you here for my {task}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Watch your back out there, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Watch your back out there.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

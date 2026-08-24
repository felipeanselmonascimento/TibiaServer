local internalNpcName = "Emiliana"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Moca loira de robe branco-lilas (gif do TibiaWiki); summoner com cores
-- aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 138,
	lookHead = 39,
	lookBody = 0,
	lookLegs = 106,
	lookFeet = 106,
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

-- Missao "Burning Heat" (lvl 12). Falas oficiais (TibiaWiki, Targuna Quest/
-- Spoiler), verbatim. O MESMO tipo de NPC tem dois spawns — a casa (z6) e o
-- nivel de cima do Crimson Court (z12) — e o dialogo decide pelo estado.
-- O estado 3 (Herald morto) sera setado pelo death script do boss.
local STORAGE = Storage.Quest.U15_12.Targuna.BurningHeat
local TURNIPS_ID = 53073 -- bunch of turnips
local RECOMPENSA_EXP = 5000
local PRECO_TURNIPS_NOVOS = 1000

local function greetCallback(npc, creature)
	local player = Player(creature)
	local estado = player:getStorageValue(STORAGE)
	if estado == 3 then
		npcHandler:setMessage(MESSAGE_GREET, "Hey adventurer |PLAYERNAME|! Is it just me or has it gotten hotter in here, anyways ... Tell me about your {mission}.")
	elseif estado == 2 then
		-- briefada, Herald vivo: fala minima nossa
		npcHandler:setMessage(MESSAGE_GREET, "Any news about the Herald? Descend and put an end to his reign of terror!")
	elseif estado == 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Great that you're here, we need to move quickly! Ask me about our {mission}.")
	elseif estado >= 4 then
		npcHandler:setMessage(MESSAGE_GREET, "Hey there, adventurer! I'll see you around.")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Hey, I really need your help on an important {mission} urgently.")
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
		if estado == 3 then
			npcHandler:say({
				"I can feel it already, the Herald has been defeated by your very own hands. ...",
				"I can't tell you how happy I am that my wicked portal won't be the beginning of a tragedy. Here this is for you, take it as a sign of gratitude for your hard work. Would you like to have it now?",
			}, npc, creature)
			npcHandler:setTopic(player:getId(), 2)
		elseif estado == 2 then
			npcHandler:say("Find out where the Herald resides and defeat him to end his reign of terror once and for all.", npc, creature)
		elseif estado == 1 then
			npcHandler:say({
				"Right, so I gathered some information. We currently are at an upper level of the Crimson Court, down below are at least two more areas, though I haven't scouted anything related to the Herald yet. ...",
				"Your task is to do exactly that, find out where the Herald resides and defeat him to end his reign of terror once and for all.",
			}, npc, creature)
			player:setStorageValue(STORAGE, 2)
		elseif estado >= 4 then
			npcHandler:say("Thank you again, adventurer. Maybe the lonely ram on Targuna is still waiting for those {turnips} ...", npc, creature)
		elseif player:getLevel() < 12 then
			-- requisito do wiki; fala minima nossa
			npcHandler:say("This challenge is too dangerous for you yet. Come back once you've reached level 12.", npc, creature)
		else
			npcHandler:say("Ah yes, finally someone's ready for a real challenge. Are you willing to help me defeat the yet unknown danger inside the portal upstairs?", npc, creature)
			npcHandler:setTopic(player:getId(), 1)
		end
		return true
	end

	-- perdeu os nabos: o spoiler diz que ela revende por 1.000 gold
	if MsgContains(message, "turnips") then
		if estado >= 4 and player:getItemCount(TURNIPS_ID) == 0 then
			npcHandler:say("Lost the turnips, did you? I can get you another bunch for 1000 gold. Deal?", npc, creature)
			npcHandler:setTopic(player:getId(), 3)
		else
			npcHandler:say("The lonely ram on Targuna wouldn't mind taking a bite or two ...", npc, creature)
		end
		return true
	end

	local topic = npcHandler:getTopic(player:getId())
	if topic == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say("Great! Here's what I need you to do: Go upstairs, open the door and walk through the portal, I will hand you more information once we're inside.", npc, creature)
			player:setStorageValue(STORAGE, 1)
		else
			npcHandler:say("A shame. That danger won't banish itself ...", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	elseif topic == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Well there you go, let me gift you this as form of my gratitude for your help. Maybe the lonely ram on Targuna wouldn't mind taking a bite or two ... ...",
				"Anyways, I'll see you around.",
			}, npc, creature)
			player:addItem(TURNIPS_ID, 1)
			player:addExperience(RECOMPENSA_EXP, true)
			player:setStorageValue(STORAGE, 4)
		else
			npcHandler:say("I'll keep it safe until you're ready.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	elseif topic == 3 then
		if MsgContains(message, "yes") then
			if player:removeMoneyBank(PRECO_TURNIPS_NOVOS) then
				player:addItem(TURNIPS_ID, 1)
				npcHandler:say("There you go. Don't lose this one, the ram is getting impatient!", npc, creature)
			else
				npcHandler:say("You don't have enough gold, dear.", npc, creature)
			end
		else
			npcHandler:say("As you wish.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Emiliana. Don't mind the portal upstairs — or do, if you're brave. Ask me about my {mission}." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "Let's say I dabble in the magical arts. My latest experiment is that portal upstairs ..." })
keywordHandler:addKeyword({ "portal" }, StdModule.say, { npcHandler = npcHandler, text = "It leads to a place I call the Crimson Court. Something dangerous stirs down there — ask me about my {mission}." })
keywordHandler:addKeyword({ "herald" }, StdModule.say, { npcHandler = npcHandler, text = "A creature of fire that rules the depths of the Crimson Court. It must be stopped." })
keywordHandler:addKeyword({ "ram" }, StdModule.say, { npcHandler = npcHandler, text = "The lonely ram at the west side of Targuna. He does love his {turnips} ..." })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "She researches the old ruins here. You'll find her just south of the temple." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "An old sailor at the west shore, always together with his turtle Matilda." })

npcHandler:setMessage(MESSAGE_FAREWELL, "I'll see you around.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "I'll see you around.")
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

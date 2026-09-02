-- The Order of the Stag Quest (15.20). Hartford defende o patio da Stag Bastion:
-- business/explain/yes abre a missao dos bicos de night harpy (20, ESFOLADOS pelo
-- proprio jogador com obsidian knife); news/yes com os 20 bicos libera o andar de
-- cima, onde Eldoran the Ambitious espera.
local internalNpcName = "Guard Captain Hartford"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 131,
	lookHead = 95,
	lookBody = 39,
	lookLegs = 57,
	lookFeet = 97,
	lookAddons = 3,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Guard Captain Hartford, of the Order of the Stag." })
keywordHandler:addKeyword({ "winged" }, StdModule.say, { npcHandler = npcHandler, text = "We first encountered these winged terrors on a routine patrol through the outskirts. They attack viciously but only at night. They have a roost far to the south of the island, somewhere in the mountains." })
keywordHandler:addKeyword({ "cursed" }, StdModule.say, { npcHandler = npcHandler, text = "While we can still hold a considerable number of the cursed puppets in check, they keep coming and the warlock manages to recruit a steady amount of new material day by day." })
keywordHandler:addKeyword({ "eldoran" }, StdModule.say, { npcHandler = npcHandler, text = "Eldoran resides in the upper hall. Prove your goodwill first - bring me those night harpy beaks." })

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local function stagCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = creature:getId()
	local topic = npcHandler:getTopic(playerId)
	local harpies = player:getStorageValue(STAG.Harpies)

	if MsgContains(message, "business") then
		npcHandler:say({
			"So you tell me you took a stroll all the way up the mountain, right through the middle of the enemy lines, past the bulk of the cursed hordes in the outskirts and in here. ...",
			"All this with a healthy disregard of our bastion's massive walls, the defense perimeter of my guards down in the dell and the influence of the warlock. {Explain} yourself.",
		}, npc, creature)
	elseif MsgContains(message, "explain") then
		npcHandler:say({
			"I see. If Kesar himself got wind of this and decided to send help, then his court wizards must have come to the same conclusion as Eldoran. We're screwed. ...",
			"There is no way through the outer perimeter right now. We need to defend the castle yard and I have no men to spare. A few warriors would indeed have a greater chance than a battallion under these circumstances. ...",
			"I say we continue to stick to that plan. Say, are you in for another round?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") and topic == 1 then
		npcHandler:say({
			"I counted on you. We have two main issues here: the {cursed} onslaught and the death from above. ...",
			"If you can help us with those {winged} night harpies, we would be grateful and far in your debt. Just bring me a few of their beaks. ...",
			"To do so, gently pull the beak of a killed harpy with an obsidian knife. It takes some skill and might not always work but I need proof of at least twenty of them dead - skinned by your own hand. ...",
			"If you show your goodwill, I will give you access to the upper hall, you will be able to contact Eldoran himself, if you can get through.",
		}, npc, creature)
		if harpies < 1 then
			player:setStorageValue(STAG.Harpies, 1)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "news") then
		if harpies == 1 then
			npcHandler:say("You have the beaks? Twenty of them, skinned by your own hand?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif harpies >= 2 then
			npcHandler:say("The upper hall is open to you. Eldoran awaits - if you can get through.", npc, creature)
		else
			npcHandler:say("State your {business} first, outsider.", npc, creature)
		end
	elseif MsgContains(message, "yes") and topic == 2 then
		if player:getStorageValue(STAG.Beaks) >= 20 and player:getItemCount(52632) >= 20 then
			npcHandler:say({
				"By the antlers... you actually did it. The night skies will be a little safer for my men. ...",
				"As promised: the upper hall is open to you. You will find Eldoran the Ambitious there. Mind your manners - and mind the tapestries.",
			}, npc, creature)
			player:removeItem(52632, 20)
			player:setStorageValue(STAG.Harpies, 2)
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
		else
			npcHandler:say("Twenty beaks, skinned by your own hand with an obsidian knife. Buying them off some peddler will not do - I can tell the difference.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "HALT! Outsider, state your {business}!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Keep your head down at night.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Back to the walls, then.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

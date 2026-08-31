-- Between the Lines Quest (Summer Update 2025): a Morte, no capitulo III do Book World.
-- Da ao monge o "insight" da missao do Quill (loss -> acceptance -> advice). Falas da TibiaWiki.
local internalNpcName = "Death"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 300,
}

npcConfig.flags = {
	floorchange = false,
}

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Don't fear the Reaper." },
	{ text = "Two young people, lost in the desert ... but this is not the end." },
	{ text = "This is only a single chapter in a much longer story." },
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

local BTL = Storage.Quest.U15_10.BetweenTheLines

local function creatureSayCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = creature:getId()

	if MsgContains(message, "death") then
		npcHandler:say("Indeed. But do not fear me. I am not the enemy you expect. I am a companion, a {guide}, a transition.", npc, creature)
	elseif MsgContains(message, "guide") then
		npcHandler:say({
			"I am here to give you perspective. In your journey through Tibia, you have been confronted with darkness and {loss}. ...",
			"It is natural to fear death, the end of everything you know. But I am not the end. I am a {transition}.",
		}, npc, creature)
	elseif MsgContains(message, "transition") then
		npcHandler:say({
			"To something new. Life is a dance, and death is the turn that leads us in a new direction. Every ending is a new beginning, a blank slate, a chance for change. ...",
			"If you ask me the right questions, I can give you the insight you need to successfully complete your journey.",
		}, npc, creature)
	elseif MsgContains(message, "loss") then
		npcHandler:say("That is true, I take. But I also give something back: peace. Freedom from suffering and pain. And the memory of shared love will remain in your hearts forever. Can you find {acceptance}?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "acceptance") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say({
			"You can accept me by embracing life. By cherishing every moment, every encounter, every experience. By knowing that everything is fleeting, and that is precisely what makes it so precious. ...",
			"So hear my {advice}.",
		}, npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif MsgContains(message, "advice") and npcHandler:getTopic(playerId) == 2 then
		npcHandler:say({
			"Live! Love! Laugh! Cry! Feel! Experience everything life has to offer with all your heart. And when your time comes, go with dignity and without fear. For I will be there to welcome you. ...",
			"Now go on. Your journey is not over. And remember: death is not the end of the story. It is only a chapter. *He turns away, but the conversation leaves you with new thoughts and a deeper understanding*",
		}, npc, creature)
		npcHandler:setTopic(playerId, 0)
		-- o monge sai daqui com o insight que o Quill pediu
		if player:getVocation():getBaseId() == VOCATION.BASE_ID.MONK and player:getStorageValue(BTL.QuillMission) == 1 then
			player:setStorageValue(BTL.QuillMission, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have gained a deeper understanding of existing and ending.")
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, mortal! I am {Death} and I have waited here for you.")
npcHandler:setMessage(MESSAGE_FAREWELL, "We will meet again, mortal. Everyone does.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Everyone walks away from me. For a while.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

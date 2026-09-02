-- Between the Lines Quest (Summer Update 2025): o familiar de KNIGHT preso pelos crusaders,
-- na sala depois do Sir Leonard. Falar "saving" resgata (storage Rescued) — o familiar
-- so responde ao dono da propria vocacao. Falas da TibiaWiki. GERADO em lote.
local internalNpcName = "Skullfrost"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 991,
}

npcConfig.flags = {
	floorchange = false,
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

local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.KNIGHT then
		npcHandler:say("<the creature looks at you, then keeps searching the room for its own master>", npc, creature)
		return false
	end
	if player:getStorageValue(BTL.Rescued) >= 1 then
		npcHandler:setMessage(MESSAGE_GREET, "We did it, my friend! Let's get out of here.")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Your tenacity is admirable, my friend. This is what Banor sees in you: strength, courage, and determination. I was sure you would be able to save me. But this was really a terrible {experience}!")
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local player = Player(creature)
	if not player then
		return false
	end
	-- so o dono da vocacao conversa (o greet recusa, mas o canal NpcTo alcanca todos)
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.KNIGHT then
		return false
	end
	local playerId = creature:getId()

	if MsgContains(message, "experience") then
		npcHandler:say("Those lion knights ... knight lions? Well, those crusaders ... They just grabbed me and dragged me here. They said I would make a good servant. And they have a sinister {plan}.", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "plan") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say("Well, I heard Sir Leonard talking to someone. Unfortunately I couldn't see the other person. But Sir Leonard said they would change Tibia forever and usher in a new era of {darkness}.", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif MsgContains(message, "darkness") and npcHandler:getTopic(playerId) == 2 then
		npcHandler:say("I am sorry, I was not able to learn more about their plans. But I will help you as best I can to thwart them once we find out what they are up to. And thank you again for {saving} me!", npc, creature)
		npcHandler:setTopic(playerId, 3)
	elseif MsgContains(message, "saving") and npcHandler:getTopic(playerId) == 3 then
		npcHandler:say("I'm more than happy, my friend! Let's get out of here and rid this world of evil. Together. Today we have won a victory, but tomorrow another battle awaits us.", npc, creature)
		npcHandler:setTopic(playerId, 0)
		if player:getStorageValue(BTL.Rescued) < 1 then
			player:setStorageValue(BTL.Rescued, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have rescued your familiar. Report to Wyrdin in Edron.")
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_FAREWELL, "Let's get out of here, my friend!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Wait for me!")

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

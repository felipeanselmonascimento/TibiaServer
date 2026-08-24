local internalNpcName = "Captain Indigo"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Marinheiro de tricorne e casaco azul-escuro (gif do TibiaWiki); pirata com
-- cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 151,
	lookHead = 96,
	lookBody = 88,
	lookLegs = 88,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Passage to Thais! 5,000 gold - or a sail pass!", yell = false },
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

-- Wiki (infobox): passagem para Thais "After paying 5,000 or providing a Sail
-- Pass". Sem transcript oficial — falas minimas nossas. Como na Anna, a
-- partida troca a town (morte no continente nao pode devolver pra ilha).
local SAIL_PASS_ID = 53167
local PRECO = 5000
local THAIS_DOCA = Position(32310, 32210, 6) -- doca dos captains de Thais

local function viajar(npc, creature)
	local player = Player(creature)
	npcHandler:removeInteraction(npc, creature)
	npcHandler:say("Set the sails! Next stop: Thais!", npc, creature)
	player:setTown(Town(TOWNS_LIST.THAIS))
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(THAIS_DOCA)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "thais") or MsgContains(message, "passage") or MsgContains(message, "sail") or MsgContains(message, "trip") then
		if MsgContains(message, "sail pass") then
			npcHandler:say("A sail pass buys you a free trip to {Thais}. The creatures in and around Targuna sometimes carry one.", npc, creature)
			return true
		end
		npcHandler:say("I can take you to Thais for 5,000 gold - or for free, if you hand me a sail pass. Are you interested?", npc, creature)
		npcHandler:setTopic(player:getId(), 1)
		return true
	end

	if npcHandler:getTopic(player:getId()) == 1 then
		if MsgContains(message, "yes") then
			if player:isPzLocked() then
				npcHandler:say("First get rid of those blood stains! You are not going to ruin my ship!", npc, creature)
			elseif player:getItemCount(SAIL_PASS_ID) >= 1 then
				player:removeItem(SAIL_PASS_ID, 1)
				npcHandler:say("A sail pass! That'll do nicely.", npc, creature)
				viajar(npc, creature)
			elseif player:removeMoneyBank(PRECO) then
				viajar(npc, creature)
			else
				npcHandler:say("You don't have enough gold - nor a sail pass. The sea rewards the prepared, my friend.", npc, creature)
			end
		else
			npcHandler:say("The tide waits for no one. Come back when you're ready.", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

-- Keywords de apoio (sem transcript oficial; minimas)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Captain Indigo, at your service. Ask me for a {passage} to {Thais}." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I captain this ship. {Thais} and back, week in, week out. Interested in a {passage}?" })
keywordHandler:addKeyword({ "ship" }, StdModule.say, { npcHandler = npcHandler, text = "The finest vessel this side of the Thaian coast. Well, the only one, too." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "A fine little island. But sooner or later everyone wants a {passage} to the mainland." })

npcHandler:setMessage(MESSAGE_GREET, "Welcome aboard, |PLAYERNAME|! Looking for a {passage} to {Thais}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "May the winds be with you!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "May the winds be with you!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

local internalNpcName = "Captain Indigo"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Outfit do crystalserver (zimbadev/crystalserver, npc/captain_indigo.lua)
npcConfig.outfit = {
	lookType = 155,
	lookHead = 85,
	lookBody = 0,
	lookLegs = 76,
	lookFeet = 126,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Passage to Thais! Pay once - 5,000 gold or a sail pass - and sail free forever!", yell = false },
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
-- Pass". Changelog do Targuna Update (15.24.95dcf3): "permanent free passage
-- unlockable via a special Sail Pass loot item or a 5,000 gold payment" — o
-- pagamento e' UNICO: destrava Storage...Targuna.SailUnlocked e dai em diante
-- a ida com o Indigo e' gratis para sempre (o Captain Bluebear em Thais honra
-- o mesmo storage e traz de volta por 100 gp — decisao nossa; no global a
-- volta tambem e' gratis). Sem transcript oficial — falas minimas nossas.
-- Como na Anna, a partida troca a town (morte no continente nao pode devolver
-- pra ilha).
local SAIL_PASS_ID = 53167
local PRECO = 5000
local THAIS_DOCA = Position(32310, 32210, 6) -- doca dos captains de Thais

local function sailDestravada(player)
	return player:getStorageValue(Storage.Quest.U15_12.Targuna.SailUnlocked) == 1
end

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
			npcHandler:say("A sail pass pays your passage to {Thais} once and for all - hand me one and you'll always sail free with me. The creatures in and around Targuna sometimes carry one.", npc, creature)
			return true
		end
		if sailDestravada(player) then
			npcHandler:say("Your passage is already paid for, my friend. Shall we set sail to {Thais}?", npc, creature)
		else
			npcHandler:say("I can take you to Thais for a one-time payment of 5,000 gold - or a sail pass. Once paid, you'll always sail free with me - and Captain Bluebear in Thais brings you back for a mere 100 gold. Are you interested?", npc, creature)
		end
		npcHandler:setTopic(player:getId(), 1)
		return true
	end

	if npcHandler:getTopic(player:getId()) == 1 then
		if MsgContains(message, "yes") then
			if player:isPzLocked() then
				npcHandler:say("First get rid of those blood stains! You are not going to ruin my ship!", npc, creature)
			elseif sailDestravada(player) then
				viajar(npc, creature)
			elseif player:getItemCount(SAIL_PASS_ID) >= 1 then
				player:removeItem(SAIL_PASS_ID, 1)
				player:setStorageValue(Storage.Quest.U15_12.Targuna.SailUnlocked, 1)
				npcHandler:say("A sail pass! That'll do nicely - from now on you always sail free with me. Captain Bluebear in Thais brings you back for a mere 100 gold.", npc, creature)
				viajar(npc, creature)
			elseif player:removeMoneyBank(PRECO) then
				player:setStorageValue(Storage.Quest.U15_12.Targuna.SailUnlocked, 1)
				npcHandler:say("Pleasure doing business - from now on you always sail free with me. Captain Bluebear in Thais brings you back for a mere 100 gold.", npc, creature)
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

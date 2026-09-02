-- The Order of the Stag Quest (15.20). Demeron comanda o acampamento da expedicao
-- na costa sul da Isle of Ada: a cadeia mission/tell/yes/yes/yes com o writ em maos
-- libera as minas; "spares" e a missao opcional das pecas do barco (Emmanuelle's
-- Boat Repair) que rende a bussola da Antoinette.
local internalNpcName = "Second In Command Demeron"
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
	lookHead = 78,
	lookBody = 76,
	lookLegs = 94,
	lookFeet = 116,
	lookAddons = 2,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Second in Command Demeron, of the Bounacean expedition." })
keywordHandler:addKeyword({ "emmanuelle" }, StdModule.say, { npcHandler = npcHandler, text = "Our flagship. Or what is left of her. Without {spares} she will never sail again." })
keywordHandler:addKeyword({ "banner" }, StdModule.say, { npcHandler = npcHandler, text = "The captain pushed ahead with the vanguard. If you want to reach her, you will have to fight your way through the mines and further into the isle." })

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

	if MsgContains(message, "mission") then
		if player:getStorageValue(STAG.Mines) >= 1 then
			npcHandler:say("The mines to the north west are open to you. Fight your way through and further into the isle.", npc, creature)
		else
			npcHandler:say("If you can't {tell} me why you're here, stop distracting me and at least try helping some of my men knocking this measly camp into shape!", npc, creature)
		end
	elseif MsgContains(message, "tell") then
		npcHandler:say("How did you even manage to get here with that sorry excuse of a sailing boat? So you say Kesar himself sent you, giving you details he did not disclose, even to us? And do you have any proof for that outrageous claim?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") and topic == 1 then
		if player:getStorageValue(STAG.Writ) < 2 then
			npcHandler:say("Royal Bounacean advisor? Why should Kesar constitute someone like you, this is saying nothing without proof. Come back when you carry more than words.", npc, creature)
			npcHandler:setTopic(playerId, 0)
			return true
		end
		npcHandler:say("Royal Bounacean advisor? Why should Kesar constitute someone like you, this is saying nothing without proof. Has he really told you what this is all about?", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif MsgContains(message, "yes") and topic == 2 then
		npcHandler:say("A bastard?! Lower your voice, stranger, that's no trifling matter. At all... you say you have solid evidence of this?", npc, creature)
		npcHandler:setTopic(playerId, 3)
	elseif MsgContains(message, "yes") and topic == 3 then
		npcHandler:say({
			"A certificate of... oh my. That should have stirred something up in the ivory tower, heh. ...",
			"Alright... well, excuse my temper, it's all hands on deck for us since we barely set foot on this accursed rock. Let's take a break and start this conversation properly. ...",
			"We need to find the heir of this Eldoran then. His knights must be on this island somewhere, but we did not encounter any of them so far. If the threat you mentioned is real, they may be in grave danger, as are we. ...",
			"Fight your way through the mines and further into the isle. We need to get to the bottom of this and we also need to find a way to survive: there is no escaping for us in our current state.",
		}, npc, creature)
		if player:getStorageValue(STAG.Mines) < 1 then
			player:setStorageValue(STAG.Mines, 1)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "spares") or MsgContains(message, "spare") then
		local repair = player:getStorageValue(STAG.BoatRepair)
		if repair < 1 then
			npcHandler:say({
				"The Emmanuelle will not sail without spare parts, and this cursed rock offers none. If you happen to salvage any on your way through the isle, bring them to me: ...",
				"30 salvaged iron parts, 20 salvaged bronze parts and 10 salvaged silver parts. Do that and I will part with something dear to me.",
			}, npc, creature)
			player:setStorageValue(STAG.BoatRepair, 1)
		elseif repair == 1 then
			if player:getItemCount(52635) >= 30 and player:getItemCount(52758) >= 20 and player:getItemCount(52743) >= 10 then
				npcHandler:say("You actually found them all! With these we might just get her seaworthy again. Take this - the mariner's compass from the Antoinette. May it always point you home.", npc, creature)
				player:removeItem(52635, 30)
				player:removeItem(52758, 20)
				player:removeItem(52743, 10)
				player:addItem(52759, 1)
				player:setStorageValue(STAG.BoatRepair, 2)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			else
				npcHandler:say("I still need 30 salvaged iron parts, 20 salvaged bronze parts and 10 salvaged silver parts. The Raubritter hoard that kind of scrap.", npc, creature)
			end
		else
			npcHandler:say("The repairs are coming along. My thanks again, advisor.", npc, creature)
		end
	elseif MsgContains(message, "business") then
		npcHandler:say("Either you're just a confused bystander or you're on a {mission} to get on my nerves. What will it be?", npc, creature)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "If you don't carry any {spares}, state your {business} quickly or move along.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Move along.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "...")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

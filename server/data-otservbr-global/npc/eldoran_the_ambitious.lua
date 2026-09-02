-- The Order of the Stag Quest (15.20). Eldoran the Ambitious, senhor da Stag
-- Bastion, no salao superior (atras da porta escondida pela tapecaria): word/yes/yes
-- pede a queima dos 3 corpos do patio; mission depois disso abre a cacada ao Court
-- Warlock (porao dos frazzlemaw + torre oeste); news com o warlock morto entrega a
-- espada quebrada de Eldoran Etzel + achievement Bastard.
local internalNpcName = "Eldoran the Ambitious"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1210,
	lookHead = 0,
	lookBody = 114,
	lookLegs = 114,
	lookFeet = 114,
	lookAddons = 1,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Eldoran. The Ambitious, they call me - as if ambition were a flaw." })
keywordHandler:addKeyword({ "stag" }, StdModule.say, { npcHandler = npcHandler, text = "The Order of the Stag has watched over this isle for generations. What remains of it, I command." })
keywordHandler:addKeyword({ "warlock" }, StdModule.say, { npcHandler = npcHandler, text = "My former court warlock. His treachery cost me my knights, my castle - and very nearly my life." })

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
	local cleanup = player:getStorageValue(STAG.Cleanup)
	local warlock = player:getStorageValue(STAG.Warlock)

	if MsgContains(message, "word") then
		if cleanup < 1 then
			npcHandler:say({
				"Word from Bounac, after all this time... So Kesar's blood remembers its debts. Very well, outsider, I will hear you - but first, my castle. ...",
				"The warlock's puppets left their mark even here. Three of my knights lie unburied in the yard, next to the burning piles. I cannot stand the sight. Will you see to them?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("We have spoken. Ask for my {mission}, or bring me {news}.", npc, creature)
		end
	elseif MsgContains(message, "yes") and topic == 1 then
		npcHandler:say("Use each of the corpses by the burning piles and commit them to the flames. Then return to me with {news}.", npc, creature)
		player:setStorageValue(STAG.Cleanup, 1)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "news") then
		if cleanup == 1 then
			if player:getStorageValue(STAG.CorpseMask) == 7 then
				npcHandler:say("My knights rest at last. You have my gratitude, outsider. Ask for my {mission} when you are ready for the true task.", npc, creature)
				player:setStorageValue(STAG.Cleanup, 2)
			else
				npcHandler:say("The dead still lie in the yard. Use each corpse by the burning piles.", npc, creature)
			end
		elseif warlock == 2 then
			npcHandler:say({
				"The warlock is dead? Then it is over. The Order of the Stag is free - what remains of it. ...",
				"Take this: the broken sword of Eldoran Etzel, my ancestor. A bastard's blade, they said. Let it remind Bounac of what was buried here. Return to Kesar - he will want to hear all of it.",
			}, npc, creature)
			player:addItem(52824, 1)
			player:setStorageValue(STAG.Warlock, 3)
			player:addAchievement("Bastard")
			player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_BLUE)
		elseif warlock >= 3 then
			npcHandler:say("There is nothing more to tell. Bounac awaits your report.", npc, creature)
		else
			npcHandler:say("No news worth hearing yet.", npc, creature)
		end
	elseif MsgContains(message, "mission") then
		if cleanup == 2 and warlock < 1 then
			npcHandler:say({
				"Then hear the truth. My court warlock turned on me. He holds the west tower beyond the Blood Gorge and puppets my own knights against me. ...",
				"Go down to the basement - my tamed frazzlemaws guard the way, they will let you pass now. Cross the Blood Gorge, climb the west tower and speak to Captain Banner. She will show you the way to him. ...",
				"Kill the Court Warlock. End this.",
			}, npc, creature)
			player:setStorageValue(STAG.Warlock, 1)
		elseif warlock == 1 then
			npcHandler:say("The basement doors are open to you. Cross the Blood Gorge, find Captain Banner in the west tower - and kill the Court Warlock.", npc, creature)
		elseif warlock >= 2 then
			npcHandler:say("You have done what I asked. Bring me {news}.", npc, creature)
		else
			npcHandler:say("First things first. My knights in the yard deserve their rest - bring me {news} of that.", npc, creature)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "An outsider, in my own hall? You must carry quite the {word} to have made it past Hartford.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Mind the tapestries on your way out.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Hmpf. Manners.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

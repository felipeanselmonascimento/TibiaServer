-- The Order of the Stag Quest (15.20). Lieutenant Harlan, no primeiro acampamento
-- dentro das minas: hi/yes/yes/no abre o caminho a nordeste; missao opcional
-- Supplies for the Steadfast (20 tender venison -> 10.000 xp).
local internalNpcName = "Lieutenant Harlan"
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
	lookHead = 39,
	lookBody = 22,
	lookLegs = 57,
	lookFeet = 95,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Lieutenant Harlan. We hold this camp for the expedition - barely." })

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
	local harlan = player:getStorageValue(STAG.Harlan)

	-- o NpcHandler zera o topico ao terminar o greet, entao o 1o "yes" do fluxo
	-- oficial (hi/yes/yes/no) vale com topico 0 tambem
	if MsgContains(message, "yes") and topic <= 1 and harlan < 1 then
		npcHandler:say("Demeron sent you through, then? Good. The Raubritter hold everything past this point. You mean to press on regardless?", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif MsgContains(message, "yes") and topic == 2 then
		npcHandler:say("Brave or mad, same thing out here. I will open the path to the north east for you. Say, you would not happen to have any food to spare for my men?", npc, creature)
		npcHandler:setTopic(playerId, 3)
		if harlan < 1 then
			player:setStorageValue(STAG.Harlan, 1)
		end
	elseif (MsgContains(message, "no") or MsgContains(message, "yes")) and topic == 3 then
		npcHandler:say("Either way - if you come across tender venison out there, twenty pieces would keep this camp {supplied} for a week. We would not forget it.", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "supplied") or MsgContains(message, "supplies") or MsgContains(message, "venison") then
		if harlan == 1 then
			if player:getItemCount(52636) >= 20 then
				npcHandler:say("Twenty pieces of tender venison! The men will eat well tonight. You have the gratitude of the steadfast, advisor.", npc, creature)
				player:removeItem(52636, 20)
				player:addExperience(10000, true)
				player:setStorageValue(STAG.Harlan, 2)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
			else
				npcHandler:say("Twenty pieces of tender venison would keep this camp supplied for a week. The deer and stags of the isle carry it.", npc, creature)
			end
		elseif harlan >= 2 then
			npcHandler:say("The camp is well supplied, thanks to you.", npc, creature)
		else
			npcHandler:say("First tell me what you are doing this deep in the mines, outsider.", npc, creature)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "Halt! This camp is under the protection of the Bounacean expedition. You are the one who came through the mines, yes?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Watch the tunnels.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Watch the tunnels...")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

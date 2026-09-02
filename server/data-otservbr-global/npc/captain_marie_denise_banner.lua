-- The Order of the Stag Quest (15.20). Captain Marie-Denise Banner, lider da
-- expedicao de Bounac, na torre oeste alem do Blood Gorge: "wall" (com a missao do
-- Court Warlock ativa) libera o teleporte da sala ensanguentada para a sala da
-- alavanca da luta.
local internalNpcName = "Captain Marie-Denise Banner"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 140,
	lookHead = 78,
	lookBody = 40,
	lookLegs = 39,
	lookFeet = 95,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Captain Marie-Denise Banner. Kesar sent you, I take it - few others would make it up this tower." })
keywordHandler:addKeyword({ "kesar" }, StdModule.say, { npcHandler = npcHandler, text = "So he finally sent word. Good. We were beginning to feel forgotten on this rock." })
keywordHandler:addKeyword({ "expedition" }, StdModule.say, { npcHandler = npcHandler, text = "What is left of it holds this tower. The warlock's puppets keep testing our lines every night." })

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local function stagCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local player = Player(creature)
	if not player then
		return false
	end
	if MsgContains(message, "wall") then
		if player:getStorageValue(STAG.Warlock) >= 1 then
			if player:getStorageValue(STAG.WallAccess) < 1 then
				player:setStorageValue(STAG.WallAccess, 1)
			end
			npcHandler:say("So Eldoran wants him dead at last. The warlock hides beyond the old wall - the teleporter in the bloodied chamber will take you to his door. It is open to you now. Good hunting, advisor.", npc, creature)
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		else
			npcHandler:say("That wall hides a path I would rather not open without Eldoran's word. Speak to him first.", npc, creature)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "At ease. You are the one Kesar sent, no? If you came for the warlock, ask me about the {wall}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Stay sharp out there.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Back to the watch.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

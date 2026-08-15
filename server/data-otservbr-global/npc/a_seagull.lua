local internalNpcName = "A Seagull"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 3000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 223, -- o mesmo da seagull do bestiario
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 20000,
	chance = 40,
	{ text = "Kraaa!", yell = false },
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

-- No oficial a gaivota manda personagem recem-criado para Rookgaard (a ilha
-- antiga). Aqui o mesmo: so ate level 8, uma vez so, e sem volta.
local NIVEL_MAXIMO = 8
local DESTINO = Position(32097, 32219, 7) -- templo de Rookgaard no nosso .otbm

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local playerId = player:getId()

	if npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			if player:getLevel() > NIVEL_MAXIMO then
				npcHandler:say("Kraaa! You have seen too much already. The old island is not for you.", npc, creature)
			elseif player:getStorageValue(Storage.Quest.U15_12.Newhaven.SeagullPassage) == 1 then
				npcHandler:say("Kraaa! Once is once.", npc, creature)
			else
				npcHandler:say("Kraaa! Then close your eyes.", npc, creature)
				player:setStorageValue(Storage.Quest.U15_12.Newhaven.SeagullPassage, 1)
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:teleportTo(DESTINO)
				DESTINO:sendMagicEffect(CONST_ME_TELEPORT)
			end
		else
			npcHandler:say("Kraaa! Then stay.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	if MsgContains(message, "rookgaard") or MsgContains(message, "passage") then
		npcHandler:say("Kraaa! There is an older island, further away, where the first adventurers learned to hold a sword. Shall I take you to Rookgaard?", npc, creature)
		npcHandler:setTopic(playerId, 1)
		return true
	end

	return false
end

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! I see what the wind sees. Ask me about {Rookgaard}." })
keywordHandler:addKeyword({ "bird" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! A bird, yes. And older than this village." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! New wood, new names. The sea does not care." })
keywordHandler:addKeyword({ "future" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! I see a ship, and a shore you cannot return from." })

npcHandler:setMessage(MESSAGE_GREET, "Kraaa! You can hear me, |PLAYERNAME|? Then you are not like the others. Ask me about {Rookgaard}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Kraaa!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Kraaa!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

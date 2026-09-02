-- The Lightbearer (evento de novembro, 8.54). Lucius em DOIS lugares (um arquivo,
-- o z decide o comportamento, receita da Anaztassja): no Magician Quarter de
-- Yalahar (z7) ele leva ao Temple of Light durante o evento ("hi"/"yes"); no
-- templo (z6) entrega a Magical Torch ("mission"/"yes") e faz a viagem de volta
-- ("back"/"yes"). Fora do evento so conversa.
local internalNpcName = "Lucius"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 133,
	lookHead = 114,
	lookBody = 94,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I am Lucius, keeper of the Temple of Light." })
keywordHandler:addKeyword({ "temple" }, StdModule.say, { npcHandler = npcHandler, text = "The Temple of Light stands on a small island north-west of Rookgaard. It is the last bastion against the darkness behind the veil." })
keywordHandler:addKeyword({ "basin", "basins" }, StdModule.say, { npcHandler = npcHandler, text = "Ten sacred basins are spread across the whole world. Keep them ALL burning with your magical torch - if even one goes out, all hope is lost." })
keywordHandler:addKeyword({ "darkness" }, StdModule.say, { npcHandler = npcHandler, text = "In this special time of the year the veil between the worlds is thin. The darkness is striving to break through." })

local TEMPLE_ARRIVAL = Position(31984, 32044, 7)
local YALAHAR_RETURN = Position(32891, 31089, 7)

local function lucisCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = creature:getId()
	local topic = npcHandler:getTopic(playerId)
	local atTemple = npc:getPosition().z ~= 7
	local active = Lightbearer and Lightbearer.isActive()

	if not atTemple then
		-- Yalahar: leva ao templo. O NpcHandler zera o topico depois do greet
		-- (armadilha do Harlan), entao o "yes" da pergunta do greet vale com topico 0.
		if MsgContains(message, "yes") and topic <= 1 then
			if not active then
				npcHandler:say("The veil is at rest for now. Return when the darkness stirs again - in that special time of the year.", npc, creature)
			else
				npcHandler:say("May the light guide you!", npc, creature)
				player:teleportTo(TEMPLE_ARRIVAL)
				TEMPLE_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
			end
			npcHandler:setTopic(playerId, 0)
		elseif MsgContains(message, "no") then
			npcHandler:say("The light needs every helping hand...", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	else
		-- Templo: entrega a tocha e faz a volta
		if MsgContains(message, "mission") then
			if not active then
				npcHandler:say("The basins rest cold for now. But the darkness always returns...", npc, creature)
			elseif player:getItemCount(9042) > 0 then
				npcHandler:say("You already carry a magical torch. Keep the basins burning!", npc, creature)
			else
				npcHandler:say("The ten sacred basins across the world must be kept burning for four days straight. Will you carry the light, Lightbearer?", npc, creature)
				npcHandler:setTopic(playerId, 2)
			end
		elseif MsgContains(message, "yes") and topic == 2 then
			npcHandler:say("Take this magical torch. Use it on the sacred basins to rekindle their flame - and beware, the darkness will fight back!", npc, creature)
			player:addItem(9042, 1)
			player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
			npcHandler:setTopic(playerId, 0)
		elseif MsgContains(message, "back") then
			npcHandler:say("Shall I send you back to Yalahar?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif MsgContains(message, "yes") and topic == 3 then
			npcHandler:say("May the light guide you!", npc, creature)
			player:teleportTo(YALAHAR_RETURN)
			YALAHAR_RETURN:sendMagicEffect(CONST_ME_TELEPORT)
			npcHandler:setTopic(playerId, 0)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, lucisCallback)

local function greetCallback(npc, creature)
	local playerId = creature:getId()
	if npc:getPosition().z == 7 then
		npcHandler:setMessage(MESSAGE_GREET, "Greetings, child of the light! The veil between the worlds grows thin... Do you wish to travel to the {Temple of Light}?")
		-- o NpcHandler zera o topico depois do greet: o "yes" da viagem vale com topico 0
	else
		npcHandler:setMessage(MESSAGE_GREET, "Welcome to the Temple of Light! Ask me for a {mission} if you wish to carry the light, or say {back} to return to Yalahar.")
	end
	return true
end
npcHandler:setCallback(CALLBACK_GREET, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "May the light guide you.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "The light needs every helping hand...")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

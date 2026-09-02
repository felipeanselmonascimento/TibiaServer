-- The Order of the Stag Quest (Winter Update 2025, 15.20). Kesar the Younger no
-- salao do trono de Bounac: conta o segredo dos Etzel, manda buscar o writ sob a
-- catedral e libera o barco para a Isle of Ada. No fim da quest concede o
-- achievement King's Council + addon 2 do Royal Bounacean Advisor.
local internalNpcName = "Kesar the Younger"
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
	lookHead = 57,
	lookBody = 94,
	lookLegs = 96,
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I am Kesar the Younger, of the Etzel line." })
keywordHandler:addKeyword({ "bounac" }, StdModule.say, { npcHandler = npcHandler, text = "Bounac endures, as it always has. The siege took its toll, but our walls and our people held." })
keywordHandler:addKeyword({ "siege" }, StdModule.say, { npcHandler = npcHandler, text = "The siege is finally under control, thanks to brave souls like you." })
keywordHandler:addKeyword({ "banner" }, StdModule.say, { npcHandler = npcHandler, text = "Strong, resilient and completely trustworthy. Currently out on an expedition, it's been a while, actually..." })
keywordHandler:addKeyword({ "emmanuelle" }, StdModule.say, { npcHandler = npcHandler, text = "The Emmanuelle is our flagship. My best knights embarked on her for the Isle of Ada." })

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
	local writ = player:getStorageValue(STAG.Writ)

	if MsgContains(message, "problem") and writ < 1 then
		npcHandler:say({
			"I have sent a party of my best men on a mission to a certain island to... investigate a royal matter. However, they have yet to send news from their quest. ...",
			"Hero of Bounac and royal advisor of the court, I am in need of your {help} once again.",
		}, npc, creature)
	elseif MsgContains(message, "help") then
		if writ < 1 then
			npcHandler:say({
				"My knights embarked on the Emmanuelle, our flagship. They were to set sail for the Isle of Ada to retrieve word from an old order of... knights, residing there. ...",
				"There is, however, another twist to this tale, I fear I cannot keep from you. A long kept Bounacean secret is about to be lifted, all in due time. ...",
				"There is a room below the cathedral that was once the stage for quite the spectacle. By decree a guard was to be garrisoned there at all times, day as well as night, an armed magic wielder. ...",
				"The room was locked from the inside and there was no other direct access. All of this to protect a single chest. The chest houses a writ that was quite important for Kesar Etzel, my ancestor. And it still is to the Etzels, in this case: me. ...",
				"I will not tell you what is written there but I want you to retrieve it and bring it to me. You will have to find a way from the sacred halls directly above it - your frozen starlight should reveal the way down.",
			}, npc, creature)
			player:setStorageValue(STAG.Questline, 1)
			player:setStorageValue(STAG.Writ, 1)
		elseif writ == 1 then
			npcHandler:say("The writ rests in a frozen chest, in the sealed room below the cathedral. Use your frozen starlight in the sacred halls above it to find the way down.", npc, creature)
		elseif writ == 2 then
			npcHandler:say({
				"Now that you know our family secret, I want you to take the writ with you and show it to Captain Banner, leader of this expedition. ...",
				"The Isle of Ada is uncharted and difficult to reach. Since the port of Bounac is still in quite the turmoil, find a boat to the south near the old fisherman's hut. Say no word to anyone besides the captain and make utmost haste. Are you prepared?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif writ >= 3 and player:getStorageValue(STAG.Warlock) >= 3 and player:getStorageValue(STAG.KingsCouncil) < 1 then
			npcHandler:say({
				"So the pretender is dealt with and the Order of the Stag stands with Bounac once more. You have done more for the Etzels than any writ could ever record. ...",
				"From this day on, you shall have a permanent place at the royal court. Rise, advisor to the king!",
			}, npc, creature)
			player:setStorageValue(STAG.KingsCouncil, 1)
			player:addAchievement("King's Council")
			player:addOutfitAddon(1436, 2)
			player:addOutfitAddon(1437, 2)
			player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
		else
			npcHandler:say("Find Captain Banner on the Isle of Ada, state the purpose of your mission, which is to support them as well as the Stags and bring word of the expedition.", npc, creature)
		end
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say("Then make it so. Find Captain Banner on the Isle of Ada, state the purpose of your mission, which is to support them as well as the Stags and bring word of the expedition.", npc, creature)
		player:setStorageValue(STAG.Writ, 3)
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, stagCallback)

npcHandler:setMessage(MESSAGE_GREET, "Hail, what can I do for the hero of Bounac? The {siege} is finally under control, thanks to you. Meanwhile, another {problem} has left me in dismay.")
npcHandler:setMessage(MESSAGE_FAREWELL, "May the Stag watch over you.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Hm, duty calls, I suppose.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

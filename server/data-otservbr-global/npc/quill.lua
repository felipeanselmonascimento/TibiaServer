-- Between the Lines Quest (Summer Update 2025): o guia do Book World (capitulo I) e o
-- encarregado da missao por vocacao. Falas da TibiaWiki.
local internalNpcName = "Quill"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 1848,
}

npcConfig.flags = {
	floorchange = false,
}

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "The pen is mightier than the sword." },
	{ text = "The world of the written word follows its own laws." },
	{ text = "Joran and Yvette ... their tale never gets old." },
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
local INK_COATED_SWORD, SACRED_WRITINGS, PHOENIX_QUILL, JAR_RED, JAR_BLUE = 51440, 51441, 51439, 51078, 51079

-- o que cada vocacao precisa ter em maos para o Quill dar a missao
local function hasPreparation(player)
	local base = player:getVocation():getBaseId()
	if base == VOCATION.BASE_ID.KNIGHT then
		return player:getItemCount(INK_COATED_SWORD) > 0
	elseif base == VOCATION.BASE_ID.PALADIN then
		return player:getItemCount(SACRED_WRITINGS) > 0
	elseif base == VOCATION.BASE_ID.SORCERER then
		return player:getItemCount(PHOENIX_QUILL) > 0
	elseif base == VOCATION.BASE_ID.DRUID then
		return player:getItemCount(JAR_RED) > 0 and player:getItemCount(JAR_BLUE) > 0
	end
	return player:getStorageValue(BTL.Preparation) >= 2 -- monk: meditou em Blue Valley
end

local missionText = {
	[VOCATION.BASE_ID.KNIGHT] = {
		"I see you have an ink-coated sword with you. Very good, that's a good start. ...",
		"If you defeat some of the creatures in this book, you should be able to break the magical wax seal that Sir Leonard has surely used to lock your friend's prison cell. ...",
		"However, they should be worthy opponents. Lion hydras! Yes, that sounds like a strong enough foe. Kill some of them and you will surely be able to free your friend.",
	},
	[VOCATION.BASE_ID.PALADIN] = {
		"I see you have the sacred writings of Getema with you. Very good, that's a good start. ...",
		"Now, if you learn a special archery technique, you should be able to hit the magical symbols that Sir Leonard has surely used to seal your friend's prison. ...",
		"The amazons are known as excellent archers. There is a passage in the book where Joran and Yvette encounter them. There you should be able to do some target practice. ...",
		"However, this will only be possible with a bow and arrows, which you create through writing them into existence here in the book.",
	},
	[VOCATION.BASE_ID.SORCERER] = {
		"I see you have a phoenix feather quill. Very good, that's a good start. ...",
		"Now, if you learn a special spell that can open magically locked doors, you should be able to open the door to your friend's prison, which Sir Leonard has certainly sealed with magic. ...",
		"There is a chapter in the book where Joran and Yvette discover the hidden library of the sorcerer Ferumbras. You will surely find such a spell there. ...",
		"However, it may be obscured by certain protective mechanisms. Sorcerers, you know ... Oh, I'm sorry, I didn't mean to generalise.",
	},
	[VOCATION.BASE_ID.DRUID] = {
		"I see you have red and blue pigment with you. Very good, that's a good start. ...",
		"If you now have a brush made from deer fur, you should be able to open the door to your friend's prison, which Sir Leonard has certainly sealed with magic. ...",
		"Just as you can write something with ink, you can also paint something with the colours and the proper brush. There is a chapter in the book where Joran and Yvette encounter a white deer. ...",
		"There you will surely find the fur you need to make the brush.",
	},
}
local monkMissionText = {
	"The door to your friend's prison cell has undoubtedly been magically sealed by Sir Leonard. ...",
	"There is probably no way to open it without a specific magic word - and he will certainly not reveal it to you. ...",
	"But your wisdom will surely help you here. It is a matter of existing and ending. ...",
	"If you gain more insight into these questions, you may be able to ignore the existence of the prison door with pure willpower. ...",
	"There is a passage in the book where Yvette and Joran encounter Death. Maybe there you can find the wisdom you need.",
}

local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end
	if player:getStorageValue(BTL.QuillMission) >= 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome to the world of the written word! I am delighted that you have found your way here. The stories of Tibia need avid readers more than ever. How is your {mission} going?")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Welcome to the world of the written word! I am delighted that you have found your way here. The stories of Tibia need avid readers more than ever. Or do you {search} for something specific here?")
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

	if MsgContains(message, "search") or MsgContains(message, "familiar") then
		npcHandler:say({
			"I observed how some of those wild crusaders - half knight and half lion - kidnapped a creature I have never seen before. Maybe that was your familiar? ...",
			"I suspect their {leader} is holding your friend captive in the last chapter, at the heart of the story. You must advance that far to free your familiar.",
		}, npc, creature)
	elseif MsgContains(message, "leader") or MsgContains(message, "leonard") then
		npcHandler:say({
			"His name is Sir Leonard. A dangerous fellow who has left his mark on many a story. Not only is he responsible for kidnapping your friend, he has also committed other misdeeds in this realm. ...",
			"Be warned, he is a cunning and powerful enemy. But I have some {advice} that might help you.",
		}, npc, creature)
	elseif MsgContains(message, "advice") then
		npcHandler:say({
			"You are strangers here, but don't worry. There are ways you can interact with this world and use it to your advantage. Look around! ...",
			"You will notice that dip pens are growing out of the ground here and there, like plants. Just pick them and you can {use} them to write down your thoughts - or needs.",
		}, npc, creature)
	elseif MsgContains(message, "use") or MsgContains(message, "pen") then
		npcHandler:say("Dip them in ink! You will find pools or fountains of ink here and there, or large ink blots on the ground. Dip your pens in them and you will be able to {write} on the parchment floor.", npc, creature)
	elseif MsgContains(message, "write") then
		npcHandler:say({
			"See those blank spaces on the parchment floor? Go there and write down what you need. Let's say you need a torch ... just describe how you are finding one and one will appear. ...",
			"You can influence the world of the book by writing things into it. But I guess you will only be able to create things that help you on your {journey} to free your friend.",
		}, npc, creature)
	elseif MsgContains(message, "journey") then
		npcHandler:say({
			"In some places you will spot symbols on the parchment floor. They look like stylized fire flowers. These spots are highly flammable. ...",
			"If you have a torch, you can light these symbols and burn the parchment. This will allow you to go further down, to the next {chapter}.",
		}, npc, creature)
	elseif MsgContains(message, "chapter") then
		npcHandler:say({
			"During your journey, you will discover and experience the story of Joran and Yvette which is written down in this book. ...",
			"To free your familiar and defeat Sir Leonard, you will probably have to relive or reenact parts of this story. You must complete a specific task to be prepared for this {mission}.",
		}, npc, creature)
	elseif MsgContains(message, "mission") then
		local stage = player:getStorageValue(BTL.QuillMission)
		local base = player:getVocation():getBaseId()
		if stage >= 2 then
			npcHandler:say("You are now well prepared to free your familiar. Defeat Sir Leonard and show him that villainy will not prevail.", npc, creature)
		elseif stage == 1 then
			if base == VOCATION.BASE_ID.KNIGHT and player:getStorageValue(BTL.LionHydraKills) >= 30 then
				npcHandler:say("I see, you have killed enough lion hydras. Now you are prepared to face Sir Leonard and free your familiar. You may also enter Emperor Kruzak's treasury now.", npc, creature)
				player:setStorageValue(BTL.QuillMission, 2)
			else
				npcHandler:say("Your task is not done yet. Remember: the story itself will show you the way.", npc, creature)
			end
		elseif not hasPreparation(player) then
			npcHandler:say("You are not prepared for this world yet. Wyrdin in Edron knows what your kind needs to bring along.", npc, creature)
		else
			npcHandler:say(missionText[base] or monkMissionText, npc, creature)
			player:setStorageValue(BTL.QuillMission, 1)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_FAREWELL, "May your story have a happy ending, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "So many pages, so little time ...")

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

local internalNpcName = "Wyrdin"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 130,
	lookHead = 76,
	lookBody = 77,
	lookLegs = 79,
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
	{
		text = "<mumbles> So where was I again?",
	},
	{
		text = "<mumbles> Typical - you can never find a hero when you need one!",
	},
	{
		text = "<mumbles> Could the bonelord language be the invention of some madman?",
	},
	{
		text = "<mumbles> The curse algorithm of triplex shadowing has to be two times higher than an overcharged nanoquorx on the peripheral...",
	},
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

local TheNewFrontier = Storage.Quest.U8_54.TheNewFrontier
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "mission") then
		if player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.TheWayToYalahar) < 1 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.QuestLine) >= 5 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) >= 5 then
			npcHandler:say({
				"There is indeed something that needs our attention. In the far north, a new city named Yalahar was discovered. It seems to be incredibly huge. ...",
				"According to travelers, it's a city of glory and wonders. We need to learn as much as we can about this city and its inhabitants. ...",
				"Gladly the explorer's society already sent a representative there. Still, we need someone to bring us the information he was able to gather until now. ...",
				"Please look for the explorer's society's captain Maximilian in Liberty Bay. Ask him for a passage to Yalahar. There visit Timothy of the explorer's society and get his research notes. ...",
				"It might be a good idea to explore the city a bit on your own before you deliver the notes here, but please make sure you don't lose them.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.TheWayToYalahar, 1)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "research") or MsgContains(message, "notes") then
		if player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.TheWayToYalahar) == 2 then
			npcHandler:say("Do you have the papers I asked you for with you?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			if player:removeItem(9171, 1) then
				player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.TheWayToYalahar, 3)
				npcHandler:say("Oh marvellous, please excuse me. I need to read this text immediately. Here, take this small reward of 500 gold pieces for your efforts.", npc, creature)
				player:addMoney(500)
				npcHandler:setTopic(playerId, 0)
			end
		elseif npcHandler:getTopic(playerId) == 3 then
			if player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 2 and player:removeItem(10025, 1) then
				npcHandler:say({
					"By Uman! That's one of the rare almanacs of Origus! I had no idea that you are a scholar yourself! And a generous one on top of it! ...",
					"This book must be worth some thousand crystal coins on the free market. Look at the signature here, it's Origus' very own! ...",
					"Of course we should talk again about your request. What do you say makes Farmine important?",
				}, npc, creature)
				player:setStorageValue(TheNewFrontier.Mission05.Wyrdin, 1)
				npcHandler:setTopic(playerId, 2)
			end
		end
		-- The New Frontier
	elseif MsgContains(message, "farmine") then
		if player:getStorageValue(TheNewFrontier.Questline) == 14 then
			if player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 1 then
				npcHandler:say("I've heard some odd rumours about this new dwarven outpost. But tell me, what has the Edron academy to do with Farmine?", npc, creature)
				npcHandler:setTopic(playerId, 2)
			else
				npcHandler:say("I'm not sure if I'm in the mood to talk about that matter again. Or do you have anything that might change my mind?", npc, creature)
				npcHandler:setTopic(playerId, 3)
			end
		end
	elseif MsgContains(message, "plea") and player:getStorageValue(TheNewFrontier.Mission05.WyrdinKeyword) == 1 and player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 1 then
		if npcHandler:getTopic(playerId) == 2 then
			local chance = math.random(1, 3)
			if chance == 1 then
				npcHandler:say("Hm, you are right, we are at the forefront of knowledge and innovation. Our dwarven friends could learn much from one of our representatives.", npc, creature)
			elseif chance == 2 then
				npcHandler:say("<sighs> Okay, sending some trader there won't hurt. I hope it will be worth the effort, though.", npc, creature)
			else
				npcHandler:say({ "Well, it can't be wrong to be there when new discoveries are made. Also, all those soldiers of fortune that might travel there could turn out to be a good source of income for a magic shop. ...", "I think we'll send a representative. At least, for some time." }, npc, creature)
			end
			player:setStorageValue(TheNewFrontier.Mission05.Wyrdin, 3)
		end
	elseif MsgContains(message, "bluff") and player:getStorageValue(TheNewFrontier.Mission05.WyrdinKeyword) == 2 and player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 1 then
		npcHandler:say("What do you mean the druids of Carlin could provide the service as well? They are incompetent imposters! I will not allow them to ruin our reputation! I'll send some trader with supplies right away!", npc, creature)
		player:setStorageValue(TheNewFrontier.Mission05.Wyrdin, 3)
	elseif MsgContains(message, "flatter") and player:getStorageValue(TheNewFrontier.Mission05.WyrdinKeyword) == 3 and player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 1 then
		npcHandler:say("Hm, you are right, we are at the forefront of knowledge and innovation. Our dwarven friends could learn much from one of our representatives.", npc, creature)
		player:setStorageValue(TheNewFrontier.Mission05.Wyrdin, 3)
	-- Between the Lines Quest (Summer Update 2025)
	elseif MsgContains(message, "book") then
		local BTL = Storage.Quest.U15_10.BetweenTheLines
		local pages, prep = player:getStorageValue(BTL.Pages), player:getStorageValue(BTL.Preparation)
		local base = player:getVocation():getBaseId()
		if player:getStorageValue(BTL.Inkwing) == 3 and pages < 1 then
			npcHandler:say({
				"The same happened in Carlin? Unbelievable! Phillip was right to send you here. Here, too, illustrations in books have come to life and left the pages. But not just one, dozens of them. ...",
				"It happened here in the academy and also in the castle. The monsters from the castle rampaged through the streets to find the others here in the academy. ...",
				"Then they retreated into the cave system underneath the towers, where they are now up to no good. But of course we investigated and found the cause of the problem: ...",
				"Some of the book pages act as a kind of portals that give the painted creatures access to our world. We haven't yet figured out who or what might be behind this. ...",
				"But we do know what can be done about it. The monsters also know about the portals. That's why they tore out the enchanted pages and took them with them. ...",
				"These pages allow more and more creatures to follow, so they have hidden them. Someone has to find these pages so I can break the spell. And by someone, I mean you! ...",
				"Please go down to the basement rooms of the academy where the elemental portals are located. There you will find a door that is usually locked, leading to the cave system I mentioned. ...",
				"But I will grant you access so that you can find the pages. Bring me all three torn out pages so that I can break the portal spell.",
			}, npc, creature)
			player:setStorageValue(BTL.Pages, 1)
		elseif pages == 1 then
			if player:getItemCount(50979) > 0 and player:getItemCount(50980) > 0 and player:getItemCount(50981) > 0 then
				npcHandler:say({
					"You found the missing pages. Well done. Please give them to me so I can break the spell that's been cast on them. ...",
					"Even with some experience in magic, it requires very special knowledge to do this. Knowledge that I fortunately possess. ...",
					"*After you give him the pages, he studies them carefully, spreads them out in front of him, and holds his hands over them while murmuring a complicated spell.* ...",
					"There. Wonderful! The counter spell for the two pages from the books here in the academy was successful. However, the spell on the page of the book in the castle is a little more challenging. ...",
					"I'll have to do some research first. Please put the two now harmless pages back in the books here in the academy. ...",
					"Come back then, and in the meantime, I'm sure I'll have figured out how to break the spell on the third page.",
				}, npc, creature)
				player:removeItem(50981, 1) -- fica com a pagina C; A e B voltam para os livros da academia
				player:setStorageValue(BTL.Pages, 2)
			else
				npcHandler:say("Bring me all three torn out pages from the caves beneath the academy so that I can break the portal spell.", npc, creature)
			end
		elseif pages == 2 then
			npcHandler:say("Please put the two harmless pages back in the books here in the academy first. One is in the central tower, the other in the southernmost tower.", npc, creature)
		elseif pages == 3 then
			npcHandler:say({
				"Ah, you're just in time! I've figured out how to neutralise the spell on the third page. It's a somewhat unorthodox method, I admit, but I'm confident there won't be any side effects. ...",
				"Hand me the page, please. *He studies the page again and then casts a spell, apparently a different one than the first time* Ha! It worked! The portal on this page is closed, too. ...",
				"Please go to the castle and put this page back in the book there. You can find it in Daniel Steelsoul's library.",
			}, npc, creature)
			player:addItem(50981, 1)
			player:setStorageValue(BTL.Pages, 4)
		elseif pages == 4 then
			npcHandler:say("Take the third page to the castle and put it back in the book in Daniel Steelsoul's library.", npc, creature)
		elseif pages == 5 and prep < 1 then
			local lines = {
				"It seems that my spell had a certain side effect, after all. *cough* I am very embarrassed, of course. I apologise profusely for the inconvenience! ...",
				"But fortunately, there is a way to save your familiar. You must follow your friend into the book, but this requires some preparation. ...",
			}
			local byVocation = {
				[VOCATION.BASE_ID.KNIGHT] = {
					"In the world of the written word, a plain sword will not do. Coat a sword with ink - Thomas sells inkwells and Willard sells swords, both here in Edron. ...",
					"Then come back to me and I will help you get into the book.",
				},
				[VOCATION.BASE_ID.PALADIN] = {
					"Since corrupted magic is probably at work here, you should carry a holy text with you. I think the sacred writings of Getema would be a good choice. Get yourself a copy to take with you. ...",
					"You should probably look for it in Thais, whose protectress Getema is. Then come back to me and I will help you get into the book.",
				},
				[VOCATION.BASE_ID.SORCERER] = {
					"Since you will be entering the world of the written word, you will have to use your magic through writing rather than speaking. Thus, you should carry a magical writing implement with you. ...",
					"I think a phoenix feather quill would be well suited. Of course, these are difficult to find. Your best bet is to search for it in Kazordoon. ...",
					"At least, there they know about the blessing of the Spark of the Phoenix. Then come back to me and I will help you get into the book.",
				},
				[VOCATION.BASE_ID.DRUID] = {
					"Since you will be entering a world where figures painted on parchment come to life, you may need to cast your magic with colours, too. ...",
					"You should take a few pigments with you, preferably red and blue, I think. Collect sling herb and star herb to make red and blue paint. ...",
					"You are welcome to use the alchemical equipment here at the academy to create these colours. Then come back to me and I will help you get into the book.",
				},
				[VOCATION.BASE_ID.MONK] = {
					"The world in the book will certainly behave differently than ours. Only with the appropriate deeper insight will you be able to free your familiar. ...",
					"Well, I don't know so much about the path you're following, but I think meditating in the Blue Valley before you set off would be a good idea. ...",
					"And I guess you should wear something that will help you achieve enlightenment while meditating. Where exactly? Hmm, well ...",
					"I'm not entirely sure, but somewhere quiet and high up, I would assume. Then come back to me and I will help you get into the book.",
				},
			}
			for _, l in ipairs(byVocation[base] or byVocation[VOCATION.BASE_ID.KNIGHT]) do
				table.insert(lines, l)
			end
			npcHandler:say(lines, npc, creature)
			player:setStorageValue(BTL.Preparation, 1)
		elseif pages == 5 and prep >= 1 and player:getStorageValue(BTL.Bookmark) < 1 then
			local ready, done = false, ""
			if base == VOCATION.BASE_ID.KNIGHT then
				ready = player:getItemCount(51440) > 0
				done = "With this ink-coated sword you will be able to break magical seals in the world of the written word should the need arise. ..."
			elseif base == VOCATION.BASE_ID.PALADIN then
				ready = player:getItemCount(51441) > 0
				done = "By reciting this holy text you will be able to break magical barriers in the world of the written word should the need arise. ..."
			elseif base == VOCATION.BASE_ID.SORCERER then
				ready = player:getItemCount(51439) > 0
				done = "With this phoenix feather quill you will be able to write an opening spell on closed magic doors in the world of the written word should the need arise. ..."
			elseif base == VOCATION.BASE_ID.DRUID then
				ready = player:getItemCount(51078) > 0 and player:getItemCount(51079) > 0
				done = "With these colours you will be able to paint a door that you can open in the world of the written word should the need arise. ..."
			else
				ready = prep >= 2
				done = "With the insight you gained you will be able to mentally end the existence of magical barriers in the world of the written word should the need arise. ..."
			end
			if ready then
				npcHandler:say({ "Well done. " .. done, "Now take this magic bookmark, it will allow you to enter the pages of the book in Edron Castle to free you familiar." }, npc, creature)
				player:addItem(50975, 1)
				player:setStorageValue(BTL.Bookmark, 1)
			else
				npcHandler:say("You are not prepared yet. Come back to me once you have what your path requires.", npc, creature)
			end
		elseif player:getStorageValue(BTL.Rescued) >= 1 and player:getStorageValue(BTL.Reward) < 1 then
			npcHandler:say({
				"I am very relieved to hear that you were able to free your familiar. The story sounds incredible and very adventurous. I really have to write it down. ...",
				"And I also have something for you to remind you of this adventure: Here, an illuminator's robe - what could be more fitting? ...",
				"However, two accessories are still missing: a beautiful scallop shell that was used as a colour palette and a horn filled with fine sand to dry ink. ...",
				"Only with them will the outfit be truly complete, I guess. Unfortunately, these items were stolen a long time ago. ...",
				"It is said that a wrathful archivist took the horn with him when he left our academy. The shell is said to have been stolen by a malicious mariner. ...",
				"But others say it was one of the iks who took it. I'm not sure which story is true. But I do know that these thieves were able to cast powerful magic. ...",
				"They brought paintings to life, so to speak, and created a hideout for themselves, a little world of their own where they now hide. ...",
				"But since you already have experience with a book that has come to life, it should be no problem for you to enter the paintings and retrieve the two items. ...",
				"You will find the archivist's painting somewhere in the centre of Yalahar. The painting in which the mariner is hiding is supposed to be hanging somewhere in Venore. ...",
				"And the one in which the iks took shelter is located in Liberty Bay, in one of the houses near the coast. Good luck finding the lost items. ...",
				"And please, take this painting as a small compensation for the inconveniences with your familiar.",
			}, npc, creature)
			player:addOutfit(1860)
			player:addOutfit(1861)
			player:addItem(51749, 1)
			player:addItem(51750, 1)
			player:addAchievement("Power of Words")
			player:setStorageValue(BTL.Reward, 1)
			player:setStorageValue(BTL.Questline, 2)
		elseif player:getStorageValue(BTL.Reward) >= 1 then
			npcHandler:say("The scallop shell and the sand-filled horn are still out there, in the paintings of Yalahar, Venore and Liberty Bay.", npc, creature)
		elseif player:getStorageValue(BTL.Bookmark) >= 1 then
			npcHandler:say("Use the magic bookmark on the book in Daniel Steelsoul's library at the castle and free your familiar!", npc, creature)
		end
	else
		if player:getStorageValue(TheNewFrontier.Questline) == 14 and player:getStorageValue(TheNewFrontier.Mission05.Wyrdin) == 1 then
			npcHandler:say("Wrong Word.", npc, creature)
			player:setStorageValue(TheNewFrontier.Mission05.Wyrdin, 2)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Hello, what brings you here?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good luck for your travels, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

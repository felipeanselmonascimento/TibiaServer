local internalNpcName = "Viola"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Outfit do crystalserver (zimbadev/crystalserver)
npcConfig.outfit = {
	lookType = 138,
	lookHead = 95,
	lookBody = 109,
	lookLegs = 94,
	lookFeet = 116,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- sounds oficiais (infobox do wiki)
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Greetings, adventurer!", yell = false },
	{ text = "How may I help you today?", yell = false },
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

-- Missao do livro (Newhaven Quest): o Book of Wisdom (51977) sai do bau
-- guardado pelo The Corruptor no NE da ilha (actions_book_chest.lua).
-- Recompensa: 800 XP (a metade dos 1.600 da quest que nao e do Gustavo) e
-- "either a Scarf or a Platinum Coin" (wiki) — o sorteio 50/50 e decisao
-- nossa, o wiki nao diz como o "either" resolve.
local BOOK_ID = 51977
local RECOMPENSA_EXP = 800
local RECOMPENSA_ITENS = { 3572, 3035 } -- scarf, platinum coin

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

-- Falas oficiais (TibiaWiki, Viola/Transcripts), verbatim — typos da CipSoft
-- inclusos ("assistens", "Then you're ready to leave"). Ela NAO ensina spell no
-- oficial (desistiu, virou quest giver do livro sumido) — e no nosso config
-- toggleLearnSpells = false, entao ensinar seria peso morto de qualquer jeito.
-- A resposta de "helmet" ficou de fora (reacao ao capacete da quest das minas,
-- nao keyword solto); a de conclusao da quest ("Thank you for finding my book")
-- entra quando a quest do livro existir.
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My name is Viola. How can I help you?" })
keywordHandler:addKeyword({ "viola" }, StdModule.say, { npcHandler = npcHandler, text = "Yes?" })
keywordHandler:addKeyword({ "wisdom" }, StdModule.say, { npcHandler = npcHandler, text = "I was fortunate enough to receive a good education, I especially enjoy reading {books} about restoration, illusion and alteration." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = { "I used to teach new spells to young adventurers like you, |PLAYERNAME|. My knowledge in several different fields made it possible for me to teach spells to every vocation. But these days I'm focusing more on reading, on that note...", "One of my favorite {books} has gone missing." } })
-- mission/books e maquina de estados (callback la embaixo), nao keyword fixo
keywordHandler:addKeyword({ "learn" }, StdModule.say, { npcHandler = npcHandler, text = { "Unfortunately here's nothing left to learn here. I gave up teaching spells some time ago. You will be fine, I'm sure!", "I could use some assistens with another matter, if you're interested. One of my favorite {books} has gone missing." } })
keywordHandler:addAliasKeyword({ "teach" })
keywordHandler:addAliasKeyword({ "spell" })
keywordHandler:addAliasKeyword({ "spells" })
keywordHandler:addKeyword({ "sell" }, StdModule.say, { npcHandler = npcHandler, text = "I'm sorry to disappoint you, only {Avriel} is buying goods from your adventures." })
keywordHandler:addKeyword({ "boat" }, StdModule.say, { npcHandler = npcHandler, text = "The only boat that connects us to the island Targuna is owned by Anna. Her house is east of mine and has a super fancy door, I'm sure that you can't unsee it." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "Our little island once had a strong economy based on the mines. Lots of workers came from overseas to work here. I still remember that beautiful harbour we had here, good old times." })
keywordHandler:addAliasKeyword({ "island" })
keywordHandler:addKeyword({ "mainland" }, StdModule.say, { npcHandler = npcHandler, text = "The mainland with its capital {Thais}." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "A good friend of mine used to live there, such a beautiful city. I always enjoyed my stay at Kingsday tho', can't recommend it enough." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "The king's castle is in Thais, make sure to visit it someday." })
keywordHandler:addKeyword({ "tibianus" }, StdModule.say, { npcHandler = npcHandler, text = "He's been ruling over Tibia for quite some time now, may he take good care of us for years to come!" })
keywordHandler:addKeyword({ "shop" }, StdModule.say, { npcHandler = npcHandler, text = "You can find the shop just west of here. {Avriel} will get you going with everything you need." })
keywordHandler:addKeyword({ "bank" }, StdModule.say, { npcHandler = npcHandler, text = "The bank can be found just north of us. {Flavius} will take care of all your financial needs." })
keywordHandler:addKeyword({ "guard" }, StdModule.say, { npcHandler = npcHandler, text = "Gustavo serves as our guard, keeping us safe from the northern part of the island. It can get pretty dangerous there, take care if you ever find yourself there." })
keywordHandler:addKeyword({ "danger" }, StdModule.say, { npcHandler = npcHandler, text = "Those muglex have been terrorising our little village for a while now, maybe you could talk to {Gustavo}. I bet he knows more about them." })
keywordHandler:addKeyword({ "muglex" }, StdModule.say, { npcHandler = npcHandler, text = "These little green goblins once arrived with ships, ever since our village has been under constant attack. Fortunately the wooden walls and {Gustavo} are keeping the danger out." })
keywordHandler:addKeyword({ "knowledge" }, StdModule.say, { npcHandler = npcHandler, text = "My mother always told me, knowledge is power. I guess that's why it became such an important part of my life." })
keywordHandler:addKeyword({ "mines" }, StdModule.say, { npcHandler = npcHandler, text = { "These mines were once a thriving force for workers and investors alike, ever since the last ores have been mined, these trenches have been abandoned for good.", "I'm sure you have already been told about the {news}." } })
keywordHandler:addKeyword({ "news" }, StdModule.say, { npcHandler = npcHandler, text = { "Haven't you heard about the rockslide?!", "Just a few days ago we heard a loud noise from the mines.", "Supposedly another area has been revealed above the main mine itself.", "Someone should check that out soon ..." } })
keywordHandler:addKeyword({ "hints" }, StdModule.say, { npcHandler = npcHandler, text = "Always eat as much food as possible. This way, you'll regenerate health points for a longer period of time." })
keywordHandler:addKeyword({ "anna" }, StdModule.say, { npcHandler = npcHandler, text = "Anna always enjoyed the thrill of the open sea. She often supplies {Avriels} shop with goods for all of us. Then you're ready to leave I suggest talking to her." })
keywordHandler:addKeyword({ "avriel" }, StdModule.say, { npcHandler = npcHandler, text = "Avriel takes care of our little shop just west from my house. When you're looking for supplies or want to sell stuff, you should talk to him." })
keywordHandler:addKeyword({ "flavius" }, StdModule.say, { npcHandler = npcHandler, text = "Flavius is the banker on our island. When you need any financial advice, you will find him just north of my house." })
keywordHandler:addKeyword({ "gustavo" }, StdModule.say, { npcHandler = npcHandler, text = "Ahh, yes my dearest Gustavo. He's the guard of our little village protecting us from the muglex. If you're interested in helping, you should talk to him." })
keywordHandler:addKeyword({ "rosina" }, StdModule.say, { npcHandler = npcHandler, text = "Rosina is well known for her positive attitude and even more for her great guesthouse on a small island west of Newhaven." })
keywordHandler:addKeyword({ "tim" }, StdModule.say, { npcHandler = npcHandler, text = "He once visited over from {Thais}, I heard {Gustavo} and him are good friends." })
-- "It's exactly <time>." — dinamico, mesmo esquema do Avriel
keywordHandler:addKeyword({ "time" }, function(npc, player, message, keywords, parameters, node)
	if not npcHandler:checkInteraction(npc, player) then
		return false
	end
	npcHandler:say("It's exactly " .. getFormattedWorldTime() .. ".", npc, player)
	return true
end, {})

-- A missao do livro. As frases "pegar" e "entregar" sao as oficiais do
-- transcript; o meio da conversa (procurando, yes/no) o wiki NAO documenta —
-- essas falas sao nossas, no tom dela.
local function entregarLivro(npc, creature, player)
	npcHandler:say("Thank you for finding my book, now I can finally get back to reading more about magic.", npc, creature)
	player:addExperience(RECOMPENSA_EXP, true)
	player:addItem(RECOMPENSA_ITENS[math.random(#RECOMPENSA_ITENS)], 1)
	player:setStorageValue(Storage.Quest.U15_12.Newhaven.MissingBook, 2)
end

local function missionCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local playerId = player:getId()

	-- Resposta ao "Did you find my book yet?"
	if npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:setTopic(playerId, 0)
			if player:removeItem(BOOK_ID, 1) then
				entregarLivro(npc, creature, player)
			else
				npcHandler:say("You don't seem to carry it with you. Come back once you have found my {book}.", npc, creature)
			end
			return true
		elseif MsgContains(message, "no") then
			npcHandler:setTopic(playerId, 0)
			npcHandler:say("A pity. It should be somewhere in the north-eastern part of the island, where the corruption is strongest.", npc, creature)
			return true
		end
	end

	-- MsgContains casa palavra INTEIRA (npclib/npc.lua): "book" nao casa com
	-- "books", e e "books" que as falas destacam — sem o plural aqui a Viola
	-- ficava muda para o proprio keyword que ela oferece.
	if not (MsgContains(message, "mission") or MsgContains(message, "book") or MsgContains(message, "books")) then
		return false
	end

	local estado = player:getStorageValue(Storage.Quest.U15_12.Newhaven.MissingBook)
	if estado >= 2 then
		npcHandler:say("Thank you for finding my book, now I can finally get back to reading more about magic.", npc, creature)
	elseif estado == 1 then
		if player:removeItem(BOOK_ID, 1) then
			entregarLivro(npc, creature, player)
		else
			npcHandler:say("Did you find my book yet? It should be somewhere in the north-eastern part of the island, where the corruption is strongest.", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	else
		npcHandler:say("I could use some assistens with another matter, if you're interested. One of my favorite {books} has gone missing.", npc, creature)
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.MissingBook, 1)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Welcome |PLAYERNAME|! Are you here for new {wisdom} or do you have time for a {mission}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Goodbye and take care.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Goodbye and take care.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, missionCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

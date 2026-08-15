local internalNpcName = "Viola"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

npcConfig.outfit = {
	lookType = 138,
	lookHead = 114,
	lookBody = 86,
	lookLegs = 88,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- falas documentadas no wiki
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Greetings, adventurer!", yell = false },
	{ text = "How may I help you today?", yell = false },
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

-- "sells basic spells to starting adventurers" (wiki). Quais e por quanto nao
-- esta publicado — estes sao os basicos que existem no nosso datapack, com o
-- preco/level da tabela oficial de spell.
local function ensinar(palavra, spell, vocacoes, preco, nivel)
	local node = keywordHandler:addKeyword({ palavra }, StdModule.say, {
		npcHandler = npcHandler,
		onlyFocus = true,
		text = string.format("Would you like to learn {%s} for %d gold?", spell:lower(), preco),
	})
	node:addChildKeyword({ "yes" }, StdModule.learnSpell, {
		npcHandler = npcHandler,
		premium = false,
		spellName = spell,
		vocation = vocacoes,
		price = preco,
		level = nivel,
	})
	node:addChildKeyword({ "no" }, StdModule.say, { npcHandler = npcHandler, text = "Maybe another time.", reset = true })
end

ensinar("light", "Light", { 1, 2, 3, 4, 5, 6, 7, 8 }, 100, 8)
ensinar("find person", "Find Person", { 1, 2, 3, 4, 5, 6, 7, 8 }, 80, 8)
ensinar("light healing", "Light Healing", { 1, 2, 3, 5, 6, 7 }, 170, 8)

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I lead what passes for a guild on this island, and I teach the first {spells} to those who are willing to learn." })
keywordHandler:addKeyword({ "spell" }, StdModule.say, { npcHandler = npcHandler, text = "I can teach you {light}, {find person} and {light healing}. Say the name of the one you want." })
keywordHandler:addAliasKeyword({ "spells" })
keywordHandler:addAliasKeyword({ "magic" })
keywordHandler:addKeyword({ "guild" }, StdModule.say, { npcHandler = npcHandler, text = "A guild of one, for now. Every adventurer who leaves Newhaven carries a little of it with them." })
keywordHandler:addKeyword({ "vocation" }, StdModule.say, { npcHandler = npcHandler, text = "Sorcerers and druids live by their mana, paladins by their aim, knights by their arms. All of them can use a {light} spell." })
keywordHandler:addKeyword({ "mana" }, StdModule.say, { npcHandler = npcHandler, text = "Mana returns on its own, faster when you rest. Do not waste it on the way to the hunting grounds." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "The last quiet place you will know for a while. Learn what you can here." })

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|! Would you like to learn your first {spells}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "May your magic serve you well, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "May your magic serve you well.")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

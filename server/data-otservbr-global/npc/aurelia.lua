local internalNpcName = "Aurelia"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- Moca de vestido azul com pontos amarelos e faixa vermelha no cabelo (gif do
-- TibiaWiki); citizen com cores aproximadas — o wiki nao publica looktype de NPC.
npcConfig.outfit = {
	lookType = 136,
	lookHead = 78,
	lookBody = 105,
	lookLegs = 105,
	lookFeet = 94,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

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

-- Loja EXATA do TibiaWiki (tabelas Buys/Sells da pagina da Aurelia, 2026-08-24).
-- buy = preco que o player paga; sell = quanto ela paga ao player.
-- Ids conferidos contra o market name do appearances; "the chiller"/"the
-- scorcher" sao 21433/21431 (as varinhas de treino), "light jo staff" e o
-- 50166 e "simple jo staff" o 51119 (ver comentario no items.xml).
npcConfig.shop = {
	-- vende e compra
	{ itemName = "bone sword", clientId = 3338, buy = 75, sell = 20 },
	{ itemName = "fish", clientId = 3578, buy = 5, sell = 2 },
	{ itemName = "mace", clientId = 3286, buy = 90, sell = 30 },
	{ itemName = "rope", clientId = 3003, buy = 50, sell = 8 },
	{ itemName = "short sword", clientId = 3294, buy = 30, sell = 10 },
	{ itemName = "shovel", clientId = 3457, buy = 10, sell = 2 },
	{ itemName = "spear", clientId = 3277, buy = 10, sell = 3 },
	{ itemName = "white mushroom", clientId = 3723, buy = 6, sell = 2 },
	-- so vende
	{ itemName = "arrow", clientId = 3447, buy = 3 },
	{ itemName = "bow", clientId = 3350, buy = 350 },
	{ itemName = "health potion", clientId = 266, buy = 50 },
	{ itemName = "light jo staff", clientId = 50166, buy = 250 },
	{ itemName = "light stone shower rune", clientId = 21351, buy = 25 },
	{ itemName = "lightest missile rune", clientId = 21352, buy = 20 },
	{ itemName = "mana potion", clientId = 268, buy = 56 },
	{ itemName = "quiver", clientId = 35562, buy = 350 },
	{ itemName = "rapier", clientId = 3272, buy = 15 },
	{ itemName = "the chiller", clientId = 21433, buy = 250 },
	{ itemName = "the scorcher", clientId = 21431, buy = 250 },
	-- so compra
	{ itemName = "axe", clientId = 3274, sell = 7 },
	{ itemName = "bandana", clientId = 5917, sell = 150 },
	{ itemName = "bone club", clientId = 3337, sell = 5 },
	{ itemName = "brass armor", clientId = 3359, sell = 150 },
	{ itemName = "brass legs", clientId = 3372, sell = 49 },
	{ itemName = "charmer's tiara", clientId = 3407, sell = 900 },
	{ itemName = "charred mask", clientId = 52964, sell = 1500 },
	{ itemName = "empty potion flask", clientId = 283, sell = 5 },
	{ itemName = "fire mushroom", clientId = 3731, sell = 200 },
	{ itemName = "giant shimmering pearl", clientId = 281, sell = 3000 },
	{ itemName = "giant shimmering pearl", clientId = 282, sell = 3000 },
	{ itemName = "gold tooth", clientId = 53002, sell = 120 },
	{ itemName = "hatchet", clientId = 3276, sell = 25 },
	{ itemName = "infernoid ember", clientId = 53004, sell = 160 },
	{ itemName = "lizard leather", clientId = 5876, sell = 150 },
	{ itemName = "lizard scale", clientId = 5881, sell = 120 },
	{ itemName = "lizard tail", clientId = 53003, sell = 95 },
	{ itemName = "longsword", clientId = 3285, sell = 51 },
	{ itemName = "mage hat", clientId = 7992, sell = 25 },
	{ itemName = "magician's robe", clientId = 7991, sell = 150 },
	{ itemName = "meat", clientId = 3577, sell = 2 },
	{ itemName = "plain monk robe", clientId = 50257, sell = 1 },
	{ itemName = "ranger legs", clientId = 8095, sell = 36 },
	{ itemName = "ranger's cloak", clientId = 3571, sell = 150 },
	{ itemName = "refined bow", clientId = 51760, sell = 150 },
	{ itemName = "sabre", clientId = 3273, sell = 12 },
	{ itemName = "salamander shield", clientId = 3445, sell = 280 },
	{ itemName = "scale armor", clientId = 3377, sell = 75 },
	{ itemName = "sentinel shield", clientId = 3444, sell = 120 },
	{ itemName = "simple jo staff", clientId = 51119, sell = 10 },
	{ itemName = "small axe", clientId = 3462, sell = 5 },
	{ itemName = "small emerald", clientId = 3032, sell = 250 },
	{ itemName = "snakebite rod", clientId = 3066, sell = 100 },
	{ itemName = "soldier helmet", clientId = 3375, sell = 16 },
	{ itemName = "spellbook", clientId = 3059, sell = 30 },
	{ itemName = "stealth ring", clientId = 3049, sell = 200 },
	{ itemName = "steel shield", clientId = 3409, sell = 80 },
	{ itemName = "templar scytheblade", clientId = 3345, sell = 200 },
	{ itemName = "throwing knife", clientId = 3298, sell = 2 },
	{ itemName = "wand of vortex", clientId = 3074, sell = 100 },
	{ itemName = "wolf paw", clientId = 5897, sell = 70 },
}

npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end

npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end

npcType.onCheckItem = function(npc, player, clientId, subType) end

-- O wiki nao tem transcript da Aurelia (NPC 15.24) — keywords minimas nossas,
-- no molde dos lojistas de Newhaven.
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I'm {Aurelia}, and this is my shop. Have a look at my {trade} goods!" })
keywordHandler:addKeyword({ "aurelia" }, StdModule.say, { npcHandler = npcHandler, text = "Yes, dear?" })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I run the shop here on {Targuna}. Weapons, potions, runes — everything an adventurer needs. Just ask for a {trade}." })
keywordHandler:addKeyword({ "mission" }, StdModule.say, { npcHandler = npcHandler, text = "I'm just a shopkeeper. But {Lizzie}, {Sterling} and {Emiliana} could use a helping hand, from what I hear." })
keywordHandler:addAliasKeyword({ "quest" })
keywordHandler:addKeyword({ "lizzie" }, StdModule.say, { npcHandler = npcHandler, text = "She researches the old ruins here on the island. You'll find her just south of the temple." })
keywordHandler:addKeyword({ "sterling" }, StdModule.say, { npcHandler = npcHandler, text = "An old sailor at the west shore, always together with his turtle Matilda." })
keywordHandler:addKeyword({ "emiliana" }, StdModule.say, { npcHandler = npcHandler, text = "She lives in the house with the training dummy. I don't sell her anything for that portal of hers, mind you." })
keywordHandler:addKeyword({ "camilla" }, StdModule.say, { npcHandler = npcHandler, text = "{Camilla} keeps her office above the depot. She keeps track of everything that happens on {Targuna}." })
keywordHandler:addKeyword({ "adrian" }, StdModule.say, { npcHandler = npcHandler, text = "{Adrian} is our banker. Deposit your gold with him before you sail off, dear." })
keywordHandler:addKeyword({ "targuna" }, StdModule.say, { npcHandler = npcHandler, text = "A fine island for a fresh start. Everything you need is right here in my shop." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "{Thais} is our beautiful capital. {Captain Indigo} sails there from the pier." })
-- "It is exactly <time>." — dinamico, mesmo esquema dos NPCs de Newhaven
keywordHandler:addKeyword({ "time" }, function(npc, player, message, keywords, parameters, node)
	if not npcHandler:checkInteraction(npc, player) then
		return false
	end
	npcHandler:say("It is exactly " .. getFormattedWorldTime() .. ".", npc, player)
	return true
end, {})

npcHandler:setMessage(MESSAGE_GREET, "Welcome to my shop, |PLAYERNAME|! Feel free to {trade} whenever you like.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Goodbye, dear. Come back soon!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Come back soon!")
npcHandler:setMessage(MESSAGE_SENDTRADE, "Here's everything I buy and sell. Take your time!")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

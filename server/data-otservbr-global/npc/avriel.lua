local internalNpcName = "Avriel"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

npcConfig.outfit = {
	lookType = 129,
	lookHead = 97,
	lookBody = 88,
	lookLegs = 76,
	lookFeet = 115,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Equipment and supplies for your first hunt! Ask me for a trade." },
	{ text = "Do not go north without a weapon, adventurer." },
}

-- ATENCAO: o wiki nao publica a lista de negocio dele (Newhaven e de 15.12 e a
-- pagina so diz "vende suprimentos de caca"). Esta lista e NOSSA, montada no
-- padrao das lojas de ilha inicial (Al Dee / Dawnport). Trocar quando sair a
-- oficial.
npcConfig.shop = {
	-- basico
	{ itemName = "backpack", clientId = 2854, buy = 10 },
	{ itemName = "rope", clientId = 3003, buy = 50, sell = 8 },
	{ itemName = "shovel", clientId = 3457, buy = 10, sell = 2 },
	{ itemName = "torch", clientId = 2920, buy = 2 },
	-- armas
	{ itemName = "dagger", clientId = 3267, buy = 5, sell = 2 },
	{ itemName = "hand axe", clientId = 3268, buy = 8, sell = 4 },
	{ itemName = "club", clientId = 3270, buy = 5, sell = 1 },
	{ itemName = "short sword", clientId = 3294, buy = 30, sell = 10 },
	{ itemName = "sword", clientId = 3264, buy = 85, sell = 25 },
	{ itemName = "axe", clientId = 3274, buy = 85, sell = 20 },
	{ itemName = "mace", clientId = 3286, buy = 90, sell = 30 },
	{ itemName = "spear", clientId = 3277, buy = 20, sell = 3 },
	-- protecao
	{ itemName = "leather helmet", clientId = 3355, buy = 12, sell = 4 },
	{ itemName = "leather armor", clientId = 3361, buy = 35, sell = 12 },
	{ itemName = "leather legs", clientId = 3559, buy = 25, sell = 9 },
	{ itemName = "leather boots", clientId = 3552, buy = 10, sell = 2 },
	{ itemName = "studded helmet", clientId = 3376, buy = 63, sell = 20 },
	{ itemName = "studded armor", clientId = 3378, buy = 90, sell = 25 },
	{ itemName = "studded legs", clientId = 3362, buy = 79, sell = 20 },
	{ itemName = "studded shield", clientId = 3426, buy = 55, sell = 16 },
	{ itemName = "wooden shield", clientId = 3412, buy = 15, sell = 5 },
	-- suprimento
	{ itemName = "health potion", clientId = 7618, buy = 50 },
	{ itemName = "mana potion", clientId = 7620, buy = 60 },
	{ itemName = "arrow", clientId = 3447, buy = 3, sell = 1 },
	{ itemName = "bolt", clientId = 3446, buy = 4, sell = 1 },
}

npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end

npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end

npcType.onCheckItem = function(npc, player, clientId, subType) end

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

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I keep the only shop on the island. Ask me for a {trade} and take a look at my offers." })
keywordHandler:addKeyword({ "equip" }, StdModule.say, { npcHandler = npcHandler, text = "Never leave the village without a {weapon}, an {armor} and a shield. And a rope, you will thank me later." })
keywordHandler:addAliasKeyword({ "equipment" })
keywordHandler:addKeyword({ "weapon" }, StdModule.say, { npcHandler = npcHandler, text = "Knights swing a {sword}, an {axe} or a {mace}. Paladins throw {spears}. Ask me for a {trade}." })
keywordHandler:addKeyword({ "armor" }, StdModule.say, { npcHandler = npcHandler, text = "Leather for the first steps, studded when your pockets allow it." })
keywordHandler:addKeyword({ "supplies" }, StdModule.say, { npcHandler = npcHandler, text = "Potions and ammunition, right here. Ask me for a {trade}." })
keywordHandler:addAliasKeyword({ "potion" })
keywordHandler:addKeyword({ "loot" }, StdModule.say, { npcHandler = npcHandler, text = "I buy what you bring back from the north. Ask me for a {trade} and check the second tab." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "A calm village. The only noise comes from the goblins up north - and from {Gustavo} complaining about them." })
keywordHandler:addKeyword({ "goblin" }, StdModule.say, { npcHandler = npcHandler, text = "The Muglex Clan camps north of the village. Good practice, bad neighbours." })
keywordHandler:addKeyword({ "help" }, StdModule.say, { npcHandler = npcHandler, text = "If you are new here, {Rosina} is the one to ask. I only sell {equipment}." })

npcHandler:setMessage(MESSAGE_GREET, "Welcome to my shop, |PLAYERNAME|! Ask me for a {trade} to see my {equipment} and {supplies}.")
npcHandler:setMessage(MESSAGE_SENDTRADE, "Here is what I have to offer.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Come back when you need gear, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Come back when you need gear.")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

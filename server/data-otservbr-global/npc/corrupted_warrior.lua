-- Corrupted Warrior (Linked Tasks, sala 4): vende por corrupted task coins.
-- Tabela de precos do wiki do RubinOT em LinkedTasks.NpcShops[4]
-- (lib/core/linked_tasks_data.lua, gerado por tools/linked_tasks/gen_data_lua.py).
local internalNpcName = "Corrupted Warrior"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 134, -- warrior (placeholder)
	lookHead = 114,
	lookBody = 94,
	lookLegs = 78,
	lookFeet = 79,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
}
npcConfig.currency = 55286 -- corrupted task coin
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|. I {trade} rare goods for corrupted task coins.")
npcHandler:setMessage(MESSAGE_SENDTRADE, "These are my wares - every price is in corrupted task coins.")
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {}
for _, entry in ipairs(LinkedTasks.NpcShops[4]) do
	table.insert(npcConfig.shop, { itemName = entry.itemName, clientId = entry.itemId, buy = entry.price })
end

npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i corrupted task coins.", amount, name, totalCost))
end
npcType.onCheckItem = function(npc, player, clientId, subType) end

npcType:register(npcConfig)



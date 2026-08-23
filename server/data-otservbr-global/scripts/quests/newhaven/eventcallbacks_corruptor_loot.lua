-- Kit de vocacao do The Corruptor: o "Drops different loot depending on the
-- Vocation" das fichas do wiki. Port do #ondroploot_the_corruptor.lua do
-- crystalserver (la desativado), com duas diferencas: (1) so a parte do KIT —
-- o loot comum de la ficou de fora porque a nossa tabela do monstro ja rola o
-- loot normal, somar as duas dobraria o gold; (2) ids traduzidos para o nosso
-- items.xml. O flag LootTheCorruptor e ligado no altar de vocacao
-- (movements_select_vocation) e consumido AQUI: um kit por personagem, no
-- primeiro Corruptor cujo corpo e dele.

local KIT = {
	[VOCATION.BASE_ID.KNIGHT] = {
		{ id = 3359, count = 1 }, -- brass armor
		{ id = 3285, count = 1 }, -- longsword
		{ id = 3375, count = 1 }, -- soldier helmet
	},
	[VOCATION.BASE_ID.MONK] = {
		{ id = 50195, count = 1 }, -- harmony amulet
		{ id = 50166, count = 1 }, -- simple jo staff
	},
	[VOCATION.BASE_ID.PALADIN] = {
		{ id = 3571, count = 1 }, -- ranger's cloak
		{ id = 51760, count = 1 }, -- refined bow
	},
	[VOCATION.BASE_ID.DRUID] = {
		{ id = 3066, count = 1 }, -- snakebite rod
		{ id = 7991, count = 1 }, -- magician's robe
	},
	[VOCATION.BASE_ID.SORCERER] = {
		{ id = 3074, count = 1 }, -- wand of vortex
		{ id = 7991, count = 1 }, -- magician's robe
	},
}

local callback = EventCallback("MonsterOnDropLootTheCorruptor")

function callback.monsterOnDropLoot(monster, corpse)
	if not monster or not corpse then
		return
	end

	if monster:getName():lower() ~= "the corruptor" then
		return
	end

	local player = Player(corpse:getCorpseOwner())
	if not player then
		return
	end

	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.LootTheCorruptor) < 1 then
		return
	end

	local kit = KIT[player:getVocation():getBaseId()]
	if not kit then
		return
	end

	for _, item in ipairs(kit) do
		corpse:addItem(item.id, item.count)
	end

	player:setStorageValue(Storage.Quest.U15_12.Newhaven.LootTheCorruptor, -1)
end

callback:register()

-- Mystic Bag (item da Game Store, categoria RubinOT Special > Items).
-- Mecanica do RubinOT: use -> consome a bag, sorteia UM item "de uso convencional"
-- (pool = itens marketaveis do appearances, gerado por tools/store/gen_mystic_bag_pool.py
-- em data/scripts/lib/mystic_bag_pool.lua), joga a fumaca do avatar (efeito 244) e
-- TRANSFORMA o jogador no item ganho por 30 segundos (outfit lookTypeEx).
-- As chances moram AQUI (server-side); o client so recebe o resultado.

local MYSTIC_BAG_ID = 55003
local TRANSFORM_SECONDS = 30

-- Peso de cada raridade, por 1000 (raridade = classificacao oficial de upgrade,
-- a mesma do forge; 4 = sanguine). Ajustar aqui muda a economia da bag inteira.
local WEIGHTS = {
	[0] = 740, -- comum (sem classificacao)
	[1] = 130,
	[2] = 70,
	[3] = 50,
	[4] = 10, -- jackpot (sanguine etc.) = 1%
}

-- Pilha sorteada para premios stackaveis (runas, potions...).
local STACK_MIN, STACK_MAX = 5, 100

local tiers = nil

local function buildTiers()
	tiers = {}
	for _, entry in ipairs(MYSTIC_BAG_POOL) do
		local class = entry[2]
		tiers[class] = tiers[class] or {}
		table.insert(tiers[class], entry)
	end
end

local function rollClass()
	local total = 0
	for _, weight in pairs(WEIGHTS) do
		total = total + weight
	end
	local roll = math.random(total)
	for class = 0, 4 do
		local weight = WEIGHTS[class] or 0
		if roll <= weight then
			return class
		end
		roll = roll - weight
	end
	return 0
end

local mysticBag = Action()

function mysticBag.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not tiers then
		buildTiers()
	end

	local pool = tiers[rollClass()]
	if not pool or #pool == 0 then
		pool = tiers[0]
	end

	local entry = pool[math.random(#pool)]
	local rewardId, rewardClass, stackable = entry[1], entry[2], entry[3]
	local count = stackable and math.random(STACK_MIN, STACK_MAX) or 1

	local reward = player:addItem(rewardId, count)
	if not reward then
		player:sendCancelMessage("You do not have enough room to open the mystic bag.")
		return true
	end

	item:remove(1)
	player:getPosition():sendMagicEffect(CONST_ME_AVATAR_APPEAR)

	local condition = Condition(CONDITION_OUTFIT)
	condition:setTicks(TRANSFORM_SECONDS * 1000)
	condition:setOutfit({ lookTypeEx = rewardId })
	player:addCondition(condition)

	local itemType = ItemType(rewardId)
	local rewardName
	if count > 1 then
		rewardName = count .. " " .. itemType:getPluralName()
	else
		local article = itemType:getArticle()
		rewardName = article ~= "" and (article .. " " .. itemType:getName()) or itemType:getName()
	end
	player:sendTextMessage(MESSAGE_LOOT, "You found " .. rewardName .. " in the mystic bag!")

	if rewardClass == 4 then
		Game.broadcastMessage(string.format("%s just found %s in a Mystic Bag!", player:getName(), rewardName), MESSAGE_EVENT_ADVANCE)
	end
	return true
end

mysticBag:id(MYSTIC_BAG_ID)
mysticBag:register()

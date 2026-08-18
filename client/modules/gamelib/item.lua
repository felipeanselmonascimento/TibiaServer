function Item.setInCorpse(arg_1_0, arg_1_1)
	arg_1_0.isInCorpse = arg_1_1
end

function Item.inCorpse(arg_2_0)
	return arg_2_0.isInCorpse
end

function getItemServerName(arg_3_0)
	local var_3_0 = g_things.getThingType(arg_3_0, ThingCategoryItem)

	if not var_3_0 then
		return ""
	end

	local var_3_1 = {
		[3031] = "gold coin",
		[3035] = "platinum coin",
		[3043] = "crystal coin"
	}

	if var_3_1[arg_3_0] then
		return string.capitalize(var_3_1[arg_3_0])
	end

	return string.capitalize(var_3_0:getMarketData().name) or ""
end

function getItemCategory(arg_4_0)
	local var_4_0 = g_things.getThingType(arg_4_0, ThingCategoryItem)

	if not var_4_0 then
		return 0
	end

	return var_4_0:getMarketData().category or 0
end

function getItemCategoryBySlot(arg_5_0)
	local var_5_0 = g_things.getThingType(arg_5_0, ThingCategoryItem)

	if not var_5_0 then
		return -1
	end

	local var_5_1 = var_5_0:getMarketData().category

	if not var_5_1 then
		return -1
	end

	local var_5_2 = {
		MarketCategory.Axes,
		Clubs,
		DistanceWeapons,
		Swords,
		WandsRods
	}

	if var_5_1 == MarketCategory.HelmetsHats then
		return CONST_SLOT_HEAD
	elseif var_5_1 == MarketCategory.Armors then
		return CONST_SLOT_ARMOR
	elseif var_5_1 == MarketCategory.Legs then
		return CONST_SLOT_LEGS
	elseif var_5_1 == MarketCategory.Boots then
		return CONST_SLOT_FEET
	elseif var_5_1 >= MarketCategory.Axes and var_5_1 <= MarketCategory.WandsRods or var_5_1 == MarketCategory.FistWeapons then
		return CONST_SLOT_LEFT
	end

	return -1
end

function isCorpse(arg_6_0)
	local var_6_0 = g_things.getThingType(arg_6_0, ThingCategoryItem)

	if not var_6_0 then
		return false
	end

	return var_6_0:isCorpse() and not var_6_0:isPlayerCorpse()
end

-- Valor UNITARIO do item, na mesma ordem que as molduras de loot value usam:
-- preco custom do jogador (aba Items da Cyclopedia) -> media do market
-- (opcode 112) -> melhor preco de NPC do appearances. E' o que o
-- getItemColor (nome do item no loot) e o Item:getPriceValue do rubinot_compat
-- consultam.
function getItemPriceValue(arg_pv_0)
	if not arg_pv_0 then
		return 0
	end

	local var_pv_0 = g_game.getLocalPlayer()

	if var_pv_0 and var_pv_0.getCyclopediaCustomPrice then
		local var_pv_1 = var_pv_0:getCyclopediaCustomPrice()
		local var_pv_2 = var_pv_1 and var_pv_1[arg_pv_0:getId()] or 0

		if var_pv_2 > 0 then
			return var_pv_2
		end
	end

	local var_pv_3 = arg_pv_0.getAverageMarketValue and arg_pv_0:getAverageMarketValue() or 0

	if var_pv_3 > 0 then
		return var_pv_3
	end

	return arg_pv_0.getDefaultValue and arg_pv_0:getDefaultValue() or 0
end

function getItemColor(arg_7_0)
	local var_7_0 = Item.create(arg_7_0, 1)

	if not var_7_0 then
		return "#F0F0F0"
	end

	local var_7_1 = var_7_0:getPriceValue()

	if var_7_1 >= 1000000 then
		return "#F0F000"
	elseif var_7_1 >= 100000 then
		return "#FF68FF"
	elseif var_7_1 >= 10000 then
		return "#20A0FF"
	elseif var_7_1 >= 1000 then
		return "#00F000"
	elseif var_7_1 >= 1 then
		return "#AAAAAA"
	end

	return "#F0F0F0"
end

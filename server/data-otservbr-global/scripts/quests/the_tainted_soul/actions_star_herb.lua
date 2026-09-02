local config = {
	antlers = 10297,
	antler_talisman = 22008,
}

local starHerb = Action()

function starHerb.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- Between the Lines (SU2025): star herb num aparelho de alquimia -> jarra azul
	-- (o registro do item 3736 e unico, entao o ramo do druid mora aqui)
	local cauldrons = { [8993] = true, [8994] = true, [8997] = true, [8998] = true }
	if target.itemid and cauldrons[target.itemid] then
		local BTL = Storage.Quest.U15_10.BetweenTheLines
		if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.DRUID or player:getStorageValue(BTL.Preparation) < 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "You have no recipe in mind.")
			return true
		end
		if player:getItemCount(51079) >= 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "You already made this colour.")
			return true
		end
		item:remove(1)
		player:addItem(51079, 1)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You brew the star herb into a jar of blue colour.")
		if player:getItemCount(51078) >= 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Both colours are ready. Report back to Wyrdin.")
		end
		return true
	end
	if target.itemid == config.antlers then
		target:transform(config.antler_talisman)
		item:remove(1)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You entwine the antler with fresh star herb.")
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	end
	return true
end

starHerb:id(3736)
starHerb:register()

-- Gerado por tools/store/gen_rubinot_house_items_xml.py
-- House Items custom do RubinOT: shrines de daily reward (+ reward chests) e
-- imbuing shrines compraveis na Game Store.

local rubinotRewardShrine = Action()

function rubinotRewardShrine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	DailyReward.loadDailyReward(player, 0)
	return true
end

rubinotRewardShrine:id(54300, 54341, 54342, 54376, 54423, 54862, 54864, 54932, 54972, 54974, 55110, 55111, 55112, 55118, 55135)
rubinotRewardShrine:register()

local rubinotImbuingShrine = Action()

function rubinotImbuingShrine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if configManager.getBoolean(configKeys.TOGGLE_IMBUEMENT_SHRINE_STORAGE) and player:getStorageValue(Storage.Quest.U11_02.ForgottenKnowledge.Tomes) ~= 1 then
		return player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You did not collect enough knowledge from the ancient Shapers. Visit the Shaper temple in Thais for help.")
	end

	player:openImbuementWindow()
	return true
end

rubinotImbuingShrine:id(54301, 54339, 54863, 54935, 54991, 55011, 55103)
rubinotImbuingShrine:register()

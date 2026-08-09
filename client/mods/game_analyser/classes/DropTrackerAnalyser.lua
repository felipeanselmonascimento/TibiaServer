if not DropTrackerAnalyser then
	DropTrackerAnalyser = {
		autoTrackAboveValue = 0,
		session = 0,
		launchTime = 0,
		trackedItems = {}
	}
	DropTrackerAnalyser.__index = DropTrackerAnalyser
end

function DropTrackerAnalyser.create(arg_1_0)
	DropTrackerAnalyser.window = openedWindows.dropButton
	DropTrackerAnalyser.launchTime = g_clock.millis()
	DropTrackerAnalyser.session = 0
	DropTrackerAnalyser.autoTrackAboveValue = 0
	DropTrackerAnalyser.trackedItems = {}
end

function DropTrackerAnalyser.checkTracker(arg_2_0)
	local var_2_0 = false

	for iter_2_0, iter_2_1 in pairs(DropTrackerAnalyser.trackedItems) do
		if not iter_2_1.persistent and os.time() - iter_2_1.recordStartTimestamp > 120 then
			DropTrackerAnalyser.trackedItems[iter_2_0] = nil
			var_2_0 = true
		else
			for iter_2_2, iter_2_3 in ipairs(iter_2_1.monsterDrop) do
				if os.time() - iter_2_3.time > 45 then
					var_2_0 = true
				end
			end
		end
	end

	if var_2_0 then
		DropTrackerAnalyser:updateWindow()
	end
end

function DropTrackerAnalyser.reset(arg_3_0, arg_3_1)
	DropTrackerAnalyser.launchTime = g_clock.millis()
	DropTrackerAnalyser.session = 0

	if arg_3_1 then
		DropTrackerAnalyser.autoTrackAboveValue = 0
	end

	for iter_3_0, iter_3_1 in pairs(DropTrackerAnalyser.trackedItems) do
		if iter_3_1.monsterDrop then
			iter_3_1.monsterDrop = {}
		end
	end

	DropTrackerAnalyser:updateWindow()
end

function DropTrackerAnalyser.updateWindow(arg_4_0, arg_4_1)
	if not DropTrackerAnalyser.window:isVisible() and not arg_4_1 then
		return
	end

	local var_4_0 = DropTrackerAnalyser.window.contentsPanel

	for iter_4_0, iter_4_1 in pairs(var_4_0.dropItems:getChildren()) do
		iter_4_1.toBeRemoved = true

		if iter_4_1.dropMonster then
			for iter_4_2, iter_4_3 in pairs(iter_4_1.dropMonster:getChildren()) do
				iter_4_3.toBeRemoved = true
			end
		end
	end

	for iter_4_4, iter_4_5 in pairs(DropTrackerAnalyser.trackedItems) do
		local var_4_1 = var_4_0.dropItems:getChildById("ItemPanel_" .. iter_4_4)

		if not var_4_1 then
			var_4_1 = g_ui.createWidget("ItemPanel", var_4_0.dropItems)

			var_4_1:setId("ItemPanel_" .. iter_4_4)
			var_4_1.itemSlot:setItemId(iter_4_4)
			var_4_1.itemName:setText(string.capitalize(short_text(getItemServerName(iter_4_4), 13)))
			var_4_1.drops:setText(formatMoney(iter_4_5.dropCount, ","))

			for iter_4_6, iter_4_7 in ipairs(iter_4_5.monsterDrop) do
				if var_4_1.dropMonster then
					local var_4_2 = g_ui.createWidget("MonsterPanel", var_4_1.dropMonster)

					var_4_2.monster:setOutfit(iter_4_7.outfit)
					var_4_2.name:setText(string.capitalize(iter_4_7.monsterName))
					var_4_2.drops:setText("(" .. formatMoney(iter_4_7.count, ",") .. ")")

					iter_4_7.widget = var_4_2
				end
			end

			var_4_1:updateItemPanelSize()
		else
			var_4_1.drops:setText(formatMoney(iter_4_5.dropCount, ","))

			var_4_1.toBeRemoved = nil

			local var_4_3 = {}

			for iter_4_8, iter_4_9 in ipairs(iter_4_5.monsterDrop) do
				local var_4_4 = iter_4_9.widget

				if not var_4_4 then
					if var_4_1.dropMonster then
						local var_4_5 = g_ui.createWidget("MonsterPanel", var_4_1.dropMonster)

						var_4_5.monster:setOutfit(iter_4_9.outfit)
						var_4_5.name:setText(string.capitalize(iter_4_9.monsterName))
						var_4_5.drops:setText("(" .. formatMoney(iter_4_9.count, ",") .. ")")

						iter_4_9.widget = var_4_5
					end
				elseif os.time() - iter_4_9.time > 45 then
					table.insert(var_4_3, iter_4_8)
				else
					var_4_4.toBeRemoved = nil
				end
			end

			if #var_4_3 == 0 then
				var_4_1:updateItemPanelSize()
			end

			for iter_4_10, iter_4_11 in ipairs(var_4_3) do
				table.remove(iter_4_5.monsterDrop, iter_4_11)
			end
		end
	end

	for iter_4_12, iter_4_13 in pairs(var_4_0.dropItems:getChildren()) do
		if iter_4_13.toBeRemoved then
			iter_4_13:destroy()
		end

		if iter_4_13.dropMonster then
			local var_4_6 = false

			for iter_4_14, iter_4_15 in pairs(iter_4_13.dropMonster:getChildren()) do
				if iter_4_15.toBeRemoved then
					iter_4_15:destroy()

					var_4_6 = true
				end
			end

			if var_4_6 then
				iter_4_13:updateItemPanelSize()
			end
		end
	end
end

function DropTrackerAnalyser.managerDropItem(arg_5_0, arg_5_1, arg_5_2)
	if not arg_5_2 then
		DropTrackerAnalyser.trackedItems[arg_5_1] = nil

		DropTrackerAnalyser:updateWindow()

		return
	end

	if DropTrackerAnalyser.trackedItems[arg_5_1] then
		DropTrackerAnalyser.trackedItems[arg_5_1] = nil
	else
		DropTrackerAnalyser.trackedItems[arg_5_1] = {
			dropCount = 0,
			persistent = true,
			monsterDrop = {},
			recordStartTimestamp = os.time()
		}
	end

	DropTrackerAnalyser:updateWindow()
end

function DropTrackerAnalyser.sendDropedItems(arg_6_0, arg_6_1, arg_6_2)
	local var_6_0 = modules.game_textmessage.getStatusLabel()

	if not var_6_0 then
		return
	end

	var_6_0:setVisible(true)
	var_6_0:setColoredText(arg_6_1)
	scheduleEvent(function()
		var_6_0:setVisible(false)
	end, 3000)

	local var_6_1 = modules.game_console.getTabByName("Loot") and "Loot" or "Server Log"

	modules.game_console.addText(arg_6_2, MessageModes.ChannelManagement, var_6_1)
end

function DropTrackerAnalyser.tryAddingMonsterDrop(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4, arg_8_5)
	local var_8_0 = arg_8_1:getId()
	local var_8_1 = DropTrackerAnalyser.trackedItems[var_8_0]
	local var_8_2 = arg_8_1:getPriceValue() and arg_8_1:getPriceValue() or 0

	if not var_8_1 and DropTrackerAnalyser.autoTrackAboveValue == 0 then
		return
	elseif DropTrackerAnalyser.autoTrackAboveValue > 0 and var_8_2 >= DropTrackerAnalyser.autoTrackAboveValue then
		var_8_1 = DropTrackerAnalyser.trackedItems[var_8_0]

		if not var_8_1 then
			DropTrackerAnalyser.trackedItems[var_8_0] = {
				dropCount = 0,
				persistent = false,
				monsterDrop = {},
				recordStartTimestamp = os.time()
			}
			var_8_1 = DropTrackerAnalyser.trackedItems[var_8_0]
		end
	elseif not var_8_1 then
		return
	end

	arg_8_5[#arg_8_5 + 1] = var_8_0
	var_8_1.dropCount = var_8_1.dropCount + arg_8_1:getCount()
	var_8_1.recordStartTimestamp = os.time()
	var_8_1.monsterDrop[#var_8_1.monsterDrop + 1] = {
		monsterName = arg_8_2,
		outfit = arg_8_3,
		time = os.time(),
		count = arg_8_1:getCount()
	}
end

function DropTrackerAnalyser.checkMonsterKilled(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	if table.empty(DropTrackerAnalyser.trackedItems) and DropTrackerAnalyser.autoTrackAboveValue == 0 then
		return true
	end

	DropTrackerAnalyser.autoTrackAboveValue = tonumber(DropTrackerAnalyser.autoTrackAboveValue) or 1

	local var_9_0 = {}

	for iter_9_0, iter_9_1 in pairs(arg_9_3) do
		DropTrackerAnalyser:tryAddingMonsterDrop(iter_9_1, arg_9_1, arg_9_2, arg_9_3, var_9_0)
	end

	if #var_9_0 ~= 0 then
		local var_9_1 = {}
		local var_9_2 = {}
		local var_9_3 = true

		setStringColor(var_9_1, "Valuable loot:", "#f0b400")
		setStringColor(var_9_2, " Valuable loot:", "#f0b400")

		for iter_9_2, iter_9_3 in pairs(var_9_0) do
			local var_9_4 = getItemServerName(iter_9_3)

			if not var_9_3 then
				setStringColor(var_9_1, ",", getItemColor(iter_9_3))
				setStringColor(var_9_2, ",", getItemColor(iter_9_3))
			else
				var_9_3 = false
			end

			setStringColor(var_9_1, " " .. var_9_4, getItemColor(iter_9_3))
			setStringColor(var_9_2, " " .. var_9_4, getItemColor(iter_9_3))
		end

		setStringColor(var_9_1, " dropped by " .. arg_9_1 .. "!", "#f0b400")
		setStringColor(var_9_2, " dropped by " .. arg_9_1 .. "!", "#f0b400")
		DropTrackerAnalyser:sendDropedItems(var_9_1, var_9_2)
	end

	DropTrackerAnalyser:updateWindow()
end

function DropTrackerAnalyser.isInDropTracker(arg_10_0, arg_10_1)
	local var_10_0 = DropTrackerAnalyser.trackedItems[arg_10_1]

	return var_10_0 and var_10_0.persistent
end

function onDropTrackerExtra(arg_11_0)
	local var_11_0 = configPopupWindow.dropButton

	var_11_0:show()
	var_11_0:setText("Drop Tracker Configuration")
	var_11_0.contentPanel.text:setImageSource("/images/game/analyzer/labels/loot-track")

	function var_11_0.onEnter()
		local var_12_0 = var_11_0.contentPanel.target:getText()

		DropTrackerAnalyser.autoTrackAboveValue = tonumber(var_12_0)

		var_11_0:hide()
	end

	var_11_0.contentPanel.target:setText(tonumber(DropTrackerAnalyser.autoTrackAboveValue) or "0")

	function var_11_0.contentPanel.ok.onClick()
		local var_13_0 = var_11_0.contentPanel.target:getText()

		DropTrackerAnalyser.autoTrackAboveValue = tonumber(var_13_0)

		var_11_0:hide()
	end

	function var_11_0.contentPanel.cancel.onClick()
		var_11_0:hide()
	end
end

function DropTrackerAnalyser.loadConfigJson(arg_15_0)
	local var_15_0 = {
		autoTrackAboveValue = 0,
		trackedItems = {}
	}

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_15_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/itemtracking.json"

	if g_resources.fileExists(var_15_1) then
		local var_15_2, var_15_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_15_1))
		end)

		if not var_15_2 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_15_3)
		end

		var_15_0 = var_15_3
	end

	table.clear(DropTrackerAnalyser.trackedItems)

	for iter_15_0, iter_15_1 in pairs(var_15_0.trackedItems) do
		DropTrackerAnalyser.trackedItems[iter_15_1.objectType] = {
			persistent = true,
			monsterDrop = {},
			recordStartTimestamp = iter_15_1.recordStartTimestamp,
			dropCount = iter_15_1.dropCount
		}
	end

	DropTrackerAnalyser.autoTrackAboveValue = var_15_0.autoTrackAboveValue

	DropTrackerAnalyser:updateWindow()
end

function DropTrackerAnalyser.saveConfigJson(arg_17_0)
	local var_17_0 = {
		autoTrackAboveValue = DropTrackerAnalyser.autoTrackAboveValue,
		trackedItems = {}
	}

	for iter_17_0, iter_17_1 in pairs(DropTrackerAnalyser.trackedItems) do
		if iter_17_1.persistent then
			var_17_0.trackedItems[#var_17_0.trackedItems + 1] = {
				dropCount = iter_17_1.dropCount,
				objectType = iter_17_0,
				recordStartTimestamp = iter_17_1.recordStartTimestamp
			}
		end
	end

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_17_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/itemtracking.json"
	local var_17_2, var_17_3 = pcall(function()
		return json.encode(var_17_0, 2)
	end)

	if not var_17_2 then
		return g_logger.error("Error while saving profile DropTracker data. Data won't be saved. Details: " .. var_17_3)
	end

	if var_17_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_17_1, var_17_3)
end

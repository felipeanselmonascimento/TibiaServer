BestiaryTracker = {}
BestiaryTracker.__index = BestiaryTracker
BestiaryTrackerList = {}

local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {}
local var_0_3 = {
	COMPLETATION = 2,
	NAME = 1,
	DESCENDING = 5,
	ASCENDING = 4,
	REMAINING_KILLS = 3
}

function BestiaryTracker.initSortFields()
	if not var_0_0[var_0_3.NAME] and not var_0_0[var_0_3.COMPLETATION] and not var_0_0[var_0_3.REMAINING_KILLS] then
		var_0_0[var_0_3.NAME] = true
		var_0_0[var_0_3.COMPLETATION] = false
		var_0_0[var_0_3.REMAINING_KILLS] = false
		var_0_0[var_0_3.ASCENDING] = true
		var_0_0[var_0_3.DESCENDING] = false
	end
end

function BestiaryTracker.updateWidgetTracker(arg_2_0, arg_2_1)
	if not arg_2_1 then
		return false
	end

	local var_2_0 = arg_2_0[2]
	local var_2_1 = arg_2_0[3]
	local var_2_2 = arg_2_0[4]
	local var_2_3 = arg_2_0[5]
	local var_2_4 = tr("%s / %s", comma_value(var_2_0), comma_value(var_2_1))
	local var_2_5 = tr("%s / %s", comma_value(var_2_0), comma_value(var_2_2))
	local var_2_6 = tr("%s / %s", comma_value(var_2_0), comma_value(var_2_3))
	local var_2_7 = math.min(var_2_0 * 100 / var_2_1, 100)

	if arg_2_1.trackerContainer.killsBar:getTooltip() ~= var_2_4 then
		arg_2_1.trackerContainer.killsBar:setTooltip(var_2_4)
	end

	if arg_2_1.trackerContainer1.killsBar1:getTooltip() ~= var_2_5 then
		arg_2_1.trackerContainer1.killsBar1:setTooltip(var_2_5)
	end

	if arg_2_1.trackerContainer2.killsBar2:getTooltip() ~= var_2_6 then
		arg_2_1.trackerContainer2.killsBar2:setTooltip(var_2_6)
	end

	if arg_2_1.trackerContainer.killsBar:getPercent() ~= var_2_7 then
		arg_2_1.trackerContainer.killsBar:setPercent(var_2_7)
	end

	if var_2_1 < var_2_0 then
		local var_2_8 = math.min((var_2_0 - var_2_1) * 100 / (var_2_2 - var_2_1), 100)

		if arg_2_1.trackerContainer1.killsBar1:getPercent() ~= var_2_8 then
			arg_2_1.trackerContainer1.killsBar1:setPercent(var_2_8)
		end
	end

	if var_2_2 < var_2_0 then
		local var_2_9 = math.min((var_2_0 - var_2_2) * 100 / (var_2_3 - var_2_2), 100)

		if arg_2_1.trackerContainer2.killsBar2:getPercent() ~= var_2_9 then
			arg_2_1.trackerContainer2.killsBar2:setPercent(var_2_9)
		end
	end

	if var_2_3 <= var_2_0 then
		local var_2_10 = "/game_cyclopedia/images/ui/monster-bar-green"
		local var_2_11 = " (fully unlocked)"

		if arg_2_1.trackerContainer.killsBar:getImageSource() ~= var_2_10 then
			arg_2_1.trackerContainer.killsBar:setImageSource(var_2_10)
			arg_2_1.trackerContainer1.killsBar1:setImageSource(var_2_10)
			arg_2_1.trackerContainer2.killsBar2:setImageSource(var_2_10)
		end

		local var_2_12 = arg_2_1.trackerContainer.killsBar:getTooltip()

		if not string.find(var_2_12, var_2_11, 1, true) then
			arg_2_1.trackerContainer.killsBar:setTooltip(var_2_12 .. var_2_11)
			arg_2_1.trackerContainer1.killsBar1:setTooltip(arg_2_1.trackerContainer1.killsBar1:getTooltip() .. var_2_11)
			arg_2_1.trackerContainer2.killsBar2:setTooltip(arg_2_1.trackerContainer2.killsBar2:getTooltip() .. var_2_11)
		end
	end

	local var_2_13 = comma_value(var_2_0)

	if arg_2_1.trackerContainer1.countLabel:getText() ~= var_2_13 then
		arg_2_1.trackerContainer1.countLabel:setText(var_2_13)
	end

	return true
end

function BestiaryTracker.updateWidgetShowTracker(arg_3_0, arg_3_1)
	local var_3_0 = arg_3_1[arg_3_0[1]]

	if not var_3_0 then
		g_logger.warning("[BestiaryTracker]: failed to get outfit for Race " .. arg_3_0[1])

		return false
	end

	local var_3_1 = g_ui.createWidget("BestiPanel", bestiaryTrackerWindow.contentsPanel)

	var_3_1.creature:setOutfit({
		type = var_3_0[2],
		auxType = var_3_0[3],
		head = var_3_0[4],
		body = var_3_0[5],
		legs = var_3_0[6],
		feet = var_3_0[7],
		addons = var_3_0[8]
	})
	var_3_1.creature:setAnimate(true)

	local var_3_2 = string.capitalize(var_3_0[1])

	var_3_1.bossName:setText(short_text(var_3_2, 16))
	var_3_1.redirect:setId(arg_3_0[1])
	var_3_1:setId(arg_3_0[1])

	if #var_3_2 >= 16 then
		var_3_1.bossName:setTooltip(var_3_2)
	end

	local var_3_3 = arg_3_0[2]
	local var_3_4 = arg_3_0[3]
	local var_3_5 = arg_3_0[4]
	local var_3_6 = arg_3_0[5]

	var_3_1.trackerContainer.killsBar:setTooltip(tr("%s / %s", comma_value(var_3_3), comma_value(var_3_4)))
	var_3_1.trackerContainer1.killsBar1:setTooltip(tr("%s / %s", comma_value(var_3_3), comma_value(var_3_5)))
	var_3_1.trackerContainer2.killsBar2:setTooltip(tr("%s / %s", comma_value(var_3_3), comma_value(var_3_6)))

	local var_3_7 = math.min(var_3_3 * 100 / var_3_4, 100)

	var_3_1.trackerContainer.killsBar:setPercent(var_3_7)

	if var_3_4 < var_3_3 then
		local var_3_8 = math.min((var_3_3 - var_3_4) * 100 / (var_3_5 - var_3_4), 100)

		var_3_1.trackerContainer1.killsBar1:setPercent(var_3_8)
	end

	if var_3_5 < var_3_3 then
		local var_3_9 = math.min((var_3_3 - var_3_5) * 100 / (var_3_6 - var_3_5), 100)

		var_3_1.trackerContainer2.killsBar2:setPercent(var_3_9)
	end

	if var_3_6 <= var_3_3 then
		var_3_1.trackerContainer.killsBar:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
		var_3_1.trackerContainer1.killsBar1:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
		var_3_1.trackerContainer2.killsBar2:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
		var_3_1.trackerContainer.killsBar:setTooltip(var_3_1.trackerContainer.killsBar:getTooltip() .. " (fully unlocked)")
		var_3_1.trackerContainer1.killsBar1:setTooltip(var_3_1.trackerContainer1.killsBar1:getTooltip() .. " (fully unlocked)")
		var_3_1.trackerContainer2.killsBar2:setTooltip(var_3_1.trackerContainer2.killsBar2:getTooltip() .. " (fully unlocked)")
	end

	var_3_1.trackerContainer1.countLabel:setText(comma_value(var_3_3))

	function var_3_1.onMouseRelease(arg_4_0, arg_4_1, arg_4_2)
		if arg_4_0:containsPoint(arg_4_1) and arg_4_2 == MouseRightButton then
			local var_4_0 = g_ui.createWidget("PopupMenu")

			var_4_0:setGameMenu(true)

			local var_4_1 = tr("Stop tracking \"%s\"", var_3_2)

			var_4_0:addOption(tr(var_4_1), function()
				modules.game_cyclopedia.Bestiary.onTrackMonster(false, arg_3_0[1])
			end)
			var_4_0:display(arg_4_1)
		end
	end

	return true
end

function BestiaryTracker.updateTrackerList()
	local var_6_0 = g_things.getMonsterList()

	table.sort(BestiaryTrackerList, function(arg_7_0, arg_7_1)
		local var_7_0 = var_6_0[arg_7_0[1]][1]
		local var_7_1 = var_6_0[arg_7_1[1]][1]
		local var_7_2 = arg_7_0[5] - arg_7_0[2]
		local var_7_3 = arg_7_1[5] - arg_7_1[2]
		local var_7_4 = arg_7_0[2] / arg_7_0[5] * 100
		local var_7_5 = arg_7_1[2] / arg_7_1[5] * 100

		if var_0_0[var_0_3.NAME] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_7_0 < var_7_1
			else
				return var_7_1 < var_7_0
			end
		end

		if var_0_0[var_0_3.COMPLETATION] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_7_4 < var_7_5
			else
				return var_7_5 < var_7_4
			end
		end

		if var_0_0[var_0_3.REMAINING_KILLS] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_7_2 < var_7_3
			else
				return var_7_3 < var_7_2
			end
		end
	end)

	for iter_6_0, iter_6_1 in ipairs(BestiaryTrackerList) do
		local var_6_1 = bestiaryTrackerWindow.contentsPanel:getChildById(iter_6_1[1])

		if var_6_1 and bestiaryTrackerWindow.contentsPanel:getChildIndex(var_6_1) ~= iter_6_0 then
			bestiaryTrackerWindow.contentsPanel:moveChildToIndex(var_6_1, iter_6_0)
		end
	end

	for iter_6_2, iter_6_3 in pairs(BestiaryTrackerList) do
		local var_6_2 = bestiaryTrackerWindow.contentsPanel:getChildById(iter_6_3[1])

		BestiaryTracker.updateWidgetTracker(iter_6_3, var_6_2)
	end
end

function BestiaryTracker.showTrackerData(arg_8_0)
	if BestiaryTrackerList and #BestiaryTrackerList == bestiaryTrackerWindow.contentsPanel:getChildCount() and not arg_8_0 then
		BestiaryTracker.updateTrackerList()

		return
	end

	bestiaryTrackerWindow.contentsPanel:destroyChildren()

	if not BestiaryTrackerList or #BestiaryTrackerList == 0 then
		return
	end

	local var_8_0 = g_things.getMonsterList()

	table.sort(BestiaryTrackerList, function(arg_9_0, arg_9_1)
		local var_9_0 = var_8_0[arg_9_0[1]][1]
		local var_9_1 = var_8_0[arg_9_1[1]][1]
		local var_9_2 = arg_9_0[5] - arg_9_0[2]
		local var_9_3 = arg_9_1[5] - arg_9_1[2]
		local var_9_4 = arg_9_0[2] / arg_9_0[5] * 100
		local var_9_5 = arg_9_1[2] / arg_9_1[5] * 100

		if var_0_0[var_0_3.NAME] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_9_0 < var_9_1
			else
				return var_9_1 < var_9_0
			end
		end

		if var_0_0[var_0_3.COMPLETATION] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_9_4 < var_9_5
			else
				return var_9_5 < var_9_4
			end
		end

		if var_0_0[var_0_3.REMAINING_KILLS] then
			if var_0_0[var_0_3.ASCENDING] then
				return var_9_2 < var_9_3
			else
				return var_9_3 < var_9_2
			end
		end
	end)

	for iter_8_0, iter_8_1 in pairs(BestiaryTrackerList) do
		BestiaryTracker.updateWidgetShowTracker(iter_8_1, var_8_0)
	end
end

function BestiaryTracker.onRedirect(arg_10_0, arg_10_1)
	modules.game_cyclopedia.Cyclopedia.open()
	modules.game_cyclopedia.onOptionChange(modules.game_cyclopedia.cyclopediaOptionsPanel:recursiveGetChildById("2"))

	if arg_10_1 then
		g_game.bestiaryMonsterData(tonumber(arg_10_0:getId()))
		scheduleEvent(function()
			modules.game_cyclopedia.Bestiary.setupBackTrackerButton()
		end, 300)
	end
end

function BestiaryTracker.onSideButtonRedirect()
	modules.game_cyclopedia.Cyclopedia.open()
	modules.game_cyclopedia.onOptionChange(modules.game_cyclopedia.cyclopediaOptionsPanel:recursiveGetChildById("2"))
end

function BestiaryTracker.showSortOptions()
	local var_13_0 = g_ui.createWidget("PopupMenu")

	var_13_0:setGameMenu(true)
	var_13_0:addCheckBoxOption(tr("Sort by name"), function()
		BestiaryTracker.selectFirstSection(var_0_3.NAME)
	end, "", var_0_0[var_0_3.NAME])
	var_13_0:addCheckBoxOption(tr("Sort by completion percentage"), function()
		BestiaryTracker.selectFirstSection(var_0_3.COMPLETATION)
	end, "", var_0_0[var_0_3.COMPLETATION])
	var_13_0:addCheckBoxOption(tr("Sort by remaining kills"), function()
		BestiaryTracker.selectFirstSection(var_0_3.REMAINING_KILLS)
	end, "", var_0_0[var_0_3.REMAINING_KILLS])
	var_13_0:addSeparator()
	var_13_0:addCheckBoxOption(tr("Sort ascending"), function()
		BestiaryTracker.selectSecondSection(var_0_3.ASCENDING)
	end, "", var_0_0[var_0_3.ASCENDING])
	var_13_0:addCheckBoxOption(tr("Sort descending"), function()
		BestiaryTracker.selectSecondSection(var_0_3.DESCENDING)
	end, "", var_0_0[var_0_3.DESCENDING])
	var_13_0:display(g_window.getMousePosition())
end

function BestiaryTracker.selectFirstSection(arg_19_0)
	if arg_19_0 == var_0_3.NAME and var_0_0[var_0_3.NAME] == true or arg_19_0 == var_0_3.COMPLETATION and var_0_0[var_0_3.COMPLETATION] == true or arg_19_0 == var_0_3.REMAINING_KILLS and var_0_0[var_0_3.REMAINING_KILLS] == true then
		return
	end

	var_0_0[var_0_3.NAME] = false
	var_0_0[var_0_3.COMPLETATION] = false
	var_0_0[var_0_3.REMAINING_KILLS] = false
	var_0_0[arg_19_0] = true

	BestiaryTracker.showTrackerData(true)
end

function BestiaryTracker.selectSecondSection(arg_20_0)
	if arg_20_0 == var_0_3.ASCENDING and var_0_0[var_0_3.ASCENDING] == true or arg_20_0 == var_0_3.DESCENDING and var_0_0[var_0_3.DESCENDING] == true then
		return
	end

	var_0_0[var_0_3.ASCENDING] = false
	var_0_0[var_0_3.DESCENDING] = false
	var_0_0[arg_20_0] = true

	BestiaryTracker.showTrackerData(true)
end

function BestiaryTracker.onLogout()
	local var_21_0 = {
		sortKey = "completion",
		sortOrder = "ascending",
		contentHeight = bestiaryTrackerWindow:getHeight(),
		contentMaximized = not bestiaryTrackerWindow.minimizeButton:isOn()
	}

	if var_0_0[var_0_3.NAME] then
		var_21_0.sortKey = "name"
	elseif var_0_0[var_0_3.COMPLETATION] then
		var_21_0.sortKey = "completion"
	elseif var_0_0[var_0_3.REMAINING_KILLS] then
		var_21_0.sortKey = "remaining"
	end

	if var_0_0[var_0_3.ASCENDING] then
		var_21_0.sortOrder = "ascending"
	else
		var_21_0.sortOrder = "descending"
	end

	modules.game_sidebars.setBestiaryTrackerOptions(var_21_0)
end

function BestiaryTracker.onLogin(arg_22_0)
	if not arg_22_0.sortOrder then
		arg_22_0.sortOrder = "ascending"
	end

	if not arg_22_0.sortKey then
		arg_22_0.sortKey = "name"
	end

	var_0_0[var_0_3.ASCENDING] = false
	var_0_0[var_0_3.DESCENDING] = false
	var_0_0[var_0_3.NAME] = false
	var_0_0[var_0_3.COMPLETATION] = false
	var_0_0[var_0_3.REMAINING_KILLS] = false

	if arg_22_0.sortOrder == "ascending" then
		var_0_0[var_0_3.ASCENDING] = true
	else
		var_0_0[var_0_3.DESCENDING] = true
	end

	if arg_22_0.sortKey == "name" then
		var_0_0[var_0_3.NAME] = true
	elseif arg_22_0.sortKey == "completion" then
		var_0_0[var_0_3.COMPLETATION] = true
	else
		var_0_0[var_0_3.REMAINING_KILLS] = true
	end

	BestiaryTracker.updateTrackerList()
end

function BestiaryTracker.getBestiaryCount()
	return BestiaryTrackerList and #BestiaryTrackerList or 0
end

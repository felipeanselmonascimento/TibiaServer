BattlePassTracker = {}
BattlePassTracker.__index = BattlePassTracker

local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {
	NAME = 3,
	PROGRESS = 2,
	TYPE = 1
}
local var_0_3 = {
	SHOW_10 = 1,
	SHOW_ALL = 2
}
local var_0_4 = false

function BattlePassTracker.initSortFields()
	if not var_0_0[var_0_2.TYPE] and not var_0_0[var_0_2.PROGRESS] and not var_0_0[var_0_2.NAME] then
		var_0_0[var_0_2.TYPE] = true
		var_0_0[var_0_2.PROGRESS] = false
		var_0_0[var_0_2.NAME] = false
		var_0_1[var_0_3.SHOW_10] = true
		var_0_1[var_0_3.SHOW_ALL] = false
		var_0_4 = false
	end
end

function BattlePassTracker.syncSettingsToCpp()
	local var_2_0 = 1

	if var_0_0[var_0_2.TYPE] then
		var_2_0 = 1
	elseif var_0_0[var_0_2.PROGRESS] then
		var_2_0 = 2
	elseif var_0_0[var_0_2.NAME] then
		var_2_0 = 3
	end

	local var_2_1 = 10

	if var_0_1[var_0_3.SHOW_ALL] then
		var_2_1 = 0
	end

	setBattlePassTrackerSortType(var_2_0)
	setBattlePassTrackerMissionLimit(var_2_1)
	setBattlePassTrackerShowCompleted(var_0_4)
end

function BattlePassTracker.init()
	BattlePassTracker.initSortFields()
	BattlePassTracker.syncSettingsToCpp()
end

function BattlePassTracker.terminate()
	if battlepassTrackerWindow then
		battlepassTrackerWindow:destroy()

		battlepassTrackerWindow = nil
	end
end

function BattlePassTracker.onClose()
	return
end

function BattlePassTracker.toggle()
	if not battlepassTrackerWindow then
		return
	end

	if isBattlePassRunning and not isBattlePassRunning() then
		if battlepassTrackerWindow:isVisible() then
			battlepassTrackerWindow:close()
		end

		return
	end

	if battlepassTrackerWindow:isVisible() then
		battlepassTrackerWindow:close()
	else
		battlepassTrackerWindow:open()

		if m_interface.addToPanels(battlepassTrackerWindow) then
			battlepassTrackerWindow:getParent():moveChildToIndex(battlepassTrackerWindow, #battlepassTrackerWindow:getParent():getChildren())
		end
	end
end

function BattlePassTracker.isVisible()
	return battlepassTrackerWindow and battlepassTrackerWindow:isVisible()
end

function BattlePassTracker.updateTrackerHeight(arg_8_0, arg_8_1, arg_8_2)
	if not battlepassTrackerWindow then
		return
	end

	battlepassTrackerWindow:setContentMinimumHeight(80)
	battlepassTrackerWindow:setContentMaximumHeight(800)
end

function BattlePassTracker.resetWindow()
	if not battlepassTrackerWindow then
		return
	end

	local var_9_0 = battlepassTrackerWindow:recursiveGetChildById("levelLabel")

	if var_9_0 then
		var_9_0:setText("0")
	end

	for iter_9_0 = 1, 2 do
		local var_9_1 = battlepassTrackerWindow:recursiveGetChildById("dailySlot" .. iter_9_0)

		if var_9_1 then
			var_9_1:setVisible(false)
		end
	end

	for iter_9_1 = 1, 38 do
		local var_9_2 = battlepassTrackerWindow:recursiveGetChildById("generalSlot" .. iter_9_1)

		if var_9_2 then
			var_9_2:setVisible(false)
		end
	end

	for iter_9_2 = 1, 10 do
		local var_9_3 = battlepassTrackerWindow:recursiveGetChildById("completedSlot" .. iter_9_2)

		if var_9_3 then
			var_9_3:setVisible(false)
		end
	end

	local var_9_4 = battlepassTrackerWindow:recursiveGetChildById("completedSeparator")

	if var_9_4 then
		var_9_4:setVisible(false)
	end

	local var_9_5 = battlepassTrackerWindow:recursiveGetChildById("completedLabel")

	if var_9_5 then
		var_9_5:setVisible(false)
	end

	local var_9_6 = battlepassTrackerWindow:recursiveGetChildById("completedSeparator2")

	if var_9_6 then
		var_9_6:setVisible(false)
	end
end

function BattlePassTracker.onOpenBattlePass()
	if isBattlePassRunning and not isBattlePassRunning() then
		return
	end

	if g_game and g_game.requestBattlePass then
		g_game.requestBattlePass(0)
	end
end

function BattlePassTracker.showSortOptions()
	BattlePassTracker.initSortFields()

	local var_11_0 = g_ui.createWidget("PopupMenu")

	var_11_0:setGameMenu(true)
	var_11_0:addCheckBoxOption(tr("Sort by Type"), function()
		BattlePassTracker.selectSortType(var_0_2.TYPE)
	end, "", var_0_0[var_0_2.TYPE])
	var_11_0:addCheckBoxOption(tr("Sort by Progress"), function()
		BattlePassTracker.selectSortType(var_0_2.PROGRESS)
	end, "", var_0_0[var_0_2.PROGRESS])
	var_11_0:addCheckBoxOption(tr("Sort by Name"), function()
		BattlePassTracker.selectSortType(var_0_2.NAME)
	end, "", var_0_0[var_0_2.NAME])
	var_11_0:addSeparator()
	var_11_0:addCheckBoxOption(tr("Show only 10 missions"), function()
		BattlePassTracker.selectFilterType(var_0_3.SHOW_10)
	end, "", var_0_1[var_0_3.SHOW_10])
	var_11_0:addCheckBoxOption(tr("Show all missions"), function()
		BattlePassTracker.selectFilterType(var_0_3.SHOW_ALL)
	end, "", var_0_1[var_0_3.SHOW_ALL])
	var_11_0:addSeparator()
	var_11_0:addCheckBoxOption(tr("Show completed missions"), function()
		BattlePassTracker.toggleShowCompleted()
	end, "", var_0_4)
	var_11_0:display(g_window.getMousePosition())
end

function BattlePassTracker.selectSortType(arg_18_0)
	if var_0_0[arg_18_0] == true then
		return
	end

	var_0_0[var_0_2.TYPE] = false
	var_0_0[var_0_2.PROGRESS] = false
	var_0_0[var_0_2.NAME] = false
	var_0_0[arg_18_0] = true

	BattlePassTracker.refreshTracker()
end

function BattlePassTracker.selectFilterType(arg_19_0)
	if var_0_1[arg_19_0] == true then
		return
	end

	var_0_1[var_0_3.SHOW_10] = false
	var_0_1[var_0_3.SHOW_ALL] = false
	var_0_1[arg_19_0] = true

	BattlePassTracker.refreshTracker()
end

function BattlePassTracker.toggleShowCompleted()
	var_0_4 = not var_0_4

	BattlePassTracker.refreshTracker()
end

function BattlePassTracker.refreshTracker()
	local var_21_0 = 1

	if var_0_0[var_0_2.TYPE] then
		var_21_0 = 1
	elseif var_0_0[var_0_2.PROGRESS] then
		var_21_0 = 2
	elseif var_0_0[var_0_2.NAME] then
		var_21_0 = 3
	end

	local var_21_1 = 10

	if var_0_1[var_0_3.SHOW_ALL] then
		var_21_1 = 0
	end

	setBattlePassTrackerSortType(var_21_0)
	setBattlePassTrackerMissionLimit(var_21_1)
	setBattlePassTrackerShowCompleted(var_0_4)
	updateBattlePassTracker()
end

function BattlePassTracker.onLogout()
	local var_22_0 = {
		showCompleted = false,
		filterType = "show10",
		sortType = "type",
		contentHeight = battlepassTrackerWindow and battlepassTrackerWindow:getHeight() or 80,
		contentMaximized = battlepassTrackerWindow and not battlepassTrackerWindow.minimizeButton:isOn() or true
	}

	if var_0_0[var_0_2.TYPE] then
		var_22_0.sortType = "type"
	elseif var_0_0[var_0_2.PROGRESS] then
		var_22_0.sortType = "progress"
	elseif var_0_0[var_0_2.NAME] then
		var_22_0.sortType = "name"
	end

	if var_0_1[var_0_3.SHOW_10] then
		var_22_0.filterType = "show10"
	else
		var_22_0.filterType = "showall"
	end

	var_22_0.showCompleted = var_0_4

	modules.game_sidebars.setBattlePassTrackerOptions(var_22_0)
end

function BattlePassTracker.onLogin(arg_23_0)
	arg_23_0 = arg_23_0 or {}

	if not arg_23_0.sortType then
		arg_23_0.sortType = "type"
	end

	if not arg_23_0.filterType then
		arg_23_0.filterType = "show10"
	end

	if arg_23_0.showCompleted == nil then
		arg_23_0.showCompleted = false
	end

	var_0_0[var_0_2.TYPE] = false
	var_0_0[var_0_2.PROGRESS] = false
	var_0_0[var_0_2.NAME] = false
	var_0_1[var_0_3.SHOW_10] = false
	var_0_1[var_0_3.SHOW_ALL] = false

	if arg_23_0.sortType == "type" then
		var_0_0[var_0_2.TYPE] = true
	elseif arg_23_0.sortType == "progress" then
		var_0_0[var_0_2.PROGRESS] = true
	elseif arg_23_0.sortType == "name" then
		var_0_0[var_0_2.NAME] = true
	else
		var_0_0[var_0_2.TYPE] = true
	end

	if arg_23_0.filterType == "show10" then
		var_0_1[var_0_3.SHOW_10] = true
	else
		var_0_1[var_0_3.SHOW_ALL] = true
	end

	var_0_4 = arg_23_0.showCompleted or false

	BattlePassTracker.syncSettingsToCpp()
end

BattleClass = {}
BattleClass.__index = BattleClass

function BattleClass.create(arg_1_0)
	return setmetatable({
		showFilters = true,
		secondary = false,
		name = "",
		sortType = {
			[1] = "byAgeAscending",
			[2] = "byAgeAscending"
		}
	}, BattleClass)
end

function BattleClass.createButton(arg_2_0)
	local var_2_0 = g_ui.createWidget("BattleButton", arg_2_0.panel)

	var_2_0:hide()

	var_2_0.onMouseRelease = onBattleButtonMouseRelease

	table.insert(arg_2_0.buttons, var_2_0)
end

function BattleClass.removeButton(arg_3_0)
	local var_3_0 = arg_3_0.buttons[#arg_3_0.buttons]

	if var_3_0 then
		var_3_0:destroy()

		local var_3_1

		table.remove(arg_3_0.buttons, #arg_3_0.buttons)
	end
end

function BattleClass.configure(arg_4_0, arg_4_1, arg_4_2)
	if not arg_4_2 then
		arg_4_0.window = g_ui.createWidget("BattleWindow", m_interface.getContainerPanel())

		arg_4_0.window:setId("BattleWindow_" .. arg_4_1)

		arg_4_0.window.battle = arg_4_0

		arg_4_0.window:setup()
		arg_4_0.window:close()
	else
		arg_4_0.window = arg_4_2
	end

	arg_4_0.window.instance = arg_4_1 - 1
	arg_4_0.window.bid = arg_4_1

	arg_4_0.window:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})

	local var_4_0 = arg_4_0.window:recursiveGetChildById("battlePanel")

	var_4_0:setFilter("hideOffScreen", true)

	function var_4_0.createButton()
		local var_5_0 = g_ui.createWidget("BattleButton", var_4_0)

		var_5_0:hide()

		var_5_0.onMouseRelease = onBattleButtonMouseRelease
	end

	arg_4_0.panel = var_4_0

	local var_4_1 = arg_4_0.window:recursiveGetChildById("filterPanel")

	arg_4_0.toggleFilterButton = arg_4_0.window:recursiveGetChildById("toggleFilterButton")

	local var_4_2 = var_4_1.buttons

	if var_4_2 then
		var_4_2.bid = arg_4_1
	end

	if isHidingFilters() then
		hideFilterPanel()
	end

	local var_4_3 = var_4_1.sortPanel.sortTypeBox
	local var_4_4 = var_4_1.sortPanel.sortOrderBox

	var_4_3:setVisible(false)
	var_4_4:setVisible(false)

	arg_4_0.filterPanel = var_4_1

	arg_4_0.window:setContentMinimumHeight(86)
	var_4_3:addOption("Name", "name")
	var_4_3:addOption("Distance", "distance")
	var_4_3:addOption("Total age", "age")
	var_4_3:addOption("Screen age", "screenage")
	var_4_3:addOption("Health", "health")

	function arg_4_0.window.onMouseRelease(arg_6_0, arg_6_1, arg_6_2)
		if arg_6_2 == MouseRightButton and not g_mouse.isPressed(MouseLeftButton) then
			local var_6_0 = arg_6_0:recursiveGetChildByPos(arg_6_1)

			if var_6_0 and var_6_0:getClassName() == "UIRealCreatureButton" then
				return
			end

			modules.game_battle.filterPopUp(arg_4_0.window)
		end
	end

	arg_4_0.window:setup()
end

function BattleClass.setSecondary(arg_7_0, arg_7_1)
	arg_7_0.secondary = arg_7_1

	arg_7_0.window:setIcon("/images/icons/icon-battlelist" .. (arg_7_1 and "-secondary-widget" or ""))
end

function BattleClass.getWindow(arg_8_0)
	return arg_8_0.window
end

function BattleClass.getToggleFilterButton(arg_9_0)
	return arg_9_0.toggleFilterButton
end

function BattleClass.getFilterPanel(arg_10_0)
	return arg_10_0.filterPanel
end

function BattleClass.showBattle(arg_11_0)
	if arg_11_0.window:isVisible() then
		return false
	end

	arg_11_0.window:setContentMinimumHeight(86)
	arg_11_0.window:open()

	return true
end

function BattleClass.close(arg_12_0)
	arg_12_0.window:close()

	return true
end

function BattleClass.onFilterPopup(arg_13_0)
	local var_13_0 = g_ui.createWidget("PopupMenu")

	var_13_0:setGameMenu(true)
	var_13_0:addOption(tr("Edit Name"), function()
		arg_13_0:displayEditName()
	end)
	var_13_0:addOption(tr("Open secondary battle list"), function()
		addBattleWindow()
	end)

	if arg_13_0.secondary then
		var_13_0:addOption(tr("Set as primary battle list"), function()
			arg_13_0:setSecondary(true)
			arg_13_0:setSecondary(false)
		end)
	end

	var_13_0:addSeparator()
	var_13_0:addCheckBoxOption(tr("Sort Ascending by Display Time"), function()
		arg_13_0.panel:setSortType("byAgeAscending")

		arg_13_0.sortType[1] = "byAgeAscending"
	end, "", arg_13_0.sortType[1] == "byAgeAscending")
	var_13_0:addCheckBoxOption(tr("Sort Descending by Display Time"), function()
		arg_13_0.panel:setSortType("byAgeDescending")

		arg_13_0.sortType[1] = "byAgeDescending"
	end, "", arg_13_0.sortType[1] == "byAgeDescending")
	var_13_0:addCheckBoxOption(tr("Sort Ascending by Distance"), function()
		arg_13_0.panel:setSortType("byDistanceAscending")

		arg_13_0.sortType[1] = "byDistanceAscending"
	end, "", arg_13_0.sortType[1] == "byDistanceAscending")
	var_13_0:addCheckBoxOption(tr("Sort Descending by Distance"), function()
		arg_13_0.panel:setSortType("byDistanceDescending")

		arg_13_0.sortType[1] = "byDistanceDescending"
	end, "", arg_13_0.sortType[1] == "byDistanceDescending")
	var_13_0:addCheckBoxOption(tr("Sort Ascending by Hit Points"), function()
		arg_13_0.panel:setSortType("byHitpointsAscending")

		arg_13_0.sortType[1] = "byHitpointsAscending"
	end, "", arg_13_0.sortType[1] == "byHitpointsAscending")
	var_13_0:addCheckBoxOption(tr("Sort Descending by Hit Points"), function()
		arg_13_0.panel:setSortType("byHitpointsDescending")

		arg_13_0.sortType[1] = "byHitpointsDescending"
	end, "", arg_13_0.sortType[1] == "byHitpointsDescending")
	var_13_0:addCheckBoxOption(tr("Sort Ascending by Name"), function()
		arg_13_0.panel:setSortType("byNameAscending")

		arg_13_0.sortType[1] = "byNameAscending"
	end, "", arg_13_0.sortType[1] == "byNameAscending")
	var_13_0:addCheckBoxOption(tr("Sort Descending by Name"), function()
		arg_13_0.panel:setSortType("byNameDescending")

		arg_13_0.sortType[1] = "byNameDescending"
	end, "", arg_13_0.sortType[1] == "byNameDescending")
	var_13_0:display(g_window.getMousePosition())
end

function BattleClass.displayEditName(arg_25_0)
	if editNameBattleWindow then
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	editNameBattleWindow = g_ui.displayUI("newName")

	local function var_25_0()
		editNameBattleWindow:hide()
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	local function var_25_1()
		local var_27_0 = editNameBattleWindow.contentPanel.newName:getText()

		arg_25_0:setName(var_27_0)
		editNameBattleWindow:hide()
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	editNameBattleWindow.onEscape = var_25_0
	editNameBattleWindow.onEnter = var_25_1

	editNameBattleWindow.contentPanel.newName:focus()
	editNameBattleWindow.contentPanel.newName:setText(arg_25_0.name)

	editNameBattleWindow.contentPanel.cancel.onClick = var_25_0
	editNameBattleWindow.contentPanel.ok.onClick = var_25_1
end

function BattleClass.registerInSideBars(arg_28_0)
	local var_28_0 = {
		isPartyView = false,
		battleListFilters = {},
		battleListSortOrder = arg_28_0.sortType,
		contentHeight = arg_28_0.window.minimizeButton:isOn() and 140 or arg_28_0.window:getHeight(),
		contentMaximized = not arg_28_0.window.minimizeButton:isOn(),
		isPrimary = not arg_28_0.secondary,
		name = arg_28_0.name,
		showFilters = arg_28_0.showFilters
	}
	local var_28_1 = not arg_28_0.filterPanel.buttons.showPlayers:isChecked()
	local var_28_2 = not arg_28_0.filterPanel.buttons.showNPCs:isChecked()
	local var_28_3 = not arg_28_0.filterPanel.buttons.showMonsters:isChecked()
	local var_28_4 = not arg_28_0.filterPanel.buttons.showNonSkulled:isChecked()
	local var_28_5 = not arg_28_0.filterPanel.buttons.showParty:isChecked()
	local var_28_6 = not arg_28_0.filterPanel.buttons.showKnights:isChecked()
	local var_28_7 = not arg_28_0.filterPanel.buttons.showPaladins:isChecked()
	local var_28_8 = not arg_28_0.filterPanel.buttons.showDruids:isChecked()
	local var_28_9 = not arg_28_0.filterPanel.buttons.showSorcerers:isChecked()
	local var_28_10 = not arg_28_0.filterPanel.buttons.showMonks:isChecked()
	local var_28_11 = not arg_28_0.filterPanel.buttons.showSummons:isChecked()
	local var_28_12 = not arg_28_0.filterPanel.buttons.showOwnGuilds:isChecked()

	if var_28_6 then
		table.insert(var_28_0.battleListFilters, "hideKnights")
	end

	if var_28_7 then
		table.insert(var_28_0.battleListFilters, "hidePaladins")
	end

	if var_28_8 then
		table.insert(var_28_0.battleListFilters, "hideDruids")
	end

	if var_28_9 then
		table.insert(var_28_0.battleListFilters, "hideSorcerers")
	end

	if var_28_10 then
		table.insert(var_28_0.battleListFilters, "hideMonks")
	end

	if var_28_1 then
		table.insert(var_28_0.battleListFilters, "hidePlayers")
	end

	if var_28_2 then
		table.insert(var_28_0.battleListFilters, "hideNPCs")
	end

	if var_28_3 then
		table.insert(var_28_0.battleListFilters, "hideMonsters")
	end

	if var_28_4 then
		table.insert(var_28_0.battleListFilters, "hideNonSkulled")
	end

	if var_28_5 then
		table.insert(var_28_0.battleListFilters, "hideParty")
	end

	if var_28_12 then
		table.insert(var_28_0.battleListFilters, "hideOwnGuilds")
	end

	if var_28_11 then
		table.insert(var_28_0.battleListFilters, "hideSummons")
	end

	modules.game_sidebars.registerBattleWindow(tostring(arg_28_0.window.bid - 1), var_28_0)
end

function BattleClass.setName(arg_29_0, arg_29_1)
	arg_29_0.name = arg_29_1

	if arg_29_1 ~= "" then
		arg_29_0.window:setText(arg_29_1)
	else
		arg_29_0.window:setText(tr("Battle List"))
	end
end

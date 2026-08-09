if not PartyClass then
	PartyClass = {}
	PartyClass.__index = PartyClass
end

PartyClass.ageNumber = 1
PartyClass.window = nil
PartyClass.ages = {}
PartyClass.secondary = false
PartyClass.showFilters = true
PartyClass.panel = nil
PartyClass.filterPanel = nil
PartyClass.toggleFilterButton = nil
PartyClass.name = ""
PartyClass.sortType = {
	[1] = "byAgeAscending",
	[2] = "byAgeAscending"
}
PartyClass.sortData = {}
PartyClass.spectators = {}
PartyClass.players = {}

function PartyClass.configure(arg_1_0)
	PartyClass.ageNumber = 1
	PartyClass.window = nil
	PartyClass.ages = {}
	PartyClass.secondary = false
	PartyClass.showFilters = true
	PartyClass.panel = nil
	PartyClass.filterPanel = nil
	PartyClass.toggleFilterButton = nil
	PartyClass.name = ""
	PartyClass.players = {}
	PartyClass.sortType = {
		[1] = "byAgeAscending",
		[2] = "byAgeAscending"
	}
end

function PartyClass.setup(arg_2_0, arg_2_1, arg_2_2)
	if not arg_2_2 then
		PartyClass.window = g_ui.createWidget("partyList", m_interface.getContainerPanel())

		PartyClass.window:setId("PartyWindow_" .. arg_2_1)
		PartyClass.window:close()
	else
		PartyClass.window = arg_2_2
	end

	PartyClass.window.instance = arg_2_1 - 1
	PartyClass.window.bid = arg_2_1

	PartyClass.window:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})

	local var_2_0 = PartyClass.window:recursiveGetChildById("partyPanel")

	var_2_0:setId("partyPanel_" .. arg_2_1)

	function var_2_0.createButton()
		local var_3_0 = g_ui.createWidget("BattleButton", var_2_0)

		var_3_0:toggleManaBar(true)
		var_3_0:setHeight(26)
		var_3_0:hide()

		var_3_0.onMouseRelease = modules.game_battle.onBattleButtonMouseRelease
	end

	PartyClass.panel = var_2_0

	PartyClass.panel:setIsParty(true)

	local var_2_1 = PartyClass.window:recursiveGetChildById("filterPanel")
	local var_2_2 = PartyClass.window:recursiveGetChildById("toggleFilterButton")

	PartyClass.toggleFilterButton = var_2_2

	local var_2_3 = var_2_1.sortPanel.sortTypeBox
	local var_2_4 = var_2_1.sortPanel.sortOrderBox

	var_2_3:setVisible(false)
	var_2_4:setVisible(false)

	PartyClass.filterPanel = var_2_1

	PartyClass.window:setContentMinimumHeight(56)
	var_2_3:addOption("Name", "name")
	var_2_3:addOption("Distance", "distance")
	var_2_3:addOption("Total age", "age")
	var_2_3:addOption("Screen age", "screenage")
	var_2_3:addOption("Health", "health")
	var_2_4:addOption("Asc.", "asc")
	var_2_4:addOption("Desc.", "desc")

	function PartyClass.window.onMouseRelease(arg_4_0, arg_4_1, arg_4_2)
		if arg_4_2 == MouseRightButton and not g_mouse.isPressed(MouseLeftButton) then
			local var_4_0 = arg_4_0:recursiveGetChildByPos(arg_4_1)

			if var_4_0 and var_4_0:getClassName() == "UIRealCreatureButton" then
				return
			end

			PartyClass:onFilterPopup()
		end
	end

	PartyClass.window:setup()
end

function PartyClass.getWindow(arg_5_0)
	return PartyClass.window
end

function PartyClass.getButtons(arg_6_0)
	return PartyClass.buttons
end

function PartyClass.getToggleFilterButton(arg_7_0)
	return PartyClass.toggleFilterButton
end

function PartyClass.getFilterPanel(arg_8_0)
	return PartyClass.filterPanel
end

function PartyClass.onFilterPopup(arg_9_0)
	local var_9_0 = g_ui.createWidget("PopupMenu")

	var_9_0:setGameMenu(true)
	var_9_0:addOption(tr("Edit Name"), function()
		arg_9_0:displayEditName()
	end)
	var_9_0:addSeparator()
	var_9_0:addCheckBoxOption(tr("Sort Ascending by Display Time"), function()
		PartyClass.panel:setSortType("byAgeAscending")

		arg_9_0.sortType[1] = "byAgeAscending"
	end, "", arg_9_0.sortType[1] == "byAgeAscending")
	var_9_0:addCheckBoxOption(tr("Sort Descending by Display Time"), function()
		PartyClass.panel:setSortType("byAgeDescending")

		arg_9_0.sortType[1] = "byAgeDescending"
	end, "", arg_9_0.sortType[1] == "byAgeDescending")
	var_9_0:addCheckBoxOption(tr("Sort Ascending by Distance"), function()
		PartyClass.panel:setSortType("byDistanceAscending")

		arg_9_0.sortType[1] = "byDistanceAscending"
	end, "", arg_9_0.sortType[1] == "byDistanceAscending")
	var_9_0:addCheckBoxOption(tr("Sort Descending by Distance"), function()
		PartyClass.panel:setSortType("byDistanceDescending")

		arg_9_0.sortType[1] = "byDistanceDescending"
	end, "", arg_9_0.sortType[1] == "byDistanceDescending")
	var_9_0:addCheckBoxOption(tr("Sort Ascending by Hit Points"), function()
		PartyClass.panel:setSortType("byHitpointsAscending")

		arg_9_0.sortType[1] = "byHitpointsAscending"
	end, "", arg_9_0.sortType[1] == "byHitpointsAscending")
	var_9_0:addCheckBoxOption(tr("Sort Descending by Hit Points"), function()
		PartyClass.panel:setSortType("byHitpointsDescending")

		arg_9_0.sortType[1] = "byHitpointsDescending"
	end, "", arg_9_0.sortType[1] == "byHitpointsDescending")
	var_9_0:addCheckBoxOption(tr("Sort Ascending by Name"), function()
		PartyClass.panel:setSortType("byNameAscending")

		arg_9_0.sortType[1] = "byNameAscending"
	end, "", arg_9_0.sortType[1] == "byNameAscending")
	var_9_0:addCheckBoxOption(tr("Sort Descending by Name"), function()
		PartyClass.panel:setSortType("byNameDescending")

		arg_9_0.sortType[1] = "byNameDescending"
	end, "", arg_9_0.sortType[1] == "byNameDescending")
	var_9_0:display(g_window.getMousePosition())
end

function PartyClass.setName(arg_19_0, arg_19_1)
	arg_19_0.name = arg_19_1

	if arg_19_1 ~= "" then
		arg_19_0.window:setText(arg_19_1)
	else
		arg_19_0.window:setText(tr("Party List"))
	end
end

function PartyClass.displayEditName(arg_20_0)
	if editNameBattleWindow then
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	editNameBattleWindow = g_ui.displayUI("newName")

	local function var_20_0()
		editNameBattleWindow:hide()
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	local function var_20_1()
		local var_22_0 = editNameBattleWindow.contentPanel.newName:getText()

		arg_20_0:setName(var_22_0)
		editNameBattleWindow:hide()
		editNameBattleWindow:destroy()

		editNameBattleWindow = nil
	end

	editNameBattleWindow.onEscape = var_20_0
	editNameBattleWindow.onEnter = var_20_1

	editNameBattleWindow.contentPanel.newName:focus()
	editNameBattleWindow.contentPanel.newName:setText(arg_20_0.name)

	editNameBattleWindow.contentPanel.cancel.onClick = var_20_0
	editNameBattleWindow.contentPanel.ok.onClick = var_20_1
end

function PartyClass.registerInSideBars(arg_23_0)
	local var_23_0 = {
		isPartyView = true,
		isPrimary = false,
		battleListFilters = {},
		battleListSortOrder = arg_23_0.sortType,
		contentHeight = arg_23_0.window.minimizeButton:isOn() and 140 or arg_23_0.window:getHeight(),
		contentMaximized = not arg_23_0.window.minimizeButton:isOn(),
		name = arg_23_0.name,
		showFilters = arg_23_0.showFilters
	}
	local var_23_1 = not arg_23_0.filterPanel.buttons.showPlayers:isChecked()
	local var_23_2 = not arg_23_0.filterPanel.buttons.showKnights:isChecked()
	local var_23_3 = not arg_23_0.filterPanel.buttons.showPaladins:isChecked()
	local var_23_4 = not arg_23_0.filterPanel.buttons.showDruids:isChecked()
	local var_23_5 = not arg_23_0.filterPanel.buttons.showSorcerers:isChecked()
	local var_23_6 = not arg_23_0.filterPanel.buttons.showMonks:isChecked()
	local var_23_7 = not arg_23_0.filterPanel.buttons.showSummons:isChecked()

	if var_23_2 then
		table.insert(var_23_0.battleListFilters, "hideKnights")
	end

	if var_23_3 then
		table.insert(var_23_0.battleListFilters, "hidePaladins")
	end

	if var_23_4 then
		table.insert(var_23_0.battleListFilters, "hideDruids")
	end

	if var_23_5 then
		table.insert(var_23_0.battleListFilters, "hideSorcerers")
	end

	if var_23_6 then
		table.insert(var_23_0.battleListFilters, "hideMonks")
	end

	if var_23_1 then
		table.insert(var_23_0.battleListFilters, "hidePlayers")
	end

	if var_23_7 then
		table.insert(var_23_0.battleListFilters, "hideSummons")
	end

	modules.game_sidebars.registerPartyWindow(var_23_0)
end

function PartyClass.setFilter(arg_24_0, arg_24_1, arg_24_2)
	if PartyClass.panel then
		PartyClass.panel:setFilter(arg_24_1, arg_24_2)
	end
end

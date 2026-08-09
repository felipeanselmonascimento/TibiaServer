partyList = nil

function init()
	g_ui.importStyle("partyList")

	partyList = g_ui.createWidget("PartyListWindow", m_interface.getContainerPanel())

	partyList:setup()
	partyList:close()
	partyList:setId("PartyWindow")
	PartyClass:configure()
	PartyClass:setup(1, partyList)
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onUpdateMana = onUpdateMana
	})
end

function terminate()
	if partyList then
		partyList:destroy()

		partyList = nil
	end

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onUpdateMana = onUpdateMana
	})
end

function toggle()
	if partyList:isVisible() then
		partyList:close()
	else
		partyList:open()
		partyList:setup()

		if m_interface.addToPanels(partyList) then
			if partyList:getParent() then
				partyList:getParent():moveChildToIndex(partyList, #partyList:getParent():getChildren())
			end

			local var_3_0 = partyList:getChildById("filterBattleButton")
			local var_3_1 = partyList:recursiveGetChildById("filterPanel")

			if var_3_1 and not var_3_1:isVisible() then
				var_3_0:setOn(false)
			end
		end
	end
end

function hide()
	partyList:close()
end

function show()
	partyList:open()
	partyList:setup()
end

function filterPopUp()
	PartyClass:onFilterPopup()
end

function onMiniWindowClose()
	modules.game_sidebuttons.setButtonVisible("partyWidget", false)
end

function setHidingFilters(arg_8_0)
	settings = {}
	settings.hidingFilters = arg_8_0

	g_settings.mergeNode("BattleList", settings)
end

function hideFilterPanel(arg_9_0)
	local var_9_0 = partyList:recursiveGetChildById("filterPanel")
	local var_9_1 = PartyClass:getToggleFilterButton()

	if not var_9_0 then
		return
	end

	local var_9_2 = partyList

	PartyClass.showFilters = false
	var_9_0.originalHeight = 25

	var_9_0:setHeight(0)
	var_9_1:getParent():setMarginTop(0)
	var_9_1:setImageClip(torect("0 0 21 12"))
	setHidingFilters(true)
	var_9_0:setVisible(false)
	var_9_2:setContentMinimumHeight(56)
	var_9_1:setOn(false)
end

function showFilterPanel(arg_10_0)
	local var_10_0 = partyList:recursiveGetChildById("filterPanel")
	local var_10_1 = PartyClass:getToggleFilterButton()

	if not var_10_0 then
		return
	end

	local var_10_2 = partyList

	PartyClass.showFilters = true

	var_10_1:getParent():setMarginTop(5)
	var_10_0:setHeight(25)
	var_10_1:setImageClip(torect("21 0 21 12"))
	setHidingFilters(false)
	var_10_0:setVisible(true)
	var_10_1:setOn(true)

	if var_10_2:getHeight() < 115 then
		var_10_2:setHeight(115)
	end

	var_10_2:setContentMinimumHeight(115)
end

function toggleFilterPanel(arg_11_0)
	local var_11_0 = arg_11_0:getChildById("filterBattleButton")
	local var_11_1 = PartyClass:getFilterPanel()

	if not var_11_1 then
		return
	end

	if var_11_1:isVisible() then
		var_11_0:setOn(false)
		hideFilterPanel(id)
		arg_11_0:getChildById("separator"):setVisible(false)
	else
		var_11_0:setOn(true)
		showFilterPanel(id)
		arg_11_0:getChildById("separator"):setVisible(true)
	end
end

function onPlayerLoad(arg_12_0)
	if not arg_12_0 then
		partyList:setup()

		return
	end

	if table.empty(arg_12_0) then
		arg_12_0 = {
			contentHeight = 0,
			showFilters = false,
			name = "Party List",
			contentMaximized = true,
			battleListFilters = {},
			battleListSortOrder = {
				[1] = "byAgeAscending",
				[2] = "byAgeAscending"
			}
		}
	end

	PartyClass:setName(arg_12_0.name)

	for iter_12_0, iter_12_1 in pairs(arg_12_0.battleListFilters) do
		if iter_12_1 == "hidePlayerSummons" then
			iter_12_1 = "hideSummons"
		elseif iter_12_1 == "showPlayerSummons" then
			iter_12_1 = "showSummons"
		end

		PartyClass.panel:setFilter(iter_12_1)
	end

	for iter_12_2, iter_12_3 in pairs(arg_12_0.battleListFilters) do
		local var_12_0 = iter_12_3:gsub("hide", "show")
		local var_12_1 = partyList:recursiveGetChildById("filterPanel").buttons:getChildById(var_12_0)

		if var_12_1 then
			PartyClass.panel:setFilter(var_12_0)
			var_12_1:setChecked(false)
		end
	end

	PartyClass.panel:setSortType(arg_12_0.battleListSortOrder[1])

	PartyClass.sortType[1] = arg_12_0.battleListSortOrder[1]

	if arg_12_0.contentMaximized then
		partyList:maximize()
	else
		partyList:minimize()
	end

	if not m_interface.addToPanels(partyList) then
		modules.game_sidebuttons.setButtonVisible("partyWidget", false)

		return
	end

	if partyList:isVisible() then
		modules.game_sidebuttons.setButtonVisible("partyWidget", true)
	end

	partyList:getParent():moveChildToIndex(partyList, #partyList:getParent():getChildren())
	scheduleEvent(function()
		setupPartyPanel(arg_12_0.showFilters)
	end, 2000, "setupParty")

	if arg_12_0.contentHeight < partyList:getMinimumHeight() then
		arg_12_0.contentHeight = partyList:getMinimumHeight()
	end

	partyList:setHeight(arg_12_0.contentHeight)
	partyList:setup()
end

function setupPartyPanel(arg_14_0)
	local var_14_0 = partyList:getChildById("filterBattleButton")
	local var_14_1 = partyList:recursiveGetChildById("filterPanel")

	if not var_14_1 then
		return
	end

	if not arg_14_0 then
		if not var_14_1:isVisible() then
			return
		end

		var_14_0:setOn(false)
		hideFilterPanel()
	else
		if var_14_1:isVisible() then
			return
		end

		var_14_0:setOn(true)
		showFilterPanel()
	end
end

function move(arg_15_0, arg_15_1, arg_15_2)
	partyList:setParent(arg_15_0)
	partyList:open()
	partyList:maximize()
	partyList:setHeight(arg_15_1)

	return partyList
end

function getUpcomingPartyMembers()
	local var_16_0 = g_game.getLocalPlayer()
	local var_16_1 = {}

	for iter_16_0, iter_16_1 in pairs(PartyClass.panel:getPartyCreatures()) do
		local var_16_2 = iter_16_1:getPosition() or {
			y = 65535,
			x = 65535,
			z = 0
		}

		if Position.distance(var_16_2, var_16_0:getPosition()) <= 9 then
			table.insert(var_16_1, iter_16_1)
		end
	end

	return var_16_1
end

function onUpdateMana(arg_17_0, arg_17_1)
	for iter_17_0, iter_17_1 in pairs(PartyClass.panel:getPartyCreatures()) do
		if arg_17_0 == iter_17_1:getId() then
			iter_17_1:setManaPercent(arg_17_1)

			break
		end
	end
end

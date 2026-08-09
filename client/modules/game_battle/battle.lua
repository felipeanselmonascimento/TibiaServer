mainBattleWindow = nil
editNameBattleWindow = nil
mouseWidget = nil

local var_0_0 = 21

if not battleClasses then
	battleClasses = {}
end

local var_0_1 = KeyBind:getKeyBind("Windows", "Show/hide battle list")
local var_0_2 = KeyBind:getKeyBind("Windows", "Open secondary battle list")

function init()
	g_ui.importStyle("battlebutton")

	mainBattleWindow = g_ui.loadUI("battle", m_interface.getRightPanel())

	var_0_1:active()
	var_0_2:active()

	mouseWidget = g_ui.createWidget("UIButton")

	mouseWidget:setId("MouseWidget_Battle")
	mouseWidget:setVisible(false)
	mouseWidget:setFocusable(false)

	mouseWidget.cancelNextRelease = false

	for iter_1_0 = 1, var_0_0 do
		local var_1_0 = BattleClass.create()

		var_1_0:configure(iter_1_0)
		var_1_0:setSecondary(iter_1_0 ~= 1)
		table.insert(battleClasses, var_1_0)
	end
end

function terminate()
	var_0_1:deactive()
	var_0_2:deactive()
	mouseWidget:destroy()
end

function toggle()
	local var_3_0 = getMainBattle().window

	if modules.game_sidebuttons.isButtonVisible("battleListWidget") then
		var_3_0:close()
		modules.game_sidebuttons.setButtonVisible("battleListWidget", false)
	elseif m_interface.addToPanels(var_3_0) then
		var_3_0:open()
		modules.game_sidebuttons.setButtonVisible("battleListWidget", true)
		var_3_0:getParent():moveChildToIndex(var_3_0, #var_3_0:getParent():getChildren())
	end
end

function close()
	getMainBattle().window:close()
end

function open()
	local var_5_0 = getMainBattle().window

	if m_interface.addToPanels(var_5_0) then
		var_5_0:open()
		var_5_0:getParent():moveChildToIndex(var_5_0, #var_5_0:getParent():getChildren())
		modules.game_sidebuttons.setButtonVisible("battleListWidget", true)
	end
end

function onMiniWindowClose(arg_6_0)
	for iter_6_0, iter_6_1 in pairs(battleClasses) do
		if iter_6_1:getWindow():getId() == arg_6_0:getId() and arg_6_0:getId() ~= "battleWindow" then
			iter_6_1:close()

			break
		end
	end

	local var_6_0 = 0

	for iter_6_2, iter_6_3 in pairs(battleClasses) do
		if iter_6_3:getWindow() and iter_6_3:getWindow():isVisible() then
			var_6_0 = var_6_0 + 1
		end
	end

	if var_6_0 == 0 then
		modules.game_sidebuttons.setButtonVisible("battleListWidget", false)
	end
end

function isHidingFilters()
	local var_7_0 = g_settings.getNode("BattleList")

	if not var_7_0 then
		return false
	end

	return var_7_0.hidingFilters
end

function setHidingFilters(arg_8_0)
	settings = {}
	settings.hidingFilters = arg_8_0

	g_settings.mergeNode("BattleList", settings)
end

function hideFilterPanel(arg_9_0)
	local var_9_0 = battleClasses[arg_9_0]

	if not var_9_0 then
		return
	end

	local var_9_1 = var_9_0:getFilterPanel()
	local var_9_2 = var_9_0:getToggleFilterButton()

	if not var_9_1 then
		return
	end

	local var_9_3 = var_9_0:getWindow()

	var_9_0.showFilters = false
	var_9_1.originalHeight = var_9_1:getHeight()

	var_9_1:setHeight(0)
	var_9_2:getParent():setMarginTop(0)
	var_9_2:setImageClip(torect("0 0 21 12"))
	setHidingFilters(true)
	var_9_1:setVisible(false)
	var_9_3:setContentMinimumHeight(56)
	var_9_2:setOn(false)
end

function showFilterPanel(arg_10_0)
	local var_10_0 = battleClasses[arg_10_0]

	if not var_10_0 then
		return
	end

	local var_10_1 = var_10_0:getFilterPanel()
	local var_10_2 = var_10_0:getToggleFilterButton()

	if not var_10_1 then
		return
	end

	if var_10_1.originalHeight == 0 then
		var_10_1.originalHeight = 50
	end

	local var_10_3 = var_10_0:getWindow()

	var_10_0.showFilters = true

	var_10_2:getParent():setMarginTop(5)
	var_10_1:setHeight(var_10_1.originalHeight)
	var_10_2:setImageClip(torect("21 0 21 12"))
	setHidingFilters(false)
	var_10_1:setVisible(true)
	var_10_2:setOn(true)

	if var_10_3:getHeight() < 115 then
		var_10_3:setHeight(115)
	end

	var_10_3:setContentMinimumHeight(115)
end

function toggleFilterPanel(arg_11_0)
	local var_11_0 = arg_11_0.bid
	local var_11_1 = battleClasses[var_11_0]

	if not var_11_1 then
		return
	end

	local var_11_2 = arg_11_0:getChildById("filterBattleButton")
	local var_11_3 = var_11_1:getFilterPanel()

	if not var_11_3 then
		return
	end

	if var_11_3:isVisible() then
		var_11_2:setOn(false)
		hideFilterPanel(var_11_0)
	else
		var_11_2:setOn(true)
		showFilterPanel(var_11_0)
	end
end

function setSortType(arg_12_0)
	settings = {}
	settings.sortType = arg_12_0

	g_settings.mergeNode("BattleList", settings)
end

function onBattleButtonMouseRelease(arg_13_0, arg_13_1, arg_13_2)
	if mouseWidget.cancelNextRelease then
		mouseWidget.cancelNextRelease = false

		return false
	end

	local var_13_0 = arg_13_0:getCreature()

	if var_13_0 then
		if g_mouse.isPressed(MouseLeftButton) and arg_13_2 == MouseRightButton or g_mouse.isPressed(MouseRightButton) and arg_13_2 == MouseLeftButton then
			mouseWidget.cancelNextRelease = true

			g_game.look(var_13_0, true)

			return true
		elseif arg_13_2 == MouseLeftButton and g_keyboard.isShiftPressed() then
			g_game.look(var_13_0, true)

			return true
		elseif arg_13_2 == MouseLeftButton and not g_mouse.isPressed(MouseRightButton) then
			if g_game.getAttackingCreature() == var_13_0 then
				modules.game_helper.helperConfig.currentLockedTargetId = 0

				g_game.cancelAttack()
				g_game.attack(nil)
			else
				modules.game_helper.helperConfig.currentLockedTargetId = var_13_0:getId()

				g_game.attack(var_13_0)
			end

			return true
		elseif arg_13_2 == MouseRightButton and not g_mouse.isPressed(MouseLeftButton) then
			local var_13_1 = g_game.getLocalPlayer()
			local var_13_2 = g_ui.createWidget("PopupMenu")

			var_13_2:setGameMenu(true)
			var_13_2:configureCreatureOption(var_13_1, var_13_0, true)
			var_13_2:display(arg_13_1)

			return true
		end
	end

	return false
end

function filterPopUp(arg_14_0)
	local var_14_0 = arg_14_0.bid
	local var_14_1 = battleClasses[var_14_0]

	if not var_14_1 then
		return
	end

	var_14_1:onFilterPopup()
end

function addBattleWindow()
	for iter_15_0 = 2, var_0_0 do
		local var_15_0 = battleClasses[iter_15_0]

		if var_15_0 and var_15_0:getWindow() and not var_15_0:getWindow():isVisible() and m_interface.addToPanels(var_15_0:getWindow()) then
			var_15_0:showBattle()
			var_15_0:getWindow():getParent():moveChildToIndex(var_15_0:getWindow(), var_15_0:getWindow():getParent():getChildCount())

			return
		end
	end

	modules.game_textmessage.displayFailureMessage(tr("You cannot open more battle lists."))
end

function updateBattleIconCreatures(arg_16_0, arg_16_1)
	local var_16_0 = ({
		showMonks = "Monks",
		showNPCs = "NPCs",
		showSorcerers = "Sorceres",
		showPlayers = "Players",
		showDruids = "Druids",
		showParty = "Party Members",
		showPaladins = "Paladins",
		showOwnGuilds = "Members of Own Guild",
		showKnights = "Knights",
		showNonSkulled = "Non-Skulled Players",
		showMonsters = "Monsters",
		showSummons = "Summons"
	})[arg_16_0:getId()]

	if not var_16_0 then
		return
	end

	local var_16_1 = arg_16_0:getParent():getParent():getParent()

	if not var_16_1 then
		return
	end

	if not var_16_1.battle then
		return
	end

	local var_16_2 = var_16_1.battle.panel

	if not var_16_2 then
		return
	end

	var_16_2:setFilter(arg_16_0:getId(), arg_16_1)
	arg_16_0:setTooltip((arg_16_1 and "Hide" or "Show") .. " " .. var_16_0)
end

function onPlayerLoad(arg_17_0)
	for iter_17_0, iter_17_1 in pairs(arg_17_0) do
		local var_17_0 = iter_17_1.isPartyView

		if var_17_0 then
			-- block empty
		else
			var_17_0 = battleClasses
			var_17_0 = var_17_0[iter_17_0 + 1]

			if var_17_0 and var_17_0:getWindow() or var_17_0.window:isVisible() then
				var_17_0:setName(iter_17_1.name)

				for iter_17_2, iter_17_3 in pairs(iter_17_1.battleListFilters) do
					local var_17_1 = iter_17_3:gsub("hide", "show")
					local var_17_2 = var_17_0.filterPanel.buttons:getChildById(var_17_1)

					if var_17_2 then
						var_17_0.panel:setFilter(var_17_1)
						var_17_2:setChecked(false)
					end
				end

				var_17_0.panel:setSortType(iter_17_1.battleListSortOrder[1])

				var_17_0.sortType[1] = iter_17_1.battleListSortOrder[1]

				if iter_17_1.contentMaximized then
					var_17_0.window:maximize()
				else
					var_17_0.window:minimize()
				end

				scheduleEvent(function()
					setupBattlePanel(var_17_0, iter_17_0 + 1, iter_17_1.showFilters)
				end, (iter_17_0 + 1) * 1000, "setupBattlePanel")

				if iter_17_1.contentHeight < var_17_0:getWindow():getMinimumHeight() then
					iter_17_1.contentHeight = var_17_0:getWindow():getMinimumHeight()
				end

				var_17_0:getWindow():setHeight(iter_17_1.contentHeight)
				var_17_0.window:setVisible(true)
			end
		end
	end
end

function setupBattlePanel(arg_19_0, arg_19_1, arg_19_2)
	local var_19_0 = arg_19_0.window:getChildById("filterBattleButton")
	local var_19_1 = arg_19_0:getFilterPanel()

	if not var_19_1 then
		return
	end

	if not arg_19_2 then
		if not var_19_1:isVisible() then
			return
		end

		hideFilterPanel(arg_19_1)
		var_19_0:setOn(false)
	else
		if var_19_1:isVisible() then
			return
		end

		showFilterPanel(arg_19_1)
		var_19_0:setOn(true)
	end
end

function onPlayerUnload()
	for iter_20_0, iter_20_1 in pairs(battleClasses) do
		if iter_20_1 and iter_20_1:getWindow():isOpened() then
			iter_20_1:registerInSideBars()
		end
	end

	modules.game_party_list.PartyClass:registerInSideBars()
end

function moveBattle(arg_21_0, arg_21_1, arg_21_2, arg_21_3)
	local var_21_0 = battleClasses[arg_21_0 + 1]

	if var_21_0 and var_21_0:getWindow() or var_21_0.window:isVisible() then
		local var_21_1 = var_21_0.window

		var_21_1:setParent(arg_21_1)
		var_21_1:open()
		var_21_0:showBattle()
		var_21_1:maximize()
		var_21_1:setHeight(arg_21_2)

		return var_21_1
	end

	return nil
end

function chooseNextCreature()
	if not rootWidget:getChildById("gameRootPanel"):isFocused() then
		return
	end

	local var_22_0 = getMainBattle().panel:getVisibleCreatures()
	local var_22_1 = g_game.getAttackingCreature()
	local var_22_2
	local var_22_3 = false
	local var_22_4

	for iter_22_0 = 1, #var_22_0 do
		local var_22_5 = var_22_0[iter_22_0]

		if var_22_5 ~= var_22_1 then
			var_22_4 = var_22_5
		end

		if var_22_4 then
			break
		end
	end

	for iter_22_1 = 1, #var_22_0 do
		local var_22_6 = var_22_0[iter_22_1]

		var_22_2 = var_22_6

		if var_22_3 then
			break
		end

		if var_22_6 == var_22_1 then
			var_22_3 = true
			var_22_2 = var_22_4
		end
	end

	if not var_22_3 then
		var_22_2 = var_22_4
	end

	if var_22_2 then
		g_game.attack(var_22_2)

		modules.game_helper.helperConfig.currentLockedTargetId = var_22_2:getId()
	end
end

function chooseFirstCreature()
	if not rootWidget:getChildById("gameRootPanel"):isFocused() then
		return
	end

	local var_23_0 = getMainBattle().panel:getVisibleCreatures()
	local var_23_1 = g_game.getAttackingCreature()
	local var_23_2 = var_23_0[1] or nil

	if var_23_2 and var_23_1 ~= var_23_2 and not var_23_2:isNpc() then
		g_game.attack(var_23_2)

		modules.game_helper.helperConfig.currentLockedTargetId = var_23_2:getId()
	end
end

function getCreatures()
	return getMainBattle().panel:getVisibleCreatures()
end

function getAttackableCreatures()
	return getMainBattle().panel:getAttackableCreatures()
end

function choosePrevCreature()
	if not rootWidget:getChildById("gameRootPanel"):isFocused() then
		return
	end

	local var_26_0 = getMainBattle().panel:getVisibleCreatures()
	local var_26_1 = g_game.getAttackingCreature()
	local var_26_2
	local var_26_3

	for iter_26_0 = #var_26_0, 1, -1 do
		local var_26_4 = var_26_0[iter_26_0]

		if var_26_4 ~= var_26_1 then
			var_26_3 = var_26_4

			break
		end
	end

	for iter_26_1 = 1, #var_26_0 do
		local var_26_5 = var_26_0[iter_26_1]

		if var_26_5 == var_26_1 then
			if not var_26_2 then
				var_26_2 = var_26_3
			end

			break
		end

		var_26_2 = var_26_5
	end

	if var_26_2 then
		g_game.attack(var_26_2)

		modules.game_helper.helperConfig.currentLockedTargetId = var_26_2:getId()
	end
end

function getMainBattle()
	for iter_27_0, iter_27_1 in pairs(battleClasses) do
		if not iter_27_1.secondary then
			return iter_27_1
		end
	end

	return battleClasses[1]
end

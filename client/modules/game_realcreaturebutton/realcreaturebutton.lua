realCreatureBtnTestSuiteWindow = nil
realCreatureBtnTestSuiteWindowTopButton = nil

function init()
	realCreatureBtnTestSuiteWindow = g_ui.displayUI("realcreaturebutton")
	realCreatureBtnTestSuiteWindowTopButton = modules.client_topmenu.addRightGameToggleButton("realCreatureBtnTestSuiteWindowTopButton", tr("Real Creature Button") .. " (Ctrl+M)", "/images/topbuttons/minimap", toggle)

	realCreatureBtnTestSuiteWindowTopButton:setOn(true)

	local var_1_0 = m_interface.getRootPanel()
	local var_1_1 = realCreatureBtnTestSuiteWindow:recursiveGetChildById("creatureButton")

	var_1_1:setCreature(nil)
	var_1_1:setText("None")
	var_1_1:setHealthPercent(50)

	function var_1_1.onHoverChange(arg_2_0, arg_2_1)
		arg_2_0:toggleSelectionBoxHover(arg_2_1)
	end

	function var_1_1.onClick(arg_3_0)
		arg_3_0.clicked = not arg_3_0.clicked

		if arg_3_0.clicked then
			arg_3_0:setSelectionBoxState(CREATURE_BUTTON_SELECTION_TYPES.TARGETING + CREATURE_BUTTON_SELECTION_TYPES.HEALING)
		else
			arg_3_0:setSelectionBoxState(0)
		end
	end

	function var_1_1.onMousePress(arg_4_0, arg_4_1, arg_4_2)
		if arg_4_2 == MouseRightButton then
			print("Activate Attack!!!")
			arg_4_0:attack()
		end
	end

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	connect(LocalPlayer, {
		onHealthChange = updateHealth
	})

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	disconnect(LocalPlayer, {
		onHealthChange = updateHealth
	})

	local var_5_0 = m_interface.getRootPanel()

	minimapWindow:destroy()

	if minimapButton then
		minimapButton:destroy()
	end
end

function online()
	local var_6_0 = realCreatureBtnTestSuiteWindow:recursiveGetChildById("creatureButton")
	local var_6_1 = g_game.getLocalPlayer()

	var_6_0:setCreature(var_6_1)
	var_6_0:setText(var_6_1:getName())
	var_6_0:setHealthPercent(var_6_1:getHealthPercent())
	var_6_0:setManaPercent(30)
	var_6_0:toggleManaBar(true)

	local var_6_2 = {
		"/images/game/skulls/skull_yellow",
		"/images/game/skulls/skull_green"
	}

	for iter_6_0, iter_6_1 in ipairs(var_6_2) do
		var_6_0:addIcon(iter_6_1)
	end
end

function offline()
	local var_7_0 = realCreatureBtnTestSuiteWindow:recursiveGetChildById("creatureButton")

	var_7_0:setCreature(nil)
	var_7_0:setText("None")
	var_7_0:setHealthPercent(50)
end

function onClose()
	realCreatureBtnTestSuiteWindow:hide()
end

function updateHealth(arg_9_0, arg_9_1, arg_9_2)
	realCreatureBtnTestSuiteWindow:recursiveGetChildById("creatureButton"):setHealthPercent(arg_9_1 / arg_9_2 * 100)
end

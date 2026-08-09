local var_0_0
local var_0_1
local var_0_2
local var_0_3 = {
	northButton = {
		text = "North",
		dir = Directions.North
	},
	southButton = {
		text = "South",
		dir = Directions.South
	},
	westButton = {
		text = "West",
		dir = Directions.West
	},
	eastButton = {
		text = "East",
		dir = Directions.East
	},
	northEastButton = {
		dir = 7,
		text = "North-East"
	},
	southEastButton = {
		dir = 5,
		text = "South-East"
	},
	northWestButton = {
		dir = 6,
		text = "North-West"
	},
	southWestButton = {
		dir = 4,
		text = "South-West"
	}
}

function init()
	var_0_0 = g_ui.displayUI("carpets")

	var_0_0:hide()

	var_0_1 = UIRadioGroup.create()

	for iter_1_0, iter_1_1 in pairs(var_0_3) do
		local var_1_0 = var_0_0:recursiveGetChildById(iter_1_0)

		if var_1_0 then
			var_0_1:addWidget(var_1_0)
		end
	end

	var_0_1.onSelectionChange = onDirectionChange

	connect(g_game, {
		onGameEnd = onGameEnd,
		onGameStart = onGameStart,
		onReceiveMoveCarpetRequest = onShowCarpetDirectionWindow
	})
end

function onDirectionChange(arg_2_0, arg_2_1)
	if not arg_2_1 then
		var_0_0.directionText:setText("None")
		var_0_0.applyButton:setEnabled(false)

		return
	end

	local var_2_0 = var_0_3[arg_2_1:getId()]

	if not var_2_0 then
		return
	end

	var_0_0.directionText:setText(var_2_0.text)
	var_0_0.applyButton:setEnabled(true)
end

function terminate()
	var_0_0:destroy()

	var_0_0 = nil
	var_0_1 = nil

	disconnect(g_game, {
		onGameEnd = onGameEnd,
		onGameStart = onGameStart,
		onReceiveMoveCarpetRequest = onShowCarpetDirectionWindow
	})
end

function onGameEnd()
	onHideWindow()
end

function onGameStart()
	onHideWindow()
end

function onHideWindow()
	var_0_2 = nil

	var_0_0:hide()
	g_ui.setInputLockWidget(nil)
end

function onShowCarpetDirectionWindow(arg_7_0)
	var_0_0.carpetItem:setItemId(arg_7_0:getId())
	var_0_0.applyButton:setEnabled(false)
	var_0_1:selectWidget(nil)
	var_0_0:show()

	var_0_2 = arg_7_0

	g_ui.setInputLockWidget(var_0_0)
end

function onApplyCarpetDirection()
	local var_8_0 = var_0_1:getSelectedWidget()

	if not var_8_0 then
		return
	end

	if not var_0_2 then
		return
	end

	local var_8_1 = var_0_3[var_8_0:getId()]

	if not var_8_1 then
		return
	end

	g_game.sendRequestMoveCarpet(1, var_0_2, var_8_1.dir)
	onHideWindow()
end

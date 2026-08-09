if not Imbuement then
	Imbuement = {
		bankGold = 0,
		inventoryGold = 0
	}
	Imbuement.__index = Imbuement
end

Imbuement.MessageDialog = {
	ClearingCharmError = 11,
	ClearingCharmSuccess = 10,
	ImbuingStationNotFound = 3,
	ImbuementRollFailed = 2,
	ImbuementError = 1,
	ImbuementSuccess = 0,
	PreyError = 21,
	PreyMessage = 20
}

local var_0_0 = Imbuement

function Imbuement.init()
	var_0_0.window = g_ui.displayUI("t_imbui")

	var_0_0:hide()
	ImbuementSelection:startUp()

	var_0_0.selectItemOrScroll = var_0_0.window:recursiveGetChildById("selectItemOrScroll")
	var_0_0.scrollImbue = var_0_0.window:recursiveGetChildById("scrollImbue")
	var_0_0.selectImbue = var_0_0.window:recursiveGetChildById("selectImbue")
	var_0_0.clearImbue = var_0_0.window:recursiveGetChildById("clearImbue")

	connect(g_game, {
		onGameStart = var_0_0.offline,
		onGameEnd = var_0_0.offline,
		onOpenImbuementWindow = var_0_0.onOpenImbuementWindow,
		onImbuementItem = var_0_0.onImbuementItem,
		onImbuementScroll = var_0_0.onImbuementScroll,
		onResourceBalance = var_0_0.onResourceBalance,
		onCloseImbuementWindow = var_0_0.offline,
		onMessageDialog = var_0_0.onMessageDialog
	})
end

function Imbuement.terminate()
	disconnect(g_game, {
		onGameStart = var_0_0.offline,
		onGameEnd = var_0_0.offline,
		onOpenImbuementWindow = var_0_0.onOpenImbuementWindow,
		onImbuementItem = var_0_0.onImbuementItem,
		onImbuementScroll = var_0_0.onImbuementScroll,
		onResourceBalance = var_0_0.onResourceBalance,
		onCloseImbuementWindow = var_0_0.offline,
		onMessageDialog = var_0_0.onMessageDialog
	})

	if var_0_0.messageWindow then
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil
	end

	ImbuementItem:shutdown()
	ImbuementSelection:shutdown()
	ImbuementScroll:shutdown()

	if var_0_0.selectItemOrScroll then
		var_0_0.selectItemOrScroll:destroy()

		var_0_0.selectItemOrScroll = nil
	end

	if var_0_0.scrollImbue then
		var_0_0.scrollImbue:destroy()

		var_0_0.scrollImbue = nil
	end

	if var_0_0.selectImbue then
		var_0_0.selectImbue:destroy()

		var_0_0.selectImbue = nil
	end

	if var_0_0.clearImbue then
		var_0_0.clearImbue:destroy()

		var_0_0.clearImbue = nil
	end

	if var_0_0.window then
		var_0_0.window:destroy()

		var_0_0.window = nil
	end
end

function Imbuement.online()
	var_0_0:hide()

	if var_0_0.messageWindow then
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil
	end
end

function Imbuement.offline()
	var_0_0:hide()
	ImbuementItem:shutdown()
	ImbuementScroll:shutdown()

	if var_0_0.messageWindow then
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil
	end

	g_client.setInputLockWidget(nil)
end

function Imbuement.show()
	var_0_0.window:show(true)
	var_0_0.window:raise()
	var_0_0.window:focus()

	if var_0_0.messageWindow then
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil
	end

	g_client.setInputLockWidget(var_0_0.window)
end

function Imbuement.hide()
	var_0_0.window:hide()
	g_client.setInputLockWidget(nil)
end

function Imbuement.close()
	if g_game.isOnline() then
		g_game.closeImbuingWindow()
	end

	var_0_0.window:hide()
	g_client.setInputLockWidget(nil)
end

function Imbuement.toggleMenu(arg_8_0, arg_8_1)
	for iter_8_0, iter_8_1 in pairs(arg_8_0) do
		if type(iter_8_1) ~= "userdata" or iter_8_0 == "window" then
			-- block empty
		elseif iter_8_0 == arg_8_1 then
			iter_8_1:show()

			if iter_8_1.main_window_size then
				arg_8_0.window:setSize(iter_8_1.main_window_size)
			end
		else
			iter_8_1:hide()
		end
	end
end

function Imbuement.onOpenImbuementWindow()
	var_0_0:show()
	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.doThing(true)
	g_game.doThing(false)
	g_game.requestResource(ResourceInventary)
	g_game.doThing(true)
	var_0_0:toggleMenu("selectItemOrScroll")
end

function Imbuement.onImbuementItem(arg_10_0, arg_10_1, arg_10_2, arg_10_3, arg_10_4, arg_10_5)
	var_0_0:toggleMenu("selectImbue")
	ImbuementItem.setup(arg_10_0, arg_10_1, arg_10_2, arg_10_3, arg_10_4, arg_10_5)
	scheduleEvent(function()
		g_game.doThing(false)
		g_game.requestImbuementTracker(true)
		g_game.doThing(true)
	end, 200)
end

function Imbuement.onImbuementScroll(arg_12_0, arg_12_1)
	var_0_0:toggleMenu("scrollImbue")
	ImbuementScroll.setup(arg_12_0, arg_12_1)
end

function Imbuement.onSelectItem()
	var_0_0:hide()
	ImbuementSelection:selectItem()
end

function Imbuement.onSelectScroll()
	g_game.selectImbuementScroll()
end

function Imbuement.onResourceBalance(arg_15_0, arg_15_1)
	local var_15_0 = g_game.getLocalPlayer()
	local var_15_1 = var_15_0:getResourceValue(ResourceBank)
	local var_15_2 = var_15_0:getResourceValue(ResourceInventary)

	var_0_0.bankGold = var_15_1 or 0
	var_0_0.inventoryGold = var_15_2 or 0

	if arg_15_0 == 0 or arg_15_0 == 1 then
		var_0_0.window.contentPanel.gold.text:setText(comma_value(var_0_0.bankGold + var_0_0.inventoryGold))
	end
end

function Imbuement.onMessageDialog(arg_16_0, arg_16_1)
	if arg_16_0 > Imbuement.MessageDialog.ImbuingStationNotFound or not var_0_0.window:isVisible() then
		return
	end

	var_0_0:hide()

	if var_0_0.messageWindow then
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil
	end

	local function var_16_0()
		var_0_0.messageWindow:destroy()

		var_0_0.messageWindow = nil

		Imbuement.show()
	end

	var_0_0.messageWindow = displayGeneralBox(tr("Message Dialog"), arg_16_1, {
		{
			text = tr("Ok"),
			callback = var_16_0
		}
	}, var_16_0, var_16_0)

	g_client.setInputLockWidget(var_0_0.messageWindow)
end

if not GiftCoins then
	GiftCoins = {}
	GiftCoins.__index = GiftCoins
end

function GiftCoins.onGiftWindow(arg_1_0)
	closeStore()

	local var_1_0 = g_game.getTransferableTibiaCoins()

	giftWindow = g_ui.createWidget("GiftWindow", rootWidget)

	g_client.setInputLockWidget(giftWindow)

	local var_1_1 = giftWindow.contentPanel:getChildById("countScrollBar")

	var_1_1:setMaximum(var_1_0)
	var_1_1:setMinimum(Store.coinsPacketSize)
	var_1_1:setStep(Store.coinsPacketSize)
	var_1_1:setValue(Store.coinsPacketSize)
	giftWindow.contentPanel.currentAmount:setText(Store.coinsPacketSize)

	local var_1_2 = giftWindow.contentPanel.spinBox

	var_1_2:setMaximum(var_1_0)
	var_1_2:setMinimum(Store.coinsPacketSize)
	var_1_2:setValue(Store.coinsPacketSize)
	var_1_2:setStep(Store.coinsPacketSize)
	var_1_2:hideButtons()
	var_1_2:focus()

	var_1_2.firstEdit = true

	giftWindow.contentPanel.totalAmount:setText(var_1_0)

	local function var_1_3(arg_2_0, arg_2_1)
		var_1_2.firstEdit = false
		arg_2_1 = math.cround(arg_2_1, Store.coinsPacketSize)

		var_1_1:setValue(arg_2_1)
	end

	var_1_2.onValueChange = var_1_3

	local function var_1_4()
		return
	end

	okButton = giftWindow.contentPanel:getChildById("buttonOk")
	cancelButton = giftWindow.contentPanel:getChildById("buttonCancel")

	g_keyboard.bindKeyPress("Up", function()
		var_1_4()
		var_1_2:up()
	end, var_1_2)
	g_keyboard.bindKeyPress("Down", function()
		var_1_4()
		var_1_2:down()
	end, var_1_2)
	g_keyboard.bindKeyPress("Right", function()
		var_1_4()
		var_1_2:up()
	end, var_1_2)
	g_keyboard.bindKeyPress("Left", function()
		var_1_4()
		var_1_2:down()
	end, var_1_2)
	g_keyboard.bindKeyPress("PageUp", function()
		var_1_4()
		var_1_2:setValue(var_1_2:getValue() + Store.coinsPacketSize)
	end, var_1_2)
	g_keyboard.bindKeyPress("PageDown", function()
		var_1_4()
		var_1_2:setValue(var_1_2:getValue() - Store.coinsPacketSize)
	end, var_1_2)
	g_keyboard.bindKeyPress("Enter", function()
		moveFunc()
	end, var_1_2)

	function var_1_1.onValueChange(arg_11_0, arg_11_1)
		arg_11_1 = math.cround(arg_11_1, 25)

		giftWindow.contentPanel.currentAmount:setText(arg_11_1)

		var_1_2.onValueChange = nil

		var_1_2:setValue(arg_11_1)

		var_1_2.onValueChange = var_1_3
	end

	function var_1_1.onClick()
		local var_12_0 = g_window.getMousePosition()

		var_1_4()

		local var_12_1 = var_1_1:getChildById("sliderButton")

		var_1_1:setSliderClick(var_12_1, var_12_1:getPosition())
		var_1_1:setSliderPos(var_12_1, var_12_1:getPosition(), {
			y = 0,
			x = var_12_0.x - var_12_1:getPosition().x
		})
	end

	function giftWindow.onEnter()
		g_client.setInputLockWidget(nil)
		transferCoins()
	end

	giftWindow.onEscape = cancelTransferFunc

	function okButton.onClick()
		transferCoins()
	end

	cancelButton.onClick = cancelTransferFunc

	giftWindow.contentPanel.nameText:recursiveFocus(ActiveFocusReason)
end

function onRecipientTextChange(arg_15_0)
	if not giftWindow then
		return
	end

	if #arg_15_0:getText() < 2 then
		giftWindow.contentPanel.buttonOk:setEnabled(false)
	else
		giftWindow.contentPanel.buttonOk:setEnabled(true)
	end
end

function transferCoins()
	if not giftWindow then
		return
	end

	local var_16_0 = 0
	local var_16_1 = tonumber(giftWindow.contentPanel.currentAmount:getText())
	local var_16_2 = giftWindow.contentPanel.nameText:getText()

	g_game.transferCoins(var_16_2, var_16_1)
	giftWindow.contentPanel.nameText:setText("")
	giftWindow.contentPanel.currentAmount:setText("0")
	cancelTransferFunc()
end

function cancelTransferFunc()
	giftWindow:destroy()

	giftWindow = nil

	if not StoreWindow:isVisible() then
		g_client.setInputLockWidget(nil)
		showStoreWindow()
	end
end

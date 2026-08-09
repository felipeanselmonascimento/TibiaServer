if not UIWindow then
	dofile("uiwindow")
end

UIMessageBox = extends(UIWindow, "UIMessageBox")
UIMessageBox.create = nil

function UIMessageBox.display(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4)
	local var_1_0 = UIMessageBox.internalCreate()

	rootWidget:addChild(var_1_0)
	var_1_0:setStyle("MainWindow")
	var_1_0:setText(arg_1_0)
	var_1_0:setFont("$var-cip-font")
	var_1_0:insertLuaCall("onDestroy")

	function var_1_0.onDestroy()
		if var_1_0.lastLockedWidget then
			g_client.setInputLockWidget(var_1_0.lastLockedWidget)
		end

		if g_game.isOnline() then
			modules.game_console.getConsole():recursiveFocus(ActiveFocusReason)
		end
	end

	local var_1_1 = g_ui.createWidget("MessageBoxLabel", var_1_0)

	if type(arg_1_1) == "table" then
		var_1_1:setColoredText(arg_1_1)
	else
		var_1_1:setRichText(arg_1_1)
	end

	local var_1_2 = 0
	local var_1_3 = 0
	local var_1_4

	if #arg_1_2 > 0 then
		var_1_4 = g_ui.createWidget("HorizontalSeparator", var_1_0)

		var_1_4:addAnchor(AnchorTop, "prev", AnchorBottom)
		var_1_4:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_1_4:addAnchor(AnchorRight, "parent", AnchorRight)
		var_1_4:setMarginTop(10)
	end

	if g_ui.getCustomInputWidget() then
		var_1_0.lastLockedWidget = g_ui.getCustomInputWidget()
	end

	g_client.setInputLockWidget(nil)
	g_client.setInputLockWidget(var_1_0)

	local var_1_5 = AnchorRight

	if arg_1_2.anchor then
		var_1_5 = arg_1_2.anchor
	end

	local var_1_6 = g_ui.createWidget("MessageBoxButtonHolder", var_1_0)

	var_1_6:addAnchor(var_1_5, "parent", var_1_5)

	for iter_1_0 = 1, #arg_1_2 do
		local var_1_7 = var_1_0:addButton(arg_1_2[iter_1_0].text, arg_1_2[iter_1_0].callback)

		if iter_1_0 == 1 then
			var_1_7:setMarginLeft(0)
			var_1_7:addAnchor(AnchorLeft, "parent", AnchorLeft)

			var_1_3 = var_1_7:getHeight()
		else
			var_1_7:addAnchor(AnchorBottom, "prev", AnchorBottom)
			var_1_7:addAnchor(AnchorLeft, "prev", AnchorRight)
		end

		if arg_1_2[iter_1_0].disabled then
			var_1_7:setEnabled(false)
		end

		var_1_2 = var_1_2 + var_1_7:getWidth() + var_1_7:getMarginLeft()
	end

	var_1_6:setWidth(var_1_2)
	var_1_6:setHeight(var_1_3)

	if arg_1_3 then
		connect(var_1_0, {
			onEnter = arg_1_3
		})
	end

	if arg_1_4 then
		connect(var_1_0, {
			onEscape = arg_1_4
		})
	end

	local var_1_8 = var_1_1:getHeight() + var_1_0:getPaddingTop() + var_1_0:getPaddingBottom() + var_1_6:getHeight() + var_1_6:getMarginTop()

	if var_1_4 then
		var_1_8 = var_1_8 + var_1_4:getHeight() + var_1_4:getMarginTop()
	end

	var_1_0:setWidth(math.max(var_1_1:getWidth(), var_1_0:getTextSize().width, var_1_6:getWidth()) + var_1_0:getPaddingLeft() + var_1_0:getPaddingRight())
	var_1_0:setHeight(var_1_8)

	return var_1_0
end

function displayInfoBox(arg_3_0, arg_3_1)
	local var_3_0

	local function var_3_1()
		var_3_0:ok()
	end

	var_3_0 = UIMessageBox.display(arg_3_0, arg_3_1, {
		{
			text = "Ok",
			callback = var_3_1
		}
	}, var_3_1, var_3_1)

	return var_3_0
end

function displayInfoBox(arg_5_0, arg_5_1, arg_5_2)
	local var_5_0

	local function var_5_1()
		var_5_0:ok()
	end

	if arg_5_2 then
		function var_5_1()
			arg_5_2()
			var_5_0:ok()
		end
	end

	var_5_0 = UIMessageBox.display(arg_5_0, arg_5_1, {
		{
			text = "Ok",
			callback = var_5_1
		}
	}, var_5_1, var_5_1)

	return var_5_0
end

function displayNonCloseInfoBox(arg_8_0, arg_8_1)
	local var_8_0
	local var_8_1

	return (UIMessageBox.display(arg_8_0, arg_8_1, {}, var_8_1, var_8_1))
end

function displayErrorBox(arg_9_0, arg_9_1)
	local var_9_0

	local function var_9_1()
		var_9_0:ok()
	end

	var_9_0 = UIMessageBox.display(arg_9_0, arg_9_1, {
		{
			text = "Ok",
			callback = var_9_1
		}
	}, var_9_1, var_9_1)

	return var_9_0
end

function displayCancelBox(arg_11_0, arg_11_1)
	local var_11_0

	local function var_11_1()
		var_11_0:cancel()
	end

	var_11_0 = UIMessageBox.display(arg_11_0, arg_11_1, {
		{
			text = "Cancel",
			callback = var_11_1
		}
	}, var_11_1, var_11_1)

	return var_11_0
end

function displayGeneralBox(arg_13_0, arg_13_1, arg_13_2, arg_13_3, arg_13_4)
	return UIMessageBox.display(arg_13_0, arg_13_1, arg_13_2, arg_13_3, arg_13_4)
end

function UIMessageBox.addButton(arg_14_0, arg_14_1, arg_14_2)
	local var_14_0 = arg_14_0:getChildById("buttonHolder")
	local var_14_1 = g_ui.createWidget("MessageBoxButton", var_14_0)

	var_14_1:setText(arg_14_1)
	connect(var_14_1, {
		onClick = arg_14_2
	})

	return var_14_1
end

function UIMessageBox.ok(arg_15_0)
	signalcall(arg_15_0.onOk, arg_15_0)

	arg_15_0.onOk = nil

	arg_15_0:destroy()

	if g_game.isOnline() then
		modules.game_console.getConsole():recursiveFocus(ActiveFocusReason)
	end
end

function UIMessageBox.cancel(arg_16_0)
	signalcall(arg_16_0.onCancel, arg_16_0)

	arg_16_0.onCancel = nil

	arg_16_0:destroy()
end

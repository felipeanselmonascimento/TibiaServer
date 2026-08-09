function UIWidget.setMargin(arg_1_0, ...)
	local var_1_0 = {
		...
	}

	if #var_1_0 == 1 then
		arg_1_0:setMarginTop(var_1_0[1])
		arg_1_0:setMarginRight(var_1_0[1])
		arg_1_0:setMarginBottom(var_1_0[1])
		arg_1_0:setMarginLeft(var_1_0[1])
	elseif #var_1_0 == 2 then
		arg_1_0:setMarginTop(var_1_0[1])
		arg_1_0:setMarginRight(var_1_0[2])
		arg_1_0:setMarginBottom(var_1_0[1])
		arg_1_0:setMarginLeft(var_1_0[2])
	elseif #var_1_0 == 4 then
		arg_1_0:setMarginTop(var_1_0[1])
		arg_1_0:setMarginRight(var_1_0[2])
		arg_1_0:setMarginBottom(var_1_0[3])
		arg_1_0:setMarginLeft(var_1_0[4])
	end
end

local var_0_0

local function var_0_1(arg_2_0)
	if var_0_0 then
		var_0_0:destroy()
	end

	local function var_2_0()
		g_window.setClipboardText(arg_2_0)

		if var_0_0 then
			var_0_0:destroy()

			var_0_0 = nil
		end

		return true
	end

	local function var_2_1()
		if var_0_0 then
			var_0_0:destroy()

			var_0_0 = nil
		end

		return false
	end

	var_0_0 = displayGeneralBox("Link Copy Warning", tr("The text you are trying to copy seems to include a link. Please be very careful when following links sent to you\nby other players as they might be used to hack your account! If you are not sure if the link is safe, do not\ncontinue.\n\nIf you do not want to see this warning again, you can deactivate it in the Options menu.\n\nContinue?"), {
		{
			text = tr("Yes"),
			callback = var_2_0
		},
		{
			text = tr("No"),
			callback = var_2_1
		}
	}, var_2_0, var_2_1)
end

function UIWidget.onCopyText(arg_5_0, arg_5_1)
	if m_settings.getOption("linkCopyWarning") and hasLink(arg_5_1) then
		return var_0_1(arg_5_1)
	end

	g_window.setClipboardText(arg_5_1)

	return true
end

function UIWidget.getEmptySlot(arg_6_0, arg_6_1)
	local var_6_0 = 0

	for iter_6_0, iter_6_1 in pairs(arg_6_0:getChildren()) do
		if iter_6_1:isVisible() and arg_6_1:getId() ~= iter_6_1:getId() then
			var_6_0 = iter_6_1:getHeight() + var_6_0
		end
	end

	return arg_6_0:getHeight() - var_6_0
end

function UIWidget.getChildInPanel(arg_7_0)
	local var_7_0 = 0

	for iter_7_0, iter_7_1 in pairs(arg_7_0:getChildren()) do
		if iter_7_1:isVisible() then
			var_7_0 = 1 + var_7_0
		end
	end

	return var_7_0
end

function UIWidget.onClick(arg_8_0, arg_8_1)
	if arg_8_0 and type(arg_8_0.onClick) == "table" then
		for iter_8_0, iter_8_1 in pairs(arg_8_0.onClick) do
			if type(iter_8_1) == "function" and iter_8_1 ~= UIWidget.onClick then
				iter_8_1(arg_8_0, arg_8_1)
			end
		end
	end

	local var_8_0 = modules.game_interface and modules.game_interface.focusReason

	if not var_8_0 or table.empty(var_8_0) then
		return true
	end

	local var_8_1 = rootWidget:recursiveGetChildByPos(arg_8_1, false)

	if not var_8_1 then
		return true
	end

	local var_8_2 = {
		"searchText",
		"amountText"
	}

	if table.contains(var_8_2, var_8_1:getId()) then
		return true
	end

	modules.game_npctrade.toggleNPCFocus(false)

	return true
end

function g_client.onReleaseFocusedWidgets()
	local var_9_0 = modules.game_interface and modules.game_interface.focusReason

	if not var_9_0 or table.empty(var_9_0) then
		return true
	end

	modules.game_interface.toggleInternalFocus()
end

function g_client.setInputLockWidget(arg_10_0)
	if arg_10_0 ~= nil then
		g_mouse.clearGrabber()
	end

	if g_ui.getCustomInputWidget() then
		g_ui.setInputLockWidget(nil)
	end

	if arg_10_0 and g_game.isOnline() then
		g_client.onReleaseFocusedWidgets()
	end

	g_ui.setInputLockWidget(arg_10_0)

	if arg_10_0 then
		scheduleEvent(function()
			arg_10_0:focus()
		end, 50)
	elseif not arg_10_0 and g_game.isOnline() then
		scheduleEvent(function()
			if g_game.isOnline() and rootWidget and rootWidget:getChildById("gameRootPanel") then
				rootWidget:getChildById("gameRootPanel"):focus()
			end
		end, 50)
	end
end

function UIWidget.onStyleApply(arg_13_0, arg_13_1, arg_13_2)
	if not g_tooltip then
		return
	end

	g_tooltip.onWidgetStyleApply(arg_13_0, arg_13_1, arg_13_2)

	for iter_13_0, iter_13_1 in pairs(arg_13_2) do
		if iter_13_0 == "main-window-size" then
			arg_13_0.main_window_size = tosize(iter_13_1)
		end
	end
end

function UIWidget.onAnchorClick(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	if string.find(arg_14_3, "http") then
		g_platform.openUrl(arg_14_3, false)
	end
end

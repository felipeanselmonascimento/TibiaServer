function UITextEdit.onStyleApply(arg_1_0, arg_1_1, arg_1_2)
	for iter_1_0, iter_1_1 in pairs(arg_1_2) do
		if iter_1_0 == "vertical-scrollbar" then
			addEvent(function()
				arg_1_0:setVerticalScrollBar(arg_1_0:getParent():getChildById(iter_1_1))
			end)
		elseif iter_1_0 == "horizontal-scrollbar" then
			addEvent(function()
				arg_1_0:setHorizontalScrollBar(arg_1_0:getParent():getChildById(iter_1_1))
			end)
		end
	end
end

function UITextEdit.onMouseWheel(arg_4_0, arg_4_1, arg_4_2)
	if arg_4_0.verticalScrollBar and arg_4_0:isMultiline() then
		if arg_4_2 == MouseWheelUp then
			arg_4_0.verticalScrollBar:decrement()
		else
			arg_4_0.verticalScrollBar:increment()
		end

		return true
	elseif arg_4_0.horizontalScrollBar then
		if arg_4_2 == MouseWheelUp then
			arg_4_0.horizontalScrollBar:increment()
		else
			arg_4_0.horizontalScrollBar:decrement()
		end

		return true
	end
end

function UITextEdit.onTextAreaUpdate(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	arg_5_0:updateScrollBars()
end

function UITextEdit.setVerticalScrollBar(arg_6_0, arg_6_1)
	arg_6_0.verticalScrollBar = arg_6_1

	function arg_6_0.verticalScrollBar.onValueChange(arg_7_0, arg_7_1)
		local var_7_0 = arg_6_0:getTextVirtualOffset()

		var_7_0.y = arg_7_1

		arg_6_0:setTextVirtualOffset(var_7_0)
	end

	arg_6_0:updateScrollBars()
end

function UITextEdit.setHorizontalScrollBar(arg_8_0, arg_8_1)
	arg_8_0.horizontalScrollBar = arg_8_1

	function arg_8_0.horizontalScrollBar.onValueChange(arg_9_0, arg_9_1)
		local var_9_0 = arg_8_0:getTextVirtualOffset()

		var_9_0.x = arg_9_1

		arg_8_0:setTextVirtualOffset(var_9_0)
	end

	arg_8_0:updateScrollBars()
end

function UITextEdit.updateScrollBars(arg_10_0)
	local var_10_0 = arg_10_0:getTextTotalSize()
	local var_10_1 = math.max(var_10_0.width - arg_10_0:getTextVirtualSize().width, 0)
	local var_10_2 = math.max(var_10_0.height - arg_10_0:getTextVirtualSize().height, 0)
	local var_10_3 = arg_10_0.verticalScrollBar

	if var_10_3 then
		var_10_3:setMinimum(0)
		var_10_3:setMaximum(var_10_2)
		var_10_3:setValue(arg_10_0:getTextVirtualOffset().y)
	end

	local var_10_4 = arg_10_0.horizontalScrollBar

	if var_10_4 then
		var_10_4:setMinimum(0)
		var_10_4:setMaximum(var_10_1)
		var_10_4:setValue(arg_10_0:getTextVirtualOffset().x)
	end
end

function UITextEdit.onCheckHotkeyText(arg_11_0, arg_11_1, arg_11_2)
	if arg_11_0:getId() ~= "consoleTextEdit" then
		return true
	end

	if not modules.game_console.isChatEnabled() then
		return false
	end

	local var_11_0 = determineKeyComboDesc(arg_11_2, nil, arg_11_1)

	if g_keyboard.isShiftPressed() and not string.find(var_11_0, "Shift+") then
		var_11_0 = "Shift+" .. var_11_0
	end

	if KeyBinds:isUsedHotkey(var_11_0) or modules.game_interface.isAnniversaryEventVisible(var_11_0) then
		return false
	end

	return true
end

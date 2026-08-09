UIComboBox = extends(UIWidget, "UIComboBox")

function UIComboBox.create()
	local var_1_0 = UIComboBox.internalCreate()

	var_1_0:setFocusable(false)

	var_1_0.options = {}
	var_1_0.currentIndex = -1
	var_1_0.mouseScroll = true
	var_1_0.menuScroll = false
	var_1_0.menuHeight = 100
	var_1_0.menuScrollStep = 0
	var_1_0.maxTextLength = -1
	var_1_0.additionalWidth = 0
	var_1_0.currentMenuWindow = nil

	return var_1_0
end

function UIComboBox.clearOptions(arg_2_0)
	arg_2_0.options = {}
	arg_2_0.currentIndex = -1

	arg_2_0:clearText()
end

function UIComboBox.clear(arg_3_0)
	return arg_3_0:clearOptions()
end

function UIComboBox.getOptionsCount(arg_4_0)
	return #arg_4_0.options
end

function UIComboBox.isOption(arg_5_0, arg_5_1)
	if not arg_5_0.options then
		return false
	end

	for iter_5_0, iter_5_1 in ipairs(arg_5_0.options) do
		if iter_5_1.text == arg_5_1 then
			return true
		end
	end

	return false
end

function UIComboBox.setOption(arg_6_0, arg_6_1, arg_6_2)
	arg_6_0:setCurrentOption(arg_6_1, arg_6_2)
end

function UIComboBox.setCurrentOptionLower(arg_7_0, arg_7_1, arg_7_2)
	if not arg_7_0.options then
		return
	end

	for iter_7_0, iter_7_1 in ipairs(arg_7_0.options) do
		if iter_7_1.text:lower() == arg_7_1:lower() and arg_7_0.currentIndex ~= iter_7_0 then
			arg_7_0.currentIndex = iter_7_0

			if arg_7_0.maxTextLength ~= -1 then
				arg_7_0:setText(short_text(arg_7_1, arg_7_0.maxTextLength))
			else
				arg_7_0:setText(arg_7_1)
			end

			if not arg_7_2 then
				signalcall(arg_7_0.onOptionChange, arg_7_0, arg_7_1, iter_7_1.data)
			end

			return
		end
	end
end

function UIComboBox.setCurrentOption(arg_8_0, arg_8_1, arg_8_2)
	if not arg_8_0.options then
		return
	end

	for iter_8_0, iter_8_1 in ipairs(arg_8_0.options) do
		if iter_8_1.text == arg_8_1 and arg_8_0.currentIndex ~= iter_8_0 then
			arg_8_0.currentIndex = iter_8_0

			if arg_8_0.maxTextLength ~= -1 then
				arg_8_0:setText(short_text(arg_8_1, arg_8_0.maxTextLength))
			else
				arg_8_0:setText(arg_8_1)
			end

			if not arg_8_2 then
				signalcall(arg_8_0.onOptionChange, arg_8_0, arg_8_1, iter_8_1.data)
			end

			return
		end
	end
end

function UIComboBox.updateCurrentOption(arg_9_0, arg_9_1)
	arg_9_0.options[arg_9_0.currentIndex].text = arg_9_1

	arg_9_0:setText(arg_9_1)
end

function UIComboBox.setCurrentOptionByData(arg_10_0, arg_10_1, arg_10_2)
	if not arg_10_0.options then
		return
	end

	for iter_10_0, iter_10_1 in ipairs(arg_10_0.options) do
		if iter_10_1.data == arg_10_1 and arg_10_0.currentIndex ~= iter_10_0 then
			arg_10_0.currentIndex = iter_10_0

			arg_10_0:setText(iter_10_1.text)

			if not arg_10_2 then
				signalcall(arg_10_0.onOptionChange, arg_10_0, iter_10_1.text, iter_10_1.data)
			end

			return
		end
	end
end

function UIComboBox.setCurrentIndex(arg_11_0, arg_11_1, arg_11_2)
	if arg_11_1 >= 1 and arg_11_1 <= #arg_11_0.options then
		local var_11_0 = arg_11_0.options[arg_11_1]

		arg_11_0.currentIndex = arg_11_1

		arg_11_0:setText(var_11_0.text)

		if not arg_11_2 then
			signalcall(arg_11_0.onOptionChange, arg_11_0, var_11_0.text, var_11_0.data)
		end
	end
end

function UIComboBox.getCurrentOption(arg_12_0)
	if table.haskey(arg_12_0.options, arg_12_0.currentIndex) then
		return arg_12_0.options[arg_12_0.currentIndex]
	end
end

function UIComboBox.addOption(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	table.insert(arg_13_0.options, {
		text = arg_13_1,
		data = arg_13_2
	})

	local var_13_0 = #arg_13_0.options

	if var_13_0 == 1 then
		arg_13_0:setCurrentOption(arg_13_1, arg_13_3)
	end

	return var_13_0
end

function UIComboBox.removeOption(arg_14_0, arg_14_1)
	for iter_14_0, iter_14_1 in ipairs(arg_14_0.options) do
		if iter_14_1.text == arg_14_1 then
			table.remove(arg_14_0.options, iter_14_0)

			if arg_14_0.currentIndex == iter_14_0 then
				arg_14_0:setCurrentIndex(1)
			elseif iter_14_0 < arg_14_0.currentIndex then
				arg_14_0.currentIndex = arg_14_0.currentIndex - 1
			end

			return
		end
	end
end

function UIComboBox.changeOption(arg_15_0, arg_15_1, arg_15_2)
	for iter_15_0, iter_15_1 in ipairs(arg_15_0.options) do
		if iter_15_1.text == arg_15_1 then
			arg_15_0.options[iter_15_0].text = arg_15_2

			arg_15_0:setText(arg_15_2)

			return
		end
	end
end

function UIComboBox.onMousePress(arg_16_0, arg_16_1, arg_16_2)
	if g_ui.getCustomInputWidget() then
		arg_16_0.lastLockedWidget = g_ui.getCustomInputWidget()
	end

	if arg_16_0.menuScroll then
		arg_16_0.currentMenuWindow = g_ui.createWidget(arg_16_0:getStyleName() .. "PopupScrollMenu", arg_16_0)

		arg_16_0.currentMenuWindow:setHeight(arg_16_0.menuHeight)

		if arg_16_0.menuScrollStep > 0 then
			arg_16_0.currentMenuWindow:setScrollbarStep(arg_16_0.menuScrollStep)
		end
	else
		arg_16_0.currentMenuWindow = g_ui.createWidget(arg_16_0:getStyleName() .. "PopupMenu", arg_16_0)
	end

	g_client.setInputLockWidget(nil)
	g_client.setInputLockWidget(arg_16_0.currentMenuWindow)
	arg_16_0.currentMenuWindow:setId(arg_16_0:getId() .. "PopupMenu")

	for iter_16_0, iter_16_1 in ipairs(arg_16_0.options) do
		arg_16_0.currentMenuWindow:addOption(iter_16_1.text, function()
			arg_16_0:setCurrentOption(iter_16_1.text)
		end)
	end

	arg_16_0.currentMenuWindow:setWidth(arg_16_0:getWidth() + arg_16_0.additionalWidth)
	arg_16_0.currentMenuWindow:display({
		x = arg_16_0:getX(),
		y = arg_16_0:getY() + arg_16_0:getHeight()
	})
	arg_16_0.currentMenuWindow:insertLuaCall("onDestroy")
	connect(arg_16_0.currentMenuWindow, {
		onDestroy = function()
			arg_16_0:setOn(false)
			arg_16_0:setChecked(false)

			arg_16_0.currentMenuWindow = nil

			if arg_16_0.lastLockedWidget then
				g_client.setInputLockWidget(arg_16_0.lastLockedWidget)
			end
		end
	})
	arg_16_0:setOn(true)

	if arg_16_0.currentIndex ~= -1 then
		arg_16_0:setChecked(true)
	end

	return true
end

function UIComboBox.destroyCurrentMenu(arg_19_0)
	if arg_19_0.currentMenuWindow then
		arg_19_0.currentMenuWindow:destroy()

		arg_19_0.currentMenuWindow = nil
	end
end

function UIComboBox.onMouseWheel(arg_20_0, arg_20_1, arg_20_2)
	if not arg_20_0.mouseScroll or arg_20_0.disableScroll then
		return false
	end

	if arg_20_2 == MouseWheelUp and arg_20_0.currentIndex > 1 then
		arg_20_0:setCurrentIndex(arg_20_0.currentIndex - 1)
	elseif arg_20_2 == MouseWheelDown and arg_20_0.currentIndex < #arg_20_0.options then
		arg_20_0:setCurrentIndex(arg_20_0.currentIndex + 1)
	end

	return true
end

function UIComboBox.onStyleApply(arg_21_0, arg_21_1, arg_21_2)
	if arg_21_2.options then
		for iter_21_0, iter_21_1 in pairs(arg_21_2.options) do
			arg_21_0:addOption(iter_21_1)
		end
	end

	if arg_21_2.data then
		for iter_21_2, iter_21_3 in pairs(arg_21_2.data) do
			local var_21_0 = arg_21_0.options[iter_21_2]

			if var_21_0 then
				var_21_0.data = iter_21_3
			end
		end
	end

	for iter_21_4, iter_21_5 in pairs(arg_21_2) do
		if iter_21_4 == "mouse-scroll" then
			arg_21_0.mouseScroll = iter_21_5
		elseif iter_21_4 == "menu-scroll" then
			arg_21_0.menuScroll = iter_21_5
		elseif iter_21_4 == "menu-height" then
			arg_21_0.menuHeight = iter_21_5
		elseif iter_21_4 == "menu-scroll-step" then
			arg_21_0.menuScrollStep = iter_21_5
		elseif iter_21_4 == "max-text-length" then
			arg_21_0.maxTextLength = iter_21_5
		elseif iter_21_4 == "additional-width" then
			arg_21_0.additionalWidth = iter_21_5
		end
	end
end

function UIComboBox.setMouseScroll(arg_22_0, arg_22_1)
	arg_22_0.mouseScroll = arg_22_1
end

function UIComboBox.canMouseScroll(arg_23_0)
	return arg_23_0.mouseScroll
end

function UIComboBox.getCurrentOptionIndex(arg_24_0)
	return arg_24_0.currentIndex
end

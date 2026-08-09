UIScrollBar = extends(UIWidget, "UIScrollBar")

local function var_0_0(arg_1_0)
	local var_1_0 = arg_1_0:getChildById("sliderButton")
	local var_1_1 = arg_1_0:getChildById("decrementButton")
	local var_1_2 = arg_1_0:getChildById("incrementButton")
	local var_1_3
	local var_1_4

	if arg_1_0.orientation == "vertical" then
		var_1_3 = arg_1_0:getHeight() - var_1_1:getHeight() - var_1_1:getMarginTop() - var_1_1:getMarginBottom() - var_1_2:getHeight() - var_1_2:getMarginTop() - var_1_2:getMarginBottom()
		var_1_4 = arg_1_0:getY() + math.floor(arg_1_0:getHeight() / 2)
	else
		var_1_3 = arg_1_0:getWidth() - var_1_1:getWidth() - var_1_1:getMarginLeft() - var_1_1:getMarginRight() - var_1_2:getWidth() - var_1_2:getMarginLeft() - var_1_2:getMarginRight()
		var_1_4 = arg_1_0:getX() + math.floor(arg_1_0:getWidth() / 2)
	end

	local var_1_5 = arg_1_0.maximum - arg_1_0.minimum + 1
	local var_1_6

	if arg_1_0.virtualChilds > 0 and arg_1_0.visibleItems then
		var_1_6 = math.min(1, arg_1_0.visibleItems / arg_1_0.virtualChilds)
	elseif arg_1_0.pixelsScroll then
		var_1_6 = var_1_3 / (var_1_5 + var_1_3)
	else
		var_1_6 = math.min(math.max(arg_1_0.step, 1), var_1_5) / var_1_5
	end

	local var_1_7 = g_app.isMobile() and 24 or 12
	local var_1_8 = math.max(var_1_6 * var_1_3, var_1_7)
	local var_1_9 = var_1_8 - var_1_8 % 2 + 1

	if arg_1_0.defaultSlider then
		var_1_9 = 13
	end

	if arg_1_0.fixedSliderSize then
		var_1_9 = arg_1_0.fixedSliderSize
	end

	local var_1_10 = 0

	if var_1_5 == 0 or arg_1_0.value == arg_1_0.minimum then
		if arg_1_0.orientation == "vertical" then
			var_1_10 = -math.floor((arg_1_0:getHeight() - var_1_9) / 2) + var_1_1:getMarginRect().height
		else
			var_1_10 = -math.floor((arg_1_0:getWidth() - var_1_9) / 2) + var_1_1:getMarginRect().width
		end
	elseif var_1_5 > 1 and arg_1_0.value == arg_1_0.maximum then
		if arg_1_0.orientation == "vertical" then
			var_1_10 = math.ceil((arg_1_0:getHeight() - var_1_9) / 2) - var_1_2:getMarginRect().height
		else
			var_1_10 = math.ceil((arg_1_0:getWidth() - var_1_9) / 2) - var_1_2:getMarginRect().width
		end
	elseif var_1_5 > 1 then
		var_1_10 = ((arg_1_0.value - arg_1_0.minimum) / (var_1_5 - 1) - 0.5) * (var_1_3 - var_1_9)
	end

	return var_1_5, var_1_3, var_1_9, var_1_10, var_1_4
end

local function var_0_1(arg_2_0)
	if arg_2_0 == nil then
		return
	end

	if arg_2_0:getShowValue() then
		arg_2_0:setText(arg_2_0:getValue() .. (arg_2_0:getSymbol() or ""))
	end
end

local function var_0_2(arg_3_0)
	local var_3_0 = arg_3_0:getChildById("sliderButton")

	if var_3_0 == nil then
		return
	end

	local var_3_1, var_3_2, var_3_3, var_3_4, var_3_5 = var_0_0(arg_3_0)

	if arg_3_0.orientation == "vertical" then
		var_3_0:setHeight(var_3_3)
		var_3_0:setMarginTop(var_3_4)
	else
		var_3_0:setWidth(var_3_3)
		var_3_0:setMarginLeft(var_3_4)
	end

	var_0_1(arg_3_0)

	local var_3_6 = arg_3_0.maximum ~= arg_3_0.minimum

	arg_3_0:setOn(var_3_6)

	for iter_3_0, iter_3_1 in pairs(arg_3_0:getChildren()) do
		iter_3_1:setEnabled(var_3_6)
	end
end

local function var_0_3(arg_4_0, arg_4_1, arg_4_2, arg_4_3, arg_4_4)
	if arg_4_4 == nil then
		arg_4_4 = true
	end

	local var_4_0
	local var_4_1

	if arg_4_0.orientation == "vertical" then
		var_4_0 = arg_4_3.y
		var_4_1 = arg_4_2.y - arg_4_1:getY()
	else
		var_4_0 = arg_4_3.x
		var_4_1 = arg_4_2.x - arg_4_1:getX()
	end

	if var_4_0 > 0 and var_4_1 + var_4_0 > arg_4_0.hotDistance or var_4_0 < 0 and var_4_1 + var_4_0 < arg_4_0.hotDistance then
		local var_4_2, var_4_3, var_4_4, var_4_5, var_4_6 = var_0_0(arg_4_0)
		local var_4_7 = arg_4_0.value + var_4_0 * (var_4_2 / (var_4_3 - var_4_4))

		if arg_4_4 and arg_4_0.step > 1 then
			local var_4_8 = arg_4_0.step
			local var_4_9 = var_4_7 % var_4_8

			if var_4_9 ~= 0 then
				if var_4_0 > 0 then
					var_4_7 = var_4_7 + (var_4_8 - var_4_9)
				else
					var_4_7 = var_4_7 - var_4_9
				end
			end
		end

		arg_4_0:setValue(var_4_7)
	end
end

local function var_0_4(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	if arg_5_0.orientation == "vertical" then
		arg_5_0.hotDistance = arg_5_2.y - arg_5_1:getY()
	else
		arg_5_0.hotDistance = arg_5_2.x - arg_5_1:getX()
	end
end

function UIScrollBar.create()
	local var_6_0 = UIScrollBar.internalCreate()

	var_6_0:setFocusable(false)

	var_6_0.value = 0
	var_6_0.minimum = -999999
	var_6_0.maximum = 999999
	var_6_0.step = 1
	var_6_0.visibleItems = 0
	var_6_0.virtualChilds = 0
	var_6_0.incrementValue = 1
	var_6_0.orientation = "vertical"
	var_6_0.pixelsScroll = false
	var_6_0.showValue = false
	var_6_0.symbol = nil
	var_6_0.mouseScroll = true
	var_6_0.defaultSlider = false
	var_6_0.invertedView = true
	var_6_0.shiftIncrement = 10
	var_6_0.ctrlIncrement = 100
	var_6_0.autoPressDelay = 30

	var_6_0:insertLuaCall("onSetup")
	var_6_0:insertLuaCall("onGeometryChange")

	return var_6_0
end

function UIScrollBar.onSetup(arg_7_0)
	arg_7_0.setupDone = true

	local var_7_0 = arg_7_0:getChildById("sliderButton")

	g_mouse.bindAutoPress(arg_7_0:getChildById("decrementButton"), function()
		if arg_7_0.orientation == "vertical" then
			arg_7_0:decrement()
		elseif UIScrollBar.onDecrement then
			arg_7_0:onDecrement()
		end
	end, 250, nil, arg_7_0.autoPressDelay)
	g_mouse.bindAutoPress(arg_7_0:getChildById("incrementButton"), function()
		if arg_7_0.orientation == "vertical" then
			arg_7_0:increment()
		else
			arg_7_0:onIncrement()
		end
	end, 250, nil, arg_7_0.autoPressDelay)
	g_mouse.bindPressMove(var_7_0, function(arg_10_0, arg_10_1)
		if arg_7_0.canChangeValue and not signalcall(arg_7_0.canChangeValue, arg_7_0) then
			return
		end

		var_0_3(arg_7_0, var_7_0, arg_10_0, arg_10_1, false)
	end)
	g_mouse.bindPress(var_7_0, function(arg_11_0, arg_11_1)
		if arg_7_0.canChangeValue and not signalcall(arg_7_0.canChangeValue, arg_7_0) then
			return
		end

		var_0_4(arg_7_0, var_7_0, arg_11_0, arg_11_1)
	end)

	function arg_7_0.onClick()
		arg_7_0:onClickSlider()
	end

	var_0_2(arg_7_0)
end

function UIScrollBar.onClickSlider(arg_13_0, arg_13_1)
	local var_13_0 = g_window.getMousePosition()
	local var_13_1 = arg_13_0:getChildById("sliderButton")

	arg_13_0:setSliderClick(var_13_1, var_13_1:getPosition())

	if arg_13_0.orientation == "vertical" then
		arg_13_0:setSliderPos(var_13_1, var_13_1:getPosition(), {
			x = 0,
			y = var_13_0.y - var_13_1:getPosition().y
		})
	else
		arg_13_0:setSliderPos(var_13_1, var_13_1:getPosition(), {
			y = 0,
			x = var_13_0.x - var_13_1:getPosition().x
		})
	end
end

function UIScrollBar.setSliderClick(arg_14_0, arg_14_1, arg_14_2)
	if arg_14_0.orientation == "vertical" then
		arg_14_0.hotDistance = arg_14_2.y - arg_14_1:getY()
	else
		arg_14_0.hotDistance = arg_14_2.x - arg_14_1:getX()
	end
end

function UIScrollBar.setSliderPos(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	var_0_3(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
end

function UIScrollBar.onStyleApply(arg_16_0, arg_16_1, arg_16_2)
	for iter_16_0, iter_16_1 in pairs(arg_16_2) do
		if iter_16_0 == "maximum" then
			arg_16_0:setMaximum(tonumber(iter_16_1))
		elseif iter_16_0 == "minimum" then
			arg_16_0:setMinimum(tonumber(iter_16_1))
		elseif iter_16_0 == "step" then
			arg_16_0:setStep(tonumber(iter_16_1))
		elseif iter_16_0 == "orientation" then
			arg_16_0:setOrientation(iter_16_1)
		elseif iter_16_0 == "value" then
			arg_16_0:setValue(iter_16_1)
		elseif iter_16_0 == "pixels-scroll" then
			arg_16_0.pixelsScroll = true
		elseif iter_16_0 == "show-value" then
			arg_16_0.showValue = true
		elseif iter_16_0 == "symbol" then
			arg_16_0.symbol = iter_16_1
		elseif iter_16_0 == "mouse-scroll" then
			arg_16_0.mouseScroll = iter_16_1
		elseif iter_16_0 == "default-scroll" then
			arg_16_0.defaultSlider = iter_16_1
		elseif iter_16_0 == "increment" then
			arg_16_0.incrementValue = iter_16_1
		elseif iter_16_0 == "inverted-view" then
			arg_16_0.invertedView = iter_16_1
		elseif iter_16_0 == "ctrl-increment" then
			arg_16_0.ctrlIncrement = iter_16_1
		elseif iter_16_0 == "shift-increment" then
			arg_16_0.shiftIncrement = iter_16_1
		elseif iter_16_0 == "auto-press-delay" then
			arg_16_0.autoPressDelay = iter_16_1
		elseif iter_16_0 == "fixed-slider-size" then
			arg_16_0.fixedSliderSize = iter_16_1
		end
	end
end

function UIScrollBar.onDecrement(arg_17_0)
	local var_17_0 = arg_17_0.incrementValue

	if g_keyboard.isShiftPressed() and g_keyboard.isCtrlPressed() then
		var_17_0 = 1000
	elseif g_keyboard.isCtrlPressed() then
		var_17_0 = arg_17_0.ctrlIncrement
	elseif g_keyboard.isShiftPressed() then
		var_17_0 = arg_17_0.shiftIncrement
	end

	arg_17_0:decrement(var_17_0)
end

function UIScrollBar.onIncrement(arg_18_0)
	local var_18_0 = arg_18_0.incrementValue

	if g_keyboard.isShiftPressed() and g_keyboard.isCtrlPressed() then
		var_18_0 = 1000
	elseif g_keyboard.isCtrlPressed() then
		var_18_0 = arg_18_0.ctrlIncrement
	elseif g_keyboard.isShiftPressed() then
		var_18_0 = arg_18_0.shiftIncrement
	end

	arg_18_0:increment(var_18_0)
end

function UIScrollBar.decrement(arg_19_0, arg_19_1)
	if arg_19_0.canChangeValue and not signalcall(arg_19_0.canChangeValue, arg_19_0) then
		return
	end

	arg_19_1 = arg_19_1 or arg_19_0.step

	arg_19_0:setValue(arg_19_0.value - arg_19_1)
end

function UIScrollBar.increment(arg_20_0, arg_20_1)
	if arg_20_0.canChangeValue and not signalcall(arg_20_0.canChangeValue, arg_20_0) then
		return
	end

	arg_20_1 = arg_20_1 or arg_20_0.step

	arg_20_0:setValue(arg_20_0.value + arg_20_1)
end

function UIScrollBar.setMaximum(arg_21_0, arg_21_1)
	if arg_21_1 == arg_21_0.maximum then
		return
	end

	arg_21_0.maximum = arg_21_1

	if arg_21_1 < arg_21_0.minimum then
		arg_21_0:setMinimum(arg_21_1)
	end

	if arg_21_1 < arg_21_0.value then
		arg_21_0:setValue(arg_21_1)
	else
		var_0_2(arg_21_0)
	end
end

function UIScrollBar.setMinimum(arg_22_0, arg_22_1)
	if arg_22_1 == arg_22_0.minimum then
		return
	end

	arg_22_0.minimum = arg_22_1

	if arg_22_1 > arg_22_0.maximum then
		arg_22_0:setMaximum(arg_22_1)
	end

	if arg_22_1 > arg_22_0.value then
		arg_22_0:setValue(arg_22_1)
	else
		var_0_2(arg_22_0)
	end
end

function UIScrollBar.setRange(arg_23_0, arg_23_1, arg_23_2)
	arg_23_0:setMinimum(arg_23_1)
	arg_23_0:setMaximum(arg_23_2)
end

function UIScrollBar.setValue(arg_24_0, arg_24_1)
	arg_24_1 = math.max(math.min(arg_24_1, arg_24_0.maximum), arg_24_0.minimum)

	if arg_24_0.value == arg_24_1 then
		return
	end

	local var_24_0 = arg_24_1 - arg_24_0.value

	arg_24_0.value = arg_24_1

	var_0_2(arg_24_0)

	if arg_24_0.setupDone then
		signalcall(arg_24_0.onValueChange, arg_24_0, math.round(arg_24_1), var_24_0)
	end
end

function UIScrollBar.setMouseScroll(arg_25_0, arg_25_1)
	arg_25_0.mouseScroll = arg_25_1
end

function UIScrollBar.setStep(arg_26_0, arg_26_1)
	arg_26_0.step = arg_26_1
end

function UIScrollBar.setOrientation(arg_27_0, arg_27_1)
	arg_27_0.orientation = arg_27_1
end

function UIScrollBar.setText(arg_28_0, arg_28_1)
	local var_28_0 = arg_28_0:getChildById("valueLabel")

	if var_28_0 then
		var_28_0:setText(arg_28_1)
	end
end

function UIScrollBar.onGeometryChange(arg_29_0)
	var_0_2(arg_29_0)
end

function UIScrollBar.onMouseWheel(arg_30_0, arg_30_1, arg_30_2)
	if not arg_30_0.mouseScroll or not arg_30_0:isOn() or arg_30_0.disableScroll then
		return false
	end

	if arg_30_0.canChangeValue and not signalcall(arg_30_0.canChangeValue, arg_30_0) then
		return
	end

	if arg_30_2 == MouseWheelUp then
		if arg_30_0.orientation == "vertical" then
			if arg_30_0.value <= arg_30_0.minimum then
				return false
			end

			arg_30_0:decrement()
		elseif arg_30_0.invertedView then
			if arg_30_0.value <= arg_30_0.minimum then
				return false
			end

			arg_30_0:decrement()
		else
			if arg_30_0.value >= arg_30_0.maximum then
				return false
			end

			arg_30_0:increment()
		end
	elseif arg_30_0.orientation == "vertical" then
		if arg_30_0.value >= arg_30_0.maximum then
			return false
		end

		arg_30_0:increment()
	elseif arg_30_0.invertedView then
		if arg_30_0.value >= arg_30_0.maximum then
			return false
		end

		arg_30_0:increment()
	else
		if arg_30_0.value <= arg_30_0.minimum then
			return false
		end

		arg_30_0:decrement()
	end

	return true
end

function UIScrollBar.getIncrementValue(arg_31_0)
	return arg_31_0.incrementValue
end

function UIScrollBar.setIncrementStep(arg_32_0, arg_32_1)
	arg_32_0.incrementValue = arg_32_1
end

function UIScrollBar.setDefaultScroll(arg_33_0)
	arg_33_0.defaultSlider = true
end

function UIScrollBar.getMaximum(arg_34_0)
	return arg_34_0.maximum
end

function UIScrollBar.getMinimum(arg_35_0)
	return arg_35_0.minimum
end

function UIScrollBar.getValue(arg_36_0)
	return math.round(arg_36_0.value)
end

function UIScrollBar.getStep(arg_37_0)
	return arg_37_0.step
end

function UIScrollBar.getOrientation(arg_38_0)
	return arg_38_0.orientation
end

function UIScrollBar.getShowValue(arg_39_0)
	return arg_39_0.showValue
end

function UIScrollBar.getSymbol(arg_40_0)
	return arg_40_0.symbol
end

function UIScrollBar.getMouseScroll(arg_41_0)
	return arg_41_0.mouseScroll
end

function UIScrollBar.setVirtualChilds(arg_42_0, arg_42_1)
	arg_42_0.virtualChilds = arg_42_1

	var_0_2(arg_42_0)
end

function UIScrollBar.setVisibleItems(arg_43_0, arg_43_1)
	arg_43_0.visibleItems = arg_43_1
end

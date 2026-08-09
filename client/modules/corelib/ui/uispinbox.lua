UISpinBox = extends(UITextEdit, "UISpinBox")

function UISpinBox.create()
	local var_1_0 = UISpinBox.internalCreate()

	var_1_0:setFocusable(false)
	var_1_0:setValidCharacters("0123456789")

	var_1_0.displayButtons = true
	var_1_0.minimum = 0
	var_1_0.maximum = 1
	var_1_0.value = 0
	var_1_0.step = 1
	var_1_0.firstchange = true
	var_1_0.mouseScroll = true
	var_1_0.allowModifiers = false
	var_1_0.possibleValues = {}

	var_1_0:setText("1")
	var_1_0:setValue(1)
	var_1_0:insertLuaCall("onSetup")
	var_1_0:insertLuaCall("onFocusChange")

	return var_1_0
end

function UISpinBox.onSetup(arg_2_0)
	g_mouse.bindAutoPress(arg_2_0:getChildById("up"), function()
		arg_2_0:up()
	end, 300)
	g_mouse.bindAutoPress(arg_2_0:getChildById("down"), function()
		arg_2_0:down()
	end, 300)
end

function UISpinBox.onMouseWheel(arg_5_0, arg_5_1, arg_5_2)
	if not arg_5_0.mouseScroll or arg_5_0.disableScroll then
		return false
	end

	if arg_5_2 == MouseWheelUp then
		arg_5_0:up()
	elseif arg_5_2 == MouseWheelDown then
		arg_5_0:down()
	end

	return true
end

function UISpinBox.onKeyPress(arg_6_0)
	if arg_6_0.firstchange then
		arg_6_0.firstchange = false

		arg_6_0:setText("")
	end

	scheduleEvent(function()
		arg_6_0.firstchange = true
	end, 800)

	return false
end

function UISpinBox.onTextChange(arg_8_0, arg_8_1, arg_8_2)
	if arg_8_1:len() == 0 then
		return
	end

	local var_8_0 = tonumber(arg_8_1)

	if not var_8_0 then
		arg_8_0:setText(var_8_0)

		return
	elseif var_8_0 < arg_8_0.minimum then
		arg_8_0:setText(arg_8_0.minimum)

		return
	elseif var_8_0 > arg_8_0.maximum then
		arg_8_0:setText(arg_8_0.maximum)

		return
	end

	arg_8_0:setValue(var_8_0)
end

function UISpinBox.onValueChange(arg_9_0, arg_9_1)
	return
end

function UISpinBox.onFocusChange(arg_10_0, arg_10_1)
	if not arg_10_1 and arg_10_0:getText():len() == 0 then
		arg_10_0:setText(arg_10_0.minimum)
	end
end

function UISpinBox.onStyleApply(arg_11_0, arg_11_1, arg_11_2)
	for iter_11_0, iter_11_1 in pairs(arg_11_2) do
		if iter_11_0 == "maximum" then
			arg_11_0.maximum = iter_11_1

			addEvent(function()
				arg_11_0:setMaximum(iter_11_1)
			end)
		elseif iter_11_0 == "minimum" then
			arg_11_0.minimum = iter_11_1

			addEvent(function()
				arg_11_0:setMinimum(iter_11_1)
			end)
		elseif iter_11_0 == "mouse-scroll" then
			addEvent(function()
				arg_11_0:setMouseScroll(iter_11_1)
			end)
		elseif iter_11_0 == "allow-modifier" then
			arg_11_0.allowModifiers = iter_11_1
		elseif iter_11_0 == "buttons" then
			addEvent(function()
				if iter_11_1 then
					arg_11_0:showButtons()
				else
					arg_11_0:hideButtons()
				end
			end)
		end
	end
end

function UISpinBox.showButtons(arg_16_0)
	arg_16_0:getChildById("up"):show()
	arg_16_0:getChildById("down"):show()

	arg_16_0.displayButtons = true
end

function UISpinBox.hideButtons(arg_17_0)
	arg_17_0:getChildById("up"):hide()
	arg_17_0:getChildById("down"):hide()

	arg_17_0.displayButtons = false
end

function UISpinBox.getCountByModifier(arg_18_0)
	if not arg_18_0.allowModifiers then
		return 0
	end

	local var_18_0 = 1

	if g_keyboard.getModifiers() == KeyboardAltModifier then
		var_18_0 = 1
	elseif g_keyboard.getModifiers() == KeyboardShiftModifier then
		var_18_0 = 50
	elseif g_keyboard.getModifiers() == KeyboardCtrlModifier then
		var_18_0 = 100
	end

	return var_18_0
end

function UISpinBox.up(arg_19_0)
	if not table.empty(arg_19_0.possibleValues) then
		local var_19_0 = arg_19_0.value

		for iter_19_0 = #arg_19_0.possibleValues, 1, -1 do
			if var_19_0 > arg_19_0.possibleValues[iter_19_0] then
				var_19_0 = arg_19_0.possibleValues[iter_19_0]

				break
			end
		end

		arg_19_0:setValue(var_19_0)

		return
	end

	local var_19_1 = arg_19_0.step

	if arg_19_0.allowModifiers then
		var_19_1 = arg_19_0:getCountByModifier()
	end

	arg_19_0:setValue(arg_19_0.value + var_19_1)
end

function UISpinBox.down(arg_20_0)
	if not table.empty(arg_20_0.possibleValues) then
		local var_20_0 = arg_20_0.value

		for iter_20_0, iter_20_1 in pairs(arg_20_0.possibleValues) do
			if var_20_0 < iter_20_1 then
				var_20_0 = iter_20_1

				break
			end
		end

		arg_20_0:setValue(var_20_0)

		return
	end

	local var_20_1 = arg_20_0.step

	if arg_20_0.allowModifiers then
		var_20_1 = arg_20_0:getCountByModifier()
	end

	arg_20_0:setValue(arg_20_0.value - var_20_1)
end

function UISpinBox.setValue(arg_21_0, arg_21_1, arg_21_2)
	if type(arg_21_1) == "string" then
		arg_21_1 = tonumber(arg_21_1)
	end

	arg_21_1 = arg_21_1 or 0
	arg_21_1 = math.max(math.min(arg_21_0.maximum, arg_21_1), arg_21_0.minimum)

	if arg_21_1 == arg_21_0.value then
		return
	end

	arg_21_0.value = arg_21_1

	if arg_21_0:getText():len() > 0 then
		arg_21_0:setText(arg_21_1)
	end

	local var_21_0 = arg_21_0:getChildById("up")
	local var_21_1 = arg_21_0:getChildById("down")

	if var_21_0 then
		var_21_0:setEnabled(arg_21_0.maximum ~= arg_21_0.minimum and arg_21_0.value ~= arg_21_0.maximum)
	end

	if var_21_1 then
		var_21_1:setEnabled(arg_21_0.maximum ~= arg_21_0.minimum and arg_21_0.value ~= arg_21_0.minimum)
	end

	if not arg_21_2 then
		signalcall(arg_21_0.onValueChange, arg_21_0, arg_21_1)
	end
end

function UISpinBox.getValue(arg_22_0)
	return arg_22_0.value
end

function UISpinBox.setMinimum(arg_23_0, arg_23_1)
	arg_23_1 = arg_23_1 or -9.223372036854776e+18
	arg_23_0.minimum = arg_23_1

	if arg_23_0.minimum > arg_23_0.maximum then
		arg_23_0.maximum = arg_23_0.minimum
	end

	if arg_23_1 > arg_23_0.value then
		arg_23_0:setValue(arg_23_1)
	end
end

function UISpinBox.getMinimum(arg_24_0)
	return arg_24_0.minimum
end

function UISpinBox.setMaximum(arg_25_0, arg_25_1)
	arg_25_1 = arg_25_1 or 9.223372036854776e+18
	arg_25_0.maximum = arg_25_1

	if arg_25_1 < arg_25_0.value then
		arg_25_0:setValue(arg_25_1)
	end
end

function UISpinBox.getMaximum(arg_26_0)
	return arg_26_0.maximum
end

function UISpinBox.setStep(arg_27_0, arg_27_1)
	arg_27_0.step = arg_27_1 or 1
end

function UISpinBox.setMouseScroll(arg_28_0, arg_28_1)
	arg_28_0.mouseScroll = arg_28_1
end

function UISpinBox.getMouseScroll(arg_29_0)
	return arg_29_0.mouseScroll
end

function UISpinBox.updatePossibleValues(arg_30_0, arg_30_1)
	arg_30_0.possibleValues = {}
	arg_30_0.possibleValues = arg_30_1
end

if not UIWindow then
	dofile("uiwindow")
end

UIInputBox = extends(UIWindow, "UIInputBox")

function UIInputBox.create(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = UIInputBox.internalCreate()

	var_1_0:setText(arg_1_0)

	var_1_0.inputs = {}

	function var_1_0.onEnter()
		local var_2_0 = {}

		for iter_2_0, iter_2_1 in pairs(var_1_0.inputs) do
			table.insert(var_2_0, iter_2_1())
		end

		arg_1_1(unpack(var_2_0))
		var_1_0:destroy()
	end

	function var_1_0.onEscape()
		if arg_1_2 then
			arg_1_2()
		end

		var_1_0:destroy()
	end

	return var_1_0
end

function UIInputBox.addLabel(arg_4_0, arg_4_1)
	local var_4_0 = g_ui.createWidget("InputBoxLabel", arg_4_0)

	var_4_0:setText(arg_4_1)

	return var_4_0
end

function UIInputBox.addLineEdit(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	if arg_5_1 then
		arg_5_0:addLabel(arg_5_1)
	end

	local var_5_0 = g_ui.createWidget("InputBoxLineEdit", arg_5_0)

	if arg_5_2 then
		var_5_0:setText(arg_5_2)
	end

	if arg_5_3 then
		var_5_0:setMaxLength(arg_5_3)
	end

	table.insert(arg_5_0.inputs, function()
		return var_5_0:getText()
	end)

	return var_5_0
end

function UIInputBox.addTextEdit(arg_7_0, arg_7_1, arg_7_2, arg_7_3, arg_7_4)
	if arg_7_1 then
		arg_7_0:addLabel(arg_7_1)
	end

	local var_7_0 = g_ui.createWidget("InputBoxTextEdit", arg_7_0)

	if arg_7_2 then
		var_7_0:setText(arg_7_2)
	end

	if arg_7_3 then
		var_7_0:setMaxLength(arg_7_3)
	end

	arg_7_4 = arg_7_4 or 1

	var_7_0:setHeight(var_7_0:getHeight() * arg_7_4)
	table.insert(arg_7_0.inputs, function()
		return var_7_0:getText()
	end)

	return var_7_0
end

function UIInputBox.addCheckBox(arg_9_0, arg_9_1, arg_9_2)
	local var_9_0 = g_ui.createWidget("InputBoxCheckBox", arg_9_0)

	var_9_0:setText(arg_9_1)
	var_9_0:setChecked(arg_9_2)
	table.insert(arg_9_0.inputs, function()
		return var_9_0:isChecked()
	end)

	return var_9_0
end

function UIInputBox.addComboBox(arg_11_0, arg_11_1, ...)
	if arg_11_1 then
		arg_11_0:addLabel(arg_11_1)
	end

	local var_11_0 = g_ui.createWidget("InputBoxComboBox", arg_11_0)
	local var_11_1 = {
		...
	}

	for iter_11_0 = 1, #var_11_1 do
		var_11_0:addOption(var_11_1[iter_11_0])
	end

	table.insert(arg_11_0.inputs, function()
		return var_11_0:getCurrentOption()
	end)

	return var_11_0
end

function UIInputBox.addSpinBox(arg_13_0, arg_13_1, arg_13_2, arg_13_3, arg_13_4, arg_13_5)
	if arg_13_1 then
		arg_13_0:addLabel(arg_13_1)
	end

	local var_13_0 = g_ui.createWidget("InputBoxSpinBox", arg_13_0)

	var_13_0:setMinimum(arg_13_2)
	var_13_0:setMaximum(arg_13_3)
	var_13_0:setValue(arg_13_4)
	var_13_0:setStep(arg_13_5)
	table.insert(arg_13_0.inputs, function()
		return var_13_0:getValue()
	end)

	return var_13_0
end

function UIInputBox.display(arg_15_0, arg_15_1, arg_15_2)
	arg_15_1 = arg_15_1 or tr("Ok")
	arg_15_2 = arg_15_2 or tr("Cancel")

	local var_15_0 = g_ui.createWidget("InputBoxButtonsPanel", arg_15_0)
	local var_15_1 = g_ui.createWidget("InputBoxButton", var_15_0)

	var_15_1:setText(arg_15_1)

	var_15_1.onClick = arg_15_0.onEnter

	local var_15_2 = g_ui.createWidget("InputBoxButton", var_15_0)

	var_15_2:setText(arg_15_2)

	var_15_2.onClick = arg_15_0.onEscape

	var_15_0:setHeight(var_15_1:getHeight())
	rootWidget:addChild(arg_15_0)
	arg_15_0:setStyle("InputBoxWindow")
end

function displayTextInputBox(arg_16_0, arg_16_1, arg_16_2, arg_16_3)
	local var_16_0 = UIInputBox.create(arg_16_0, arg_16_2, arg_16_3)

	var_16_0:addLineEdit(arg_16_1)
	var_16_0:display()
end

function displayNumberInputBox(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5, arg_17_6, arg_17_7)
	local var_17_0 = UIInputBox.create(arg_17_0, arg_17_2, arg_17_3)

	var_17_0:addSpinBox(arg_17_1, arg_17_4, arg_17_5, arg_17_6, arg_17_7)
	var_17_0:display()
end

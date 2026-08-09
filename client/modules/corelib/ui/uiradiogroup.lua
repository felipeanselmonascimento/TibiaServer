UIRadioGroup = newclass("UIRadioGroup")

function UIRadioGroup.create()
	local var_1_0 = UIRadioGroup.internalCreate()

	var_1_0.widgets = {}
	var_1_0.selectedWidget = nil

	return var_1_0
end

function UIRadioGroup.destroy(arg_2_0)
	for iter_2_0, iter_2_1 in pairs(arg_2_0.widgets) do
		iter_2_1.onClick = nil
	end

	arg_2_0.widgets = {}
end

function UIRadioGroup.addWidget(arg_3_0, arg_3_1)
	table.insert(arg_3_0.widgets, arg_3_1)

	function arg_3_1.onClick(arg_4_0)
		arg_3_0:selectWidget(arg_4_0)
	end
end

function UIRadioGroup.removeWidget(arg_5_0, arg_5_1)
	if arg_5_0.selectedWidget == arg_5_1 then
		arg_5_0:selectWidget(nil)
	end

	arg_5_1.onClick = nil

	table.removevalue(arg_5_0.widgets, arg_5_1)
end

function UIRadioGroup.selectWidget(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	if not arg_6_3 and arg_6_1 == arg_6_0.selectedWidget then
		return
	end

	local var_6_0 = arg_6_0.selectedWidget

	arg_6_0.selectedWidget = arg_6_1

	if var_6_0 then
		var_6_0:setChecked(false)
	end

	if arg_6_1 then
		arg_6_1:setChecked(true)
	end

	if not arg_6_2 then
		signalcall(arg_6_0.onSelectionChange, arg_6_0, arg_6_1, var_6_0)
	end
end

function UIRadioGroup.clearSelected(arg_7_0)
	if not arg_7_0.selectedWidget then
		return
	end

	local var_7_0 = arg_7_0.selectedWidget

	arg_7_0.selectedWidget:setChecked(false)

	arg_7_0.selectedWidget = nil

	signalcall(arg_7_0.onSelectionChange, arg_7_0, nil, var_7_0)
end

function UIRadioGroup.getSelectedWidget(arg_8_0)
	return arg_8_0.selectedWidget
end

function UIRadioGroup.getFirstWidget(arg_9_0)
	return arg_9_0.widgets[1]
end

function UIRadioGroup.getWidgetByIndex(arg_10_0, arg_10_1)
	return arg_10_0.widgets[arg_10_1]
end

function UIRadioGroup.getWidgetById(arg_11_0, arg_11_1)
	for iter_11_0, iter_11_1 in pairs(arg_11_0.widgets) do
		if iter_11_1:getId() == arg_11_1 then
			return iter_11_1
		end
	end

	return nil
end

function UIRadioGroup.getSelectedWidgetIndex(arg_12_0)
	for iter_12_0, iter_12_1 in pairs(arg_12_0.widgets) do
		if iter_12_1 == arg_12_0.selectedWidget then
			return iter_12_0
		end
	end

	return nil
end

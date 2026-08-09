UICheckBox = extends(UIWidget, "UICheckBox")

function UICheckBox.create()
	local var_1_0 = UICheckBox.internalCreate()

	var_1_0:setFocusable(false)
	var_1_0:setTextAlign(AlignLeft)
	var_1_0:insertLuaCall("onEnabledChange")

	return var_1_0
end

function UICheckBox.onClick(arg_2_0)
	arg_2_0:setChecked(not arg_2_0:isChecked())
end

function UICheckBox.onEnabledChange(arg_3_0, arg_3_1)
	if not arg_3_1 and arg_3_0:isChecked() then
		arg_3_0:setImageClip("0 24 12 12")
	end
end

UIButton = extends(UIWidget, "UIButton")

function UIButton.create()
	local var_1_0 = UIButton.internalCreate()

	var_1_0:setFocusable(false)
	var_1_0:setClickSound(2774)

	return var_1_0
end

function UIButton.onMouseRelease(arg_2_0, arg_2_1, arg_2_2)
	return arg_2_0:isPressed()
end

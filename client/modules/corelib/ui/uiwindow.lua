UIWindow = extends(UIWidget, "UIWindow")

function UIWindow.create()
	local var_1_0 = UIWindow.internalCreate()

	var_1_0:setTextAlign(AlignTopCenter)
	var_1_0:setDraggable(true)
	var_1_0:setAutoFocusPolicy(AutoFocusFirst)
	var_1_0:insertLuaCall("onFocusChange")

	return var_1_0
end

function UIWindow.onKeyDown(arg_2_0, arg_2_1, arg_2_2)
	if arg_2_2 == KeyboardNoModifier then
		if arg_2_1 == KeyEnter or arg_2_1 == KeyNumEnter then
			g_ui.setCallEnterKey(true)
			signalcall(arg_2_0.onEnter, arg_2_0)
		elseif arg_2_1 == KeyEscape then
			g_ui.setCallEscapeKey(true)
			signalcall(arg_2_0.onEscape, arg_2_0)
		end
	end
end

function UIWindow.onFocusChange(arg_3_0, arg_3_1)
	if arg_3_1 then
		arg_3_0:raise()
	end
end

function UIWindow.onDragEnter(arg_4_0, arg_4_1)
	if arg_4_0.static then
		return false
	end

	arg_4_0:breakAnchors()

	arg_4_0.movingReference = {
		x = arg_4_1.x - arg_4_0:getX(),
		y = arg_4_1.y - arg_4_0:getY()
	}

	return true
end

function UIWindow.onDragLeave(arg_5_0, arg_5_1, arg_5_2)
	return
end

function UIWindow.onDragMove(arg_6_0, arg_6_1, arg_6_2)
	if arg_6_0.static then
		return
	end

	local var_6_0 = {
		x = arg_6_1.x - arg_6_0.movingReference.x,
		y = arg_6_1.y - arg_6_0.movingReference.y
	}

	arg_6_0:setPosition(var_6_0)
	arg_6_0:bindRectToParent()
end

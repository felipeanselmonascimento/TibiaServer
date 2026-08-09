UIResizeBorder = extends(UIWidget, "UIResizeBorder")

function UIResizeBorder.create()
	local var_1_0 = UIResizeBorder.internalCreate()

	var_1_0:setFocusable(false)

	var_1_0.minimum = 0
	var_1_0.maximum = 4000
	var_1_0.minimumWidth = 0
	var_1_0.maximumWidth = 4000
	var_1_0.minimumHeight = 0
	var_1_0.maximumHeight = 4000

	var_1_0:insertLuaCall("onSetup")
	var_1_0:insertLuaCall("onDestroy")

	return var_1_0
end

function UIResizeBorder.onSetup(arg_2_0)
	if arg_2_0.diagonal then
		return
	end

	if arg_2_0:getWidth() > arg_2_0:getHeight() then
		arg_2_0.vertical = true
	else
		arg_2_0.vertical = false
	end
end

function UIResizeBorder.onDestroy(arg_3_0)
	if arg_3_0.hovering then
		g_mouse.popCursor(arg_3_0.cursortype)
	end
end

function UIResizeBorder.onHoverChange(arg_4_0, arg_4_1)
	if arg_4_1 then
		if g_mouse.isCursorChanged() or g_mouse.isPressed() then
			return
		end

		if arg_4_0.diagonal then
			arg_4_0.cursortype = "diagonal-right"
		elseif arg_4_0:getWidth() > arg_4_0:getHeight() then
			arg_4_0.vertical = true
			arg_4_0.cursortype = "vertical"
		else
			arg_4_0.vertical = false
			arg_4_0.cursortype = "horizontal"
		end

		g_mouse.pushCursor(arg_4_0.cursortype)

		arg_4_0.hovering = true
	elseif not arg_4_0:isPressed() and arg_4_0.hovering then
		g_mouse.popCursor(arg_4_0.cursortype)

		arg_4_0.hovering = false
	end
end

function UIResizeBorder.onMouseMove(arg_5_0, arg_5_1, arg_5_2)
	if arg_5_0:isPressed() then
		local var_5_0 = arg_5_0:getParent()

		if arg_5_0.lastParent then
			var_5_0 = g_ui.getRootWidget():recursiveGetChildById(arg_5_0.lastParent)
		end

		if var_5_0:getClassName() == "UIMiniWindow" and var_5_0.minimizeButton and var_5_0.minimizeButton:isOn() then
			return false
		end

		if arg_5_0.diagonal then
			local var_5_1 = arg_5_1.x - arg_5_0:getX() - arg_5_0:getWidth() / 2
			local var_5_2 = arg_5_1.y - arg_5_0:getY() - arg_5_0:getHeight() / 2
			local var_5_3 = math.min(math.max(var_5_0:getWidth() + var_5_1, arg_5_0.minimumWidth), arg_5_0.maximumWidth)
			local var_5_4 = math.min(math.max(var_5_0:getHeight() + var_5_2, arg_5_0.minimumHeight), arg_5_0.maximumHeight)

			var_5_0:setWidth(var_5_3)
			var_5_0:setHeight(var_5_4)
			arg_5_0:checkBoundary()

			return true
		end

		local var_5_5 = var_5_0:getParent()
		local var_5_6 = arg_5_0.maximum

		if var_5_5 and table.contains({
			"horizontalLeftPanel",
			"horizontalRightPanel"
		}, var_5_5:getId()) then
			var_5_6 = var_5_5:getHeight() - 5
		end

		local var_5_7 = 0

		if arg_5_0.vertical then
			local var_5_8 = arg_5_1.y - arg_5_0:getY() - arg_5_0:getHeight() / 2

			var_5_7 = math.min(math.max(var_5_0:getHeight() + var_5_8, arg_5_0.minimum), var_5_6)

			var_5_0:setHeight(var_5_7)
		else
			local var_5_9 = arg_5_1.x - arg_5_0:getX() - arg_5_0:getWidth() / 2

			var_5_7 = math.min(math.max(var_5_0:getWidth() + var_5_9, arg_5_0.minimum), var_5_6)

			var_5_0:setWidth(var_5_7)
		end

		arg_5_0:checkBoundary(var_5_7)

		return true
	end
end

function UIResizeBorder.onMouseRelease(arg_6_0, arg_6_1, arg_6_2)
	if not arg_6_0:isHovered() then
		g_mouse.popCursor(arg_6_0.cursortype)

		if not arg_6_0.diagonal then
			g_effects.fadeOut(arg_6_0)
		end

		arg_6_0.hovering = false
	end
end

function UIResizeBorder.onStyleApply(arg_7_0, arg_7_1, arg_7_2)
	for iter_7_0, iter_7_1 in pairs(arg_7_2) do
		if iter_7_0 == "maximum" then
			arg_7_0:setMaximum(tonumber(iter_7_1))
		elseif iter_7_0 == "minimum" then
			arg_7_0:setMinimum(tonumber(iter_7_1))
		elseif iter_7_0 == "maximum-width" then
			arg_7_0.maximumWidth = tonumber(iter_7_1)
		elseif iter_7_0 == "minimum-width" then
			arg_7_0.minimumWidth = tonumber(iter_7_1)
		elseif iter_7_0 == "maximum-height" then
			arg_7_0.maximumHeight = tonumber(iter_7_1)
		elseif iter_7_0 == "minimum-height" then
			arg_7_0.minimumHeight = tonumber(iter_7_1)
		elseif iter_7_0 == "diagonal" then
			arg_7_0.diagonal = iter_7_1 == "true" or iter_7_1 == true
		elseif iter_7_0 == "lastParent" then
			arg_7_0.lastParent = iter_7_1
		end
	end
end

function UIResizeBorder.onVisibilityChange(arg_8_0, arg_8_1)
	if arg_8_1 and arg_8_0.maximum == arg_8_0.minimum then
		arg_8_0:hide()
	end
end

function UIResizeBorder.setMaximum(arg_9_0, arg_9_1)
	arg_9_0.maximum = arg_9_1

	arg_9_0:checkBoundary()
end

function UIResizeBorder.setMinimum(arg_10_0, arg_10_1)
	arg_10_0.minimum = arg_10_1

	arg_10_0:checkBoundary()
end

function UIResizeBorder.getMaximum(arg_11_0)
	return arg_11_0.maximum
end

function UIResizeBorder.getMinimum(arg_12_0)
	return arg_12_0.minimum
end

function UIResizeBorder.setMinimumWidth(arg_13_0, arg_13_1)
	arg_13_0.minimumWidth = arg_13_1

	arg_13_0:checkBoundary()
end

function UIResizeBorder.setMaximumWidth(arg_14_0, arg_14_1)
	arg_14_0.maximumWidth = arg_14_1

	arg_14_0:checkBoundary()
end

function UIResizeBorder.setMinimumHeight(arg_15_0, arg_15_1)
	arg_15_0.minimumHeight = arg_15_1

	arg_15_0:checkBoundary()
end

function UIResizeBorder.setMaximumHeight(arg_16_0, arg_16_1)
	arg_16_0.maximumHeight = arg_16_1

	arg_16_0:checkBoundary()
end

function UIResizeBorder.setDiagonal(arg_17_0, arg_17_1)
	arg_17_0.diagonal = arg_17_1

	arg_17_0:onSetup()
end

function UIResizeBorder.setParentSize(arg_18_0, arg_18_1)
	local var_18_0 = arg_18_0:getParent()

	if arg_18_0.vertical then
		var_18_0:setHeight(arg_18_1)
	else
		var_18_0:setWidth(arg_18_1)
	end

	arg_18_0:checkBoundary(arg_18_1)
end

function UIResizeBorder.getParentSize(arg_19_0)
	local var_19_0 = arg_19_0:getParent()

	if arg_19_0.vertical then
		return var_19_0:getHeight()
	else
		return var_19_0:getWidth()
	end
end

function UIResizeBorder.checkBoundary(arg_20_0, arg_20_1)
	if arg_20_0.diagonal then
		return
	end

	arg_20_1 = arg_20_1 or arg_20_0:getParentSize()

	if arg_20_0.maximum == arg_20_0.minimum and arg_20_1 == arg_20_0.maximum then
		arg_20_0:hide()
	else
		arg_20_0:show()
	end
end

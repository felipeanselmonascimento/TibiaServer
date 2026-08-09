UISplitter = extends(UIWidget, "UISplitter")

function UISplitter.create()
	local var_1_0 = UISplitter.internalCreate()

	var_1_0:setFocusable(false)

	var_1_0.relativeMargin = "bottom"

	return var_1_0
end

function UISplitter.onHoverChange(arg_2_0, arg_2_1)
	if arg_2_1 then
		if g_mouse.isCursorChanged() or g_mouse.isPressed() then
			return
		end

		if arg_2_0:getWidth() > arg_2_0:getHeight() then
			arg_2_0.vertical = true
			arg_2_0.cursortype = "vertical"
		else
			arg_2_0.vertical = false
			arg_2_0.cursortype = "horizontal"
		end

		arg_2_0.hovering = true

		g_mouse.pushCursor(arg_2_0.cursortype)
	elseif not arg_2_0:isPressed() and arg_2_0.hovering then
		g_mouse.popCursor(arg_2_0.cursortype)

		arg_2_0.hovering = false
	end
end

function UISplitter.onMouseMove(arg_3_0, arg_3_1, arg_3_2)
	if arg_3_0:isPressed() then
		if arg_3_0.vertical then
			local var_3_0 = arg_3_1.y - arg_3_0:getY() - arg_3_0:getHeight() / 2
			local var_3_1 = arg_3_0:canUpdateMargin(arg_3_0:getMarginBottom() - var_3_0)

			if var_3_1 ~= arg_3_0:getMarginBottom() then
				arg_3_0.newMargin = var_3_1

				if not arg_3_0.event or arg_3_0.event:isExecuted() then
					arg_3_0.event = addEvent(function()
						arg_3_0:setMarginBottom(arg_3_0.newMargin)
					end)
				end
			end
		else
			local var_3_2 = arg_3_1.x - arg_3_0:getX() - arg_3_0:getWidth() / 2
			local var_3_3 = arg_3_0:canUpdateMargin(arg_3_0:getMarginRight() - var_3_2)

			if var_3_3 ~= arg_3_0:getMarginRight() then
				arg_3_0.newMargin = var_3_3

				if not arg_3_0.event or arg_3_0.event:isExecuted() then
					arg_3_0.event = addEvent(function()
						arg_3_0:setMarginRight(arg_3_0.newMargin)
					end)
				end
			end
		end

		return true
	end
end

function UISplitter.onMouseRelease(arg_6_0, arg_6_1, arg_6_2)
	if not arg_6_0:isHovered() then
		g_mouse.popCursor(arg_6_0.cursortype)

		arg_6_0.hovering = false
	end
end

function UISplitter.onStyleApply(arg_7_0, arg_7_1, arg_7_2)
	if arg_7_2["relative-margin"] then
		arg_7_0.relativeMargin = arg_7_2["relative-margin"]
	end
end

function UISplitter.canUpdateMargin(arg_8_0, arg_8_1)
	return arg_8_1
end

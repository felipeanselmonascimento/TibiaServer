UIPopupScrollMenu = extends(UIWidget, "UIPopupScrollMenu")

local var_0_0

function UIPopupScrollMenu.create()
	local var_1_0 = UIPopupScrollMenu.internalCreate()
	local var_1_1 = g_ui.createWidget("UIScrollArea", var_1_0)

	var_1_1:setLayout(UIVerticalLayout.create(var_1_0))
	var_1_1:setId("scrollArea")

	local var_1_2 = g_ui.createWidget("VerticalScrollBar", var_1_0)

	var_1_2:setId("scrollBar")

	var_1_2.pixelsScroll = false

	var_1_2:addAnchor(AnchorRight, "parent", AnchorRight)
	var_1_2:addAnchor(AnchorTop, "parent", AnchorTop)
	var_1_2:addAnchor(AnchorBottom, "parent", AnchorBottom)
	var_1_1:addAnchor(AnchorLeft, "parent", AnchorLeft)
	var_1_1:addAnchor(AnchorTop, "parent", AnchorTop)
	var_1_1:addAnchor(AnchorBottom, "parent", AnchorBottom)
	var_1_1:addAnchor(AnchorRight, "next", AnchorLeft)
	var_1_1:setVerticalScrollBar(var_1_2)
	var_1_0:insertLuaCall("onGeometryChange")
	var_1_0:insertLuaCall("onDestroy")

	var_1_0.scrollArea = var_1_1
	var_1_0.scrollBar = var_1_2

	return var_1_0
end

function UIPopupScrollMenu.setScrollbarStep(arg_2_0, arg_2_1)
	arg_2_0.scrollBar:setStep(arg_2_1)
	arg_2_0.scrollBar:setMarginBottom(1)
	arg_2_0.scrollBar:setMarginTop(1)
end

function UIPopupScrollMenu.display(arg_3_0, arg_3_1)
	if arg_3_0.scrollArea:getChildCount() == 0 then
		arg_3_0:destroy()

		return
	end

	if g_ui.isMouseGrabbed() then
		arg_3_0:destroy()

		return
	end

	if var_0_0 then
		var_0_0:destroy()
	end

	if arg_3_1 == nil then
		arg_3_1 = g_window.getMousePosition()
	end

	rootWidget:addChild(arg_3_0)
	arg_3_0:setPosition(arg_3_1)
	g_mouse.updateGrabber(arg_3_0, "")
	arg_3_0:grabMouse()

	var_0_0 = arg_3_0
end

function UIPopupScrollMenu.onGeometryChange(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0 = arg_4_0:getParent()

	if not var_4_0 then
		return
	end

	local var_4_1 = var_4_0:getY() + var_4_0:getHeight()
	local var_4_2 = var_4_0:getX() + var_4_0:getWidth()

	if var_4_1 < arg_4_2.y + arg_4_2.height then
		local var_4_3 = arg_4_2.y - arg_4_2.height

		if var_4_3 > 0 and var_4_1 > var_4_3 + arg_4_2.height then
			arg_4_0:setY(var_4_3)
		end
	end

	if var_4_2 < arg_4_2.x + arg_4_2.width then
		local var_4_4 = arg_4_2.x - arg_4_2.width

		if var_4_4 > 0 and var_4_2 > var_4_4 + arg_4_2.width then
			arg_4_0:setX(var_4_4)
		end
	end

	arg_4_0:bindRectToParent()
end

function UIPopupScrollMenu.addOption(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	local var_5_0 = g_ui.createWidget(arg_5_0:getStyleName() .. "Button", arg_5_0.scrollArea)

	function var_5_0.onClick(arg_6_0)
		arg_5_0:destroy()
		arg_5_2()
	end

	var_5_0:setText(arg_5_1)

	local var_5_1 = var_5_0:getTextSize().width + var_5_0:getMarginLeft() + var_5_0:getMarginRight() + 15

	if arg_5_3 then
		local var_5_2 = g_ui.createWidget(arg_5_0:getStyleName() .. "ShortcutLabel", var_5_0)

		var_5_2:setText(arg_5_3)

		var_5_1 = var_5_1 + var_5_2:getTextSize().width + var_5_2:getMarginLeft() + var_5_2:getMarginRight()
	end

	arg_5_0:setWidth(math.max(arg_5_0:getWidth(), var_5_1))
end

function UIPopupScrollMenu.addSeparator(arg_7_0)
	g_ui.createWidget(arg_7_0:getStyleName() .. "Separator", arg_7_0.scrollArea)
end

function UIPopupScrollMenu.onDestroy(arg_8_0)
	if var_0_0 == arg_8_0 then
		var_0_0 = nil
	end

	g_mouse.updateGrabber(arg_8_0, "")
	arg_8_0:ungrabMouse()
end

function UIPopupScrollMenu.onMousePress(arg_9_0, arg_9_1, arg_9_2)
	if not arg_9_0:containsPoint(arg_9_1) then
		arg_9_0:destroy()
	end

	return true
end

function UIPopupScrollMenu.onKeyPress(arg_10_0, arg_10_1, arg_10_2)
	if arg_10_1 == KeyEscape then
		arg_10_0:destroy()

		return true
	end

	return false
end

local function var_0_1()
	if var_0_0 then
		var_0_0:destroy()
	end
end

connect(rootWidget, {
	onGeometryChange = var_0_1
})

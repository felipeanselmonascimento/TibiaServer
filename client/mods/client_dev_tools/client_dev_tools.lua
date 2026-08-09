local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4 = false
local var_0_5 = false
local var_0_6 = false
local var_0_7
local var_0_8
local var_0_9 = {
	leftWidth = 0,
	bottomWidth = 0,
	rightWidth = 0,
	topWidth = 0
}
local var_0_10 = "#00ff88"
local var_0_11 = "#40445060"
local var_0_12 = "#808898"
local var_0_13 = "#00ff8830"
local var_0_14 = "#ffffff10"
local var_0_15 = "#00ff88"
local var_0_16 = 2

local function var_0_17()
	removeEvent(var_0_8)

	var_0_8 = nil

	if var_0_2 then
		var_0_2:setVisible(true)
	end

	if var_0_3 then
		local var_1_0 = var_0_3:getChildById("arrowLabel")

		if var_1_0 then
			var_1_0:setColor("#d0d8e8")
		end
	end
end

local function var_0_18()
	removeEvent(var_0_8)

	if var_0_4 or var_0_5 then
		return
	end

	var_0_8 = scheduleEvent(function()
		var_0_8 = nil

		if var_0_2 and not var_0_4 and not var_0_5 then
			var_0_2:setVisible(false)
		end

		if var_0_3 then
			local var_3_0 = var_0_3:getChildById("arrowLabel")

			if var_3_0 then
				var_3_0:setColor("#606878")
			end
		end
	end, 600)
end

local function var_0_19(arg_4_0, arg_4_1, arg_4_2)
	if not arg_4_0 then
		return
	end

	local var_4_0 = arg_4_0:getChildById("label")
	local var_4_1 = arg_4_0:getChildById("indicator")
	local var_4_2 = arg_4_2 or var_0_10
	local var_4_3 = arg_4_2 and arg_4_2 .. "30" or var_0_13

	if arg_4_1 then
		if var_4_0 then
			var_4_0:setColor(var_4_2)
		end

		if var_4_1 then
			var_4_1:setBackgroundColor(var_4_2)
		end

		arg_4_0:setStrokeInColor(var_4_3)
	else
		if var_4_0 then
			var_4_0:setColor(var_0_12)
		end

		if var_4_1 then
			var_4_1:setBackgroundColor(var_0_11)
		end

		arg_4_0:setStrokeInColor(var_0_14)
	end
end

local function var_0_20(arg_5_0)
	if not arg_5_0 then
		return
	end

	var_0_9.topWidth = arg_5_0:getBorderTopWidth()
	var_0_9.rightWidth = arg_5_0:getBorderRightWidth()
	var_0_9.bottomWidth = arg_5_0:getBorderBottomWidth()
	var_0_9.leftWidth = arg_5_0:getBorderLeftWidth()
	var_0_9.topColor = arg_5_0:getBorderTopColor()
	var_0_9.rightColor = arg_5_0:getBorderRightColor()
	var_0_9.bottomColor = arg_5_0:getBorderBottomColor()
	var_0_9.leftColor = arg_5_0:getBorderLeftColor()
end

local function var_0_21(arg_6_0)
	if not arg_6_0 then
		return
	end

	arg_6_0:setBorderWidthTop(var_0_9.topWidth)
	arg_6_0:setBorderWidthRight(var_0_9.rightWidth)
	arg_6_0:setBorderWidthBottom(var_0_9.bottomWidth)
	arg_6_0:setBorderWidthLeft(var_0_9.leftWidth)

	if var_0_9.topColor then
		arg_6_0:setBorderColorTop(var_0_9.topColor)
	end

	if var_0_9.rightColor then
		arg_6_0:setBorderColorRight(var_0_9.rightColor)
	end

	if var_0_9.bottomColor then
		arg_6_0:setBorderColorBottom(var_0_9.bottomColor)
	end

	if var_0_9.leftColor then
		arg_6_0:setBorderColorLeft(var_0_9.leftColor)
	end
end

local function var_0_22(arg_7_0)
	if not arg_7_0 then
		return
	end

	arg_7_0:setBorderWidthTop(var_0_16)
	arg_7_0:setBorderWidthRight(var_0_16)
	arg_7_0:setBorderWidthBottom(var_0_16)
	arg_7_0:setBorderWidthLeft(var_0_16)

	local var_7_0 = tocolor(var_0_15)

	arg_7_0:setBorderColorTop(var_7_0)
	arg_7_0:setBorderColorRight(var_7_0)
	arg_7_0:setBorderColorBottom(var_7_0)
	arg_7_0:setBorderColorLeft(var_7_0)
end

local function var_0_23(arg_8_0)
	local var_8_0 = {}
	local var_8_1 = arg_8_0

	while var_8_1 do
		local var_8_2 = var_8_1:getId()

		if var_8_2 and var_8_2 ~= "" then
			table.insert(var_8_0, 1, var_8_2)
		else
			table.insert(var_8_0, 1, var_8_1:getClassName())
		end

		var_8_1 = var_8_1:getParent()
	end

	if #var_8_0 > 6 then
		local var_8_3 = {
			var_8_0[1],
			"..."
		}

		for iter_8_0 = #var_8_0 - 3, #var_8_0 do
			table.insert(var_8_3, var_8_0[iter_8_0])
		end

		var_8_0 = var_8_3
	end

	return table.concat(var_8_0, " > ")
end

local function var_0_24(arg_9_0)
	if not arg_9_0 then
		return "none"
	end

	local var_9_0 = colortostring(arg_9_0)

	if var_9_0 == "#00000000" then
		return "transparent"
	end

	return var_9_0
end

local function var_0_25(arg_10_0)
	if not var_0_1 or not arg_10_0 then
		if var_0_1 then
			var_0_1:setVisible(false)
		end

		return
	end

	local var_10_0 = arg_10_0:getClassName()
	local var_10_1 = arg_10_0:getStyleName()
	local var_10_2 = arg_10_0:getId()
	local var_10_3 = var_10_0

	if var_10_2 and var_10_2 ~= "" then
		var_10_3 = var_10_3 .. "#" .. var_10_2
	end

	var_0_1:getChildById("headerLabel"):setText(var_10_3)

	local var_10_4 = "Style: " .. (var_10_1 or "none")

	var_0_1:getChildById("styleLabel"):setText(var_10_4)

	local var_10_5 = arg_10_0:getPosition()
	local var_10_6 = arg_10_0:getSize()

	if not var_10_5 or not var_10_6 then
		if var_0_1 then
			var_0_1:setVisible(false)
		end

		return
	end

	local var_10_7 = arg_10_0:getOpacity()
	local var_10_8 = "X: " .. var_10_5.x .. "  Y: " .. var_10_5.y .. "  |  " .. var_10_6.width .. " x " .. var_10_6.height

	if var_10_7 < 1 then
		var_10_8 = var_10_8 .. "  |  Opacity: " .. string.format("%.0f%%", var_10_7 * 100)
	end

	var_0_1:getChildById("geometryLabel"):setText(var_10_8)

	local var_10_9 = arg_10_0:getBackgroundColor()
	local var_10_10 = arg_10_0:getBackgroundGradientStart()
	local var_10_11 = arg_10_0:getBackgroundGradientEnd()
	local var_10_12 = arg_10_0:getColor()
	local var_10_13 = {}

	if var_10_10 and var_10_11 and (var_0_24(var_10_10) ~= "transparent" or var_0_24(var_10_11) ~= "transparent") then
		local var_10_14 = arg_10_0:getBackgroundGradientAngle()

		table.insert(var_10_13, "Gradient: " .. var_0_24(var_10_10) .. " -> " .. var_0_24(var_10_11) .. " (" .. string.format("%.0f", var_10_14) .. ")")
	elseif var_10_9 and var_0_24(var_10_9) ~= "transparent" then
		table.insert(var_10_13, "Background: " .. var_0_24(var_10_9))
	end

	if var_10_12 and var_0_24(var_10_12) ~= "transparent" then
		table.insert(var_10_13, "Text Color: " .. var_0_24(var_10_12))
	end

	local var_10_15 = arg_10_0:getStrokeIn()
	local var_10_16 = arg_10_0:getStrokeOut()

	if var_10_15 > 0 then
		table.insert(var_10_13, "Stroke In: " .. var_10_15 .. "px " .. var_0_24(arg_10_0:getStrokeInColor()))
	end

	if var_10_16 > 0 then
		table.insert(var_10_13, "Stroke Out: " .. var_10_16 .. "px " .. var_0_24(arg_10_0:getStrokeOutColor()))
	end

	var_0_1:getChildById("colorsLabel"):setText(#var_10_13 > 0 and table.concat(var_10_13, "\n") or "-")

	local var_10_17 = arg_10_0:getFont()
	local var_10_18 = arg_10_0:getText()
	local var_10_19 = "Font: " .. (var_10_17 or "default")

	if var_10_18 and var_10_18 ~= "" then
		local var_10_20 = var_10_18

		if #var_10_20 > 40 then
			var_10_20 = var_10_20:sub(1, 40) .. "..."
		end

		var_10_19 = var_10_19 .. "\n\"" .. var_10_20 .. "\""
	end

	var_0_1:getChildById("fontLabel"):setText(var_10_19)

	local var_10_21 = arg_10_0:getStyleSource()
	local var_10_22 = arg_10_0:getSource()
	local var_10_23 = {}

	if var_10_21 and var_10_21 ~= "" then
		table.insert(var_10_23, var_10_21)
	end

	if var_10_22 and var_10_22 ~= "" and var_10_22 ~= var_10_21 then
		table.insert(var_10_23, var_10_22)
	end

	var_0_1:getChildById("sourceLabel"):setText(#var_10_23 > 0 and table.concat(var_10_23, "\n") or "")
	var_0_1:getChildById("breadcrumbLabel"):setText(var_0_23(arg_10_0))
	var_0_1:setHeight(600)
	var_0_1:setVisible(true)
	var_0_1:raise()

	local var_10_24 = 0
	local var_10_25 = var_0_1:getPosition().y

	for iter_10_0 = 0, var_0_1:getChildCount() - 1 do
		local var_10_26 = var_0_1:getChildByIndex(iter_10_0 + 1)

		if var_10_26 then
			local var_10_27 = var_10_26:getPosition().y - var_10_25
			local var_10_28 = var_10_26:getSize().height
			local var_10_29 = var_10_26:getMarginBottom()
			local var_10_30 = var_10_27 + var_10_28 + var_10_29

			if var_10_24 < var_10_30 then
				var_10_24 = var_10_30
			end
		end
	end

	var_0_1:setHeight(math.max(var_10_24 + 8, 80))
end

local function var_0_26(arg_11_0)
	if not var_0_1 or not var_0_1:isVisible() then
		return
	end

	local var_11_0 = g_ui.getRootWidget()

	if not var_11_0 then
		return
	end

	local var_11_1 = var_11_0:getSize().width
	local var_11_2 = var_11_0:getSize().height
	local var_11_3 = var_0_1:getSize().width
	local var_11_4 = var_0_1:getSize().height
	local var_11_5 = arg_11_0.x + 15
	local var_11_6 = arg_11_0.y + 15

	if var_11_1 < var_11_5 + var_11_3 then
		var_11_5 = arg_11_0.x - var_11_3 - 10
	end

	if var_11_2 < var_11_6 + var_11_4 then
		var_11_6 = arg_11_0.y - var_11_4 - 10
	end

	if var_11_5 < 0 then
		var_11_5 = 4
	end

	if var_11_6 < 0 then
		var_11_6 = 4
	end

	var_0_1:setPosition({
		x = var_11_5,
		y = var_11_6
	})
	var_0_1:raise()
end

local function var_0_27(arg_12_0)
	if not arg_12_0 then
		return false
	end

	local var_12_0 = arg_12_0

	while var_12_0 do
		local var_12_1 = var_12_0:getId()

		if var_12_1 == "clientDevTools" or var_12_1 == "devToolsInfoPanel" then
			return true
		end

		var_12_0 = var_12_0:getParent()
	end

	return false
end

local function var_0_28(arg_13_0, arg_13_1, arg_13_2)
	if not var_0_4 or var_0_6 then
		return
	end

	local var_13_0 = rootWidget:recursiveGetChildByPos(arg_13_1, false)

	if var_0_27(var_13_0) then
		return
	end

	if var_13_0 == var_0_7 then
		var_0_26(arg_13_1)

		return
	end

	if var_0_7 then
		var_0_21(var_0_7)
	end

	var_0_7 = var_13_0

	if var_13_0 then
		var_0_20(var_13_0)
		var_0_22(var_13_0)
		var_0_25(var_13_0)
		var_0_26(arg_13_1)
	elseif var_0_1 then
		var_0_1:setVisible(false)
	end
end

local function var_0_29(arg_14_0, arg_14_1, arg_14_2)
	if not var_0_4 then
		return false
	end

	if arg_14_2 ~= MouseLeftButton then
		return false
	end

	local var_14_0 = rootWidget:recursiveGetChildByPos(arg_14_1, false)

	if var_0_27(var_14_0) then
		return false
	end

	var_0_6 = not var_0_6

	if var_0_6 then
		if var_0_1 then
			var_0_1:getChildById("headerLabel"):setColor("#ffd700")
		end
	elseif var_0_1 then
		var_0_1:getChildById("headerLabel"):setColor(var_0_10)
	end

	return true
end

function toggleInspector()
	var_0_4 = not var_0_4
	var_0_6 = false

	local var_15_0 = var_0_2 and var_0_2:getChildById("inspectorBtn")

	var_0_19(var_15_0, var_0_4)

	if var_0_4 then
		var_0_17()
		connect(rootWidget, {
			onMouseMove = var_0_28,
			onMousePress = var_0_29
		})
	else
		disconnect(rootWidget, {
			onMouseMove = var_0_28,
			onMousePress = var_0_29
		})

		if var_0_7 then
			var_0_21(var_0_7)

			var_0_7 = nil
		end

		if var_0_1 then
			var_0_1:setVisible(false)
		end

		var_0_18()
	end
end

function toggleDraw()
	var_0_5 = not var_0_5

	local var_16_0 = var_0_2 and var_0_2:getChildById("drawBtn")

	g_ui.setDebugBoxesDrawing(var_0_5)
	g_ui.setDebugThingDrawing(var_0_5)
	var_0_19(var_16_0, var_0_5)

	if var_0_5 then
		var_0_17()
	else
		var_0_18()
	end
end

function init()
	if not DEVELOPERMODE then
		return
	end

	if g_app.isMobile() then
		return
	end

	var_0_0 = g_ui.displayUI("client_dev_tools")

	if not var_0_0 then
		return
	end

	var_0_3 = var_0_0:getChildById("arrowTab")
	var_0_2 = var_0_0:getChildById("toolbarPanel")
	var_0_1 = g_ui.createWidget("DevToolsInfoPanel", rootWidget)

	local var_17_0 = var_0_2 and var_0_2:getChildById("inspectorBtn")
	local var_17_1 = var_0_2 and var_0_2:getChildById("drawBtn")

	if var_17_0 then
		var_17_0:getChildById("label"):setText("INSPECT")
	end

	if var_17_1 then
		var_17_1:getChildById("label"):setText("DRAW")
	end

	var_0_19(var_17_0, false)
	var_0_19(var_17_1, false)

	function var_0_0.onDragEnter(arg_18_0, arg_18_1)
		arg_18_0:breakAnchors()

		arg_18_0.movingReference = {
			x = arg_18_1.x - arg_18_0:getX(),
			y = arg_18_1.y - arg_18_0:getY()
		}

		return true
	end

	function var_0_0.onDragMove(arg_19_0, arg_19_1, arg_19_2)
		local var_19_0 = {
			x = arg_19_1.x - arg_19_0.movingReference.x,
			y = arg_19_1.y - arg_19_0.movingReference.y
		}

		arg_19_0:setPosition(var_19_0)
		arg_19_0:bindRectToParent()
	end

	function var_0_0.onDragLeave(arg_20_0, arg_20_1, arg_20_2)
		g_settings.set("devToolsPosX", arg_20_0:getX())
		g_settings.set("devToolsPosY", arg_20_0:getY())
	end

	local var_17_2 = g_settings.getNumber("devToolsPosX")
	local var_17_3 = g_settings.getNumber("devToolsPosY")

	if var_17_2 ~= 0 or var_17_3 ~= 0 then
		var_0_0:breakAnchors()
		var_0_0:move(var_17_2, var_17_3)
	end

	function var_0_0.onHoverChange(arg_21_0, arg_21_1)
		if arg_21_1 then
			var_0_17()
		else
			var_0_18()
		end
	end

	if var_0_3 then
		function var_0_3.onHoverChange(arg_22_0, arg_22_1)
			if arg_22_1 then
				var_0_17()
			else
				var_0_18()
			end
		end
	end

	if var_0_2 then
		function var_0_2.onHoverChange(arg_23_0, arg_23_1)
			if arg_23_1 then
				var_0_17()
			else
				var_0_18()
			end
		end
	end

	g_keyboard.bindKeyDown("Ctrl+Alt+I", toggleInspector)
end

function terminate()
	if not DEVELOPERMODE then
		return
	end

	g_keyboard.unbindKeyDown("Ctrl+Alt+I")
	removeEvent(var_0_8)

	var_0_8 = nil

	if var_0_4 then
		disconnect(rootWidget, {
			onMouseMove = var_0_28,
			onMousePress = var_0_29
		})
	end

	if var_0_7 then
		var_0_21(var_0_7)

		var_0_7 = nil
	end

	if var_0_1 then
		var_0_1:destroy()

		var_0_1 = nil
	end

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	var_0_2 = nil
	var_0_3 = nil
end

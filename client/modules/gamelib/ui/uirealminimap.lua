function UIRealMinimap.onCreate(arg_1_0)
	arg_1_0.autowalk = true
	arg_1_0.customMouseEvents = {}
	arg_1_0.alternatives = {}
end

function UIRealMinimap.onSetup(arg_2_0)
	arg_2_0.flagWindow = nil
	arg_2_0.alternatives = {}
	arg_2_0.autoWidgets = {}

	function arg_2_0.onAddAutomapFlag(arg_3_0, arg_3_1, arg_3_2)
		local var_3_0 = arg_2_0:addWidget("data/images/game/minimap/flag" .. arg_3_1 .. ".png", {
			width = 11,
			height = 11
		}, arg_3_0, arg_3_2)
		local var_3_1 = string.format("%d,%d,%d-%s-%s", arg_3_0.x, arg_3_0.y, arg_3_0.z, arg_3_1, arg_3_2)

		arg_2_0.autoWidgets[var_3_1] = var_3_0
	end

	function arg_2_0.onRemoveAutomapFlag(arg_4_0, arg_4_1, arg_4_2)
		local var_4_0 = string.format("%d,%d,%d-%s-%s", arg_4_0.x, arg_4_0.y, arg_4_0.z, arg_4_1, arg_4_2)
		local var_4_1 = arg_2_0.autoWidgets[var_4_0]

		arg_2_0:removeWidget(var_4_1)
	end

	connect(g_game, {
		onAddAutomapFlag = arg_2_0.onAddAutomapFlag,
		onRemoveAutomapFlag = arg_2_0.onRemoveAutomapFlag
	})
end

function UIRealMinimap.onDestroy(arg_5_0)
	for iter_5_0, iter_5_1 in pairs(arg_5_0.alternatives) do
		iter_5_1:destroy()
	end

	arg_5_0.alternatives = {}

	disconnect(g_game, {
		onAddAutomapFlag = arg_5_0.onAddAutomapFlag,
		onRemoveAutomapFlag = arg_5_0.onRemoveAutomapFlag
	})
	arg_5_0:destroyFlagWindow()
end

function UIRealMinimap.onVisibilityChange(arg_6_0)
	if not arg_6_0:isVisible() then
		arg_6_0:destroyFlagWindow()
	end
end

function UIRealMinimap.onCameraPositionChange(arg_7_0, arg_7_1)
	if arg_7_0.cross then
		arg_7_0:setCrossPosition(arg_7_0.cross.pos)
	end
end

function UIRealMinimap.hideFloor(arg_8_0)
	arg_8_0.floorUpWidget:hide()
	arg_8_0.floorDownWidget:hide()
end

function UIRealMinimap.hideZoom(arg_9_0)
	arg_9_0.zoomInWidget:hide()
	arg_9_0.zoomOutWidget:hide()
end

function UIRealMinimap.disableAutoWalk(arg_10_0)
	arg_10_0.autowalk = false
end

function UIRealMinimap.load(arg_11_0)
	local var_11_0 = g_settings.getNode("RealMinimap")

	if var_11_0 then
		if var_11_0.flags then
			for iter_11_0, iter_11_1 in pairs(var_11_0.flags) do
				arg_11_0:addWidget(iter_11_1.imagePath, iter_11_1.imageSize, iter_11_1.position, iter_11_1.tooltip)
			end
		end

		arg_11_0:setZoom(var_11_0.zoom)
	end
end

function UIRealMinimap.save(arg_12_0)
	local var_12_0 = {
		flags = {}
	}
	local var_12_1 = {}

	for iter_12_0, iter_12_1 in pairs(var_12_1) do
		table.insert(var_12_0.flags, {
			position = iter_12_1.pos,
			imagePath = iter_12_1.imagePath,
			imageSize = iter_12_1.imageSize,
			description = iter_12_1.tooltip
		})
	end

	var_12_0.zoom = arg_12_0:getZoom()

	g_settings.setNode("RealMinimap", var_12_0)
end

function UIRealMinimap.setCrossPosition(arg_13_0, arg_13_1)
	local var_13_0 = arg_13_0.cross

	if not arg_13_0.cross then
		var_13_0 = g_ui.createWidget("MinimapCross", arg_13_0)

		var_13_0:setIcon("/images/game/minimap/cross")

		arg_13_0.cross = var_13_0
	end

	var_13_0:setVisible(true)

	arg_13_1.z = arg_13_0:getCameraPosition().z
	var_13_0.pos = arg_13_1

	if arg_13_1 then
		arg_13_0:centerInPosition(var_13_0, arg_13_1)
	else
		var_13_0:breakAnchors()
	end
end

function UIRealMinimap.hideCross(arg_14_0)
	local var_14_0 = arg_14_0.cross

	if var_14_0 then
		var_14_0:setVisible(false)
	end
end

function UIRealMinimap.addAlternativeWidget(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	arg_15_1.pos = arg_15_2
	arg_15_1.maxZoom = arg_15_3 or 0
	arg_15_1.minZoom = minZoom

	table.insert(arg_15_0.alternatives, arg_15_1)
end

function UIRealMinimap.setAlternativeWidgetsVisible(arg_16_0, arg_16_1)
	local var_16_0 = arg_16_0:getLayout()

	var_16_0:disableUpdates()

	for iter_16_0, iter_16_1 in pairs(arg_16_0.alternatives) do
		if arg_16_1 then
			arg_16_0:insertChild(1, iter_16_1)
			arg_16_0:centerInPosition(iter_16_1, iter_16_1.pos)
		else
			arg_16_0:removeChild(iter_16_1)
		end
	end

	var_16_0:enableUpdates()
	var_16_0:update()
end

function UIRealMinimap.onZoomChange(arg_17_0, arg_17_1)
	for iter_17_0, iter_17_1 in pairs(arg_17_0.alternatives) do
		if (not iter_17_1.minZoom or arg_17_1 <= iter_17_1.minZoom) and arg_17_1 >= iter_17_1.maxZoom then
			iter_17_1:show()
		else
			iter_17_1:hide()
		end
	end

	g_tooltip.hide()
end

function UIRealMinimap.reset(arg_18_0)
	arg_18_0:setZoom(0)

	if arg_18_0.cross then
		arg_18_0:setCameraPosition(arg_18_0.cross.pos)
	end
end

function UIRealMinimap.move(arg_19_0, arg_19_1, arg_19_2)
	local var_19_0 = arg_19_0:getCameraPosition()
	local var_19_1 = arg_19_0:getScale()

	if var_19_1 > 1 then
		var_19_1 = 1
	end

	local var_19_2 = arg_19_1 / var_19_1
	local var_19_3 = arg_19_2 / var_19_1
	local var_19_4 = {
		x = var_19_0.x - var_19_2,
		y = var_19_0.y - var_19_3,
		z = var_19_0.z
	}

	arg_19_0:setCameraPosition(var_19_4)
end

function UIRealMinimap.onMouseWheel(arg_20_0, arg_20_1, arg_20_2)
	local var_20_0 = g_keyboard.getModifiers()

	if arg_20_2 == MouseWheelUp and var_20_0 == KeyboardNoModifier then
		arg_20_0:zoomIn()
	elseif arg_20_2 == MouseWheelDown and var_20_0 == KeyboardNoModifier then
		arg_20_0:zoomOut()
	elseif arg_20_2 == MouseWheelDown and var_20_0 ~= KeyboardNoModifier then
		arg_20_0:floorUp(1)
	elseif arg_20_2 == MouseWheelUp and var_20_0 ~= KeyboardNoModifier then
		arg_20_0:floorDown(1)
	end
end

function UIRealMinimap.onMousePress(arg_21_0, arg_21_1, arg_21_2)
	if not arg_21_0:isDragging() then
		arg_21_0.allowNextRelease = true
	end
end

function UIRealMinimap.onMouseMove(arg_22_0, arg_22_1, arg_22_2)
	local var_22_0 = arg_22_0:getTilePosition(arg_22_1)
	local var_22_1 = {
		x = arg_22_1.x - arg_22_2.x,
		y = arg_22_1.y - arg_22_2.y
	}

	if not var_22_0 then
		return
	end

	if arg_22_0.onHoverPosition then
		arg_22_0:onHoverPosition(var_22_0)

		local var_22_2 = arg_22_0:getWidgetInfoFromPoint(arg_22_1)
		local var_22_3 = arg_22_0:getWidgetInfoFromPoint(var_22_1)

		if var_22_2 and not var_22_3 then
			if arg_22_0:isWidgetIgnored(var_22_2.imagePath) then
				return
			end

			g_tooltip.displayText(var_22_2.tooltip)
		elseif not var_22_2 and var_22_3 then
			g_tooltip.hide()
		end
	end
end

function UIRealMinimap.onHide(arg_23_0)
	for iter_23_0, iter_23_1 in pairs(arg_23_0.customMouseEvents) do
		for iter_23_2, iter_23_3 in ipairs(iter_23_1) do
			iter_23_3.callback(arg_23_0, iter_23_3.fromMapPos, iter_23_3.fromMapPos)
		end
	end
end

function UIRealMinimap.resetCustomMouseEvent(arg_24_0)
	arg_24_0.customMouseEvents = {}
end

function UIRealMinimap.onMouseRelease(arg_25_0, arg_25_1, arg_25_2)
	modules.game_actionbar.closeCurrentMultiActionPanel()

	if arg_25_0.unclickable then
		return
	end

	if not arg_25_0.allowNextRelease then
		return true
	end

	arg_25_0.allowNextRelease = false

	local var_25_0 = arg_25_0:getTilePosition(arg_25_1)

	if not var_25_0 then
		return
	end

	local var_25_1 = arg_25_0:getWidgetInfoFromPoint(arg_25_1)

	if var_25_1 and var_25_1.type == "city" then
		arg_25_0:setSelectedCity(var_25_1.widgetId)

		local var_25_2 = g_things.getSubAreaById(var_25_1.widgetId)

		RealMap.setRegions(arg_25_0, var_25_1.widgetId, var_25_2)

		return true
	end

	local var_25_3 = arg_25_0.customMouseEvents[arg_25_2]

	if var_25_3 then
		for iter_25_0, iter_25_1 in ipairs(var_25_3) do
			if var_25_0.x >= iter_25_1.fromMapPos.x and var_25_0.x <= iter_25_1.toMapPos.x and var_25_0.y >= iter_25_1.fromMapPos.y and var_25_0.y <= iter_25_1.toMapPos.y and (iter_25_1.ignoreZ or var_25_0.z >= iter_25_1.fromMapPos.z and var_25_0.z <= iter_25_1.toMapPos.z) then
				iter_25_1.callback(arg_25_0, var_25_0, arg_25_1)
			end
		end
	end

	if arg_25_2 == MouseLeftButton and g_keyboard.isCtrlPressed() and g_keyboard.isShiftPressed() then
		g_game.sendTeleport(var_25_0)
	elseif arg_25_2 == MouseLeftButton and g_keyboard.isShiftPressed() then
		local var_25_4 = g_game.getLocalPlayer()

		if arg_25_0.autowalk then
			local var_25_5 = arg_25_0:getWidgetInfoFromPoint(arg_25_1)

			if var_25_5 then
				if var_25_5.type == "party" then
					Party.ChangeView()
				elseif var_25_4 then
					var_25_4:autoWalk(var_25_5.pos)
				end
			elseif var_25_4 then
				var_25_4:autoWalk(var_25_0)
			end
		end

		return true
	elseif arg_25_2 == MouseRightButton then
		local var_25_6 = arg_25_0:getWidgetInfoFromPoint(arg_25_1)

		-- POI fixo do cities.lua nao e marca do jogador: sem "Delete mark"
		if var_25_6 and var_25_6.type == "poi" then
			var_25_6 = nil
		end

		if var_25_6 then
			local var_25_7 = g_ui.createWidget("PopupMenu")

			g_client.setInputLockWidget(nil)
			var_25_7:setGameMenu(true)
			var_25_7:addOption(tr("Delete mark"), function()
				if var_25_6.fromUIRealMinimap then
					arg_25_0:removeWidget(var_25_6.widgetId)
					modules.game_minimap.minimapWidget:removeFlag(var_25_6.pos)
				else
					g_realMinimap.removeWidget(var_25_6.widgetId)
					modules.game_minimap.minimapWidget:removeFlag(var_25_6.pos)
				end
			end)
			var_25_7:display(arg_25_1)

			return true
		end

		local var_25_8 = g_ui.createWidget("PopupMenu")

		var_25_8:setGameMenu(true)
		var_25_8:addOption(tr("Create mark"), function()
			arg_25_0:createFlagWindow(var_25_0)
		end)
		var_25_8:display(arg_25_1)

		return true
	end

	return false
end

function UIRealMinimap.onDragEnter(arg_28_0, arg_28_1)
	arg_28_0.dragReference = arg_28_1
	arg_28_0.dragCameraReference = arg_28_0:getCameraPosition()

	return true
end

function UIRealMinimap.onDragMove(arg_29_0, arg_29_1, arg_29_2)
	local var_29_0 = arg_29_0:getScale()
	local var_29_1 = (arg_29_0.dragReference.x - arg_29_1.x) / var_29_0
	local var_29_2 = (arg_29_0.dragReference.y - arg_29_1.y) / var_29_0
	local var_29_3 = {
		x = arg_29_0.dragCameraReference.x + var_29_1,
		y = arg_29_0.dragCameraReference.y + var_29_2,
		z = arg_29_0.dragCameraReference.z
	}

	arg_29_0:setCameraPosition(var_29_3)

	return true
end

function UIRealMinimap.addCustomMouseEvent(arg_30_0, arg_30_1, arg_30_2, arg_30_3, arg_30_4, arg_30_5)
	arg_30_0.customMouseEvents = arg_30_0.customMouseEvents or {}
	arg_30_0.customMouseEvents[arg_30_1] = arg_30_0.customMouseEvents[arg_30_1] or {}

	table.insert(arg_30_0.customMouseEvents[arg_30_1], {
		fromMapPos = arg_30_2,
		toMapPos = arg_30_3,
		callback = arg_30_4,
		ignoreZ = arg_30_5
	})

	return true
end

function UIRealMinimap.onDragLeave(arg_31_0, arg_31_1, arg_31_2)
	return true
end

function UIRealMinimap.onStyleApply(arg_32_0, arg_32_1, arg_32_2)
	for iter_32_0, iter_32_1 in pairs(arg_32_2) do
		if iter_32_0 == "autowalk" then
			arg_32_0.autowalk = iter_32_1
		end
	end
end

function UIRealMinimap.createFlagWindow(arg_33_0, arg_33_1)
	if arg_33_0.flagWindow then
		return
	end

	if not arg_33_1 then
		return
	end

	modules.game_cyclopedia.Cyclopedia.endGame()

	arg_33_0.flagWindow = g_ui.createWidget("MinimapFlagWindow", rootWidget)

	g_client.setInputLockWidget(arg_33_0.flagWindow)

	local var_33_0 = arg_33_0.flagWindow:getChildById("position")
	local var_33_1 = arg_33_0.flagWindow:getChildById("description")
	local var_33_2 = arg_33_0.flagWindow:getChildById("okButton")
	local var_33_3 = arg_33_0.flagWindow:getChildById("cancelButton")

	var_33_0:setText(string.format("%i, %i, %i", arg_33_1.x, arg_33_1.y, arg_33_1.z))

	local var_33_4 = UIRadioGroup.create()

	for iter_33_0 = 0, 19 do
		local var_33_5 = arg_33_0.flagWindow:getChildById("flag" .. iter_33_0)

		var_33_5.icon = iter_33_0

		var_33_4:addWidget(var_33_5)
	end

	var_33_4:selectWidget(var_33_4:getFirstWidget())

	local function var_33_6()
		modules.game_cyclopedia.toggleRedirect("Map")
		modules.game_cyclopedia.MapCyclopedia.getWidget():addWidget("data/images/game/minimap/flag" .. var_33_4:getSelectedWidget().icon .. ".png", {
			width = 11,
			height = 11
		}, arg_33_1, var_33_1:getText())
		modules.game_minimap.minimapWidget:createFlag(arg_33_1, var_33_4:getSelectedWidget().icon, var_33_1:getText())
		arg_33_0:destroyFlagWindow(arg_33_1)
	end

	local function var_33_7()
		modules.game_cyclopedia.toggleRedirect("Map")
		arg_33_0:destroyFlagWindow(arg_33_1)
	end

	var_33_2.onClick = var_33_6
	var_33_3.onClick = var_33_7
	arg_33_0.flagWindow.onEnter = var_33_6
	arg_33_0.flagWindow.onEscape = var_33_7

	function arg_33_0.flagWindow.onDestroy()
		var_33_4:destroy()
	end
end

function UIRealMinimap.destroyFlagWindow(arg_37_0, arg_37_1)
	if arg_37_0.flagWindow then
		arg_37_0.flagWindow:destroy()

		arg_37_0.flagWindow = nil

		if arg_37_1 then
			modules.game_cyclopedia.MapCyclopedia.getWidget():setCameraPosition(arg_37_1)
		end
	end
end

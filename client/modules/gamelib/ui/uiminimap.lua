function UIMinimap.onCreate(arg_1_0)
	arg_1_0.autowalk = true
end

local function var_0_0(arg_2_0, arg_2_1, arg_2_2)
	return string.format("%d,%d,%d-%s-%s", arg_2_0.x, arg_2_0.y, arg_2_0.z, tostring(arg_2_1), tostring(arg_2_2 or ""))
end

function UIMinimap.onSetup(arg_3_0)
	arg_3_0.flagWindow = nil
	arg_3_0.flags = {}
	arg_3_0.partyColorMode = 1

	arg_3_0:setPartyColorMode(arg_3_0.partyColorMode)

	arg_3_0.alternatives = {}
	arg_3_0.autoWidgets = {}

	function arg_3_0.onRemoveAutomapFlag(arg_4_0, arg_4_1, arg_4_2)
		local var_4_0 = var_0_0(arg_4_0, arg_4_1, arg_4_2)
		local var_4_1 = arg_3_0.autoWidgets[var_4_0]

		if var_4_1 then
			arg_3_0:removeWidget(var_4_1)

			arg_3_0.autoWidgets[var_4_0] = nil
		end
	end

	connect(g_game, {
		onAddAutomapFlag = onAddAutomapFlag,
		onRemoveAutomapFlag = arg_3_0.onRemoveAutomapFlag
	})
end

function UIMinimap.onDestroy(arg_5_0)
	for iter_5_0, iter_5_1 in pairs(arg_5_0.alternatives) do
		iter_5_1:destroy()
	end

	arg_5_0.alternatives = {}

	disconnect(g_game, {
		onAddAutomapFlag = onAddAutomapFlag,
		onRemoveAutomapFlag = arg_5_0.onRemoveAutomapFlag
	})
	arg_5_0:destroyFlagWindow()

	arg_5_0.flags = {}
end

function UIMinimap.onVisibilityChange(arg_6_0)
	if not arg_6_0:isVisible() then
		arg_6_0:destroyFlagWindow()
	end
end

function UIMinimap.onCameraPositionChange(arg_7_0, arg_7_1)
	if arg_7_0.cross then
		arg_7_0:setCrossPosition(arg_7_0.cross.pos)
	end
end

function UIMinimap.hideFloor(arg_8_0)
	arg_8_0.floorUpWidget:hide()
	arg_8_0.floorDownWidget:hide()
end

function UIMinimap.hideZoom(arg_9_0)
	arg_9_0.zoomInWidget:hide()
	arg_9_0.zoomOutWidget:hide()
end

function UIMinimap.disableAutoWalk(arg_10_0)
	arg_10_0.autowalk = false
end

function UIMinimap.load(arg_11_0)
	local var_11_0 = g_settings.getNode("Minimap")

	if var_11_0 then
		if var_11_0.flags then
			for iter_11_0, iter_11_1 in pairs(var_11_0.flags) do
				local var_11_1 = arg_11_0:addWidget(iter_11_1.imagePath, iter_11_1.imageSize, iter_11_1.position, iter_11_1.description)

				arg_11_0.flags[var_11_1] = {
					imagePath = iter_11_1.imagePath,
					imageSize = iter_11_1.imageSize,
					position = iter_11_1.position,
					description = iter_11_1.description
				}
			end
		end

		arg_11_0:setZoom(var_11_0.zoom)
	end
end

function UIMinimap.save(arg_12_0)
	local var_12_0 = {
		flags = {}
	}

	for iter_12_0, iter_12_1 in pairs(arg_12_0.flags) do
		table.insert(var_12_0.flags, {
			position = iter_12_1.position,
			imagePath = iter_12_1.imagePath,
			imageSize = iter_12_1.imageSize,
			description = iter_12_1.description
		})
	end

	var_12_0.zoom = arg_12_0:getZoom()

	g_settings.setNode("Minimap", var_12_0)
end

function UIMinimap.setCrossPosition(arg_13_0, arg_13_1)
	local var_13_0 = arg_13_0.cross

	if not arg_13_0.cross then
		var_13_0 = g_ui.createWidget("MinimapCross", arg_13_0)

		var_13_0:setIcon("/images/game/minimap/cross")

		arg_13_0.cross = var_13_0
	end

	arg_13_1.z = arg_13_0:getCameraPosition().z
	var_13_0.pos = arg_13_1

	if arg_13_1 then
		arg_13_0:centerInPosition(var_13_0, arg_13_1)
	else
		var_13_0:breakAnchors()
	end
end

function UIMinimap.addAlternativeWidget(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	arg_14_1.pos = arg_14_2
	arg_14_1.maxZoom = arg_14_3 or 0
	arg_14_1.minZoom = minZoom

	table.insert(arg_14_0.alternatives, arg_14_1)
end

function UIMinimap.setAlternativeWidgetsVisible(arg_15_0, arg_15_1)
	local var_15_0 = arg_15_0:getLayout()

	var_15_0:disableUpdates()

	for iter_15_0, iter_15_1 in pairs(arg_15_0.alternatives) do
		if arg_15_1 then
			arg_15_0:insertChild(1, iter_15_1)
			arg_15_0:centerInPosition(iter_15_1, iter_15_1.pos)
		else
			arg_15_0:removeChild(iter_15_1)
		end
	end

	var_15_0:enableUpdates()
	var_15_0:update()
end

function UIMinimap.onZoomChange(arg_16_0, arg_16_1)
	for iter_16_0, iter_16_1 in pairs(arg_16_0.alternatives) do
		if (not iter_16_1.minZoom or arg_16_1 <= iter_16_1.minZoom) and arg_16_1 >= iter_16_1.maxZoom then
			iter_16_1:show()
		else
			iter_16_1:hide()
		end
	end

	g_tooltip.hide()
end

function UIMinimap.showParty(arg_17_0)
	if not arg_17_0.partyMode:isVisible() then
		arg_17_0.partyMode:show()
	end
end

function UIMinimap.resetParty(arg_18_0)
	arg_18_0.partyMode:hide()
end

function UIMinimap.switchPartyView(arg_19_0, arg_19_1)
	if arg_19_0.partyColorMode == 0 then
		arg_19_0.partyColorMode = 1

		arg_19_0:setPartyColorMode(arg_19_0.partyColorMode)
		arg_19_1:setImageSource("/images/game/minimap/party-vocation-color")
		arg_19_1:setTooltip("Enable vocation colors")
	elseif arg_19_0.partyColorMode == 1 then
		arg_19_0.partyColorMode = 2

		arg_19_0:setPartyColorMode(arg_19_0.partyColorMode)
		arg_19_1:setImageSource("/images/game/minimap/party-hidden")
		arg_19_1:setTooltip("Hide party members")
	elseif arg_19_0.partyColorMode == 2 then
		arg_19_0.partyColorMode = 0

		arg_19_0:setPartyColorMode(arg_19_0.partyColorMode)
		arg_19_1:setImageSource("/images/game/minimap/party-normal-color")
		arg_19_1:setTooltip("Enable default party colors")
	end
end

function UIMinimap.ViewUpdate(arg_20_0, arg_20_1)
	return nil
end

function UIMinimap.FloorUpdate(arg_21_0, arg_21_1)
	for iter_21_0, iter_21_1 in pairs(Party.ActivePlayers) do
		if iter_21_1.widgetId ~= 0 then
			local var_21_0 = iter_21_1.pos

			var_21_0.z = arg_21_1

			if arg_21_0.moveWidget then
				arg_21_0:moveWidget(iter_21_1.widgetId, var_21_0)
			end
		end
	end

	return nil
end

function UIMinimap.reset(arg_22_0)
	arg_22_0:setZoom(0)

	if arg_22_0.cross then
		arg_22_0:setCameraPosition(arg_22_0.cross.pos)
	end
end

function UIMinimap.move(arg_23_0, arg_23_1, arg_23_2)
	local var_23_0 = arg_23_0:getCameraPosition()
	local var_23_1 = arg_23_0:getScale()

	if var_23_1 > 1 then
		var_23_1 = 1
	end

	local var_23_2 = arg_23_1 / var_23_1
	local var_23_3 = arg_23_2 / var_23_1
	local var_23_4 = {
		x = var_23_0.x - var_23_2,
		y = var_23_0.y - var_23_3,
		z = var_23_0.z
	}

	arg_23_0:setCameraPosition(var_23_4)
end

function UIMinimap.onMouseWheel(arg_24_0, arg_24_1, arg_24_2)
	local var_24_0 = g_keyboard.getModifiers()

	if arg_24_2 == MouseWheelUp and var_24_0 == KeyboardNoModifier then
		arg_24_0:zoomIn()
	elseif arg_24_2 == MouseWheelDown and var_24_0 == KeyboardNoModifier then
		arg_24_0:zoomOut()
	elseif arg_24_2 == MouseWheelDown and var_24_0 == KeyboardCtrlModifier then
		arg_24_0:floorUp(1)
	elseif arg_24_2 == MouseWheelUp and var_24_0 == KeyboardCtrlModifier then
		arg_24_0:floorDown(1)
	end
end

function UIMinimap.onMousePress(arg_25_0, arg_25_1, arg_25_2)
	if not arg_25_0:isDragging() then
		arg_25_0.allowNextRelease = true
	end
end

function UIMinimap.onMouseMove(arg_26_0, arg_26_1, arg_26_2)
	local var_26_0 = arg_26_0:getTilePosition(arg_26_1)
	local var_26_1 = {
		x = arg_26_1.x - arg_26_2.x,
		y = arg_26_1.y - arg_26_2.y
	}

	if not var_26_0 then
		return
	end

	if arg_26_0.onHoverPosition then
		arg_26_0:onHoverPosition(var_26_0)

		local var_26_2 = arg_26_0:getWidgetInfoFromPoint(arg_26_1)
		local var_26_3 = arg_26_0:getWidgetInfoFromPoint(var_26_1)

		if var_26_2 and not var_26_3 then
			g_tooltip.displayText(var_26_2.tooltip)
		elseif not var_26_2 and var_26_3 then
			g_tooltip.hide()
		end
	end
end

function UIMinimap.onMouseRelease(arg_27_0, arg_27_1, arg_27_2)
	modules.game_actionbar.closeCurrentMultiActionPanel()

	if not arg_27_0.allowNextRelease then
		return true
	end

	arg_27_0.allowNextRelease = false

	local var_27_0 = arg_27_0:getTilePosition(arg_27_1)

	if not var_27_0 then
		return
	end

	if arg_27_2 == MouseLeftButton and g_keyboard.isCtrlPressed() and g_keyboard.isShiftPressed() then
		g_game.sendTeleport(var_27_0)
	elseif arg_27_2 == MouseLeftButton then
		local var_27_1 = g_game.getLocalPlayer()

		if arg_27_0.autowalk then
			local var_27_2 = arg_27_0:getWidgetInfoFromPoint(arg_27_1)

			if var_27_2 then
				if var_27_2.type == "party" then
					Party.ChangeView()
				end

				if var_27_1 then
					var_27_1:autoWalk(var_27_2.pos)
				end
			elseif var_27_1 then
				var_27_1:autoWalk(var_27_0)
			end
		end

		return true
	elseif arg_27_2 == MouseRightButton then
		local var_27_3 = arg_27_0:getWidgetInfoFromPoint(arg_27_1)

		-- marcador fixo de POI (NPC/casa/passage do cities.lua) nao e marca do
		-- jogador: nada de "Delete mark" nele — cai no "Create mark" normal
		if var_27_3 and var_27_3.type == "poi" then
			var_27_3 = nil
		end

		if var_27_3 then
			local var_27_4 = g_ui.createWidget("PopupMenu")

			var_27_4:setGameMenu(true)
			var_27_4:addOption(tr("Delete mark"), function()
				if var_27_3.fromUIRealMinimap then
					arg_27_0:removeWidget(var_27_3.widgetId)
				else
					g_minimap.removeWidget(var_27_3.widgetId)
					RealMap.setIgnoreFlag(var_27_3.pos)
				end

				local var_28_0 = var_27_3.pos

				for iter_28_0, iter_28_1 in pairs(arg_27_0.flags) do
					if iter_28_1.position.x == var_28_0.x and iter_28_1.position.y == var_28_0.y and iter_28_1.position.z == var_28_0.z then
						arg_27_0.flags[iter_28_0] = nil
					end
				end
			end)
			var_27_4:display(arg_27_1)

			return true
		end

		local var_27_5 = g_ui.createWidget("PopupMenu")

		var_27_5:setGameMenu(true)
		var_27_5:addOption(tr("Create mark"), function()
			arg_27_0:createFlagWindow(var_27_0)
		end)
		var_27_5:display(arg_27_1)

		return true
	end

	return false
end

function UIMinimap.getFlagByPos(arg_30_0, arg_30_1)
	for iter_30_0, iter_30_1 in pairs(arg_30_0.flags) do
		if iter_30_1.position.x == arg_30_1.x and iter_30_1.position.y == arg_30_1.y and iter_30_1.position.z == arg_30_1.z then
			return iter_30_1
		end
	end

	return nil
end

function UIMinimap.onDragEnter(arg_31_0, arg_31_1)
	arg_31_0.dragReference = arg_31_1
	arg_31_0.dragCameraReference = arg_31_0:getCameraPosition()

	return true
end

function UIMinimap.onDragMove(arg_32_0, arg_32_1, arg_32_2)
	local var_32_0 = arg_32_0:getScale()
	local var_32_1 = (arg_32_0.dragReference.x - arg_32_1.x) / var_32_0
	local var_32_2 = (arg_32_0.dragReference.y - arg_32_1.y) / var_32_0
	local var_32_3 = {
		x = arg_32_0.dragCameraReference.x + var_32_1,
		y = arg_32_0.dragCameraReference.y + var_32_2,
		z = arg_32_0.dragCameraReference.z
	}

	arg_32_0:setCameraPosition(var_32_3)

	return true
end

function UIMinimap.onDragLeave(arg_33_0, arg_33_1, arg_33_2)
	return true
end

function UIMinimap.onStyleApply(arg_34_0, arg_34_1, arg_34_2)
	for iter_34_0, iter_34_1 in pairs(arg_34_2) do
		if iter_34_0 == "autowalk" then
			arg_34_0.autowalk = iter_34_1
		end
	end
end

function UIMinimap.getFlags(arg_35_0)
	return arg_35_0.flags or {}
end

function UIMinimap.createFlag(arg_36_0, arg_36_1, arg_36_2, arg_36_3)
	local var_36_0 = arg_36_0:addWidget("data/images/game/minimap/flag" .. arg_36_2 .. ".png", {
		height = 11,
		width = 11
	}, arg_36_1, arg_36_3)

	arg_36_0.flags[var_36_0] = {
		imagePath = "data/images/game/minimap/flag" .. arg_36_2 .. ".png",
		imageSize = {
			height = 11,
			width = 11
		},
		position = arg_36_1,
		description = arg_36_3
	}
end

function UIMinimap.removeFlag(arg_37_0, arg_37_1)
	for iter_37_0, iter_37_1 in pairs(arg_37_0.flags) do
		if iter_37_1.position.x == arg_37_1.x and iter_37_1.position.y == arg_37_1.y and iter_37_1.position.z == arg_37_1.z then
			arg_37_0.flags[iter_37_0] = nil

			arg_37_0:removeWidget(iter_37_0)

			break
		end
	end
end

function UIMinimap.createFlagWindow(arg_38_0, arg_38_1)
	if arg_38_0.flagWindow then
		return
	end

	if not arg_38_1 then
		return
	end

	arg_38_0.flagWindow = g_ui.createWidget("MinimapFlagWindow", rootWidget)

	g_client.setInputLockWidget(arg_38_0.flagWindow)

	local var_38_0 = arg_38_0.flagWindow:getChildById("position")
	local var_38_1 = arg_38_0.flagWindow:getChildById("description")
	local var_38_2 = arg_38_0.flagWindow:getChildById("okButton")
	local var_38_3 = arg_38_0.flagWindow:getChildById("cancelButton")

	var_38_0:setText(string.format("%i, %i, %i", arg_38_1.x, arg_38_1.y, arg_38_1.z))

	local var_38_4 = UIRadioGroup.create()

	for iter_38_0 = 0, 19 do
		local var_38_5 = arg_38_0.flagWindow:getChildById("flag" .. iter_38_0)

		var_38_5.icon = iter_38_0

		var_38_4:addWidget(var_38_5)
	end

	var_38_4:selectWidget(var_38_4:getFirstWidget())

	local function var_38_6()
		local var_39_0 = arg_38_0:addWidget("data/images/game/minimap/flag" .. var_38_4:getSelectedWidget().icon .. ".png", {
			height = 11,
			width = 11
		}, arg_38_1, var_38_1:getText())

		arg_38_0.flags[var_39_0] = {
			imagePath = "data/images/game/minimap/flag" .. var_38_4:getSelectedWidget().icon .. ".png",
			imageSize = {
				height = 11,
				width = 11
			},
			position = arg_38_1,
			description = var_38_1:getText()
		}

		arg_38_0:destroyFlagWindow()
	end

	local function var_38_7()
		arg_38_0:destroyFlagWindow()
	end

	var_38_2.onClick = var_38_6
	var_38_3.onClick = var_38_7
	arg_38_0.flagWindow.onEnter = var_38_6
	arg_38_0.flagWindow.onEscape = var_38_7

	function arg_38_0.flagWindow.onDestroy()
		var_38_4:destroy()
	end
end

function UIMinimap.destroyFlagWindow(arg_42_0)
	if arg_42_0.flagWindow then
		arg_42_0.flagWindow:destroy()

		arg_42_0.flagWindow = nil
	end

	g_client.setInputLockWidget(nil)
end

function onAddAutomapFlag(arg_43_0, arg_43_1, arg_43_2)
	local var_43_0 = modules.game_minimap.minimapWidget
	local var_43_1 = 10000
	local var_43_2 = 400
	local var_43_3 = "data/images/game/minimap/background-for-highlighting-markers"
	local var_43_4 = {
		height = 15,
		width = 15
	}

	local function var_43_5(arg_44_0, arg_44_1, arg_44_2, arg_44_3, arg_44_4, arg_44_5)
		local var_44_0 = arg_44_0:addWidget(var_43_3, var_43_4, arg_44_1, "")
		local var_44_1 = arg_44_0:addWidget(arg_44_2, arg_44_3, arg_44_1, arg_44_4)
		local var_44_2 = true
		local var_44_3 = 0

		local function var_44_4()
			var_44_3 = var_44_3 + var_43_2

			if var_44_3 >= var_43_1 then
				if var_44_2 and var_44_0 then
					arg_44_0:removeWidget(var_44_0)
				end

				if arg_44_5 then
					arg_44_5(var_44_1)
				end

				return
			end

			if var_44_2 then
				arg_44_0:removeWidget(var_44_0)

				var_44_0 = nil
				var_44_2 = false
			else
				arg_44_0:removeWidget(var_44_1)

				var_44_0 = arg_44_0:addWidget(var_43_3, var_43_4, arg_44_1, "")
				var_44_1 = arg_44_0:addWidget(arg_44_2, arg_44_3, arg_44_1, arg_44_4)
				var_44_2 = true
			end

			scheduleEvent(var_44_4, var_43_2)
		end

		scheduleEvent(var_44_4, var_43_2)
	end

	local var_43_6 = {
		height = 11,
		width = 11
	}

	-- O `addWidget` vivia so' no UIRealMinimap, e o `minimapWidget` do game_minimap e' um
	-- UIMinimap puro (estilo `Minimap`): o metodo era nil e o primeiro marcador que o
	-- servidor mandasse (0xDD, `player:addMapMark`) levantava "attempt to call method
	-- 'addWidget'" DENTRO do parse do pacote -- o cliente morria no pacote seguinte.
	-- Hoje a API de marcador mora no UIMinimap (base), entao isto funciona; a guarda
	-- fica para nao repetir a historia se alguem passar outro widget por aqui.
	if var_43_0 and var_43_0.addWidget then
		local var_43_7 = "data/images/game/minimap/flag" .. arg_43_1 .. ".png"
		local var_43_8 = arg_43_2
		local var_43_9 = var_0_0(arg_43_0, arg_43_1, var_43_8)

		var_43_5(var_43_0, arg_43_0, var_43_7, var_43_6, var_43_8, function(arg_46_0)
			local var_46_0 = var_43_0.autoWidgets[var_43_9]

			if var_46_0 then
				var_43_0:removeWidget(var_46_0)
			end

			var_43_0.autoWidgets[var_43_9] = arg_46_0
		end)
	end
end

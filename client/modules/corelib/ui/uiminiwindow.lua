UIMiniWindow = extends(UIWindow, "UIMiniWindow")

local var_0_0 = {
	questTracker = "questTrackerWidget",
	preyTracker = "preyWidget",
	analyserMiniWindow = "analyticsSelectorWidget",
	skillWindow = "skillsWidget",
	spellList = "spellListWidget",
	vipWindow = "vipWidget",
	BattleWindow = "battleListWidget",
	bestiaryTrackerWindow = "bestiaryTrackerWidget",
	imbuementTrackerWindow = "imbuementTrackerWidget",
	bossTrackerWindow = "bosstiaryTrackerWidget",
	unjustifiedPointsWindow = "unjustifiedPoinsWidget"
}

local function var_0_1(arg_1_0)
	for iter_1_0, iter_1_1 in pairs(var_0_0) do
		if string.find(arg_1_0, iter_1_0) then
			return iter_1_1
		end
	end

	return nil
end

function UIMiniWindow.create()
	local var_2_0 = UIMiniWindow.internalCreate()

	var_2_0.UIMiniWindowContainer = true
	var_2_0.dragStarted = false

	var_2_0:addSound(ESoundUI.SoundTypeClick, 2785)
	var_2_0:insertLuaCall("onFocusChange")

	return var_2_0
end

function UIMiniWindow.open(arg_3_0)
	arg_3_0:setVisible(true)

	arg_3_0.isOpen = true

	signalcall(arg_3_0.onOpen, arg_3_0)
end

function UIMiniWindow.isOpened(arg_4_0)
	return arg_4_0.isOpen
end

function UIMiniWindow.close(arg_5_0)
	if not arg_5_0:isExplicitlyVisible() then
		return
	end

	if arg_5_0.forceOpen then
		return
	end

	arg_5_0:setVisible(false)

	local var_5_0 = var_0_1(arg_5_0:getId())

	if var_5_0 and modules.game_sidebuttons then
		local var_5_1 = true

		if var_5_0 == "battleListWidget" then
			for iter_5_0, iter_5_1 in ipairs(modules.game_battle.battleClasses) do
				if iter_5_1.window:getId() == arg_5_0:getId() then
					iter_5_1.window:close()
				end

				if iter_5_1.window:isVisible() then
					var_5_1 = false

					break
				end
			end
		end

		if var_5_1 or var_5_0 ~= "battleListWidget" then
			modules.game_sidebuttons.setButtonVisible(var_5_0, false)
		end
	end

	if arg_5_0:getId():find("container") then
		g_game.doThing(false)
		g_game.close(arg_5_0.container)
		g_game.doThing(true)
	elseif arg_5_0:getId():find("PartyWindow") then
		modules.game_sidebuttons.setButtonVisible("partyWidget", false)
	elseif arg_5_0:getId() == "lockerSearchWindow" then
		modules.game_search_locker.toggleSearchFocus()
	end

	arg_5_0.isOpen = false

	signalcall(arg_5_0.onClose, arg_5_0)
end

function UIMiniWindow.minimize(arg_6_0)
	arg_6_0:setOn(true)

	if arg_6_0:getChildById("contentsPanel") then
		arg_6_0:getChildById("contentsPanel"):hide()
	end

	if arg_6_0:getChildById("contentPanel") then
		arg_6_0:getChildById("contentPanel"):hide()
	end

	if arg_6_0:getChildById("headPanel") then
		arg_6_0:getChildById("headPanel"):hide()
	end

	if arg_6_0:getChildById("setupPanel") then
		arg_6_0:getChildById("setupPanel"):hide()
	end

	if arg_6_0:getChildById("filterPanel") then
		arg_6_0:getChildById("filterPanel"):hide()
	end

	if arg_6_0:recursiveGetChildById("pagePanel") then
		arg_6_0:recursiveGetChildById("pagePanel"):setHeight(0)
	end

	if arg_6_0:getChildById("miniwindowScrollBar") then
		arg_6_0:getChildById("miniwindowScrollBar"):hide()
	end

	if arg_6_0:getChildById("bottomResizeBorder") then
		arg_6_0:getChildById("bottomResizeBorder"):hide()
	end

	local var_6_0 = arg_6_0:recursiveGetChildById("miniborder")

	if var_6_0 then
		var_6_0:hide()
	end

	if arg_6_0.minimizeButton then
		arg_6_0.minimizeButton:setOn(true)
	end

	arg_6_0.minimized = true
	arg_6_0.maximizedHeight = arg_6_0:getHeight()

	arg_6_0:setHeight(arg_6_0.minimizedHeight)
end

function UIMiniWindow.maximize(arg_7_0)
	arg_7_0:setOn(false)

	if arg_7_0:getChildById("contentsPanel") then
		arg_7_0:getChildById("contentsPanel"):show()
	end

	if arg_7_0:getChildById("contentPanel") then
		arg_7_0:getChildById("contentPanel"):show()
	end

	if arg_7_0:getChildById("miniwindowScrollBar") then
		arg_7_0:getChildById("miniwindowScrollBar"):show()
	end

	if arg_7_0:getChildById("bottomResizeBorder") then
		arg_7_0:getChildById("bottomResizeBorder"):show()
	end

	if arg_7_0:getChildById("headPanel") then
		arg_7_0:getChildById("headPanel"):show()
	end

	if arg_7_0:getChildById("setupPanel") then
		arg_7_0:getChildById("setupPanel"):show()
	end

	if arg_7_0:recursiveGetChildById("pagePanel") then
		arg_7_0:recursiveGetChildById("pagePanel"):setHeight(24)
	end

	if arg_7_0:getChildById("filterPanel") then
		arg_7_0:getChildById("filterPanel"):show()
	end

	local var_7_0 = arg_7_0:recursiveGetChildById("miniborder")

	if var_7_0 then
		var_7_0:show()
	end

	if arg_7_0.minimizeButton then
		arg_7_0.minimizeButton:setOn(false)
	end

	arg_7_0.minimized = false

	arg_7_0:setHeight(arg_7_0.maximizedHeight)

	local var_7_1 = arg_7_0:getParent()

	if var_7_1 and var_7_1:getClassName() == "UIMiniWindowContainer" then
		var_7_1:fitAll(arg_7_0)
	end

	signalcall(arg_7_0.onMaximize, arg_7_0)
end

function UIMiniWindow.lock(arg_8_0)
	local var_8_0 = arg_8_0:getChildById("lockButton")

	if var_8_0 then
		var_8_0:setOn(true)
	end

	arg_8_0:setDraggable(false)
	arg_8_0:setBorderWidth(1)
	arg_8_0:setBorderColor("$var-text-cip-store-red")
	signalcall(arg_8_0.onLockChange, arg_8_0)
end

function UIMiniWindow.unlock(arg_9_0)
	local var_9_0 = arg_9_0:getChildById("lockButton")

	if var_9_0 then
		var_9_0:setOn(false)
	end

	arg_9_0:setDraggable(true)
	arg_9_0:setBorderWidth(0)
	signalcall(arg_9_0.onLockChange, arg_9_0)
end

function UIMiniWindow.setup(arg_10_0)
	if arg_10_0.closeButton then
		function arg_10_0.closeButton.onClick()
			arg_10_0:close()
		end

		if arg_10_0.forceOpen and arg_10_0.closeButton then
			arg_10_0.closeButton:hide()
		end
	end

	if arg_10_0.minimizeButton then
		function arg_10_0.minimizeButton.onClick()
			if arg_10_0:isOn() then
				arg_10_0:maximize()
			else
				arg_10_0:minimize()
			end
		end
	end

	local var_10_0 = arg_10_0:getChildById("lockButton")

	if var_10_0 then
		function var_10_0.onClick()
			if arg_10_0:isDraggable() then
				arg_10_0:lock()
			else
				arg_10_0:unlock()
			end
		end
	end

	local var_10_1 = arg_10_0:getChildById("filterBattleButton")

	if var_10_1 then
		var_10_1:setOn(true)

		if arg_10_0.onFilter ~= nil then
			function var_10_1.onClick()
				signalcall(arg_10_0.onFilter, arg_10_0)
			end
		else
			var_10_1:hide()
		end
	end

	local var_10_2 = arg_10_0:getChildById("extraBattleButton")

	if var_10_2 then
		if arg_10_0.onBattleExtra ~= nil then
			function var_10_2.onClick()
				signalcall(arg_10_0.onBattleExtra, arg_10_0)
			end
		else
			var_10_2:hide()
		end
	end

	local var_10_3 = arg_10_0:getChildById("redirectBattleButton")

	if var_10_3 then
		if arg_10_0.onBattleRedirect ~= nil then
			function var_10_3.onClick()
				signalcall(arg_10_0.onBattleRedirect, arg_10_0)
			end
		else
			var_10_3:hide()
		end
	end

	local var_10_4 = arg_10_0:getChildById("extraButton")

	if var_10_4 then
		if arg_10_0.onExtra ~= nil then
			function var_10_4.onClick()
				signalcall(arg_10_0.onExtra, arg_10_0)
			end
		else
			var_10_4:hide()
		end
	end

	local var_10_5 = arg_10_0:getChildById("filterContainer")

	if var_10_5 and not arg_10_0.containerWindow then
		var_10_5:hide()
	end

	local var_10_6 = arg_10_0:getChildById("redirectButton")

	if var_10_6 then
		if arg_10_0.onRedirect ~= nil then
			function var_10_6.onClick()
				signalcall(arg_10_0.onRedirect, arg_10_0)
			end
		else
			var_10_6:hide()
		end
	end

	if arg_10_0.miniwindowTopBar then
		function arg_10_0.miniwindowTopBar.onDoubleClick()
			if arg_10_0:isOn() then
				arg_10_0:maximize()
			else
				arg_10_0:minimize()
			end
		end
	end

	if arg_10_0.bottomResizeBorder then
		function arg_10_0.bottomResizeBorder.onDoubleClick()
			arg_10_0:setHeight(arg_10_0.bottomResizeBorder:getMinimum())
		end
	end

	local var_10_7 = arg_10_0:getParent()
	local var_10_8 = {}

	if g_settings.getNodeSize("MiniWindows") < 50 then
		var_10_8 = g_settings.getNode("MiniWindows")
	end

	if var_10_8 then
		local var_10_9 = var_10_8[arg_10_0:getId()]

		if var_10_9 then
			if arg_10_0:getId() == "skillWindow" and not var_10_9.closed then
				modules.game_sidebuttons.setButtonVisible("skillsWidget", true)
			end

			if arg_10_0:getId() == "battleWindow" and not var_10_9.closed then
				modules.game_sidebuttons.setButtonVisible("battleListWidget", true)
			end

			if arg_10_0:getId() == "vipWindow" and not var_10_9.closed then
				modules.game_sidebuttons.setButtonVisible("vipWidget", true)
			end

			if arg_10_0:getId() == "spellListWidget" and not var_10_9.closed then
				modules.game_sidebuttons.setButtonVisible("spellListWidget", true)
			end

			if var_10_9.parentId then
				local var_10_10 = rootWidget:recursiveGetChildById(var_10_9.parentId)

				if var_10_10 then
					if var_10_10:getClassName() == "UIMiniWindowContainer" and var_10_9.index and var_10_10:isOn() then
						arg_10_0:setParent(var_10_10, true)

						arg_10_0.miniIndex = var_10_9.index

						var_10_10:scheduleInsert(arg_10_0, var_10_9.index)
					elseif var_10_9.position then
						arg_10_0:setParent(var_10_10, true)
						arg_10_0:setPosition(topoint(var_10_9.position))
					end
				end
			end

			if var_10_9.minimized then
				arg_10_0:minimize(true)
			elseif var_10_9.height and arg_10_0:isResizeable() then
				arg_10_0:setHeight(var_10_9.height)
			end

			if var_10_9.closed and not arg_10_0.multiOpen and not arg_10_0.forceOpen and not arg_10_0.containerWindow then
				arg_10_0:close(true)
			end

			if var_10_9.locked then
				arg_10_0:lock(true)
			end
		elseif not arg_10_0.forceOpen and arg_10_0.autoOpen ~= nil and (arg_10_0.autoOpen == 0 or arg_10_0.autoOpen == false) and not arg_10_0.containerWindow then
			arg_10_0:close(true)
		end
	end

	local var_10_11 = arg_10_0:getParent()

	arg_10_0.miniLoaded = true

	if arg_10_0.save then
		if var_10_7 and var_10_7:getClassName() == "UIMiniWindowContainer" and not arg_10_0.containerWindow then
			addEvent(function()
				var_10_7:order()
			end)
		end

		if var_10_11 and var_10_11:getClassName() == "UIMiniWindowContainer" and var_10_11 ~= var_10_7 then
			addEvent(function()
				var_10_11:order()
			end)
		end
	end

	arg_10_0:fitOnParent()
end

function UIMiniWindow.onVisibilityChange(arg_23_0, arg_23_1)
	arg_23_0:fitOnParent()
end

function UIMiniWindow.onDragEnter(arg_24_0, arg_24_1)
	local var_24_0 = arg_24_0:getParent()

	if not var_24_0 then
		return false
	end

	local var_24_1 = arg_24_0:getChildById("lockButton")

	if var_24_1 and var_24_1:isOn() then
		return false
	end

	if var_24_0:getClassName() == "UIMiniWindowContainer" then
		local var_24_2 = var_24_0:getParent():getParent()

		var_24_0:removeChild(arg_24_0)
		var_24_2:addChild(arg_24_0)
	end

	local var_24_3 = arg_24_0:getPosition()

	arg_24_0.movingReference = {
		x = arg_24_1.x - var_24_3.x,
		y = arg_24_1.y - var_24_3.y
	}

	arg_24_0:setPosition(var_24_3)

	arg_24_0.free = true
	arg_24_0.dragStarted = true

	return true
end

function UIMiniWindow.onDragLeave(arg_25_0, arg_25_1, arg_25_2)
	local var_25_0 = arg_25_0:getChildById("lockButton")

	if var_25_0 and var_25_0:isOn() then
		return false
	end

	if not arg_25_0.dragStarted then
		return false
	end

	arg_25_0.dragStarted = false

	local var_25_1 = rootWidget:recursiveGetChildrenByMarginPos(arg_25_2)
	local var_25_2 = {
		"inventoryWindow",
		"analyserMiniWindow",
		"mainButtonsWindow",
		"healthInfoWindow",
		"tradeWindow",
		"imbuementTrackerWindow"
	}
	local var_25_3 = {
		"gameLeftPanel",
		"gameRightPanel",
		"rightPanel2",
		"rightPanel3",
		"rightPanel4",
		"leftPanel1",
		"leftPanel2",
		"leftPanel3",
		"leftPanel4",
		"horizontalLeftPanel",
		"horizontalRightPanel"
	}
	local var_25_4 = 0
	local var_25_5

	for iter_25_0 = 1, #var_25_1 do
		local var_25_6 = var_25_1[iter_25_0]

		if table.contains(var_25_3, var_25_6:getId()) and (not table.contains({
			"horizontalLeftPanel",
			"horizontalRightPanel"
		}, var_25_6:getId()) or not table.contains(var_25_2, arg_25_0:getId())) then
			if table.contains({
				"horizontalLeftPanel",
				"horizontalRightPanel"
			}, var_25_6:getId()) then
				if var_25_6:getChildInPanel() == 1 then
					var_25_4 = 1
					var_25_5 = var_25_6
				end
			else
				var_25_4 = 1
				var_25_5 = var_25_6
			end
		end
	end

	if var_25_4 == 0 and not m_interface.addToPanels(arg_25_0) then
		arg_25_0:close()

		return false
	end

	if var_25_5 and var_25_5:getEmptySlot(arg_25_0) < arg_25_0:getHeight() and var_25_5:getEmptySlot(arg_25_0) < arg_25_0:getMinimumHeight() and var_25_5:getEmptySlot(arg_25_0) > 10 then
		arg_25_0:setHeight(var_25_5:getEmptySlot(arg_25_0))
	end

	if arg_25_0.movedWidget then
		arg_25_0.setMovedChildMargin(arg_25_0.movedOldMargin or 0)

		arg_25_0.movedWidget = nil
		arg_25_0.setMovedChildMargin = nil
		arg_25_0.movedOldMargin = nil
		arg_25_0.movedIndex = nil
	end

	if table.contains({
		"horizontalLeftPanel",
		"horizontalRightPanel"
	}, arg_25_0:getParent():getId()) then
		arg_25_0:getParent():setHeight(arg_25_0:getParent():getHeight() - 5)
	end

	UIWindow:onDragLeave(arg_25_0, arg_25_1, arg_25_2)

	if table.contains({
		"horizontalLeftPanel",
		"horizontalRightPanel"
	}, arg_25_0:getParent():getId()) then
		arg_25_0:getParent():setHeight(arg_25_0:getParent():getHeight() + 5)
	end

	if arg_25_0:getHeight() > arg_25_0:getParent():getHeight() then
		arg_25_0:setHeight(arg_25_0:getParent():getHeight() - 5)
	end
end

function UIMiniWindow.onDragMove(arg_26_0, arg_26_1, arg_26_2)
	local var_26_0 = arg_26_1.y - arg_26_2.y
	local var_26_1 = rootWidget:recursiveGetChildrenByMarginPos(arg_26_1)
	local var_26_2 = false

	for iter_26_0 = 1, #var_26_1 do
		local var_26_3 = var_26_1[iter_26_0]

		if var_26_3:getParent():getClassName() == "UIMiniWindowContainer" then
			var_26_2 = true

			local var_26_4 = var_26_3:getY() + var_26_3:getHeight() / 2

			if var_26_3 == arg_26_0.movedWidget and var_26_4 > arg_26_1.y and var_26_0 < var_26_4 then
				break
			end

			if arg_26_0.movedWidget then
				arg_26_0.setMovedChildMargin(arg_26_0.movedOldMargin or 0)

				arg_26_0.setMovedChildMargin = nil
			end

			if var_26_4 > arg_26_1.y then
				arg_26_0.movedOldMargin = var_26_3:getMarginTop()

				function arg_26_0.setMovedChildMargin(arg_27_0)
					var_26_3:setMarginTop(arg_27_0)
				end

				arg_26_0.movedIndex = 0
			else
				arg_26_0.movedOldMargin = var_26_3:getMarginBottom()

				function arg_26_0.setMovedChildMargin(arg_28_0)
					var_26_3:setMarginBottom(arg_28_0)
				end

				arg_26_0.movedIndex = 1
			end

			arg_26_0.movedWidget = var_26_3

			arg_26_0.setMovedChildMargin(arg_26_0:getHeight())

			break
		end
	end

	if not var_26_2 and arg_26_0.movedWidget then
		arg_26_0.setMovedChildMargin(arg_26_0.movedOldMargin or 0)

		arg_26_0.movedWidget = nil
	end

	return UIWindow.onDragMove(arg_26_0, arg_26_1, arg_26_2)
end

function UIMiniWindow.onMousePress(arg_29_0)
	local var_29_0 = arg_29_0:getParent()

	if not var_29_0 then
		return false
	end

	if var_29_0:getClassName() ~= "UIMiniWindowContainer" then
		arg_29_0:raise()

		return true
	end
end

function UIMiniWindow.onFocusChange(arg_30_0, arg_30_1)
	if not arg_30_1 then
		return
	end

	local var_30_0 = arg_30_0:getParent()

	if var_30_0 and var_30_0:getClassName() ~= "UIMiniWindowContainer" then
		arg_30_0:raise()
	end
end

function UIMiniWindow.onHeightChange(arg_31_0, arg_31_1)
	arg_31_0:fitOnParent()
end

function UIMiniWindow.disableResize(arg_32_0)
	if arg_32_0.bottomResizeBorder then
		arg_32_0.bottomResizeBorder:disable()
	end
end

function UIMiniWindow.enableResize(arg_33_0)
	if arg_33_0.bottomResizeBorder then
		arg_33_0.bottomResizeBorder:enable()
	end
end

function UIMiniWindow.fitOnParent(arg_34_0)
	local var_34_0 = arg_34_0:getParent()

	if arg_34_0:isVisible() and var_34_0 and var_34_0:getClassName() == "UIMiniWindowContainer" then
		var_34_0:fitAll(arg_34_0)
	end
end

function UIMiniWindow.setParent(arg_35_0, arg_35_1)
	UIWidget.setParent(arg_35_0, arg_35_1)
	arg_35_0:fitOnParent()
end

function UIMiniWindow.setHeight(arg_36_0, arg_36_1)
	UIWidget.setHeight(arg_36_0, arg_36_1)
	signalcall(arg_36_0.onHeightChange, arg_36_0, arg_36_1)
end

function UIMiniWindow.setContentHeight(arg_37_0, arg_37_1)
	local var_37_0 = arg_37_0:getChildById("contentsPanel")
	local var_37_1 = var_37_0:getMarginTop() + var_37_0:getMarginBottom() + var_37_0:getPaddingTop() + var_37_0:getPaddingBottom()
	local var_37_2 = arg_37_0:getChildById("bottomResizeBorder")

	if var_37_2 then
		var_37_2:setParentSize(var_37_1 + arg_37_1)
	end
end

function UIMiniWindow.getContentHeight(arg_38_0)
	local var_38_0 = arg_38_0:getChildById("bottomResizeBorder")

	if var_38_0 then
		return var_38_0:getParentSize()
	end

	return 0
end

function UIMiniWindow.setContentMinimumHeight(arg_39_0, arg_39_1)
	local var_39_0 = arg_39_0:getChildById("contentsPanel")
	local var_39_1 = var_39_0:getMarginTop() + var_39_0:getMarginBottom() + var_39_0:getPaddingTop() + var_39_0:getPaddingBottom()
	local var_39_2 = arg_39_0:getChildById("bottomResizeBorder")

	if var_39_2 then
		var_39_2:setMinimum(var_39_1 + arg_39_1)
	end
end

function UIMiniWindow.setContentMaximumHeight(arg_40_0, arg_40_1)
	local var_40_0 = arg_40_0:getChildById("contentsPanel")
	local var_40_1 = var_40_0:getMarginTop() + var_40_0:getMarginBottom() + var_40_0:getPaddingTop() + var_40_0:getPaddingBottom()
	local var_40_2 = arg_40_0:getChildById("bottomResizeBorder")

	if var_40_2 then
		var_40_2:setMaximum(var_40_1 + arg_40_1)
	end
end

function UIMiniWindow.getMinimumHeight(arg_41_0)
	local var_41_0 = arg_41_0:getChildById("bottomResizeBorder")

	if not var_41_0 then
		return 0
	end

	return var_41_0:getMinimum()
end

function UIMiniWindow.getMaximumHeight(arg_42_0)
	local var_42_0 = arg_42_0:getChildById("bottomResizeBorder")

	if not var_42_0 then
		return 0
	end

	return var_42_0:getMaximum()
end

function UIMiniWindow.isResizeable(arg_43_0)
	local var_43_0 = arg_43_0:getChildById("bottomResizeBorder")

	if not var_43_0 then
		return 0
	end

	return var_43_0:isExplicitlyVisible() and var_43_0:isEnabled()
end

function UIMiniWindow.getFilterButton(arg_44_0)
	return arg_44_0:getChildById("filterBattleButton")
end

function UIMiniWindow.getExtraBattleButton(arg_45_0)
	return arg_45_0:getChildById("extraBattleButton")
end

function UIMiniWindow.getRedirectBattleButton(arg_46_0)
	return arg_46_0:getChildById("redirectBattleButton")
end

function UIMiniWindow.getExtraButton(arg_47_0)
	return arg_47_0:getChildById("extraButton")
end

function UIMiniWindow.getRedirectButton(arg_48_0)
	return arg_48_0:getChildById("redirectButton")
end

function UIMiniWindow.getType(arg_49_0)
	return arg_49_0.type
end

function UIMiniWindow.isLocked(arg_50_0)
	local var_50_0 = arg_50_0:getChildById("lockButton")

	return var_50_0 and var_50_0:isOn()
end

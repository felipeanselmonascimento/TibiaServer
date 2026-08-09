UIMoveableTabBar = extends(UIWidget, "UIMoveableTabBar")

local function var_0_0(arg_1_0)
	arg_1_0.tabBar:selectTab(arg_1_0)
end

local function var_0_1(arg_2_0)
	if #arg_2_0.tabs == 0 then
		return
	end

	local var_2_0 = 0

	for iter_2_0 = 1, #arg_2_0.tabs do
		arg_2_0.tabs[iter_2_0]:setMarginLeft(var_2_0)

		var_2_0 = var_2_0 + arg_2_0.tabSpacing + arg_2_0.tabs[iter_2_0]:getWidth()
	end
end

local function var_0_2(arg_3_0)
	if arg_3_0.prevNavigation then
		local var_3_0 = 0

		for iter_3_0, iter_3_1 in pairs(arg_3_0.preTabs) do
			if not iter_3_1:isVisible() then
				var_3_0 = var_3_0 + 1
			end
		end

		arg_3_0.prevNavigation:setVisible(var_3_0 > 0)
	end

	if arg_3_0.nextNavigation then
		local var_3_1 = 0

		for iter_3_2, iter_3_3 in pairs(arg_3_0.postTabs) do
			if not iter_3_3:isVisible() then
				var_3_1 = var_3_1 + 1
			end
		end

		arg_3_0.nextNavigation:setVisible(var_3_1 > 0)
	end
end

local function var_0_3(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	local var_4_0 = arg_4_0.tabs
	local var_4_1 = table.find(var_4_0, arg_4_1)
	local var_4_2 = var_4_1
	local var_4_3 = arg_4_2 + arg_4_1:getWidth() / 2
	local var_4_4 = 0

	for iter_4_0 = 1, #var_4_0 do
		local var_4_5 = var_4_0[iter_4_0]

		if var_4_5 ~= arg_4_1 then
			local var_4_6 = 0

			if arg_4_3 < 0 then
				var_4_6 = var_4_4 + var_4_5:getWidth() / 1
			else
				var_4_6 = var_4_4 + var_4_5:getWidth() / 2
			end

			if arg_4_3 > 0 and var_4_1 < iter_4_0 and var_4_6 <= var_4_3 then
				var_4_2 = iter_4_0
			elseif arg_4_3 < 0 and iter_4_0 < var_4_1 and var_4_3 <= var_4_6 then
				var_4_2 = iter_4_0

				break
			end
		end

		var_4_4 = var_4_4 + arg_4_0.tabSpacing * (iter_4_0 - 1) + var_4_5:getWidth()
	end

	if var_4_2 ~= var_4_1 then
		table.remove(var_4_0, var_4_1)
		table.insert(var_4_0, var_4_2, arg_4_1)

		if arg_4_0.onIndexChange then
			arg_4_0.onIndexChange(var_4_1, var_4_2)
		end
	end

	var_0_2(arg_4_0)
end

local function var_0_4(arg_5_0, arg_5_1)
	if #arg_5_0.tabs == 0 then
		return 0
	end

	local var_5_0 = 0

	for iter_5_0 = 1, #arg_5_0.tabs do
		if arg_5_0.tabs[iter_5_0] ~= arg_5_1 then
			var_5_0 = var_5_0 + arg_5_0.tabs[iter_5_0]:getWidth()
		end
	end

	local var_5_1 = 0

	if arg_5_0.tabToDrag then
		var_5_1 = 185
	end

	return var_5_0 + arg_5_0.tabSpacing * (#arg_5_0.tabs - 1) + var_5_1
end

local function var_0_5(arg_6_0, arg_6_1)
	return arg_6_0:getSize().width
end

local function var_0_6(arg_7_0)
	if #arg_7_0.postTabs > 0 then
		local var_7_0 = 1

		while var_7_0 <= #arg_7_0.postTabs do
			local var_7_1 = arg_7_0.postTabs[var_7_0]

			if var_0_4(arg_7_0) + var_7_1:getWidth() > arg_7_0:getWidth() then
				break
			end

			table.remove(arg_7_0.postTabs, var_7_0)
			table.insert(arg_7_0.tabs, var_7_1)
			var_7_1:setVisible(true)
		end
	end

	if #arg_7_0.preTabs > 0 then
		for iter_7_0 = #arg_7_0.preTabs, 1, -1 do
			local var_7_2 = arg_7_0.preTabs[iter_7_0]

			if var_0_4(arg_7_0) + var_7_2:getWidth() > arg_7_0:getWidth() then
				break
			end

			table.remove(arg_7_0.preTabs, iter_7_0)
			table.insert(arg_7_0.tabs, 1, var_7_2)
			var_7_2:setVisible(true)
		end
	end

	var_0_2(arg_7_0)
	var_0_1(arg_7_0)

	if not arg_7_0.currentTab and #arg_7_0.tabs > 0 then
		arg_7_0:selectTab(arg_7_0.tabs[1])
	end
end

local function var_0_7(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
	while #arg_8_0.tabs > 0 and var_0_4(arg_8_0) + arg_8_3 > arg_8_0:getWidth() do
		local var_8_0 = arg_8_1 and #arg_8_0.tabs or 1
		local var_8_1 = arg_8_0.tabs[var_8_0]

		table.remove(arg_8_0.tabs, var_8_0)

		if arg_8_1 then
			table.insert(arg_8_2, 1, var_8_1)
		else
			table.insert(arg_8_2, var_8_1)
		end

		if arg_8_0.currentTab == var_8_1 then
			if #arg_8_0.tabs > 0 then
				arg_8_0:selectTab(arg_8_0.tabs[#arg_8_0.tabs])
			else
				arg_8_0.currentTab:setChecked(false)

				arg_8_0.currentTab = nil
			end
		end

		var_8_1:setVisible(false)
	end
end

local function var_0_8(arg_9_0)
	if #arg_9_0.preTabs == 0 then
		return nil
	end

	local var_9_0 = arg_9_0.preTabs[#arg_9_0.preTabs]

	var_0_7(arg_9_0, true, arg_9_0.postTabs, var_9_0:getWidth())
	table.remove(arg_9_0.preTabs, #arg_9_0.preTabs)
	table.insert(arg_9_0.tabs, 1, var_9_0)
	var_9_0:setVisible(true)

	return var_9_0
end

local function var_0_9(arg_10_0)
	if #arg_10_0.postTabs == 0 then
		return nil
	end

	local var_10_0 = arg_10_0.postTabs[1]

	var_0_7(arg_10_0, false, arg_10_0.preTabs, var_10_0:getWidth())
	table.remove(arg_10_0.postTabs, 1)
	table.insert(arg_10_0.tabs, var_10_0)
	var_10_0:setVisible(true)

	return var_10_0
end

local function var_0_10(arg_11_0, arg_11_1, arg_11_2)
	if arg_11_2 == MouseRightButton then
		if arg_11_0.menuCallback then
			arg_11_0.menuCallback(arg_11_0, arg_11_1, arg_11_2)
		end

		return true
	end
end

local function var_0_11(arg_12_0, arg_12_1)
	if not focus then
		arg_12_0.tabBar:selectTab(arg_12_0)
	end

	arg_12_0:raise()

	arg_12_0.hotSpot = arg_12_1.x - arg_12_0:getMarginLeft()
	arg_12_0.tabBar.selected = arg_12_0

	return true
end

local function var_0_12(arg_13_0, arg_13_1, arg_13_2)
	signalcall(arg_13_0.onTabDrop, arg_13_0, arg_13_1, arg_13_2)
end

local function var_0_13(arg_14_0)
	var_0_1(arg_14_0.tabBar)

	arg_14_0.tabBar.selected = nil

	if arg_14_0.tabBar.tabDraggable then
		local var_14_0 = g_ui.getRootWidget():recursiveGetChildrenByPos(g_window.getMousePosition())

		for iter_14_0, iter_14_1 in pairs(var_14_0) do
			if iter_14_1:getId() == arg_14_0.tabBar.tabToDrag then
				var_0_12(arg_14_0.tabBar, arg_14_0, iter_14_1, g_window.getMousePosition())

				return true
			end
		end
	end

	return true
end

local function var_0_14(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_0 == arg_15_0.tabBar.selected then
		local var_15_0 = arg_15_1.x - arg_15_0.hotSpot

		var_0_3(arg_15_0.tabBar, arg_15_0, var_15_0, arg_15_2.x)
		var_0_1(arg_15_0.tabBar)

		local var_15_1 = math.max(var_15_0, 0)

		if arg_15_0.tabBar.tabDraggable then
			var_15_1 = math.min(var_15_1, var_0_5(arg_15_0.tabBar, arg_15_0))
		else
			var_15_1 = math.min(var_15_1, var_0_4(arg_15_0.tabBar, arg_15_0))
		end

		arg_15_0:setMarginLeft(var_15_1)
	end
end

local function var_0_15(arg_16_0, arg_16_1, arg_16_2)
	if arg_16_2 then
		arg_16_0:setOn(false)

		arg_16_0.blinking = false

		return false
	end

	local var_16_0 = arg_16_1 or 0

	if not arg_16_0:setOn() then
		arg_16_0:setColor("#f7f7f7")
	end

	removeEvent(arg_16_0.blinkEvent)

	if var_16_0 < 1 then
		arg_16_0.blinkEvent = scheduleEvent(function()
			var_0_15(arg_16_0, var_16_0 + 1)
		end, 1000)
	else
		arg_16_0:setOn(true)

		arg_16_0.blinkEvent = nil
	end
end

function UIMoveableTabBar.create()
	local var_18_0 = UIMoveableTabBar.internalCreate()

	var_18_0:setFocusable(false)

	var_18_0.tabs = {}
	var_18_0.selected = nil
	var_18_0.tabSpacing = 0
	var_18_0.tabsMoveable = false
	var_18_0.tabDraggable = false
	var_18_0.tabToDrag = ""
	var_18_0.preTabs = {}
	var_18_0.postTabs = {}
	var_18_0.prevNavigation = nil
	var_18_0.nextNavigation = nil

	var_18_0:insertLuaCall("onGeometryChange")
	var_18_0:insertLuaCall("onDestroy")

	function var_18_0.onGeometryChange()
		var_0_7(var_18_0, true, var_18_0.postTabs, 0)
		var_0_6(var_18_0)
	end

	return var_18_0
end

function UIMoveableTabBar.onDestroy(arg_20_0)
	if arg_20_0.prevNavigation then
		arg_20_0.prevNavigation:disable()
	end

	if arg_20_0.nextNavigation then
		arg_20_0.nextNavigation:disable()
	end

	arg_20_0.nextNavigation = nil
	arg_20_0.prevNavigation = nil
end

function UIMoveableTabBar.setContentWidget(arg_21_0, arg_21_1)
	arg_21_0.contentWidget = arg_21_1

	if #arg_21_0.tabs > 0 then
		arg_21_0.contentWidget:addChild(arg_21_0.tabs[1].tabPanel)
	end
end

function UIMoveableTabBar.setTabSpacing(arg_22_0, arg_22_1)
	arg_22_0.tabSpacing = arg_22_1

	var_0_1(arg_22_0)
end

function UIMoveableTabBar.updateNavigation(arg_23_0)
	var_0_2(arg_23_0)
end

function UIMoveableTabBar.addTab(arg_24_0, arg_24_1, arg_24_2, arg_24_3)
	if arg_24_2 == nil then
		arg_24_2 = g_ui.createWidget(arg_24_0:getStyleName() .. "Panel")

		arg_24_2:setId("tabPanel")
	end

	local var_24_0 = g_ui.createWidget(arg_24_0:getStyleName() .. "Button", arg_24_0)

	arg_24_2.isTab = true
	var_24_0.tabPanel = arg_24_2
	var_24_0.tabBar = arg_24_0
	var_24_0.name = arg_24_1

	var_24_0:setId("tab")
	var_24_0:setDraggable(arg_24_0.tabsMoveable)
	var_24_0:setText(arg_24_1)

	if arg_24_1:len() > 13 then
		var_24_0:setWidth(var_24_0:getTextSize().width + 10)
	else
		var_24_0:setWidth(var_24_0.tabWidth)
	end

	var_24_0.menuCallback = arg_24_3 or nil
	var_24_0.onClick = var_0_0
	var_24_0.onMouseRelease = var_0_10
	var_24_0.onDragEnter = var_0_11
	var_24_0.onDragLeave = var_0_13
	var_24_0.onDragMove = var_0_14

	var_24_0:insertLuaCall("onDestroy")

	function var_24_0.onDestroy()
		var_24_0.tabPanel:destroy()
	end

	if #arg_24_0.tabs == 0 then
		arg_24_0:selectTab(var_24_0)
		var_24_0:setMarginLeft(0)
		table.insert(arg_24_0.tabs, var_24_0)
	else
		local var_24_1 = arg_24_0.tabSpacing * #arg_24_0.tabs

		for iter_24_0 = 1, #arg_24_0.tabs do
			var_24_1 = var_24_1 + arg_24_0.tabs[iter_24_0]:getWidth()
		end

		var_24_0:setMarginLeft(var_24_1)
		var_0_7(arg_24_0, true, arg_24_0.postTabs, var_24_0:getWidth())
		table.insert(arg_24_0.tabs, var_24_0)

		if #arg_24_0.tabs == 1 then
			arg_24_0:selectTab(var_24_0)
		end

		var_0_1(arg_24_0)
	end

	var_0_2(arg_24_0)

	return var_24_0
end

function UIMoveableTabBar.moveTab(arg_26_0, arg_26_1, arg_26_2)
	local var_26_0 = table.find(arg_26_0.tabs, arg_26_1)

	if var_26_0 == nil then
		return
	end

	local var_26_1 = false

	if arg_26_0.currentTab == arg_26_1 then
		arg_26_0:selectPrevTab()

		var_26_1 = true
	end

	table.remove(arg_26_0.tabs, var_26_0)

	local var_26_2 = math.min(#arg_26_0.tabs + 1, math.max(var_26_0 + arg_26_2, 1))

	table.insert(arg_26_0.tabs, var_26_2, arg_26_1)

	if var_26_1 then
		arg_26_0:selectTab(arg_26_1)
	end

	var_0_1(arg_26_0)

	return var_26_2
end

function UIMoveableTabBar.getAllTabs(arg_27_0)
	local var_27_0 = {}

	for iter_27_0 = 1, #arg_27_0.preTabs do
		table.insert(var_27_0, arg_27_0.preTabs[iter_27_0])
	end

	for iter_27_1 = 1, #arg_27_0.tabs do
		table.insert(var_27_0, arg_27_0.tabs[iter_27_1])
	end

	for iter_27_2 = 1, #arg_27_0.postTabs do
		table.insert(var_27_0, arg_27_0.postTabs[iter_27_2])
	end

	return var_27_0
end

function UIMoveableTabBar.reorderTabs(arg_28_0, arg_28_1)
	if not arg_28_1 then
		return
	end

	local var_28_0 = arg_28_0:getAllTabs()
	local var_28_1 = {}

	for iter_28_0 = 1, #var_28_0 do
		var_28_1[var_28_0[iter_28_0]] = true
	end

	local var_28_2 = {}
	local var_28_3 = {}

	for iter_28_1 = 1, #arg_28_1 do
		local var_28_4 = arg_28_1[iter_28_1]

		if var_28_4 and var_28_1[var_28_4] and not var_28_2[var_28_4] then
			table.insert(var_28_3, var_28_4)

			var_28_2[var_28_4] = true
		end
	end

	for iter_28_2 = 1, #var_28_0 do
		local var_28_5 = var_28_0[iter_28_2]

		if var_28_5 and not var_28_2[var_28_5] then
			table.insert(var_28_3, var_28_5)

			var_28_2[var_28_5] = true
		end
	end

	arg_28_0.preTabs = {}
	arg_28_0.tabs = var_28_3
	arg_28_0.postTabs = {}

	for iter_28_3 = 1, #arg_28_0.tabs do
		arg_28_0.tabs[iter_28_3]:setVisible(true)
	end

	if arg_28_0.onGeometryChange then
		arg_28_0:onGeometryChange()
	else
		var_0_2(arg_28_0)
		var_0_1(arg_28_0)
	end
end

function UIMoveableTabBar.onStyleApply(arg_29_0, arg_29_1, arg_29_2)
	if arg_29_2.movable then
		arg_29_0.tabsMoveable = arg_29_2.movable
	end

	if arg_29_2["tab-spacing"] then
		arg_29_0:setTabSpacing(arg_29_2["tab-spacing"])
	end

	if arg_29_2["tab-draggable"] then
		arg_29_0.tabDraggable = arg_29_2["tab-draggable"]
	end

	if arg_29_2["tab-todrag"] then
		arg_29_0.tabToDrag = arg_29_2["tab-todrag"]
	end
end

function UIMoveableTabBar.clearTabs(arg_30_0)
	while #arg_30_0.tabs > 0 do
		arg_30_0:removeTab(arg_30_0.tabs[#arg_30_0.tabs])
	end
end

function UIMoveableTabBar.removeTab(arg_31_0, arg_31_1)
	local var_31_0 = {
		arg_31_0.tabs,
		arg_31_0.preTabs,
		arg_31_0.postTabs
	}
	local var_31_1
	local var_31_2

	for iter_31_0 = 1, #var_31_0 do
		var_31_1 = table.find(var_31_0[iter_31_0], arg_31_1)

		if var_31_1 ~= nil then
			var_31_2 = var_31_0[iter_31_0]

			break
		end
	end

	if var_31_2 == nil then
		return
	end

	table.remove(var_31_2, var_31_1)

	if arg_31_0.currentTab == arg_31_1 then
		arg_31_0:selectPrevTab()

		if #arg_31_0.tabs == 1 then
			arg_31_0.currentTab = nil
		end
	end

	if arg_31_1.blinkEvent then
		removeEvent(arg_31_1.blinkEvent)
	end

	var_0_6(arg_31_0)
	arg_31_1:destroy()
end

function UIMoveableTabBar.getTab(arg_32_0, arg_32_1)
	for iter_32_0, iter_32_1 in pairs(arg_32_0.tabs) do
		local var_32_0 = iter_32_1:getText()

		if iter_32_1:getTooltip() then
			var_32_0 = iter_32_1:getTooltip()
		end

		if var_32_0:lower() == arg_32_1:lower() then
			return iter_32_1
		end
	end

	for iter_32_2, iter_32_3 in pairs(arg_32_0.preTabs) do
		local var_32_1 = iter_32_3:getText()

		if iter_32_3:getTooltip() then
			var_32_1 = iter_32_3:getTooltip()
		end

		if var_32_1:lower() == arg_32_1:lower() then
			return iter_32_3
		end
	end

	for iter_32_4, iter_32_5 in pairs(arg_32_0.postTabs) do
		local var_32_2 = iter_32_5:getText()

		if iter_32_5:getTooltip() then
			var_32_2 = iter_32_5:getTooltip()
		end

		if var_32_2:lower() == arg_32_1:lower() then
			return iter_32_5
		end
	end
end

function UIMoveableTabBar.getTabs(arg_33_0)
	return arg_33_0.tabs
end

function UIMoveableTabBar.selectTab(arg_34_0, arg_34_1)
	if arg_34_0.currentTab == arg_34_1 then
		return
	end

	if not arg_34_1 then
		return
	end

	if arg_34_0.contentWidget then
		local var_34_0 = arg_34_0.contentWidget:getLastChild()

		if var_34_0 and var_34_0.isTab then
			arg_34_0.contentWidget:removeChild(var_34_0)
		end

		if arg_34_1.tabPanel then
			arg_34_0.contentWidget:addChild(arg_34_1.tabPanel)
			arg_34_1.tabPanel:fill("parent")
			arg_34_1.tabPanel:show()
		end
	end

	if arg_34_0.currentTab and arg_34_0.currentTab.tabPanel then
		arg_34_0.currentTab.tabPanel:hide()
		arg_34_0.currentTab:setChecked(false)
	end

	signalcall(arg_34_0.onTabChange, arg_34_0, arg_34_1)

	arg_34_0.currentTab = arg_34_1

	arg_34_1:setChecked(true)
	arg_34_1:setOn(false)

	arg_34_1.blinking = false

	if arg_34_1.blinkEvent then
		removeEvent(arg_34_1.blinkEvent)

		arg_34_1.blinkEvent = nil
	end

	local var_34_1 = arg_34_1:getParent()

	if var_34_1 then
		var_34_1:focusChild(arg_34_1, MouseFocusReason)
	end

	var_0_2(arg_34_0)
end

function UIMoveableTabBar.forceFocusTab(arg_35_0, arg_35_1, arg_35_2)
	local function var_35_0(arg_36_0)
		return arg_36_0.channelId == arg_35_1 or arg_36_0.fullName == arg_35_2
	end

	for iter_35_0, iter_35_1 in ipairs(arg_35_0.tabs) do
		if var_35_0(iter_35_1) then
			arg_35_0:selectTab(iter_35_1)

			return true
		end
	end

	for iter_35_2, iter_35_3 in ipairs(arg_35_0.preTabs) do
		if var_35_0(iter_35_3) then
			local var_35_1 = #arg_35_0.preTabs - iter_35_2 + 1

			for iter_35_4 = 1, var_35_1 do
				var_0_8(arg_35_0)
			end

			var_0_6(arg_35_0)

			for iter_35_5, iter_35_6 in ipairs(arg_35_0.tabs) do
				if var_35_0(iter_35_6) then
					arg_35_0:selectTab(iter_35_6)

					return true
				end
			end
		end
	end

	for iter_35_7, iter_35_8 in ipairs(arg_35_0.postTabs) do
		if var_35_0(iter_35_8) then
			for iter_35_9 = 1, iter_35_7 do
				var_0_9(arg_35_0)
			end

			var_0_6(arg_35_0)

			for iter_35_10, iter_35_11 in ipairs(arg_35_0.tabs) do
				if var_35_0(iter_35_11) then
					arg_35_0:selectTab(iter_35_11)

					return true
				end
			end
		end
	end

	return false
end

function UIMoveableTabBar.selectNextTab(arg_37_0)
	if arg_37_0.currentTab == nil then
		return
	end

	local var_37_0 = table.find(arg_37_0.tabs, arg_37_0.currentTab)

	if var_37_0 == nil then
		return
	end

	local var_37_1 = var_37_0 + 1

	if var_37_1 > #arg_37_0.tabs then
		if #arg_37_0.postTabs > 0 then
			local var_37_2 = var_0_9(arg_37_0)

			arg_37_0:selectTab(var_37_2)
		else
			if #arg_37_0.preTabs > 0 then
				for iter_37_0 = 1, #arg_37_0.preTabs do
					var_0_8(arg_37_0)
				end
			end

			arg_37_0:selectTab(arg_37_0.tabs[1])
		end

		var_0_6(arg_37_0)

		return
	end

	local var_37_3 = arg_37_0.tabs[var_37_1]

	if not var_37_3 then
		return
	end

	arg_37_0:selectTab(var_37_3)
end

function UIMoveableTabBar.selectPrevTab(arg_38_0)
	if arg_38_0.currentTab == nil then
		return
	end

	local var_38_0 = table.find(arg_38_0.tabs, arg_38_0.currentTab)

	if var_38_0 == nil then
		return
	end

	local var_38_1 = var_38_0 - 1

	if var_38_1 <= 0 then
		if #arg_38_0.preTabs > 0 then
			local var_38_2 = var_0_8(arg_38_0)

			arg_38_0:selectTab(var_38_2)
		else
			if #arg_38_0.postTabs > 0 then
				for iter_38_0 = 1, #arg_38_0.postTabs do
					var_0_9(arg_38_0)
				end
			end

			arg_38_0:selectTab(arg_38_0.tabs[#arg_38_0.tabs])
		end

		var_0_6(arg_38_0)

		return
	end

	local var_38_3 = arg_38_0.tabs[var_38_1]

	if not var_38_3 then
		return
	end

	arg_38_0:selectTab(var_38_3)
end

function UIMoveableTabBar.blinkTab(arg_39_0, arg_39_1, arg_39_2)
	if arg_39_1:isChecked() then
		return
	end

	if arg_39_1.blinking then
		return
	end

	arg_39_1.blinking = true

	var_0_15(arg_39_1, 0, arg_39_2)
end

function UIMoveableTabBar.removeBlinkTab(arg_40_0, arg_40_1)
	if arg_40_1:isChecked() then
		return
	end

	if not arg_40_1.blinking then
		return
	end

	arg_40_1.blinking = false

	if arg_40_1.blinkEvent then
		removeEvent(arg_40_1.blinkEvent)

		arg_40_1.blinkEvent = nil
	end

	if not arg_40_1:setOn() then
		arg_40_1:setColor("#7F7F7F")
	end
end

function UIMoveableTabBar.getTabPanel(arg_41_0, arg_41_1)
	return arg_41_1.tabPanel
end

function UIMoveableTabBar.getCurrentTabPanel(arg_42_0)
	if arg_42_0.currentTab then
		return arg_42_0.currentTab.tabPanel
	end
end

function UIMoveableTabBar.getCurrentTab(arg_43_0)
	return arg_43_0.currentTab
end

function UIMoveableTabBar.setNavigation(arg_44_0, arg_44_1, arg_44_2)
	arg_44_0.prevNavigation = arg_44_1
	arg_44_0.nextNavigation = arg_44_2

	if arg_44_0.prevNavigation then
		function arg_44_0.prevNavigation.onClick()
			arg_44_0:selectPrevTab()
		end
	end

	if arg_44_0.nextNavigation then
		function arg_44_0.nextNavigation.onClick()
			arg_44_0:selectNextTab()
		end
	end

	var_0_2(arg_44_0)
end

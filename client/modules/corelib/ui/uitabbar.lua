UITabBar = extends(UIWidget, "UITabBar")

local function var_0_0(arg_1_0)
	arg_1_0.tabBar:selectTab(arg_1_0)
end

local function var_0_1(arg_2_0, arg_2_1, arg_2_2)
	if arg_2_2 == MouseRightButton and arg_2_0:containsPoint(arg_2_1) then
		signalcall(arg_2_0.tabBar.onTabLeftClick, arg_2_0.tabBar, arg_2_0)
	end
end

function UITabBar.create()
	local var_3_0 = UITabBar.internalCreate()

	var_3_0:setFocusable(false)

	var_3_0.tabs = {}

	var_3_0:insertLuaCall("onSetup")

	return var_3_0
end

function UITabBar.onSetup(arg_4_0)
	arg_4_0.buttonsPanel = arg_4_0:getChildById("buttonsPanel")
end

function UITabBar.setContentWidget(arg_5_0, arg_5_1)
	arg_5_0.contentWidget = arg_5_1

	if #arg_5_0.tabs > 0 then
		arg_5_0.contentWidget:addChild(arg_5_0.tabs[1].tabPanel)
	end
end

function UITabBar.addTab(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	if arg_6_2 == nil then
		arg_6_2 = g_ui.createWidget(arg_6_0:getStyleName() .. "Panel")

		arg_6_2:setId("tabPanel")
	end

	local var_6_0 = g_ui.createWidget(arg_6_0:getStyleName() .. "Button", arg_6_0.buttonsPanel)

	arg_6_2.isTab = true
	var_6_0.tabPanel = arg_6_2
	var_6_0.tabBar = arg_6_0

	var_6_0:setId("tab")
	var_6_0:setText(arg_6_1)
	var_6_0:setWidth(var_6_0:getTextSize().width + var_6_0:getPaddingLeft() + var_6_0:getPaddingRight())

	var_6_0.onClick = var_0_0
	var_6_0.onMouseRelease = var_0_1

	var_6_0:insertLuaCall("onDestroy")

	function var_6_0.onDestroy()
		var_6_0.tabPanel:destroy()
	end

	table.insert(arg_6_0.tabs, var_6_0)

	if #arg_6_0.tabs == 1 then
		arg_6_0:selectTab(var_6_0)
	end

	local var_6_1 = {
		["icon-source"] = arg_6_3
	}

	var_6_0:mergeStyle(var_6_1)

	return var_6_0
end

function UITabBar.addButton(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
	local var_8_0 = g_ui.createWidget(arg_8_0:getStyleName() .. "Button", arg_8_0.buttonsPanel)

	var_8_0:setText(arg_8_1)

	local var_8_1 = {
		["icon-source"] = arg_8_3
	}

	var_8_0:mergeStyle(var_8_1)

	var_8_0.onClick = arg_8_2

	return var_8_0
end

function UITabBar.removeTab(arg_9_0, arg_9_1)
	local var_9_0 = table.find(arg_9_0.tabs, arg_9_1)

	if var_9_0 == nil then
		return
	end

	if arg_9_0.currentTab == arg_9_1 then
		arg_9_0:selectPrevTab()
	end

	table.remove(arg_9_0.tabs, var_9_0)
	arg_9_1:destroy()
end

function UITabBar.getTab(arg_10_0, arg_10_1)
	for iter_10_0, iter_10_1 in pairs(arg_10_0.tabs) do
		local var_10_0 = iter_10_1:getText()

		if iter_10_1:getTooltip() then
			var_10_0 = iter_10_1:getTooltip()
		end

		if var_10_0:lower() == arg_10_1:lower() then
			return iter_10_1
		end
	end
end

function UITabBar.selectTab(arg_11_0, arg_11_1)
	if arg_11_0.currentTab == arg_11_1 then
		return
	end

	if arg_11_0.contentWidget then
		local var_11_0 = arg_11_0.contentWidget:getLastChild()

		if var_11_0 and var_11_0.isTab then
			arg_11_0.contentWidget:removeChild(var_11_0)
		end

		arg_11_0.contentWidget:addChild(arg_11_1.tabPanel)
		arg_11_1.tabPanel:fill("parent")
		arg_11_1.tabPanel:show()
	end

	if arg_11_0.currentTab and arg_11_0.currentTab.tabPanel then
		arg_11_0.currentTab.tabPanel:hide()
		arg_11_0.currentTab:setChecked(false)
	end

	signalcall(arg_11_0.onTabChange, arg_11_0, arg_11_1)

	arg_11_0.currentTab = arg_11_1

	arg_11_1:setChecked(true)
	arg_11_1:setOn(false)

	local var_11_1 = arg_11_1:getParent()

	if var_11_1 then
		var_11_1:focusChild(arg_11_1, MouseFocusReason)
	end
end

function UITabBar.selectNextTab(arg_12_0)
	if arg_12_0.currentTab == nil then
		return
	end

	local var_12_0 = table.find(arg_12_0.tabs, arg_12_0.currentTab)

	if var_12_0 == nil then
		return
	end

	local var_12_1 = arg_12_0.tabs[var_12_0 + 1] or arg_12_0.tabs[1]

	if not var_12_1 then
		return
	end

	arg_12_0:selectTab(var_12_1)
end

function UITabBar.selectPrevTab(arg_13_0)
	if arg_13_0.currentTab == nil then
		return
	end

	local var_13_0 = table.find(arg_13_0.tabs, arg_13_0.currentTab)

	if var_13_0 == nil then
		return
	end

	local var_13_1 = arg_13_0.tabs[var_13_0 - 1] or arg_13_0.tabs[#arg_13_0.tabs]

	if not var_13_1 then
		return
	end

	arg_13_0:selectTab(var_13_1)
end

function UITabBar.getTabPanel(arg_14_0, arg_14_1)
	return arg_14_1.tabPanel
end

function UITabBar.getCurrentTabPanel(arg_15_0)
	if arg_15_0.currentTab then
		return arg_15_0.currentTab.tabPanel
	end
end

function UITabBar.getCurrentTab(arg_16_0)
	return arg_16_0.currentTab
end

function UITabBar.getTabs(arg_17_0)
	return arg_17_0.tabs
end

function UITabBar.getTabsPanel(arg_18_0)
	return table.collect(arg_18_0.tabs, function(arg_19_0, arg_19_1)
		return arg_19_1.tabPanel
	end)
end

function UITabBar.clearTabs(arg_20_0)
	while #arg_20_0.tabs > 0 do
		arg_20_0:removeTab(arg_20_0.tabs[#arg_20_0.tabs])
	end
end

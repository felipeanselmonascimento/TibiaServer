if not SupplyAnalyser then
	SupplyAnalyser = {
		graphVisible = true,
		gaugeVisible = true,
		target = 0,
		goldHour = 0,
		goldValue = 0,
		session = 0,
		launchTime = 0,
		items = {}
	}
	SupplyAnalyser.__index = SupplyAnalyser
end

local var_0_0 = 142

function SupplyAnalyser.create(arg_1_0)
	SupplyAnalyser.launchTime = 0
	SupplyAnalyser.session = 0
	SupplyAnalyser.goldValue = 0
	SupplyAnalyser.goldHour = 0
	SupplyAnalyser.target = 0
	SupplyAnalyser.gaugeVisible = true
	SupplyAnalyser.graphVisible = true
	SupplyAnalyser.items = {}
	SupplyAnalyser.itemsFirst = 1
	SupplyAnalyser.itemsLast = 0
	SupplyAnalyser.counts = {}
	SupplyAnalyser.forceUpdateBalance = false
	SupplyAnalyser.updateBalance = true
	SupplyAnalyser.window = openedWindows.supplyButton
end

local function var_0_1(arg_2_0)
	local var_2_0 = arg_2_0:getDefaultBuyPrice()

	if var_2_0 == 0 then
		var_2_0 = arg_2_0:getAverageMarketValue()
	end

	return var_2_0
end

function onSupplyExtra(arg_3_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_3_0 = g_ui.createWidget("PopupMenu")

	var_3_0:setGameMenu(true)
	var_3_0:addOption(tr("Reset Data"), function()
		SupplyAnalyser:reset()
	end)
	var_3_0:addSeparator()
	var_3_0:addOption(tr("Set Supply Per Hour Target"), function()
		SupplyAnalyser:openTargetConfig()
	end)
	var_3_0:addCheckBoxOption(tr("Supply Per Hour Gauge"), function()
		SupplyAnalyser:setSupplyPerHourGauge(not SupplyAnalyser.window.contentsPanel.targetLabel:isVisible())
	end, "", SupplyAnalyser.window.contentsPanel.targetLabel:isVisible())
	var_3_0:addCheckBoxOption(tr("Supply Per Hour Graph"), function()
		SupplyAnalyser:setSupplyPerHourGraph(not SupplyAnalyser.window.contentsPanel.graphPanel:isVisible())
	end, "", SupplyAnalyser.window.contentsPanel.graphPanel:isVisible())
	var_3_0:display(arg_3_0)

	return true
end

function SupplyAnalyser.reset(arg_8_0)
	SupplyAnalyser.launchTime = g_clock.millis()
	SupplyAnalyser.session = 0
	SupplyAnalyser.goldValue = 0
	SupplyAnalyser.goldHour = 0
	SupplyAnalyser.target = 0
	SupplyAnalyser.items = {}
	SupplyAnalyser.itemsFirst = 1
	SupplyAnalyser.itemsLast = 0
	SupplyAnalyser.counts = {}
	SupplyAnalyser.forceUpdateBalance = false
	SupplyAnalyser.updateBalance = true

	SupplyAnalyser.window.contentsPanel.graphPanel:clear()
	SupplyAnalyser.window.contentsPanel.graphPanel:addValue(0)
	SupplyAnalyser.window.contentsPanel.lootedItems:setVisible(false)
	SupplyAnalyser.window.contentsPanel.separatorLootedItems:setVisible(false)
	SupplyAnalyser.window.contentsPanel.lootedItems:destroyChildren()
	SupplyAnalyser:updateWindow(true)
end

function SupplyAnalyser.checkBalance(arg_9_0)
	local var_9_0 = SupplyAnalyser.goldValue
	local var_9_1 = os.time()
	local var_9_2
	local var_9_3 = SupplyAnalyser.itemsFirst

	while var_9_3 <= SupplyAnalyser.itemsLast do
		local var_9_4 = SupplyAnalyser.items[var_9_3]

		if not var_9_4 or var_9_1 <= var_9_4.time + 3600 then
			break
		end

		SupplyAnalyser.items[var_9_3] = nil
		var_9_3 = var_9_3 + 1

		local var_9_5 = (SupplyAnalyser.counts[var_9_4.itemId] or 1) - 1

		SupplyAnalyser.counts[var_9_4.itemId] = var_9_5 > 0 and var_9_5 or nil
		var_9_2 = var_9_2 or {}
		var_9_2[var_9_4.itemId] = true
	end

	SupplyAnalyser.itemsFirst = var_9_3

	if var_9_2 then
		for iter_9_0 in pairs(var_9_2) do
			SupplyAnalyser:decreaseWidget(iter_9_0)
		end
	end

	SupplyAnalyser.forceUpdateBalance = false

	if SupplyAnalyser.updateBalance or var_9_0 ~= SupplyAnalyser.goldValue then
		SupplyAnalyser:updateWindow(false)

		SupplyAnalyser.updateBalance = false
	end
end

function SupplyAnalyser.updateWindow(arg_10_0, arg_10_1, arg_10_2)
	if not SupplyAnalyser.window:isVisible() and not arg_10_2 then
		return
	end

	local var_10_0 = SupplyAnalyser.target or 0
	local var_10_1 = SupplyAnalyser.goldHour or 0
	local var_10_2 = SupplyAnalyser.goldValue or 0
	local var_10_3 = SupplyAnalyser.window.contentsPanel

	var_10_3.gold:setText(formatMoney(var_10_2, ","))
	var_10_3.goldHour:setText(formatMoney(var_10_1, ","))
	var_10_3.goldTarget:setText(formatMoney(var_10_0, ","))

	if var_10_0 == 0 and var_10_1 == 0 then
		SupplyAnalyser.window.contentsPanel.supplyTargetBG.supplyArrow:setMarginLeft(var_0_0 / 2)
	else
		local var_10_4 = math.max(1, var_10_0)
		local var_10_5 = var_10_1 * 71 / var_10_4

		SupplyAnalyser.window.contentsPanel.supplyTargetBG.supplyArrow:setMarginLeft(math.min(var_0_0, math.ceil(var_10_5)))
	end

	SupplyAnalyser.window.contentsPanel.supplyTargetBG:setTooltip(string.format("Current: %d\nTarget: %d", var_10_1, var_10_0))

	if not arg_10_1 then
		return
	end

	local var_10_6 = 0
	local var_10_7 = 0

	for iter_10_0, iter_10_1 in pairs(var_10_3.lootedItems:getChildren()) do
		var_10_6 = var_10_6 + 1

		if var_10_6 == 4 then
			var_10_6 = 0
			var_10_7 = var_10_7 + 1
		end
	end

	if var_10_6 > 0 then
		var_10_3.lootedItems:setVisible(true)
		var_10_3.separatorLootedItems:setVisible(true)
	end

	local var_10_8

	var_10_8 = not table.empty(SupplyAnalyser.items) and var_10_7 + 1 or 0

	var_10_3.lootedItems:setHeight(35 * var_10_8)
end

function SupplyAnalyser.updateGraphics(arg_11_0)
	local var_11_0 = math.floor((g_clock.millis() - SupplyAnalyser.launchTime) / 1000)

	if var_11_0 < 300 then
		SupplyAnalyser.goldHour = SupplyAnalyser.goldValue
	else
		SupplyAnalyser.goldHour = math.ceil(SupplyAnalyser.goldValue / var_11_0 * 3600)
	end

	SupplyAnalyser.window.contentsPanel.graphPanel:addValue(SupplyAnalyser.goldHour)

	SupplyAnalyser.goldHour = math.ceil(SupplyAnalyser.goldValue / var_11_0 * 3600)
end

function SupplyAnalyser.getItemCount(arg_12_0, arg_12_1)
	return SupplyAnalyser.counts[arg_12_1] or 0
end

function SupplyAnalyser.updateWidget(arg_13_0, arg_13_1)
	local var_13_0 = Item.create(arg_13_1, 1)
	local var_13_1 = SupplyAnalyser.window.contentsPanel
	local var_13_2 = var_13_1.lootedItems:getChildById(tostring(arg_13_1))

	if not var_13_2 then
		var_13_2 = g_ui.createWidget("LootItem", var_13_1.lootedItems)

		var_13_2:setId(arg_13_1)
		var_13_2:setItemId(arg_13_1)
	end

	local var_13_3 = SupplyAnalyser:getItemCount(arg_13_1)

	var_13_2:setItemCount(var_13_3)

	local var_13_4 = var_0_1(var_13_0)

	var_13_2:setTooltip(string.format("%s (Value: %sgp, Sum: %sgp)", getItemServerName(arg_13_1), formatMoney(var_13_4, ","), formatMoney(var_13_4 * var_13_3, ",")))
end

function SupplyAnalyser.decreaseWidget(arg_14_0, arg_14_1)
	local var_14_0 = SupplyAnalyser.window.contentsPanel
	local var_14_1 = SupplyAnalyser:getItemCount(arg_14_1)
	local var_14_2 = var_14_0.lootedItems:getChildById(tostring(arg_14_1))

	if var_14_1 < 1 then
		var_14_2:destroy()
		SupplyAnalyser:updateWindow(true)

		return
	end

	local var_14_3 = Item.create(arg_14_1, 1)
	local var_14_4 = var_0_1(var_14_3)

	var_14_2:setItemCount(var_14_1)
	var_14_2:setTooltip(string.format("%s (Value: %sgp, Sum: %sgp)", getItemServerName(arg_14_1), formatMoney(var_14_4, ","), formatMoney(var_14_4 * var_14_1, ",")))
end

function SupplyAnalyser.addSuppliesItems(arg_15_0, arg_15_1)
	SupplyAnalyser.itemsLast = SupplyAnalyser.itemsLast + 1
	SupplyAnalyser.items[SupplyAnalyser.itemsLast] = {
		itemId = arg_15_1,
		time = os.time()
	}
	SupplyAnalyser.counts[arg_15_1] = (SupplyAnalyser.counts[arg_15_1] or 0) + 1

	local var_15_0 = Item.create(arg_15_1, 1)
	local var_15_1 = var_0_1(var_15_0)

	SupplyAnalyser.goldValue = SupplyAnalyser.goldValue + var_15_1
	SupplyAnalyser.updateBalance = true

	SupplyAnalyser:updateWidget(arg_15_1)
	SupplyAnalyser:checkBalance()
	SupplyAnalyser:updateWindow(true)
end

function SupplyAnalyser.setSupplyPerHourGauge(arg_16_0, arg_16_1)
	SupplyAnalyser.window.contentsPanel.targetLabel:setVisible(arg_16_1)
	SupplyAnalyser.window.contentsPanel.goldLabelIcon:setVisible(arg_16_1)
	SupplyAnalyser.window.contentsPanel.goldTarget:setVisible(arg_16_1)
	SupplyAnalyser.window.contentsPanel.supplyTargetBG:setVisible(arg_16_1)
	SupplyAnalyser.window.contentsPanel.separatorGauge:setVisible(arg_16_1)

	SupplyAnalyser.gaugeVisible = arg_16_1

	if arg_16_1 then
		SupplyAnalyser.window.contentsPanel.supplyGraphBG:addAnchor(AnchorTop, "separatorGauge", AnchorBottom)
	else
		SupplyAnalyser.window.contentsPanel.supplyGraphBG:addAnchor(AnchorTop, "separatorLootedItems", AnchorBottom)
	end
end

function SupplyAnalyser.setSupplyPerHourGraph(arg_17_0, arg_17_1)
	SupplyAnalyser.window.contentsPanel.supplyGraphBG:setVisible(arg_17_1)
	SupplyAnalyser.window.contentsPanel.graphPanel:setVisible(arg_17_1)
	SupplyAnalyser.window.contentsPanel.graphHorizontal:setVisible(arg_17_1)

	SupplyAnalyser.graphVisible = arg_17_1
end

function SupplyAnalyser.gaugeIsVisible(arg_18_0)
	return SupplyAnalyser.gaugeVisible
end

function SupplyAnalyser.graphIsVisible(arg_19_0)
	return SupplyAnalyser.graphVisible
end

function SupplyAnalyser.getTarget(arg_20_0)
	return SupplyAnalyser.target
end

function SupplyAnalyser.setTarget(arg_21_0, arg_21_1)
	SupplyAnalyser.target = tonumber(arg_21_1) or 0

	SupplyAnalyser.window.contentsPanel.goldTarget:setText(formatMoney(SupplyAnalyser.target, ","))
end

function SupplyAnalyser.openTargetConfig(arg_22_0)
	local var_22_0 = configPopupWindow.lootButton

	var_22_0:show()
	var_22_0:setText("Set Supply Target")
	var_22_0.contentPanel.text:setImageSource("/images/game/analyzer/labels/supply")

	function var_22_0.onEnter()
		local var_23_0 = var_22_0.contentPanel.lootTarget:getText()

		SupplyAnalyser.target = tonumber(var_23_0)

		var_22_0:hide()
	end

	var_22_0.contentPanel.lootTarget:setText(tonumber(SupplyAnalyser.target) or "0")

	function var_22_0.contentPanel.ok.onClick()
		local var_24_0 = var_22_0.contentPanel.lootTarget:getText()

		SupplyAnalyser.target = tonumber(var_24_0)

		var_22_0:hide()
	end

	function var_22_0.contentPanel.cancel.onClick()
		var_22_0:hide()
	end
end

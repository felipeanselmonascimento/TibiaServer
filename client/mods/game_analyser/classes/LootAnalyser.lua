if not LootAnalyser then
	LootAnalyser = {
		graphVisible = true,
		gaugeVisible = true,
		target = 0,
		goldHour = 0,
		goldValue = 0,
		session = 0,
		launchTime = 0,
		lootedItems = {}
	}
	LootAnalyser.__index = LootAnalyser
end

local var_0_0 = 142

function LootAnalyser.create(arg_1_0)
	LootAnalyser.launchTime = 0
	LootAnalyser.session = 0
	LootAnalyser.goldValue = 0
	LootAnalyser.goldHour = 0
	LootAnalyser.target = 0
	LootAnalyser.gaugeVisible = true
	LootAnalyser.graphVisible = true
	LootAnalyser.lootedItems = {}
	LootAnalyser.forceUpdateBalance = false
	LootAnalyser.updateBalance = true
	LootAnalyser.window = openedWindows.lootButton
	LootAnalyser.eventGraph = nil
end

function onLootingExtra(arg_2_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_2_0 = g_ui.createWidget("PopupMenu")

	var_2_0:setGameMenu(true)
	var_2_0:addOption(tr("Reset Data"), function()
		LootAnalyser:reset()
	end)
	var_2_0:addSeparator()
	var_2_0:addOption(tr("Set Loot Per Hour Target"), function()
		LootAnalyser:openTargetConfig()
	end)
	var_2_0:addCheckBoxOption(tr("Loot Per Hour Gauge"), function()
		LootAnalyser:setLootPerHourGauge(not LootAnalyser.window.contentsPanel.targetLabel:isVisible())
	end, "", LootAnalyser.window.contentsPanel.targetLabel:isVisible())
	var_2_0:addCheckBoxOption(tr("Loot Per Hour Graph"), function()
		LootAnalyser:setLootPerHourGraph(not LootAnalyser.window.contentsPanel.graphPanel:isVisible())
	end, "", LootAnalyser.window.contentsPanel.graphPanel:isVisible())
	var_2_0:display(arg_2_0)

	return true
end

function LootAnalyser.reset(arg_7_0)
	LootAnalyser.launchTime = g_clock.millis()
	LootAnalyser.session = 0
	LootAnalyser.goldValue = 0
	LootAnalyser.goldHour = 0
	LootAnalyser.target = 0
	LootAnalyser.lootedItems = {}
	LootAnalyser.forceUpdateBalance = false
	LootAnalyser.updateBalance = true

	LootAnalyser.window.contentsPanel.graphPanel:clear()
	LootAnalyser.window.contentsPanel.graphPanel:addValue(0)
	LootAnalyser:updateWindow(true)
end

function LootAnalyser.updateBasePriceFromLootedItems(arg_8_0, arg_8_1, arg_8_2)
	local var_8_0 = arg_8_0.lootedItems[arg_8_1]

	if var_8_0 then
		if not arg_8_2 then
			arg_8_2 = Item.create(arg_8_1, 1):getPriceValue()

			local var_8_1
		end

		if var_8_0.basePrice ~= arg_8_2 then
			var_8_0.basePrice = arg_8_2
			LootAnalyser.forceUpdateBalance = true

			LootAnalyser:updateWindow(true)
		end
	end
end

function LootAnalyser.checkBalance(arg_9_0)
	local var_9_0 = LootAnalyser.goldValue

	if LootAnalyser.forceUpdateBalance then
		local var_9_1 = 0

		for iter_9_0, iter_9_1 in pairs(LootAnalyser.lootedItems) do
			var_9_1 = var_9_1 + iter_9_1.count * iter_9_1.basePrice
		end

		LootAnalyser.goldValue = var_9_1
		LootAnalyser.forceUpdateBalance = false
	end

	if LootAnalyser.updateBalance or var_9_0 ~= LootAnalyser.goldValue then
		LootAnalyser:updateWindow(false)

		LootAnalyser.updateBalance = false
	end
end

function LootAnalyser.updateWindow(arg_10_0, arg_10_1, arg_10_2)
	if not LootAnalyser.window:isVisible() and not arg_10_2 then
		return
	end

	local var_10_0 = LootAnalyser.window.contentsPanel

	var_10_0.gold:setText(formatMoney(LootAnalyser.goldValue, ","))
	var_10_0.goldHour:setText(formatMoney(math.floor(LootAnalyser.goldHour), ","))
	var_10_0.goldTarget:setText(formatMoney(LootAnalyser.target, ","))

	if LootAnalyser.target == 0 and LootAnalyser.goldHour == 0 then
		LootAnalyser.window.contentsPanel.lootTargetBG.lootArrow:setMarginLeft(var_0_0 / 2)
	else
		local var_10_1 = math.max(1, LootAnalyser.target)
		local var_10_2 = LootAnalyser.goldHour * 71 / var_10_1

		LootAnalyser.window.contentsPanel.lootTargetBG.lootArrow:setMarginLeft(math.min(var_0_0, math.ceil(var_10_2)))
	end

	LootAnalyser.window.contentsPanel.lootTargetBG:setTooltip(string.format("Current: %d\nTarget: %d", LootAnalyser.goldHour, LootAnalyser.target))

	if not arg_10_1 then
		return
	end

	local var_10_3 = 0
	local var_10_4 = 0

	if table.empty(LootAnalyser.lootedItems) and #var_10_0.lootedItems:getChildren() then
		var_10_0.lootedItems:destroyChildren()
	else
		for iter_10_0, iter_10_1 in pairs(LootAnalyser.lootedItems) do
			local var_10_5 = var_10_0.lootedItems:getChildById(iter_10_0)

			if not var_10_5 then
				var_10_5 = g_ui.createWidget("LootItem", var_10_0.lootedItems)

				var_10_5:setId(iter_10_0)
				var_10_5:setItemId(iter_10_0)
			end

			var_10_5:setItemCount(iter_10_1.count)
			var_10_5:setTooltip(string.format("%s (Value: %dgp, Sum: %dgp)", string.capitalize(iter_10_1.name), iter_10_1.basePrice, iter_10_1.basePrice * iter_10_1.count))

			var_10_3 = var_10_3 + 1

			if var_10_3 == 4 then
				var_10_3 = 0
				var_10_4 = var_10_4 + 1
			end
		end
	end

	local var_10_6

	var_10_6 = not table.empty(LootAnalyser.lootedItems) and var_10_4 + 1 or 0

	var_10_0.lootedItems:setHeight(35 * (var_10_6 + (var_10_6 > 0 and var_10_3 == 0 and -1 or 0)))
end

function LootAnalyser.updateGraphics(arg_11_0)
	local var_11_0 = math.floor((g_clock.millis() - LootAnalyser.launchTime) / 1000)

	if var_11_0 < 300 then
		LootAnalyser.goldHour = LootAnalyser.goldValue
	else
		LootAnalyser.goldHour = math.floor(LootAnalyser.goldValue / var_11_0 * 3600)
	end

	LootAnalyser.window.contentsPanel.graphPanel:addValue(LootAnalyser.goldHour)
end

function LootAnalyser.addLootedItems(arg_12_0, arg_12_1, arg_12_2)
	local var_12_0 = arg_12_1:getId()
	local var_12_1 = LootAnalyser.lootedItems[var_12_0]

	if not var_12_1 then
		LootAnalyser.lootedItems[var_12_0] = {
			count = 0,
			basePrice = 0,
			name = arg_12_2
		}
		var_12_1 = LootAnalyser.lootedItems[var_12_0]
	end

	local var_12_2 = arg_12_1:getCount()

	var_12_1.basePrice = modules.game_cyclopedia.CyclopediaItems.getCurrentItemValue(arg_12_1)
	var_12_1.count = var_12_1.count + var_12_2
	LootAnalyser.goldValue = LootAnalyser.goldValue + var_12_1.basePrice * var_12_2
	LootAnalyser.updateBalance = true

	LootAnalyser:checkBalance()
	LootAnalyser:updateGraphics()
	LootAnalyser:updateWindow(true)
end

function LootAnalyser.setLootPerHourGauge(arg_13_0, arg_13_1)
	LootAnalyser.window.contentsPanel.targetLabel:setVisible(arg_13_1)
	LootAnalyser.window.contentsPanel.goldLabelIcon:setVisible(arg_13_1)
	LootAnalyser.window.contentsPanel.goldTarget:setVisible(arg_13_1)
	LootAnalyser.window.contentsPanel.lootTargetBG:setVisible(arg_13_1)
	LootAnalyser.window.contentsPanel.separatorGauge:setVisible(arg_13_1)

	LootAnalyser.gaugeVisible = arg_13_1

	if arg_13_1 then
		LootAnalyser.window.contentsPanel.lootGraphBG:addAnchor(AnchorTop, "separatorGauge", AnchorBottom)
	else
		LootAnalyser.window.contentsPanel.lootGraphBG:addAnchor(AnchorTop, "separatorLootedItems", AnchorBottom)
	end
end

function LootAnalyser.setLootPerHourGraph(arg_14_0, arg_14_1)
	LootAnalyser.window.contentsPanel.lootGraphBG:setVisible(arg_14_1)
	LootAnalyser.window.contentsPanel.graphPanel:setVisible(arg_14_1)
	LootAnalyser.window.contentsPanel.graphHorizontal:setVisible(arg_14_1)

	LootAnalyser.graphVisible = arg_14_1
end

function LootAnalyser.gaugeIsVisible(arg_15_0)
	return LootAnalyser.gaugeVisible
end

function LootAnalyser.graphIsVisible(arg_16_0)
	return LootAnalyser.graphVisible
end

function LootAnalyser.getTarget(arg_17_0)
	return LootAnalyser.target
end

function LootAnalyser.setTarget(arg_18_0, arg_18_1)
	LootAnalyser.target = tonumber(arg_18_1)

	LootAnalyser.window.contentsPanel.goldTarget:setText(formatMoney(LootAnalyser.target, ","))
end

function LootAnalyser.openTargetConfig(arg_19_0)
	local var_19_0 = configPopupWindow.lootButton

	var_19_0:show()
	var_19_0:setText("Set Loot Target")
	var_19_0.contentPanel.text:setImageSource("/images/game/analyzer/labels/loot")

	function var_19_0.onEnter()
		local var_20_0 = var_19_0.contentPanel.lootTarget:getText()

		LootAnalyser.target = tonumber(var_20_0)

		var_19_0:hide()
	end

	var_19_0.contentPanel.lootTarget:setText(tonumber(LootAnalyser.target) or "0")

	function var_19_0.contentPanel.ok.onClick()
		local var_21_0 = var_19_0.contentPanel.lootTarget:getText()

		LootAnalyser.target = tonumber(var_21_0)

		var_19_0:hide()
	end

	function var_19_0.contentPanel.cancel.onClick()
		var_19_0:hide()
	end
end

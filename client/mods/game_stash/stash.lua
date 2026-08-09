local var_0_0 = {}

gameStashWindown = nil
itemsPanel = nil
countWithdraw = nil
stowContainer = nil

local var_0_1
local var_0_2
local var_0_3
local var_0_4 = {
	5877,
	5920,
	9633,
	9635,
	9636,
	9638,
	9639,
	9640,
	9641,
	9644,
	9647,
	9650,
	9654,
	9657,
	9660,
	9661,
	9663,
	9665,
	9685,
	9686,
	9691,
	9694,
	10196,
	10281,
	10295,
	10298,
	10302,
	10304,
	10307,
	10309,
	10311,
	10405,
	10420,
	11444,
	11447,
	11452,
	11464,
	11466,
	11484,
	11489,
	11492,
	11658,
	11702,
	11703,
	14012,
	14079,
	14081,
	16131,
	17458,
	17823,
	18993,
	18994,
	20199,
	20200,
	20205,
	21194,
	21200,
	21202,
	21975,
	22007,
	22053,
	22189,
	22728,
	22730,
	23507,
	23508,
	25694,
	25702,
	28567,
	40529
}
local var_0_5 = {
	{
		name = "Name (A-Z)",
		func = function(arg_1_0, arg_1_1)
			return arg_1_0.marketData.name:lower() < arg_1_1.marketData.name:lower()
		end
	},
	{
		name = "Name (Z-A)",
		func = function(arg_2_0, arg_2_1)
			return arg_2_0.marketData.name:lower() > arg_2_1.marketData.name:lower()
		end
	},
	{
		name = "Market Value (High to Low)",
		func = function(arg_3_0, arg_3_1)
			return arg_3_0.marketValue > arg_3_1.marketValue
		end
	},
	{
		name = "Market Value (Low to High)",
		func = function(arg_4_0, arg_4_1)
			return arg_4_0.marketValue < arg_4_1.marketValue
		end
	},
	{
		name = "Total Market Value (High t...",
		func = function(arg_5_0, arg_5_1)
			return arg_5_0.marketValue * arg_5_0.itemCount > arg_5_1.marketValue * arg_5_1.itemCount
		end
	},
	{
		name = "Total Market Value (Low t...",
		func = function(arg_6_0, arg_6_1)
			return arg_6_0.marketValue * arg_6_0.itemCount < arg_6_1.marketValue * arg_6_1.itemCount
		end
	},
	{
		name = "Sell To Value (High to Low)",
		func = function(arg_7_0, arg_7_1)
			return arg_7_0.defaultValue > arg_7_1.defaultValue
		end
	},
	{
		name = "Sell To Value (Low to High)",
		func = function(arg_8_0, arg_8_1)
			return arg_8_0.defaultValue < arg_8_1.defaultValue
		end
	},
	{
		name = "Total Sell To Value (High t...",
		func = function(arg_9_0, arg_9_1)
			return arg_9_0.defaultValue * arg_9_0.itemCount > arg_9_1.defaultValue * arg_9_1.itemCount
		end
	},
	{
		name = "Total Sell To Value (Low t...",
		func = function(arg_10_0, arg_10_1)
			return arg_10_0.defaultValue * arg_10_0.itemCount < arg_10_1.defaultValue * arg_10_1.itemCount
		end
	},
	{
		name = "Quantity (High to Low)",
		func = function(arg_11_0, arg_11_1)
			return arg_11_0.itemCount > arg_11_1.itemCount
		end
	},
	{
		name = "Quantity (Low to High)",
		func = function(arg_12_0, arg_12_1)
			return arg_12_0.itemCount < arg_12_1.itemCount
		end
	}
}

function init()
	gameStashWindown = g_ui.displayUI("stash")

	gameStashWindown:hide()

	itemsPanel = gameStashWindown:recursiveGetChildById("itemsPanel")

	g_ui.importStyle("withdraw")
	g_ui.importStyle("stow-container")
	connect(LocalPlayer, {
		onPositionChange = onPlayerPositionChange
	})
	connect(g_game, {
		onParseSupplyStash = showStash,
		onGameEnd = offline,
		onSpecialContainerAvailable = onSpecialContainerAvailable
	})
end

function terminate(...)
	var_0_0 = {}

	gameStashWindown:destroy()
	disconnect(LocalPlayer, {
		onPositionChange = onPlayerPositionChange
	})
	disconnect(g_game, {
		onParseSupplyStash = showStash,
		onGameEnd = offline,
		onSpecialContainerAvailable = onSpecialContainerAvailable
	})

	if countWithdraw then
		countWithdraw:destroy()

		countWithdraw = nil
	end

	if stowContainer then
		stowContainer:destroy()

		stowContainer = nil
	end
end

function offline()
	if countWithdraw then
		countWithdraw:destroy()

		countWithdraw = nil
	end

	if stowContainer then
		stowContainer:destroy()

		stowContainer = nil
	end

	gameStashWindown:hide()
end

function showStash(arg_16_0, arg_16_1)
	local var_16_0 = gameStashWindown:isVisible()

	if g_game.isOnline() then
		g_client.setInputLockWidget(gameStashWindown)
		gameStashWindown:show(true)
	end

	gameStashWindown:focus()

	var_0_1 = gameStashWindown.sellerOptions
	var_0_2 = gameStashWindown.stashOptions
	var_0_3 = gameStashWindown.otherOptions
	countWithdraw = nil
	var_0_0 = arg_16_0

	local var_16_1 = var_0_2:getCurrentOption() and var_0_2:getCurrentOption().text or nil
	local var_16_2 = var_0_1:getCurrentOption() and var_0_1:getCurrentOption().text or nil
	local var_16_3 = var_0_3:getCurrentOption() and var_0_3:getCurrentOption().text or nil

	var_0_2:clearOptions()
	var_0_2:addOption("Show All")

	local var_16_4 = {}

	for iter_16_0, iter_16_1 in pairs(var_0_0) do
		if not table.contains(var_16_4, iter_16_1.marketData.categoryName) and iter_16_1.marketData.categoryName ~= "All" then
			table.insert(var_16_4, iter_16_1.marketData.categoryName)
		end
	end

	table.insert(var_16_4, "Imbuement Items")
	table.sort(var_16_4, function(arg_17_0, arg_17_1)
		return arg_17_0 < arg_17_1
	end)

	for iter_16_2, iter_16_3 in pairs(var_16_4) do
		var_0_2:addOption("Show " .. iter_16_3)
	end

	var_0_3:clearOptions()

	for iter_16_4, iter_16_5 in pairs(var_0_5) do
		var_0_3:addOption(iter_16_5.name)
	end

	var_0_2:setCurrentOption("Show All", true)
	var_0_1:setCurrentOption("No Trader Selected", true)

	if var_16_1 ~= nil then
		var_0_2:setCurrentOption(var_16_1, true)
	end

	if var_16_2 ~= nil then
		var_0_1:setCurrentOption(var_16_2, true)
	end

	if var_16_3 ~= nil then
		var_0_3:setCurrentOption(var_16_3, true)
	end

	if not var_16_0 then
		var_0_2:setCurrentOption("Show All", true)
		var_0_1:setCurrentOption("No Trader Selected", true)
		gameStashWindown.searchText:clearText(true)
	end

	refreshStashItems(gameStashWindown.searchText:getText())
end

function hideStash()
	local var_18_0 = itemsPanel:getLayout()

	var_18_0:disableUpdates()
	itemsPanel:destroyChildren()
	var_18_0:enableUpdates()
	var_18_0:update()

	if gameStashWindown:isVisible() then
		g_client.setInputLockWidget(nil)
		gameStashWindown:hide()
		m_interface.getRootPanel():focus()
	end
end

function openQuick()
	modules.game_stash.hideStash()
	modules.game_quickloot.showQuickLoot()
end

function refreshStashItems(arg_20_0)
	if not itemsPanel then
		return true
	end

	local var_20_0 = itemsPanel:getLayout()

	var_20_0:disableUpdates()
	itemsPanel:destroyChildren()

	local var_20_1 = var_0_5[var_0_3.currentIndex]

	if var_20_1 then
		table.sort(var_0_0, var_20_1.func)
	end

	for iter_20_0, iter_20_1 in pairs(var_0_0) do
		local var_20_2 = Item.create
		local var_20_3 = iter_20_1.itemId
		local var_20_4 = var_20_2(var_20_3, iter_20_1.itemCount)

		if arg_20_0 then
			local var_20_5 = #arg_20_0

			var_20_3 = 0

			if var_20_3 < var_20_5 and not matchText(arg_20_0, iter_20_1.marketData.name) then
				goto label_20_0
			end
		end

		if var_0_1.currentIndex ~= 1 then
			local var_20_6 = false

			var_20_3 = pairs

			for iter_20_2, iter_20_3 in var_20_3(iter_20_1.npcSaleData) do
				if string.find(var_0_1:getCurrentOption().text:lower(), iter_20_3.name:lower()) then
					var_20_6 = true

					break
				end
			end

			if not var_20_6 then
				goto label_20_0
			end
		end

		if var_0_2.currentIndex ~= 1 then
			if var_0_2:getCurrentOption().text == "Show Imbuement Items" then
				if not table.contains(var_0_4, iter_20_1.itemId) then
					goto label_20_0
				end
			elseif not string.find(var_0_2:getCurrentOption().text:lower(), iter_20_1.marketData.categoryName:lower()) then
				goto label_20_0
			end
		end

		do
			local var_20_7 = g_ui.createWidget("StashItemBox", itemsPanel)

			var_20_7.item = iter_20_1

			local var_20_8 = var_20_7

			var_20_3 = var_20_7.getChildById
			var_20_3 = var_20_3(var_20_8, "item")

			var_20_3:setItem(var_20_4)
			var_20_3:setTooltip(iter_20_1.marketData.name)
			var_20_3:setActionId(iter_20_1.itemCount)

			function var_20_3.onMouseRelease(arg_21_0, arg_21_1, arg_21_2)
				if arg_21_2 ~= MouseRightButton and (arg_21_2 ~= MouseLeftButton or not g_keyboard.isCtrlPressed()) then
					return false
				end

				local var_21_0 = g_ui.createWidget("PopupMenu")

				var_21_0:setGameMenu(true)
				var_21_0:addOption(tr("Retrieve"), function()
					withdrawItem(var_20_3)
				end)
				var_21_0:addSeparator()
				var_21_0:addOption(tr("Cyclopedia"), function()
					hideStash()
					modules.game_cyclopedia.CyclopediaItems.onRedirect(var_20_4:getId())
				end)

				if var_20_4:isMarketable() and g_game.getLocalPlayer():isInMarket() then
					var_21_0:addSeparator()
					var_21_0:addOption(tr("Show in Market"), function()
						if var_20_4:isMarketable() and g_game.getLocalPlayer():isInMarket() then
							hideStash()
							modules.game_tibia_market.onRedirect(var_20_4)
						end
					end)
				end

				var_21_0:addSeparator()

				if not modules.game_quickloot.inWhiteList(var_20_4:getId()) then
					var_21_0:addOption(tr("Add to Loot List"), function()
						modules.game_quickloot.addToQuickLoot(var_20_4:getId())
					end)
				else
					var_21_0:addOption(tr("Remove from Loot List"), function()
						modules.game_quickloot.removeItemInList(var_20_4:getId())
					end)
				end

				if not modules.game_npctrade.inWhiteList(var_20_4:getId()) then
					var_21_0:addOption(tr("Add to Quick Sell BlackList"), function()
						g_game.addToBlacklist(var_20_4:getId())
					end)
				else
					var_21_0:addOption(tr("Remove from Quick Sell BlackList"), function()
						g_game.removeFromBlacklist(var_20_4:getId())
					end)
				end

				var_21_0:display(arg_21_1)
			end
		end

		::label_20_0::
	end

	var_20_0:enableUpdates()
	var_20_0:update()
end

function onPlayerPositionChange(arg_29_0, arg_29_1, arg_29_2)
	if (gameStashWindown and gameStashWindown:isVisible() or countWithdraw and countWithdraw:isVisible()) and arg_29_0 == g_game.getLocalPlayer() then
		hideStashWithdraw()
		hideStash()
	end
end

function showStashWithdraw()
	if countWithdraw then
		countWithdraw:destroy()
	end

	countWithdraw = nil

	gameStashWindown:show(true)
	g_client.setInputLockWidget(gameStashWindown)
	gameStashWindown.searchText:focus()
end

function hideStashWithdraw()
	gameStashWindown:hide()

	countWithdraw = nil

	g_client.setInputLockWidget(nil)
end

function retrieveItem(arg_32_0, arg_32_1, arg_32_2)
	g_game.stashWithdraw(arg_32_0, 1, arg_32_1)

	if countWithdraw then
		countWithdraw:destroy()

		countWithdraw = nil
	end

	if arg_32_2 then
		return
	end

	g_client.setInputLockWidget(nil)
	showStashWithdraw()
	g_client.setInputLockWidget(gameStashWindown)
end

function withdrawItem(arg_33_0)
	local var_33_0 = arg_33_0:getActionId()

	if var_33_0 == 1 then
		retrieveItem(arg_33_0:getItemId(), var_33_0)

		return
	end

	hideStashWithdraw()

	countWithdraw = g_ui.createWidget("CountWithdraw", rootWidget)

	countWithdraw.contentPanel.item:setItemId(arg_33_0:getItemId())
	countWithdraw.contentPanel.item:setItemCount(var_33_0)
	g_client.setInputLockWidget(countWithdraw)

	local var_33_1 = countWithdraw:recursiveGetChildById("countScrollBar")

	var_33_1:setMaximum(var_33_0)
	var_33_1:setMinimum(1)
	var_33_1:setValue(var_33_0)

	local var_33_2 = countWithdraw:recursiveGetChildById("spinBox")

	var_33_2:setMaximum(var_33_0)
	var_33_2:setMinimum(0)
	var_33_2:setValue(0)
	var_33_2:hideButtons()
	var_33_2:focus()

	function var_33_2.onValueChange(arg_34_0, arg_34_1)
		var_33_1:setValue(arg_34_1)
	end

	local function var_33_3()
		if var_33_2.firstEdit then
			var_33_2:setValue(var_33_2:getMaximum())

			var_33_2.firstEdit = false
		end
	end

	g_keyboard.bindKeyPress("Left", function()
		var_33_1:setValue(math.max(var_33_1:getMinimum(), var_33_1:getValue() - 1))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Shift+Left", function()
		var_33_1:setValue(math.max(var_33_1:getMinimum(), var_33_1:getValue() - 10))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Ctrl+Left", function()
		var_33_1:setValue(math.max(var_33_1:getMinimum(), var_33_1:getValue() - 100))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Right", function()
		var_33_1:setValue(math.min(var_33_1:getMaximum(), var_33_1:getValue() + 1))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Shift+Right", function()
		var_33_1:setValue(math.min(var_33_1:getMaximum(), var_33_1:getValue() + 10))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Ctrl+Right", function()
		var_33_1:setValue(math.min(var_33_1:getMaximum(), var_33_1:getValue() + 100))
	end, countWithdraw)

	function var_33_1.onValueChange(arg_42_0, arg_42_1)
		countWithdraw.contentPanel.item:setItemCount(arg_42_1)
	end

	function var_33_1.onClick()
		local var_43_0 = g_window.getMousePosition()
		local var_43_1 = var_33_1:getChildById("sliderButton")

		var_33_1:setSliderClick(var_43_1, var_43_1:getPosition())
		var_33_1:setSliderPos(var_43_1, var_43_1:getPosition(), {
			y = 0,
			x = var_43_0.x - var_43_1:getPosition().x
		})
	end

	function countWithdraw.onEnter()
		retrieveItem(arg_33_0:getItemId(), var_33_1:getValue())
	end

	function countWithdraw.onEscape()
		showStashWithdraw()
	end

	function countWithdraw.contentPanel.buttonOk.onClick()
		gameStashWindown:show()
		retrieveItem(arg_33_0:getItemId(), var_33_1:getValue())
	end

	function countWithdraw.contentPanel.buttonCancel.onClick()
		showStashWithdraw()
	end
end

function stowContainerContent(arg_48_0, arg_48_1, arg_48_2)
	if stowContainer then
		return
	end

	stowContainer = g_ui.createWidget("StowContainer", rootWidget)

	function stowContainer.contentPanel.buttonNo.onClick()
		stowContainer:destroy()

		stowContainer = nil
	end

	function stowContainer.contentPanel.buttonYes.onClick()
		if arg_48_2 then
			g_game.move(arg_48_0, arg_48_1, 1)
		else
			g_game.stowItemContainerStack(SUPPLY_STASH_ACTION_STOW_CONTAINER, arg_48_0:getPosition(), arg_48_0:getId(), arg_48_0:getStackPos())
		end

		stowContainer:destroy()

		stowContainer = nil
	end
end

function withdrawItemID(arg_51_0, arg_51_1)
	if arg_51_1 == 1 then
		retrieveItem(arg_51_0, arg_51_1, true)

		return
	end

	countWithdraw = g_ui.createWidget("CountWithdraw", rootWidget)

	countWithdraw.contentPanel.item:setItemId(arg_51_0)
	countWithdraw.contentPanel.item:setItemCount(arg_51_1)
	g_client.setInputLockWidget(countWithdraw)

	local var_51_0 = countWithdraw:recursiveGetChildById("countScrollBar")

	var_51_0:setMaximum(arg_51_1)
	var_51_0:setMinimum(1)
	var_51_0:setValue(arg_51_1)

	local var_51_1 = countWithdraw:recursiveGetChildById("spinBox")

	var_51_1:setMaximum(arg_51_1)
	var_51_1:setMinimum(0)
	var_51_1:setValue(0)
	var_51_1:hideButtons()
	var_51_1:focus()

	function var_51_1.onValueChange(arg_52_0, arg_52_1)
		var_51_0:setValue(arg_52_1)
	end

	local function var_51_2()
		if var_51_1.firstEdit then
			var_51_1:setValue(var_51_1:getMaximum())

			var_51_1.firstEdit = false
		end
	end

	g_keyboard.bindKeyPress("Left", function()
		var_51_0:setValue(math.max(var_51_0:getMinimum(), var_51_0:getValue() - 1))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Shift+Left", function()
		var_51_0:setValue(math.max(var_51_0:getMinimum(), var_51_0:getValue() - 10))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Ctrl+Left", function()
		var_51_0:setValue(math.max(var_51_0:getMinimum(), var_51_0:getValue() - 100))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Right", function()
		var_51_0:setValue(math.min(var_51_0:getMaximum(), var_51_0:getValue() + 1))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Shift+Right", function()
		var_51_0:setValue(math.min(var_51_0:getMaximum(), var_51_0:getValue() + 10))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Ctrl+Right", function()
		var_51_0:setValue(math.min(var_51_0:getMaximum(), var_51_0:getValue() + 100))
	end, countWithdraw)
	g_keyboard.bindKeyPress("Enter", function()
		retrieveItem(arg_51_0, var_51_0:getValue(), true)
	end, countWithdraw)

	function var_51_0.onValueChange(arg_61_0, arg_61_1)
		countWithdraw.contentPanel.item:setItemCount(arg_61_1)
	end

	function var_51_0.onClick()
		local var_62_0 = g_window.getMousePosition()
		local var_62_1 = var_51_0:getChildById("sliderButton")

		var_51_0:setSliderClick(var_62_1, var_62_1:getPosition())
		var_51_0:setSliderPos(var_62_1, var_62_1:getPosition(), {
			y = 0,
			x = var_62_0.x - var_62_1:getPosition().x
		})
	end

	function countWithdraw.contentPanel.onEnter()
		retrieveItem(arg_51_0, var_51_0:getValue(), true)
	end

	function countWithdraw.contentPanel.onEscape()
		return
	end

	function countWithdraw.contentPanel.buttonOk.onClick()
		retrieveItem(arg_51_0, var_51_0:getValue(), true)
	end

	function countWithdraw.contentPanel.buttonCancel.onClick()
		return
	end
end

function isStashVisible()
	return gameStashWindown:isVisible()
end

function onSpecialContainerAvailable(arg_68_0, arg_68_1)
	if not arg_68_0 then
		hideStashWithdraw()
		hideStash()
	end
end

marketWindow = nil

local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {}
local var_0_3 = {}
local var_0_4 = {}
local var_0_5
local var_0_6 = {}
local var_0_7
local var_0_8 = false
local var_0_9
local var_0_10 = 0
local var_0_11 = 0
local var_0_12 = 1
local var_0_13 = {
	SCROLL_MARKET_ITEMS = {
		listMin = 0,
		offset = 0,
		scrollDelay = 0,
		listPool = 14,
		listFit = 0,
		listMax = 0,
		listData = {}
	},
	SCROLL_SELL_OFFERS = {
		listMin = 0,
		lastSelected = 0,
		listPool = 14,
		listFit = 0,
		listMax = 0,
		listData = {}
	},
	SCROLL_BUY_OFFERS = {
		listMin = 0,
		lastSelected = 0,
		listPool = 14,
		listFit = 0,
		listMax = 0,
		listData = {}
	}
}
local var_0_14 = {
	tierFilter = 0,
	classFilter = -1,
	twoButton = false,
	oneButton = false,
	vocButton = false,
	levelButton = false
}
local var_0_15 = {
	MarketCategory.Axes,
	MarketCategory.Clubs,
	MarketCategory.DistanceWeapons,
	MarketCategory.Swords,
	MarketCategory.WandsRods,
	MarketCategory.FistWeapons,
	MarketCategory.WeaponsAll
}
local var_0_16 = {
	MarketCategory.Armors,
	MarketCategory.Boots,
	MarketCategory.HelmetsHats,
	MarketCategory.Legs,
	MarketCategory.Valuables,
	MarketCategory.Axes,
	MarketCategory.Clubs,
	MarketCategory.DistanceWeapons,
	MarketCategory.Swords,
	MarketCategory.WandsRods,
	MarketCategory.CreatureProducs,
	MarketCategory.FistWeapons,
	MarketCategory.WeaponsAll
}
local var_0_17 = "defaultCatMenu"
local var_0_18 = false
local var_0_19

function init()
	marketWindow = g_ui.displayUI("t_market")
	var_0_9 = marketWindow.contentPanel.mainMarket

	function marketWindow.contentPanel.lockerOnly.onCheckChange(arg_2_0, arg_2_1)
		toggleShowLockerOnly(arg_2_0, arg_2_1)
	end

	hide()
	var_0_9.createOfferSell:setChecked(true)
	connect(g_game, {
		onUpdateResourceValue = onUpdateResourceValue,
		onGameEnd = hide,
		onGameStart = hide,
		onMarketEnter = onMarketEnter,
		onMarketBrowse = onMarketBrowse,
		onMarketDetail = onMarketDetail,
		onParseMyOffers = MarketOwnOffers.onParseMyOffers,
		onParseMarketHistory = MarketHistory.onParseMarketHistory,
		onMarketLeave = hide,
		onCoinBalance = onCoinBalance,
		onCoinBalanceUpdate = onCoinBalanceUpdate,
		onMarketItemRedirect = onRedirect
	})
end

function terminate()
	disconnect(g_game, {
		onUpdateResourceValue = onUpdateResourceValue,
		onGameStart = hide,
		onGameEnd = hide,
		onMarketEnter = onMarketEnter,
		onMarketBrowse = onMarketBrowse,
		onMarketDetail = onMarketDetail,
		onParseMyOffers = MarketOwnOffers.onParseMyOffers,
		onParseMarketHistory = MarketHistory.onParseMarketHistory,
		onMarketLeave = hide,
		onCoinBalance = onCoinBalance,
		onCoinBalanceUpdate = onCoinBalanceUpdate,
		onMarketItemRedirect = onRedirect
	})

	if marketWindow then
		marketWindow:destroy()

		marketWindow = nil
	end
end

function toggle()
	if marketWindow:isVisible() then
		marketWindow:hide()
		g_client.setInputLockWidget(nil)
		modules.game_console.getConsole():focus()
	else
		g_client.setInputLockWidget(marketWindow)
		marketWindow:show(true)
		marketWindow.contentPanel.searchText:focus()
	end
end

function hide()
	local var_5_0 = marketWindow.contentPanel:getChildById("mainMarket")
	local var_5_1 = marketWindow.contentPanel:getChildById("detailsMarket")
	local var_5_2 = marketWindow.contentPanel:getChildById("closeButton")
	local var_5_3 = marketWindow.contentPanel:getChildById("marketButton")

	var_5_0:setVisible(true)
	var_5_2:setVisible(true)
	var_5_1:setVisible(false)
	var_5_3:setVisible(false)
	marketWindow:getChildById("MarketHistory"):setVisible(false)
	onClearMainMarket(true)
	marketWindow:hide()
	g_client.setInputLockWidget(nil)
	onClearSearch()
	g_game.doThing(false)
	g_game.sendMarketLeave()
	g_game.doThing(true)

	var_0_6 = {}
	var_0_7 = nil

	if g_game.isOnline() then
		loadMenu("defaultCategories")

		if var_0_18 then
			var_0_18 = false

			if var_0_19 == "weeklyMenu" then
				g_game.onShowTaskBoard("weeklyMenu")
			else
				g_game.sendTaskBoardRequestBounty()
			end

			var_0_19 = nil
		else
			modules.game_console.getConsole():focus()
		end
	end
end

function show()
	marketWindow:show(true)
	g_client.setInputLockWidget(marketWindow)
	marketWindow.contentPanel.searchText:focus()

	var_0_14.classFilter = -1
	var_0_14.tierFilter = 0

	loadMenu(var_0_17 == "defaultCatMenu" and "defaultCategories" or "customCategories")
end

function detailsButton()
	local var_7_0 = marketWindow.contentPanel:getChildById("mainMarket")
	local var_7_1 = marketWindow.contentPanel:getChildById("detailsMarket")
	local var_7_2 = marketWindow.contentPanel:getChildById("closeButton")
	local var_7_3 = marketWindow.contentPanel:getChildById("marketButton")

	if var_7_1:isVisible() then
		return
	end

	if var_7_0:isVisible() then
		var_7_0:setVisible(false)
		var_7_1:setVisible(true)
		var_7_2:setVisible(false)
		var_7_3:setVisible(true)
	else
		var_7_1:setVisible(false)
		var_7_0:setVisible(true)
		var_7_3:setVisible(false)
		var_7_2:setVisible(true)
	end
end

function offersButton()
	local var_8_0 = marketWindow.contentPanel:getChildById("mainMarket")
	local var_8_1 = marketWindow.contentPanel:getChildById("detailsMarket")
	local var_8_2 = marketWindow.contentPanel:getChildById("closeButton")
	local var_8_3 = marketWindow.contentPanel:getChildById("marketButton")

	if not var_8_0:isVisible() then
		var_8_1:setVisible(false)
		var_8_0:setVisible(true)
		var_8_3:setVisible(false)
		var_8_2:setVisible(true)
	end
end

function myOffersButton(arg_9_0)
	local var_9_0 = marketWindow.contentPanel:getChildById("mainMarket")
	local var_9_1 = marketWindow.contentPanel:getChildById("detailsMarket")
	local var_9_2 = marketWindow:getChildById("contentPanel")
	local var_9_3 = marketWindow:getChildById("MarketHistory")
	local var_9_4 = marketWindow.contentPanel:getChildById("closeButton")

	MarketOwnOffers.myBuyOffers = {}
	MarketOwnOffers.mySellOffers = {}

	if arg_9_0:getId() == "myOffers" then
		g_game.sendMarketAction(2)
	elseif arg_9_0:getId() == "currentOffers" then
		g_game.sendMarketAction(2)

		return
	elseif arg_9_0:getId() == "historyButton" then
		g_game.sendMarketAction(1)

		return
	end

	if arg_9_0:getId() ~= "myOffers" and var_0_10 then
		g_game.sendMarketAction(3, var_0_10, var_0_11)

		var_0_10 = 0
		var_0_11 = 0
	end

	if var_9_2:isVisible() then
		marketWindow.MarketHistory.currentOffers.sellSeparator:setVisible(false)
		marketWindow.MarketHistory.currentOffers.sellStatusButton:setVisible(false)
		marketWindow.MarketHistory.currentOffers.buySeparator:setVisible(false)
		marketWindow.MarketHistory.currentOffers.buyStatusButton:setVisible(false)
		marketWindow.MarketHistory.currentOffers.sellEndButton:setWidth(220)
		marketWindow.MarketHistory.currentOffers.buyEndButton:setWidth(220)
		var_9_2:setVisible(false)
		var_9_4:setVisible(false)
		var_9_3:setVisible(true)
	else
		var_9_3:setVisible(false)
		var_9_2:setVisible(true)
		var_9_1:setVisible(false)
		var_9_0:setVisible(true)
		var_9_4:setVisible(true)
	end
end

function getDepotItemCount(arg_10_0, arg_10_1)
	for iter_10_0, iter_10_1 in pairs(var_0_2) do
		if iter_10_1[1] == arg_10_0 and iter_10_1[2] == arg_10_1 then
			return iter_10_1[3]
		end
	end

	if arg_10_0 == 22118 then
		return g_game.getTransferableTibiaCoins()
	end

	return 0
end

function onUpdateResourceValue()
	if not g_game.isOnline() or not marketWindow or not marketWindow:isVisible() then
		return
	end

	local var_11_0 = g_game.getLocalPlayer():getResourceValue(ResourceBank)
	local var_11_1 = g_game.getLocalPlayer():getResourceValue(ResourceInventary)
	local var_11_2 = g_game.getTransferableTibiaCoins()
	local var_11_3 = {}

	setStringColor(var_11_3, "Cash: " .. comma_value(var_11_1), "#3f3f3f")
	setStringColor(var_11_3, " $", "#f7e6fe")
	setStringColor(var_11_3, "\nBank: " .. comma_value(var_11_0), "#3f3f3f")
	setStringColor(var_11_3, " $", "#f7e6fe")
	marketWindow.contentPanel.moneyPanel.gold:setText(comma_value(var_11_0 + var_11_1))
	marketWindow.contentPanel.moneyPanel.gold:setTooltip(var_11_3)
	marketWindow.contentPanel.coinPanel.gold:setText(comma_value(var_11_2))
	marketWindow.MarketHistory.currentOffers.moneyPanel.gold:setText(comma_value(var_11_0 + var_11_1))
	marketWindow.MarketHistory.currentOffers.moneyPanel.gold:setTooltip(var_11_3)
	marketWindow.MarketHistory.currentOffers.coinPanel.gold:setText(comma_value(var_11_2))
end

function onCoinBalance(arg_12_0, arg_12_1)
	if not marketWindow:isVisible() then
		return
	end

	local var_12_0 = {}

	setStringColor(var_12_0, "Total Elysera Coins: " .. comma_value(arg_12_0 + arg_12_1), "#3f3f3f")
	setStringColor(var_12_0, " \xA3", "#f7e6fe")
	setStringColor(var_12_0, "\nIncluded transferable Elysera Coins: " .. comma_value(arg_12_1), "#3f3f3f")
	setStringColor(var_12_0, " \xA2", "#f7e6fe")
	marketWindow.contentPanel.coinPanel.gold:setText(comma_value(arg_12_1))
	marketWindow.contentPanel.coinPanel.gold:setTooltip(var_12_0)
	marketWindow.MarketHistory.currentOffers.coinPanel.gold:setText(comma_value(arg_12_1))
	marketWindow.MarketHistory.currentOffers.coinPanel.gold:setTooltip(var_12_0)

	local var_12_1 = marketWindow.contentPanel.selectedItem:getItem()

	if var_12_1 and var_12_1:getId() == 22118 then
		var_12_1:setCount(arg_12_1)
	end

	local var_12_2 = marketWindow:recursiveGetChildById("itemList")

	if not var_12_2 then
		return true
	end

	for iter_12_0, iter_12_1 in pairs(var_12_2:getChildren()) do
		local var_12_3 = iter_12_1.item:getItem()

		if var_12_3 and var_12_3:getId() == 22118 then
			var_12_3:setCount(arg_12_1)

			break
		end
	end
end

function onCoinBalanceUpdate(arg_13_0)
	if not marketWindow:isVisible() then
		return
	end

	if arg_13_0 then
		return
	end

	local var_13_0 = {}

	setStringColor(var_13_0, "Total Elysera Coins: Updating...", "#3f3f3f")
	setStringColor(var_13_0, " \xA3", "#f7e6fe")
	setStringColor(var_13_0, "\nIncluded transferable Elysera Coins: Updating...", "#3f3f3f")
	setStringColor(var_13_0, " \xA2", "#f7e6fe")
	marketWindow.contentPanel.coinPanel.gold:setText("Updating...")
	marketWindow.contentPanel.coinPanel.gold:setTooltip(var_13_0)
	marketWindow.MarketHistory.currentOffers.coinPanel.gold:setText("Updating...")
	marketWindow.MarketHistory.currentOffers.coinPanel.gold:setTooltip(var_13_0)
end

function configureList()
	var_0_15 = {
		MarketCategory.Axes,
		MarketCategory.Clubs,
		MarketCategory.DistanceWeapons,
		MarketCategory.Swords,
		MarketCategory.WandsRods,
		MarketCategory.FistWeapons,
		MarketCategory.WeaponsAll
	}
	var_0_16 = {
		MarketCategory.Armors,
		MarketCategory.Boots,
		MarketCategory.HelmetsHats,
		MarketCategory.Legs,
		MarketCategory.Valuables,
		MarketCategory.Axes,
		MarketCategory.Clubs,
		MarketCategory.DistanceWeapons,
		MarketCategory.Swords,
		MarketCategory.WandsRods,
		MarketCategory.CreatureProducs,
		MarketCategory.FistWeapons,
		MarketCategory.WeaponsAll
	}
	var_0_0 = {}

	for iter_14_0, iter_14_1 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true,
		[MarketCategory.Unknown3] = true
	}) do
		var_0_0[iter_14_1] = {}
	end

	local var_14_0 = g_things.findThingTypeByAttr(ThingAttrMarket, 0)

	for iter_14_2, iter_14_3 in pairs(var_14_0) do
		if iter_14_3:getId() == 49870 or iter_14_3:getId() == 14258 or iter_14_3:getId() == 63500 then
			-- block empty
		else
			local var_14_1 = Item.create(iter_14_3:getId())

			if var_14_1 then
				local var_14_2 = iter_14_3:getMarketData()

				if not table.empty(var_14_2) then
					var_14_1:setId(var_14_2.showAs)

					local var_14_3 = {
						displayItem = var_14_1,
						thingType = iter_14_3,
						marketData = var_14_2
					}

					if var_0_0[var_14_2.category] ~= nil then
						table.insert(var_0_0[var_14_2.category], var_14_3)
					end
				end
			end
		end
	end

	for iter_14_4 = MarketCategory.Ammunition, MarketCategory.WandsRods do
		for iter_14_5, iter_14_6 in pairs(var_0_0[iter_14_4]) do
			table.insert(var_0_0[MarketCategory.WeaponsAll], iter_14_6)
		end
	end

	for iter_14_7, iter_14_8 in pairs(var_0_0[MarketCategory.FistWeapons]) do
		table.insert(var_0_0[MarketCategory.WeaponsAll], iter_14_8)
	end

	local function var_14_4(arg_15_0, arg_15_1)
		local var_15_0 = arg_15_0.marketData.name:match("^#(.*)") or arg_15_0.marketData.name
		local var_15_1 = arg_15_1.marketData.name:match("^#(.*)") or arg_15_1.marketData.name

		return string.lower(var_15_0) < string.lower(var_15_1)
	end

	for iter_14_9, iter_14_10 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true,
		[MarketCategory.Unknown3] = true
	}) do
		if var_0_0[iter_14_10] then
			table.sort(var_0_0[iter_14_10], var_14_4)
		end
	end

	var_0_1 = {}

	for iter_14_11, iter_14_12 in pairs(g_things.getMarketCategories()) do
		if not var_0_1[iter_14_11] and iter_14_11 ~= MarketCategory.All and iter_14_11 ~= MarketCategory.Unknown3 then
			table.insert(var_0_1, {
				iter_14_11,
				iter_14_12
			})
		end
	end

	table.insert(var_0_1, {
		MarketCategory.WeaponsAll,
		"Weapons: All"
	})
	table.sort(var_0_1, function(arg_16_0, arg_16_1)
		return arg_16_0[2] < arg_16_1[2]
	end)
end

function configureListCustom()
	var_0_15 = {}
	var_0_16 = {}
	var_0_0 = {}

	for iter_17_0, iter_17_1 in orderedNumber(CustomMarketCategory, true, {
		[CustomMarketCategory.None] = true
	}) do
		var_0_0[iter_17_1] = {}
	end

	local var_17_0 = g_things.findThingTypeByAttr(ThingAttrCustomMarket, 0)

	for iter_17_2, iter_17_3 in pairs(var_17_0) do
		if iter_17_3:getId() == 49870 or iter_17_3:getId() == 14258 or iter_17_3:getId() == 63500 then
			-- block empty
		else
			local var_17_1 = Item.create(iter_17_3:getId())

			if var_17_1 then
				local var_17_2 = iter_17_3:getMarketData()

				if not table.empty(var_17_2) then
					var_17_1:setId(var_17_2.showAs)

					local var_17_3 = {
						displayItem = var_17_1,
						thingType = iter_17_3,
						marketData = var_17_2
					}
					local var_17_4 = iter_17_3:getCustomMarket()

					if var_0_0[var_17_4] ~= nil then
						table.insert(var_0_0[var_17_4], var_17_3)
					end
				end
			end
		end
	end

	local function var_17_5(arg_18_0, arg_18_1)
		local var_18_0 = arg_18_0.marketData.name:match("^#(.*)") or arg_18_0.marketData.name
		local var_18_1 = arg_18_1.marketData.name:match("^#(.*)") or arg_18_1.marketData.name

		return string.lower(var_18_0) < string.lower(var_18_1)
	end

	for iter_17_4, iter_17_5 in orderedNumber(CustomMarketCategory, true, {
		[CustomMarketCategory.None] = true
	}) do
		if var_0_0[iter_17_5] then
			table.sort(var_0_0[iter_17_5], var_17_5)
		end
	end

	var_0_1 = {}

	for iter_17_6, iter_17_7 in pairs(g_things.getMarketCustomCategories()) do
		if not var_0_1[iter_17_6] and iter_17_6 ~= MarketCategory.All then
			table.insert(var_0_1, {
				iter_17_6,
				iter_17_7
			})
		end
	end

	table.sort(var_0_1, function(arg_19_0, arg_19_1)
		return arg_19_0[2] < arg_19_1[2]
	end)
end

function loadMenu(arg_20_0)
	local var_20_0 = {
		defaultCategories = "defaultCatMenu",
		customCategories = "customCatMenu"
	}

	for iter_20_0, iter_20_1 in pairs(var_20_0) do
		local var_20_1 = marketWindow.contentPanel.mktOptionsTabBar:getChildById(iter_20_0)

		if var_20_1 then
			var_20_1:setChecked(false)
		end
	end

	local var_20_2 = marketWindow.contentPanel.mktOptionsTabBar:getChildById(arg_20_0)

	if var_20_2 then
		var_20_2:setChecked(true)
	end

	var_0_17 = var_20_0[arg_20_0]

	marketWindow.contentPanel.category:destroyChildren()

	var_0_5 = nil
	var_0_6 = {}

	onClearMainMarket(true)
	marketWindow.contentPanel.selectedItem:setItemId(0)

	if arg_20_0 == "defaultCategories" then
		configureList()

		local var_20_3 = 0

		for iter_20_2, iter_20_3 in pairs(var_0_1) do
			local var_20_4 = g_ui.createWidget("CategoryItemListLabel", marketWindow.contentPanel.category)
			local var_20_5 = var_20_3 % 2 == 0 and "#414141" or "#484848"

			var_20_4:setActionId(iter_20_3[1])

			var_20_4.color = var_20_5

			var_20_4:setId(iter_20_3[2])
			var_20_4:setText(iter_20_3[2])

			if iter_20_3[1] == MarketCategory.Custom then
				var_20_4:setColor("$var-text-cip-store-sale")
			end

			var_20_4:setBackgroundColor(var_20_5)

			var_20_3 = var_20_3 + 1
		end

		local var_20_6 = marketWindow.contentPanel.category:getFirstChild()

		if var_20_6 then
			marketWindow.contentPanel.category:moveChildToIndex(var_20_6, 2)
		end

		local var_20_7 = marketWindow.contentPanel.category:getChildById("Weapons: All")

		if var_20_7 then
			marketWindow.contentPanel.category:moveChildToIndex(var_20_7, marketWindow.contentPanel.category:getChildCount())
		end

		function marketWindow.contentPanel.category.onChildFocusChange(arg_21_0, arg_21_1)
			onSelectChildCategory(arg_21_0, arg_21_1)
		end
	elseif arg_20_0 == "customCategories" then
		configureListCustom()

		local var_20_8 = 0

		for iter_20_4, iter_20_5 in pairs(var_0_1) do
			local var_20_9 = g_ui.createWidget("CategoryItemListLabel", marketWindow.contentPanel.category)
			local var_20_10 = var_20_8 % 2 == 0 and "#414141" or "#484848"

			var_20_9:setActionId(iter_20_5[1])

			var_20_9.color = var_20_10

			var_20_9:setId(iter_20_5[2])
			var_20_9:setText(iter_20_5[2])

			if iter_20_5[1] == MarketCategory.Custom then
				var_20_9:setColor("$var-text-cip-store-sale")
			end

			var_20_9:setBackgroundColor(var_20_10)

			var_20_8 = var_20_8 + 1
		end

		function marketWindow.contentPanel.category.onChildFocusChange(arg_22_0, arg_22_1)
			onSelectChildCategory(arg_22_0, arg_22_1)
		end
	end

	if marketWindow.contentPanel.searchText and marketWindow.contentPanel.searchText:isVisible() then
		marketWindow.contentPanel.searchText:focus()
	end
end

function onMarketEnter(arg_23_0, arg_23_1)
	if var_0_17 == "defaultCatMenu" then
		configureList()
	else
		configureListCustom()
	end

	-- nosso parseMarketEnter manda (depotItems, offers, -1, -1); no engine deles os
	-- itens do depot vinham no 2o argumento — com o 2o (numero) o getDepotItemCount
	-- estourava em pairs() e a lista de itens ficava vazia
	var_0_2 = arg_23_0

	local var_23_0 = marketWindow:getChildById("contentPanel")
	local var_23_1 = marketWindow.contentPanel:getChildById("closeButton")
	local var_23_2 = marketWindow:getChildById("MarketHistory")

	if not var_23_0:isVisible() and not var_23_2:isVisible() then
		var_23_0:setVisible(true)
		var_23_1:setVisible(true)
	end

	if marketWindow:isVisible() then
		return
	end

	marketWindow.contentPanel.category:destroyChildren()

	local var_23_3 = 0

	for iter_23_0, iter_23_1 in pairs(var_0_1) do
		local var_23_4 = g_ui.createWidget("CategoryItemListLabel", marketWindow.contentPanel.category)
		local var_23_5 = var_23_3 % 2 == 0 and "#414141" or "#484848"

		var_23_4:setActionId(iter_23_1[1])

		var_23_4.color = var_23_5

		var_23_4:setId(iter_23_1[2])
		var_23_4:setText(iter_23_1[2])

		if iter_23_1[1] == MarketCategory.Custom then
			var_23_4:setColor("$var-text-cip-store-sale")
		end

		var_23_4:setBackgroundColor(var_23_5)

		var_23_3 = var_23_3 + 1
	end

	local var_23_6 = marketWindow.contentPanel.category:getFirstChild()

	marketWindow.contentPanel.category:moveChildToIndex(var_23_6, 2)

	local var_23_7 = marketWindow.contentPanel.category:getChildById("Weapons: All")

	marketWindow.contentPanel.category:moveChildToIndex(var_23_7, marketWindow.contentPanel.category:getChildCount())
	marketWindow.contentPanel.classFilter:clearOptions()
	marketWindow.contentPanel.tierFilter:clearOptions()

	local var_23_8 = marketWindow:recursiveGetChildById("itemListScroll")

	var_23_8:setValue(0)
	var_23_8:setMinimum(0)
	var_23_8:setMaximum(0)

	var_23_8.onValueChange = nil

	show()
	marketWindow:focus()
	onUpdateResourceValue()

	function marketWindow.contentPanel.category.onChildFocusChange(arg_24_0, arg_24_1)
		onSelectChildCategory(arg_24_0, arg_24_1)
	end
end

function onMarketBrowse(arg_25_0, arg_25_1, arg_25_2, arg_25_3)
	-- nosso parseMarketBrowse manda (intOffers, nameOffers), oferta em array
	-- {action, amount, counter, itemId, price, state, timestamp, var, tier};
	-- o engine deles mandava (itemId, tier, buyOffers, sellOffers) com campos
	-- nomeados (holder = dono da oferta). Remonta aqui; sem oferta nenhuma os
	-- dois primeiros ficam nil de proposito — cai no ramo que SUBSTITUI as
	-- listas (com 0/0 cairia no ramo de update e as listas velhas ficariam).
	local intOffers, nameOffers = arg_25_0, arg_25_1
	local buyOffers, sellOffers = {}, {}
	local browsedVar, browsedTier

	for iter_25_i, offerData in ipairs(intOffers or {}) do
		local offer = {
			action = offerData[1],
			amount = offerData[2],
			counter = offerData[3],
			itemId = offerData[4],
			price = offerData[5],
			state = offerData[6],
			timestamp = offerData[7],
			var = offerData[8],
			itemTier = offerData[9],
			holder = nameOffers and nameOffers[iter_25_i] or ""
		}

		browsedVar = browsedVar or offer.var
		browsedTier = browsedTier or offer.itemTier

		if offer.action == 0 then -- MARKETACTION_BUY
			table.insert(buyOffers, offer)
		else
			table.insert(sellOffers, offer)
		end
	end

	-- o nosso parse manda TUDO por onMarketBrowse; no engine deles historico e
	-- "minhas ofertas" chegam por eventos proprios. O var da oferta ecoa o
	-- browseId do pedido (1 = historico, 2 = minhas ofertas, itemId = browse
	-- comum) — roteia para o handler certo. Resposta VAZIA nao da para rotear
	-- (sem oferta nao ha var); nesse caso as janelas ficam como estao.
	if browsedVar == 1 then
		MarketHistory.onParseMarketHistory(buyOffers, sellOffers)

		return
	elseif browsedVar == 2 then
		MarketOwnOffers.onParseMyOffers(buyOffers, sellOffers)

		return
	end

	arg_25_0, arg_25_1, arg_25_2, arg_25_3 = browsedVar, browsedTier, buyOffers, sellOffers

	if var_0_7 then
		var_0_7()

		var_0_7 = nil

		return
	end

	if table.empty(var_0_6) then
		return
	end

	if var_0_10 == arg_25_0 and var_0_11 == arg_25_1 then
		if #arg_25_2 == 1 then
			local var_25_0 = arg_25_2[1]

			for iter_25_0, iter_25_1 in pairs(var_0_3) do
				if iter_25_1.counter == var_25_0.counter and iter_25_1.timestamp == var_25_0.timestamp then
					if var_25_0.amount == 0 then
						table.remove(var_0_3, iter_25_0)

						break
					end

					var_0_3[iter_25_0] = var_25_0

					break
				end
			end
		end

		if #arg_25_3 == 1 then
			local var_25_1 = arg_25_3[1]

			for iter_25_2, iter_25_3 in pairs(var_0_4) do
				if iter_25_3.counter == var_25_1.counter and iter_25_3.timestamp == var_25_1.timestamp then
					if var_25_1.amount == 0 then
						table.remove(var_0_4, iter_25_2)

						break
					end

					var_0_4[iter_25_2] = var_25_1

					break
				end
			end
		end
	else
		var_0_3 = arg_25_2
		var_0_4 = arg_25_3
	end

	var_0_13.SCROLL_BUY_OFFERS.listFit = math.floor(var_0_9.buyOffersList:getHeight() / 16) - 1
	var_0_13.SCROLL_BUY_OFFERS.listMin = 0
	var_0_13.SCROLL_BUY_OFFERS.listPool = {}
	var_0_13.SCROLL_BUY_OFFERS.listData = var_0_3
	var_0_13.SCROLL_BUY_OFFERS.lastSelected = 0

	local var_25_2 = 0

	var_0_9.buyOffersList:destroyChildren()

	for iter_25_4, iter_25_5 in pairs(var_0_3) do
		if iter_25_4 > var_0_13.SCROLL_BUY_OFFERS.listFit then
			break
		end

		local var_25_3 = g_ui.createWidget("MarketOfferWidget", var_0_9.buyOffersList)
		local var_25_4 = var_25_2 % 2 == 0 and "#414141" or "#484848"
		local var_25_5 = iter_25_5.holder

		var_25_3:setId(var_25_4)
		var_25_3:setActionId(iter_25_4)
		var_25_3:setBackgroundColor(var_25_4)
		var_25_3.name:setText(short_text(iter_25_5.holder, 15))
		var_25_3.amount:setText(iter_25_5.amount)
		var_25_3.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", iter_25_5.timestamp))
		var_25_3:setIgnoreEqualFocus(true)

		if #var_25_5 >= 15 then
			var_25_3.name:setTooltip(iter_25_5.holder)
		end

		local var_25_6 = iter_25_5.price * iter_25_5.amount
		local var_25_7 = iter_25_5.price

		var_25_3.piecePrice:setText(convertGold(var_25_7))
		var_25_3.totalPrice:setText(convertGold(var_25_6))

		var_25_2 = var_25_2 + 1

		local var_25_8 = getDepotItemCount(arg_25_0, arg_25_1)

		var_25_3.piecePrice:setColor(var_25_8 > 0 and "#c0c0c0" or "#808080")
		var_25_3.totalPrice:setColor(var_25_8 > 0 and "#c0c0c0" or "#808080")
		var_25_3.name:setColor(var_25_8 > 0 and "#c0c0c0" or "#808080")
		var_25_3.amount:setColor(var_25_8 > 0 and "#c0c0c0" or "#808080")
		var_25_3.endAt:setColor(var_25_8 > 0 and "#c0c0c0" or "#808080")
		table.insert(var_0_13.SCROLL_BUY_OFFERS.listPool, var_25_3)
	end

	var_0_13.SCROLL_BUY_OFFERS.listMin = #var_0_3 > 0 and 1 or 0
	var_0_13.SCROLL_BUY_OFFERS.listMax = #var_0_3 + 1

	local var_25_9 = marketWindow:recursiveGetChildById("buyOffersListScroll")

	var_25_9:setValue(var_0_13.SCROLL_BUY_OFFERS.listMin)
	var_25_9:setMinimum(var_0_13.SCROLL_BUY_OFFERS.listMin)
	var_25_9:setMaximum(#var_0_13.SCROLL_BUY_OFFERS.listPool < 11 and 0 or math.max(0, var_0_13.SCROLL_BUY_OFFERS.listMax - #var_0_13.SCROLL_BUY_OFFERS.listPool))

	function var_25_9.onValueChange(arg_26_0, arg_26_1, arg_26_2)
		onBuyListValueChange(arg_26_0, arg_26_1, arg_26_2)
	end

	var_0_13.SCROLL_SELL_OFFERS.listFit = math.floor(var_0_9.sellOffersList:getHeight() / 16) - 1
	var_0_13.SCROLL_SELL_OFFERS.listMin = 0
	var_0_13.SCROLL_SELL_OFFERS.listPool = {}
	var_0_13.SCROLL_SELL_OFFERS.listData = var_0_4
	var_0_13.SCROLL_SELL_OFFERS.lastSelected = 0

	local var_25_10 = 0

	var_0_9.sellOffersList:destroyChildren()

	for iter_25_6, iter_25_7 in pairs(var_0_4) do
		if iter_25_6 > var_0_13.SCROLL_SELL_OFFERS.listFit then
			break
		end

		local var_25_11 = g_ui.createWidget("MarketOfferWidget", var_0_9.sellOffersList)
		local var_25_12 = var_25_10 % 2 == 0 and "#414141" or "#484848"
		local var_25_13 = iter_25_7.holder

		var_25_11:setId(var_25_12)
		var_25_11:setActionId(iter_25_6)
		var_25_11:setBackgroundColor(var_25_12)
		var_25_11.name:setText(short_text(iter_25_7.holder, 15))
		var_25_11.amount:setText(iter_25_7.amount)
		var_25_11.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", iter_25_7.timestamp))
		var_25_11:setIgnoreEqualFocus(true)

		local var_25_14 = iter_25_7.price * iter_25_7.amount
		local var_25_15 = iter_25_7.price

		var_25_11.piecePrice:setText(convertGold(var_25_15))
		var_25_11.totalPrice:setText(convertGold(var_25_14))

		if #var_25_13 >= 15 then
			var_25_11.name:setTooltip(iter_25_7.holder)
		end

		if var_25_14 > 99999999 then
			var_25_11.totalPrice:setTooltip(comma_value(var_25_14))
		end

		if var_25_15 > 99999999 then
			var_25_11.piecePrice:setTooltip(comma_value(var_25_15))
		end

		local var_25_16 = var_25_15 <= getTotalMoney()

		var_25_11.piecePrice:setColor(var_25_16 and "#c0c0c0" or "#808080")
		var_25_11.totalPrice:setColor(var_25_16 and "#c0c0c0" or "#808080")
		var_25_11.name:setColor(var_25_16 and "#c0c0c0" or "#808080")
		var_25_11.amount:setColor(var_25_16 and "#c0c0c0" or "#808080")
		var_25_11.endAt:setColor(var_25_16 and "#c0c0c0" or "#808080")

		var_25_10 = var_25_10 + 1

		table.insert(var_0_13.SCROLL_SELL_OFFERS.listPool, var_25_11)
	end

	var_0_13.SCROLL_SELL_OFFERS.listMin = #var_0_4 > 0 and 1 or 0
	var_0_13.SCROLL_SELL_OFFERS.listMax = #var_0_4 + 1

	local var_25_17 = marketWindow:recursiveGetChildById("sellOffersListScroll")

	var_25_17:setValue(var_0_13.SCROLL_SELL_OFFERS.listMin)
	var_25_17:setMinimum(var_0_13.SCROLL_SELL_OFFERS.listMin)
	var_25_17:setMaximum(#var_0_13.SCROLL_SELL_OFFERS.listPool < 11 and 0 or math.max(0, var_0_13.SCROLL_SELL_OFFERS.listMax - #var_0_13.SCROLL_SELL_OFFERS.listPool))

	function var_25_17.onValueChange(arg_27_0, arg_27_1, arg_27_2)
		onSellListValueChange(arg_27_0, arg_27_1, arg_27_2)
	end

	var_0_10 = arg_25_0
	var_0_11 = arg_25_1

	function var_0_9.sellOffersList.onChildFocusChange(arg_28_0, arg_28_1, arg_28_2)
		onSelectSellOffer(arg_28_0, arg_28_1, arg_28_2)
	end

	function var_0_9.buyOffersList.onChildFocusChange(arg_29_0, arg_29_1, arg_29_2)
		onSelectBuyOffer(arg_29_0, arg_29_1, arg_29_2)
	end

	onUpdateChildItem(arg_25_0, arg_25_1)

	local var_25_18 = var_0_9.sellOffersList:getChildren()[1]

	if var_25_18 then
		var_0_9.sellOffersList:focusChild(var_25_18)
	end

	local var_25_19 = var_0_9.buyOffersList:getChildren()[1]

	if var_25_19 then
		var_0_9.buyOffersList:focusChild(var_25_19)
	end
end

function onBuyListValueChange(arg_30_0, arg_30_1, arg_30_2)
	local var_30_0 = math.max(var_0_13.SCROLL_BUY_OFFERS.listMin, arg_30_1)

	if var_30_0 + #var_0_13.SCROLL_BUY_OFFERS.listPool - 1 > var_0_13.SCROLL_BUY_OFFERS.listMax then
		var_30_0 = var_0_13.SCROLL_BUY_OFFERS.listMax - #var_0_13.SCROLL_BUY_OFFERS.listPool + 1
	end

	for iter_30_0, iter_30_1 in ipairs(var_0_13.SCROLL_BUY_OFFERS.listPool) do
		local var_30_1 = var_30_0 + iter_30_0 - 1
		local var_30_2 = var_0_13.SCROLL_BUY_OFFERS.listData[var_30_1]

		if var_30_2 then
			local var_30_3 = var_30_1 % 2 == 0 and "#414141" or "#484848"
			local var_30_4 = var_30_2.holder

			iter_30_1:setId(var_30_3)
			iter_30_1:setActionId(var_30_1)
			iter_30_1:setBackgroundColor(var_30_3)
			iter_30_1.name:setText(short_text(var_30_2.holder, 15))
			iter_30_1.amount:setText(var_30_2.amount)
			iter_30_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_30_2.timestamp))

			if #var_30_4 >= 15 then
				iter_30_1.name:setTooltip(var_30_2.holder)
			end

			local var_30_5 = var_30_2.price * var_30_2.amount
			local var_30_6 = var_30_2.price

			iter_30_1.piecePrice:setText(convertGold(var_30_6))
			iter_30_1.totalPrice:setText(convertGold(var_30_5))

			local var_30_7 = getDepotItemCount(var_0_10, var_0_11)

			iter_30_1.piecePrice:setColor(var_30_7 > 0 and "#c0c0c0" or "#808080")
			iter_30_1.totalPrice:setColor(var_30_7 > 0 and "#c0c0c0" or "#808080")
			iter_30_1.name:setColor(var_30_7 > 0 and "#c0c0c0" or "#808080")
			iter_30_1.amount:setColor(var_30_7 > 0 and "#c0c0c0" or "#808080")
			iter_30_1.endAt:setColor(var_30_7 > 0 and "#c0c0c0" or "#808080")

			if var_30_1 == var_0_13.SCROLL_BUY_OFFERS.lastSelected then
				iter_30_1:setBackgroundColor("#585858")
				iter_30_1.piecePrice:setColor("#f4f4f4")
				iter_30_1.totalPrice:setColor("#f4f4f4")
				iter_30_1.name:setColor("#f4f4f4")
				iter_30_1.amount:setColor("#f4f4f4")
				iter_30_1.endAt:setColor("#f4f4f4")
			end
		end
	end
end

function onSellListValueChange(arg_31_0, arg_31_1, arg_31_2)
	local var_31_0 = math.max(var_0_13.SCROLL_SELL_OFFERS.listMin, arg_31_1)

	if var_31_0 + #var_0_13.SCROLL_SELL_OFFERS.listPool - 1 > var_0_13.SCROLL_SELL_OFFERS.listMax then
		var_31_0 = var_0_13.SCROLL_SELL_OFFERS.listMax - #var_0_13.SCROLL_SELL_OFFERS.listPool + 1
	end

	for iter_31_0, iter_31_1 in ipairs(var_0_13.SCROLL_SELL_OFFERS.listPool) do
		local var_31_1 = var_31_0 + iter_31_0 - 1
		local var_31_2 = var_0_13.SCROLL_SELL_OFFERS.listData[var_31_1]

		if var_31_2 then
			local var_31_3 = var_31_1 % 2 == 0 and "#414141" or "#484848"
			local var_31_4 = var_31_2.holder

			iter_31_1:setId(var_31_3)
			iter_31_1:setActionId(var_31_1)
			iter_31_1:setBackgroundColor(var_31_3)
			iter_31_1.name:setText(short_text(var_31_2.holder, 15))
			iter_31_1.amount:setText(var_31_2.amount)
			iter_31_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_31_2.timestamp))
			iter_31_1:setIgnoreEqualFocus(true)

			local var_31_5 = var_31_2.price * var_31_2.amount
			local var_31_6 = var_31_2.price

			iter_31_1.piecePrice:setText(convertGold(var_31_6))
			iter_31_1.totalPrice:setText(convertGold(var_31_5))

			if #var_31_4 >= 15 then
				iter_31_1.name:setTooltip(var_31_2.holder)
			end

			if var_31_5 > 99999999 then
				iter_31_1.totalPrice:setTooltip(comma_value(var_31_5))
			end

			if var_31_6 > 99999999 then
				iter_31_1.piecePrice:setTooltip(comma_value(var_31_6))
			end

			local var_31_7 = var_31_6 <= getTotalMoney()

			iter_31_1.piecePrice:setColor(var_31_7 and "#c0c0c0" or "#808080")
			iter_31_1.totalPrice:setColor(var_31_7 and "#c0c0c0" or "#808080")
			iter_31_1.name:setColor(var_31_7 and "#c0c0c0" or "#808080")
			iter_31_1.amount:setColor(var_31_7 and "#c0c0c0" or "#808080")
			iter_31_1.endAt:setColor(var_31_7 and "#c0c0c0" or "#808080")

			if var_31_1 == var_0_13.SCROLL_SELL_OFFERS.lastSelected then
				iter_31_1:setBackgroundColor("#585858")
				iter_31_1.piecePrice:setColor("#f4f4f4")
				iter_31_1.totalPrice:setColor("#f4f4f4")
				iter_31_1.name:setColor("#f4f4f4")
				iter_31_1.amount:setColor("#f4f4f4")
				iter_31_1.endAt:setColor("#f4f4f4")
			end
		end
	end
end

function onItemListValueChange(arg_32_0, arg_32_1, arg_32_2)
	local var_32_0 = math.max(var_0_13.SCROLL_MARKET_ITEMS.listMin, arg_32_1)

	if var_32_0 + #var_0_13.SCROLL_MARKET_ITEMS.listPool - 1 > var_0_13.SCROLL_MARKET_ITEMS.listMax then
		var_32_0 = var_0_13.SCROLL_MARKET_ITEMS.listMax - #var_0_13.SCROLL_MARKET_ITEMS.listPool + 1
	end

	var_0_13.SCROLL_MARKET_ITEMS.offset = var_0_13.SCROLL_MARKET_ITEMS.offset + arg_32_1 % 5 * 2

	if var_0_13.SCROLL_MARKET_ITEMS.offset > 20 or arg_32_1 == 0 or arg_32_1 == 133 then
		var_0_13.SCROLL_MARKET_ITEMS.offset = 0
	end

	if arg_32_1 >= #var_0_13.SCROLL_MARKET_ITEMS.listData - 6 then
		var_0_13.SCROLL_MARKET_ITEMS.offset = 28
	end

	marketWindow:recursiveGetChildById("itemList"):setVirtualOffset({
		x = 0,
		y = var_0_13.SCROLL_MARKET_ITEMS.offset
	})

	local var_32_1 = var_0_14.tierFilter or 0

	for iter_32_0, iter_32_1 in ipairs(var_0_13.SCROLL_MARKET_ITEMS.listPool) do
		local var_32_2 = arg_32_1 > 0 and var_32_0 + iter_32_0 - 1 or var_32_0 + iter_32_0
		local var_32_3 = var_0_13.SCROLL_MARKET_ITEMS.listData[var_32_2]

		if var_32_3 and iter_32_1.item then
			local var_32_4 = var_0_6.itemId == var_32_3.thingType:getId()

			if var_32_3.tier then
				var_32_4 = var_0_6.itemId == var_32_3.thingType:getId() and var_32_3.tier == var_0_6.tier
			end

			local var_32_5 = var_32_4 and "#585858" or "#404040"

			iter_32_1:setBackgroundColor(var_32_5)

			if var_32_4 then
				var_0_6.lastWidget = iter_32_1
			end

			local var_32_6 = var_32_3.tier == nil and var_32_1 or var_32_3.tier
			local var_32_7 = getDepotItemCount(var_32_3.thingType:getId(), var_32_6)

			iter_32_1.item:setItemId(var_32_3.thingType:getId())
			iter_32_1.name:setTooltip("")
			iter_32_1.name:setText(var_32_3.marketData.name)

			if iter_32_1.name:isOfflimit() then
				iter_32_1.name:setText(short_text(var_32_3.marketData.name, 15))
				iter_32_1.name:setTooltip(var_32_3.marketData.name)
			end

			iter_32_1.item:getItem():setCount(var_32_7)
			iter_32_1.item:setActionId(iter_32_0)

			local var_32_8 = var_32_3.thingType:getCustomMarket() == CustomMarketCategory.Mounts
			local var_32_9 = var_32_3.thingType:getCustomMarket() == CustomMarketCategory.Outfits
			local var_32_10 = var_32_3.thingType:getCustomMarket() == CustomMarketCategory.Auras
			local var_32_11 = var_32_3.thingType:getDisplayItem() > 0 and var_32_3.thingType:getDisplayItem() or var_32_3.marketData.showAs

			if var_32_8 or var_32_9 or var_32_10 then
				if var_32_8 and var_32_3.thingType:getDisplayCreatureMale() > 0 then
					iter_32_1.item:setMountTooltip(var_32_3.thingType:getDisplayCreatureMale(), var_32_3.marketData.name)
				elseif var_32_9 then
					if var_32_3.thingType:getDisplayCreatureMale() > 0 then
						iter_32_1.item:setOutfitTooltip(var_32_3.thingType:getDisplayCreatureMale(), var_32_3.thingType:getDisplayCreatureFemale(), var_32_3.marketData.name)
					else
						iter_32_1.item:setItemTooltip(var_32_11, var_32_3.marketData.name)
					end
				elseif var_32_10 and var_32_3.thingType:getDisplayCreatureMale() > 0 and var_32_3.thingType:getDisplayCreatureFemale() > 0 then
					iter_32_1.item:setAuraTooltip(var_32_3.thingType:getDisplayCreatureMale(), var_32_3.thingType:getDisplayCreatureFemale(), var_32_3.marketData.name)
				else
					iter_32_1.item:setItemTooltip(var_32_11, var_32_3.marketData.name)
				end
			else
				iter_32_1.item:setItemTooltip(var_32_11, var_32_3.marketData.name)
			end

			iter_32_1.item:setTier(var_32_6)

			if not iter_32_1.name:isTextWraped() then
				iter_32_1.name:setMarginTop(1)
			end

			iter_32_1.grayHover:setOpacity(var_32_7 > 0 and "0.0" or "0.5")
		end
	end
end

function onSelectChildCategory(arg_33_0, arg_33_1, arg_33_2)
	if var_0_5 then
		var_0_5:setBackgroundColor(var_0_5.color)
		var_0_5:setColor("#c0c0c0")

		if var_0_5:getActionId() == MarketCategory.Custom and var_0_17 == "defaultCatMenu" then
			var_0_5:setColor("$var-text-cip-store-sale")
		end
	end

	local var_33_0 = marketWindow:recursiveGetChildById("itemList")

	if not var_33_0 then
		return true
	end

	var_0_5 = arg_33_1

	arg_33_1:setBackgroundColor("#585858")
	arg_33_1:setColor("#f4f4f4")

	var_0_13.SCROLL_MARKET_ITEMS.listFit = math.floor(var_33_0:getHeight() / 36) + 1
	var_0_13.SCROLL_MARKET_ITEMS.listMin = 0
	var_0_13.SCROLL_MARKET_ITEMS.listPool = {}
	var_0_13.SCROLL_MARKET_ITEMS.listData = {}
	var_0_13.SCROLL_SELL_OFFERS.lastSelected = 0
	var_0_13.SCROLL_BUY_OFFERS.lastSelected = 0

	marketWindow.contentPanel.itemList:destroyChildren()

	local var_33_1 = not var_0_5 or not table.contains(var_0_15, var_0_5:getActionId())

	var_0_6 = {}

	onClearSearch(var_33_1)
	onClearMainMarket(true)
	marketWindow.contentPanel.mainMarket.getPotionsButton:setVisible(false)

	if table.contains(var_0_15, arg_33_1:getActionId()) then
		marketWindow.contentPanel.oneButton:setEnabled(true)
		marketWindow.contentPanel.twoButton:setEnabled(true)
	else
		onClearHandFilter()
	end

	if not arg_33_2 then
		var_0_14.classFilter = -1
		var_0_14.tierFilter = 0

		if table.contains(var_0_16, arg_33_1:getActionId()) then
			marketWindow.contentPanel.classFilter:clearOptions()
			marketWindow.contentPanel.classFilter:addOption("All", nil, true)
			marketWindow.contentPanel.classFilter:addOption("None", nil, true)

			for iter_33_0 = 1, 4 do
				marketWindow.contentPanel.classFilter:addOption("Class " .. iter_33_0, nil, true)
			end

			marketWindow.contentPanel.tierFilter:clearOptions()

			for iter_33_1 = 0, 10 do
				marketWindow.contentPanel.tierFilter:addOption("Tier " .. iter_33_1, nil, true)
			end
		else
			marketWindow.contentPanel.classFilter:clearOptions()
			marketWindow.contentPanel.tierFilter:clearOptions()
		end
	end

	marketWindow.contentPanel.selectedItem:setItemId(0)

	function var_33_0.onChildFocusChange(arg_34_0, arg_34_1, arg_34_2)
		onSelectChildItem(arg_34_0, arg_34_1, arg_34_2)
	end

	local var_33_2 = var_0_14.tierFilter or 0
	local var_33_3 = var_0_0[arg_33_1:getActionId()]

	if var_33_3 == nil then
		var_33_3 = {}
	end

	for iter_33_2, iter_33_3 in pairs(var_33_3) do
		if not checkSortMarketOptions(iter_33_3) or var_0_8 and getDepotItemCount(iter_33_3.thingType:getId(), var_33_2) == 0 then
			-- block empty
		else
			table.insert(var_0_13.SCROLL_MARKET_ITEMS.listData, iter_33_3)
		end
	end

	for iter_33_4, iter_33_5 in pairs(var_0_13.SCROLL_MARKET_ITEMS.listData) do
		if #var_0_13.SCROLL_MARKET_ITEMS.listPool >= var_0_13.SCROLL_MARKET_ITEMS.listFit then
			break
		end

		local var_33_4 = getDepotItemCount(iter_33_5.thingType:getId(), var_33_2)

		if not checkSortMarketOptions(iter_33_5) or var_33_4 == 0 and var_0_8 then
			-- block empty
		else
			local var_33_5 = g_ui.createWidget("MarketItemList", var_33_0)

			var_33_5:setIgnoreEqualFocus(true)
			var_33_5.item:setItemId(iter_33_5.thingType:getId())
			var_33_5.name:setText(iter_33_5.marketData.name)

			if var_33_5.name:isOfflimit() then
				var_33_5.name:setText(short_text(iter_33_5.marketData.name, 15))
				var_33_5.name:setTooltip(iter_33_5.marketData.name)
			end

			var_33_5:setBackgroundColor("#404040")
			var_33_5.item:getItem():setCount(var_33_4)
			var_33_5.item:setActionId(iter_33_4)

			local var_33_6 = iter_33_5.thingType:getCustomMarket() == CustomMarketCategory.Mounts
			local var_33_7 = iter_33_5.thingType:getCustomMarket() == CustomMarketCategory.Outfits
			local var_33_8 = iter_33_5.thingType:getCustomMarket() == CustomMarketCategory.Auras
			local var_33_9 = iter_33_5.thingType:getDisplayItem() > 0 and iter_33_5.thingType:getDisplayItem() or iter_33_5.marketData.showAs

			if var_33_6 or var_33_7 or var_33_8 then
				if var_33_6 and iter_33_5.thingType:getDisplayCreatureMale() > 0 then
					var_33_5.item:setMountTooltip(iter_33_5.thingType:getDisplayCreatureMale(), iter_33_5.marketData.name)
				elseif var_33_7 then
					if iter_33_5.thingType:getDisplayCreatureMale() > 0 then
						var_33_5.item:setOutfitTooltip(iter_33_5.thingType:getDisplayCreatureMale(), iter_33_5.thingType:getDisplayCreatureFemale(), iter_33_5.marketData.name)
					else
						var_33_5.item:setItemTooltip(var_33_9, iter_33_5.marketData.name)
					end
				elseif var_33_8 and iter_33_5.thingType:getDisplayCreatureMale() > 0 and iter_33_5.thingType:getDisplayCreatureFemale() > 0 then
					var_33_5.item:setAuraTooltip(iter_33_5.thingType:getDisplayCreatureMale(), iter_33_5.thingType:getDisplayCreatureFemale(), iter_33_5.marketData.name)
				else
					var_33_5.item:setItemTooltip(var_33_9, iter_33_5.marketData.name)
				end
			else
				var_33_5.item:setItemTooltip(var_33_9, iter_33_5.marketData.name)
			end

			if var_33_2 ~= 0 then
				var_33_5.item:getItem():setTier(var_33_2)
			end

			if not var_33_5.name:isTextWraped() then
				var_33_5.name:setMarginTop(1)
			end

			if var_33_4 > 0 then
				var_33_5.grayHover:setOpacity("0.0")
			end

			table.insert(var_0_13.SCROLL_MARKET_ITEMS.listPool, var_33_5)
		end
	end

	var_0_13.SCROLL_MARKET_ITEMS.listMax = #var_0_13.SCROLL_MARKET_ITEMS.listData

	local var_33_10 = marketWindow:recursiveGetChildById("itemListScroll")

	var_33_10:setValue(0)
	var_33_10:setMinimum(var_0_13.SCROLL_MARKET_ITEMS.listMin)
	var_33_10:setMaximum(#var_0_13.SCROLL_MARKET_ITEMS.listPool < 8 and 0 or math.max(0, var_0_13.SCROLL_MARKET_ITEMS.listMax - #var_0_13.SCROLL_MARKET_ITEMS.listPool) + 2)

	function var_33_10.onValueChange(arg_35_0, arg_35_1, arg_35_2)
		onItemListValueChange(arg_35_0, arg_35_1, arg_35_2)
	end

	var_33_0:setVirtualOffset({
		y = 0,
		x = 0
	})

	if arg_33_1:getActionId() == MarketCategory.Potions and var_0_17 == "defaultCatMenu" then
		marketWindow.contentPanel.mainMarket.getPotionsButton:setVisible(true)
	end
end

function onUpdateChildItem(arg_36_0, arg_36_1)
	for iter_36_0, iter_36_1 in pairs(marketWindow.contentPanel.itemList:getChildren()) do
		if iter_36_1.item:getItem():getId() == arg_36_0 and iter_36_1.item:getItem():getTier() == arg_36_1 then
			local var_36_0 = arg_36_0 == 22118 and g_game.getTransferableTibiaCoins() or getDepotItemCount(arg_36_0, arg_36_1)

			if var_0_5 then
				local var_36_1 = var_0_0[var_0_5:getActionId()][iter_36_1.item:getActionId()]

				iter_36_1.item:setTooltip(tr("%s%s%s%s", comma_value(var_36_0), "x", var_36_0 > 65000 and "+ " or " ", var_36_1.marketData.name))
			end

			iter_36_1.item:getItem():setCount(var_36_0 == 0 and 0 or var_36_0)
			iter_36_1.grayHover:setOpacity(var_36_0 == 0 and "0.5" or "0.0")

			break
		end
	end

	local var_36_2 = var_0_9.sellOffersList:getChildren()[1]

	if var_36_2 then
		var_0_9.sellOffersList:onChildFocusChange(var_36_2, nil, KeyboardFocusReason)
	end

	local var_36_3 = var_0_9.buyOffersList:getChildren()[1]

	if var_36_3 then
		var_0_9.buyOffersList:onChildFocusChange(var_36_3, nil, KeyboardFocusReason)
	end
end

function onSelectChildItem(arg_37_0, arg_37_1, arg_37_2)
	if not arg_37_1 then
		return
	end

	if arg_37_2 then
		arg_37_2:setBackgroundColor("#404040")
	end

	if var_0_6.lastWidget then
		var_0_6.lastWidget:setBackgroundColor("#404040")
	end

	arg_37_1:setBackgroundColor("#585858")

	local var_37_0 = arg_37_1.item:getItemId()
	local var_37_1 = arg_37_1.item:getItem():getTier()

	if var_0_6.itemId == var_37_0 and var_0_6.tier == var_37_1 then
		return true
	end

	marketWindow.contentPanel.selectedItem:setItemId(var_37_0)
	marketWindow.contentPanel.selectedItem:setTier(var_37_1)

	var_0_6 = {
		itemId = var_37_0,
		tier = var_37_1,
		lastWidget = arg_37_0
	}

	if var_37_0 == 22118 then
		marketWindow.contentPanel.selectedItem:getItem():setCount(g_game.getTransferableTibiaCoins())
	else
		marketWindow.contentPanel.selectedItem:getItem():setCount(getDepotItemCount(var_37_0, var_37_1))
	end

	onClearMainMarket(false)
	g_game.sendMarketAction(3, var_37_0, arg_37_1.item:getItem():getTier())
end

function onClearMainMarket(arg_38_0)
	var_0_3 = {}
	var_0_4 = {}
	MarketOwnOffers.mySellOffers = {}
	MarketOwnOffers.myBuyOffers = {}
	var_0_10 = 0
	var_0_11 = 0

	var_0_9.sellAcceptButton:setEnabled(false)
	var_0_9.buyAcceptButton:setEnabled(false)
	var_0_9.sellOffersList:destroyChildren()
	var_0_9.buyOffersList:destroyChildren()
	var_0_9.amountSellScrollBar:setRange(0, 0)
	var_0_9.amountBuyScrollBar:setRange(0, 0)
	var_0_9.piecePriceCreate:clearText()
	marketWindow.contentPanel.detailsMarket.detailsList:destroyChildren()
	marketWindow.contentPanel.detailsMarket.statisticsList:destroyChildren()

	if arg_38_0 then
		updateSellCount(nil, 0)
		updateBuyCount(nil, 0)
		marketWindow.contentPanel.selectedItem:setItemId(0)
		marketWindow.contentPanel.itemList:destroyChildren()
	end

	var_0_13.SCROLL_BUY_OFFERS.listMin = 0
	var_0_13.SCROLL_BUY_OFFERS.listMax = 0
	var_0_13.SCROLL_BUY_OFFERS.listFit = 0
	var_0_13.SCROLL_BUY_OFFERS.listMin = 0
	var_0_13.SCROLL_BUY_OFFERS.listPool = {}
	var_0_13.SCROLL_BUY_OFFERS.listData = {}
	var_0_13.SCROLL_BUY_OFFERS.lastSelected = 0
	var_0_13.SCROLL_SELL_OFFERS.listMin = 0
	var_0_13.SCROLL_SELL_OFFERS.listMax = 0
	var_0_13.SCROLL_SELL_OFFERS.listFit = 0
	var_0_13.SCROLL_SELL_OFFERS.listMin = 0
	var_0_13.SCROLL_SELL_OFFERS.listPool = {}
	var_0_13.SCROLL_SELL_OFFERS.listData = {}
	var_0_13.SCROLL_SELL_OFFERS.lastSelected = 0

	local var_38_0 = marketWindow:recursiveGetChildById("buyOffersListScroll")

	var_38_0.onValueChange = nil

	var_38_0:setValue(0)
	var_38_0:setMinimum(0)
	var_38_0:setMaximum(0)

	local var_38_1 = marketWindow:recursiveGetChildById("sellOffersListScroll")

	var_38_1.onValueChange = nil

	var_38_1:setValue(0)
	var_38_1:setMinimum(0)
	var_38_1:setMaximum(0)
	var_0_9.totalValue:setText(0)
	var_0_9.totalSellValue:setText(0)
	var_0_9.grossAmount:setText(0)

	var_0_9.grossAmount.value = 0
end

function toggleShowLockerOnly(arg_39_0, arg_39_1)
	var_0_8 = arg_39_1

	if not var_0_5 then
		if #marketWindow.contentPanel.searchText:getText() > 0 then
			onSearchItem(marketWindow.contentPanel.searchText)
		end

		return true
	end

	onSelectChildCategory(nil, var_0_5, true)
end

function onSelectSellOffer(arg_40_0, arg_40_1, arg_40_2)
	if not arg_40_1 then
		return
	end

	local var_40_0 = getTotalMoney()

	if arg_40_2 then
		local var_40_1 = var_0_4[var_0_13.SCROLL_SELL_OFFERS.lastSelected]
		local var_40_2 = var_40_0 >= (var_40_1 and var_40_1.price or 0) and "#c0c0c0" or "#808080"

		arg_40_2:setBackgroundColor(arg_40_2:getId())
		arg_40_2.piecePrice:setColor(var_40_2)
		arg_40_2.totalPrice:setColor(var_40_2)
		arg_40_2.name:setColor(var_40_2)
		arg_40_2.amount:setColor(var_40_2)
		arg_40_2.endAt:setColor(var_40_2)
	end

	arg_40_1:setBackgroundColor("#585858")
	arg_40_1.piecePrice:setColor("#f4f4f4")
	arg_40_1.totalPrice:setColor("#f4f4f4")
	arg_40_1.name:setColor("#f4f4f4")
	arg_40_1.amount:setColor("#f4f4f4")
	arg_40_1.endAt:setColor("#f4f4f4")

	var_0_13.SCROLL_SELL_OFFERS.lastSelected = arg_40_1:getActionId()

	local var_40_3 = var_0_4[var_0_13.SCROLL_SELL_OFFERS.lastSelected]

	if var_40_0 < var_40_3.price then
		var_0_9.sellAcceptButton:setEnabled(false)
		updateSellCount(nil, 0)
		var_0_9.amountSellScrollBar:setRange(0, 0)

		return
	end

	local var_40_4 = math.min(var_40_3.amount, math.floor(var_40_0 / var_40_3.price))

	var_0_9.amountSellScrollBar:setValue(1)
	var_0_9.amountSellScrollBar:setRange(1, var_40_4)
	var_0_9.amountSellScrollBar:setIncrementStep(1)
	var_0_9.totalValue:setText(comma_value(var_40_3.price))
	var_0_9.sellAcceptButton:setEnabled(true)

	local var_40_5 = 1

	if not table.empty(var_0_6) and var_0_6.itemId == 22118 then
		local var_40_6 = math.floor(var_40_0 / (var_40_3.price * 25))

		if var_40_6 > 0 then
			var_0_9.amountSellScrollBar:setRange(25, math.min(var_40_3.amount, var_40_6 * 25))
			var_0_9.amountSellScrollBar:setValue(25)
			var_0_9.sellAcceptButton:setEnabled(true)
			var_0_9.amountSellScrollBar:setStep(25)
			var_0_9.amountSellScrollBar:setIncrementStep(25)

			var_40_5 = 25
		else
			var_0_9.amountSellScrollBar:setRange(0, 0)
			var_0_9.amountSellScrollBar:setValue(0)
			var_0_9.sellAcceptButton:setEnabled(false)

			var_40_5 = 0
		end
	end

	updateSellCount(nil, var_40_5)

	local var_40_7 = marketWindow:recursiveGetChildById("sellOffersListScroll")

	if var_0_13.SCROLL_SELL_OFFERS.listFit > 11 then
		onSellListValueChange(var_40_7, var_40_7:getValue(), 0)
	end
end

function onSelectBuyOffer(arg_41_0, arg_41_1, arg_41_2)
	if not arg_41_1 or table.empty(var_0_6) then
		return
	end

	local var_41_0 = getDepotItemCount(var_0_10, var_0_11)

	if arg_41_2 then
		local var_41_1 = var_41_0 > 0 and "#c0c0c0" or "#808080"

		arg_41_2:setBackgroundColor(arg_41_2:getId())
		arg_41_2.piecePrice:setColor(var_41_1)
		arg_41_2.totalPrice:setColor(var_41_1)
		arg_41_2.name:setColor(var_41_1)
		arg_41_2.amount:setColor(var_41_1)
		arg_41_2.endAt:setColor(var_41_1)
	end

	arg_41_1:setBackgroundColor("#585858")
	arg_41_1.piecePrice:setColor("#f4f4f4")
	arg_41_1.totalPrice:setColor("#f4f4f4")
	arg_41_1.name:setColor("#f4f4f4")
	arg_41_1.amount:setColor("#f4f4f4")
	arg_41_1.endAt:setColor("#f4f4f4")

	var_0_13.SCROLL_BUY_OFFERS.lastSelected = arg_41_1:getActionId()

	if var_41_0 == 0 then
		var_0_9.buyAcceptButton:setEnabled(false)
		var_0_9.amountBuyScrollBar:setRange(0, 0)
		updateBuyCount(nil, 0)

		return
	end

	local var_41_2 = var_0_3[var_0_13.SCROLL_BUY_OFFERS.lastSelected]

	var_0_9.amountBuyScrollBar:setValue(var_0_6.itemId == 22118 and 25 or 1)
	var_0_9.amountBuyScrollBar:setRange(1, math.min(var_41_0, var_41_2.amount))
	var_0_9.amountBuyScrollBar:setIncrementStep(1)
	var_0_9.totalSellValue:setText(comma_value(var_41_2.price))
	var_0_9.buyAcceptButton:setEnabled(true)

	local var_41_3 = getCoinStepValue(var_0_6.itemId)

	var_0_9.amountBuyScrollBar:setStep(var_41_3)

	if var_0_6.itemId == 22118 then
		local var_41_4 = 0
		local var_41_5 = g_game.getTransferableTibiaCoins()
		local var_41_6 = math.floor(var_41_5 / 25)

		if var_41_6 > 0 then
			var_0_9.amountBuyScrollBar:setRange(25, math.min(var_41_2.amount, var_41_6 * 25))
			var_0_9.amountBuyScrollBar:setValue(25)
			var_0_9.buyAcceptButton:setEnabled(true)
			var_0_9.amountBuyScrollBar:setStep(25)
			var_0_9.amountBuyScrollBar:setIncrementStep(25)

			var_41_4 = 25
		else
			var_0_9.amountBuyScrollBar:setRange(0, 0)
			var_0_9.amountBuyScrollBar:setValue(0)
			var_0_9.buyAcceptButton:setEnabled(false)
		end

		updateBuyCount(nil, var_41_4)
	end

	local var_41_7 = marketWindow:recursiveGetChildById("buyOffersListScroll")

	if var_0_13.SCROLL_BUY_OFFERS.listFit > 11 then
		onBuyListValueChange(var_41_7, var_41_7:getValue(), 0)
	end
end

function updateSellCount(arg_42_0, arg_42_1)
	if table.empty(var_0_6) then
		return
	end

	if arg_42_0 and arg_42_0:getIncrementValue() > 1 then
		arg_42_1 = math.cround(arg_42_1, arg_42_0:getIncrementValue())
	end

	if var_0_13.SCROLL_SELL_OFFERS.lastSelected == 0 then
		var_0_9.amountSell:setText(arg_42_1)
		var_0_9.totalValue:setText(arg_42_1)

		return
	end

	local var_42_0 = getCoinStepValue(var_0_6.itemId)

	var_0_9.amountSellScrollBar:setStep(var_42_0)

	local var_42_1 = var_0_4[var_0_13.SCROLL_SELL_OFFERS.lastSelected]

	if var_42_1 then
		var_0_9.amountSell:setText(arg_42_1)
		var_0_9.totalValue:setText(comma_value(var_42_1.price * arg_42_1))
	end
end

function updateBuyCount(arg_43_0, arg_43_1)
	if arg_43_0 and arg_43_0:getIncrementValue() > 1 then
		arg_43_1 = math.cround(arg_43_1, arg_43_0:getIncrementValue())
	end

	if var_0_13.SCROLL_BUY_OFFERS.lastSelected == 0 then
		var_0_9.amountBuy:setText(arg_43_1)
		var_0_9.totalSellValue:setText(convertGold(arg_43_1))

		return
	end

	local var_43_0 = var_0_3[var_0_13.SCROLL_BUY_OFFERS.lastSelected]

	if var_43_0 then
		var_0_9.amountBuy:setText(arg_43_1)
		var_0_9.totalSellValue:setText(convertGold(var_43_0.price * arg_43_1))
	end
end

function onAcceptSellOffer()
	if var_0_13.SCROLL_SELL_OFFERS.lastSelected == 0 then
		return
	end

	local var_44_0 = var_0_4[var_0_13.SCROLL_SELL_OFFERS.lastSelected]

	if not var_44_0 then
		return
	end

	local var_44_1 = tonumber(var_0_9.amountSell:getText())

	g_game.sendMarketAcceptOffer(var_44_0.timestamp, var_44_0.counter, var_44_1)
end

function onAcceptBuyOffer()
	if var_0_13.SCROLL_BUY_OFFERS.lastSelected == 0 then
		return
	end

	local var_45_0 = var_0_3[var_0_13.SCROLL_BUY_OFFERS.lastSelected]

	if not var_45_0 then
		return
	end

	local var_45_1 = tonumber(var_0_9.amountBuy:getText())

	g_game.sendMarketAcceptOffer(var_45_0.timestamp, var_45_0.counter, var_45_1)
end

function updateCreateCount(arg_46_0, arg_46_1)
	if arg_46_0 and arg_46_0:getIncrementValue() > 1 then
		arg_46_1 = math.cround(arg_46_1, arg_46_0:getIncrementValue())
	end

	var_0_9.createOfferAmount:setText("Amount: " .. arg_46_1)
	onPiecePriceEdit(var_0_9.piecePriceCreate)
end

function onPiecePriceEdit(arg_47_0)
	if table.empty(var_0_6) then
		return
	end

	if #arg_47_0:getText() == 0 then
		var_0_9.grossAmount.value = 0

		var_0_9.profitAmount:setText(0)
		var_0_9.feeAmount:setText(0)
		var_0_9.createButton:setEnabled(false)
		var_0_9.amountCreateScrollBar:setIncrementStep(25)
		var_0_9.amountCreateScrollBar:setRange(0, 0)

		return
	end

	local var_47_0 = arg_47_0:getText():gsub("[^%d]", "")

	arg_47_0:setText(var_47_0)

	if #var_47_0 > 12 then
		var_47_0 = var_47_0:sub(1, -2)

		arg_47_0:setText(var_47_0)
	end

	local var_47_1 = var_0_6.itemId == 22118
	local var_47_2 = tonumber(var_47_0)

	if not var_47_2 then
		return true
	end

	if var_47_2 >= 999999999999 then
		local var_47_3 = "999999999999"

		arg_47_0:setText(var_47_3)
	end

	local var_47_4 = var_0_9.amountCreateScrollBar:getValue()

	if var_0_9.amountCreateScrollBar:getIncrementValue() > 1 then
		var_47_4 = math.cround(var_47_4, var_0_9.amountCreateScrollBar:getIncrementValue())
	end

	local var_47_5 = math.ceil(var_47_2 / 50 * var_47_4)

	if var_47_5 < 20 then
		var_47_5 = 20
	elseif var_47_5 > 1000000 then
		var_47_5 = 1000000
	end

	local var_47_6 = g_things.getThingType(var_0_6.itemId):isStackable() and 64000 or 2000
	local var_47_7 = 999999999999

	if not var_47_1 and var_47_7 <= var_47_2 * var_47_4 then
		local var_47_8 = math.floor(var_47_7 / var_47_2)

		var_47_4 = var_47_8
		var_47_6 = var_47_8

		var_0_9.amountCreateScrollBar:setValue(var_47_4)
	end

	local var_47_9 = getCoinStepValue(var_0_6.itemId)

	var_0_9.amountCreateScrollBar:setIncrementStep(1)

	if var_47_1 then
		var_47_9 = 25

		var_0_9.amountCreateScrollBar:setIncrementStep(25)
	end

	var_0_9.amountCreateScrollBar:setStep(var_47_9)

	if var_0_12 == 0 then
		local var_47_10 = var_47_2 * var_47_4

		var_0_9.grossAmount:setText(convertGold(var_47_10, true))

		var_0_9.grossAmount.value = var_47_2

		var_0_9.profitAmount:setText(convertGold(var_47_10 + var_47_5, true))
		var_0_9.createButton:setEnabled(true)
		var_0_9.feeAmount:setText(convertGold(var_47_5))

		local var_47_11 = getTotalMoney()
		local var_47_12 = 0

		if var_47_1 then
			var_47_12 = math.floor(var_47_11 / (var_47_2 * 25))

			if var_0_9.amountCreateScrollBar:getValue() <= 1 then
				var_0_9.amountCreateScrollBar:setValue(25)
				var_0_9.amountCreateScrollBar:setStep(25)
				var_0_9.amountCreateScrollBar:setIncrementStep(25)
			end

			if var_47_12 > 0 then
				var_0_9.amountCreateScrollBar:setRange(25, var_47_12 * 25)
			else
				var_0_9.amountCreateScrollBar:setRange(0, 0)
			end
		else
			if var_47_2 <= getTotalMoney() then
				var_47_12 = math.min(var_47_6, getTotalMoney() / var_47_2)
			end

			if var_47_12 > 0 then
				var_0_9.amountCreateScrollBar:setRange(1, var_47_12)
			else
				var_0_9.amountCreateScrollBar:setRange(0, 0)
			end
		end
	else
		local var_47_13 = var_47_1 and g_game.getTransferableTibiaCoins() or getDepotItemCount(var_0_6.itemId, var_0_6.tier)

		if var_47_13 > 0 then
			if var_47_1 and var_47_13 < 25 then
				var_0_9.amountCreateScrollBar:setValue(0)
				var_0_9.amountCreateScrollBar:setStep(25)
				var_0_9.amountCreateScrollBar:setIncrementStep(25)
			else
				var_0_9.amountCreateScrollBar:setRange(var_47_1 and 25 or 1, math.min(var_47_6, var_47_13))
				var_0_9.createButton:setEnabled(true)
			end
		else
			var_0_9.amountCreateScrollBar:setRange(0, 0)
		end

		local var_47_14 = var_47_2 * var_47_4

		var_0_9.grossAmount:setText(convertGold(var_47_14, true))

		var_0_9.grossAmount.value = var_47_2

		var_0_9.profitAmount:setText(convertGold(var_47_14 - var_47_5, true))
		var_0_9.feeAmount:setText(convertGold(var_47_5))
	end
end

function changeOfferType(arg_48_0, arg_48_1)
	if arg_48_0:isChecked() then
		return
	end

	if arg_48_1 then
		arg_48_0:setChecked(true)
		var_0_9.createOfferBuy:setChecked(false)

		var_0_12 = 1

		var_0_9.grossProfit:setText("Gross Profit:")
		var_0_9.profitLabel:setText("Total Profit:")
	else
		arg_48_0:setChecked(true)
		var_0_9.createOfferSell:setChecked(false)

		var_0_12 = 0

		var_0_9.grossProfit:setText("Price:")
		var_0_9.profitLabel:setText("Total Price:")
	end

	var_0_9.piecePriceCreate:clearText()
end

function createMarketOffer()
	if table.empty(var_0_6) then
		return
	end

	local var_49_0 = var_0_9.createOfferAmount:getText():gsub("%D", "")
	local var_49_1 = tonumber(var_0_9.grossAmount.value)

	if var_0_12 == 0 and var_49_1 > getTotalMoney() then
		return
	end

	var_0_9.amountCreateScrollBar:setRange(0, 0)
	var_0_9.createButton:setEnabled(false)
	var_0_9.amountCreateScrollBar:setValue(0)
	var_0_9.amountCreateScrollBar:setIncrementStep(1)
	var_0_9.grossAmount:setText("0")

	var_0_9.grossAmount.value = 0

	var_0_9.profitAmount:setText("0")
	var_0_9.feeAmount:setText("0")
	var_0_9.piecePriceCreate:clearText()

	var_0_10 = 0
	var_0_11 = 0

	g_game.sendMarketCreateOffer(var_0_12, var_0_6.itemId, var_0_6.tier, var_49_0, var_49_1, var_0_9.anonymous:isChecked())
end

function onSearchItem(arg_50_0)
	var_0_6 = {}

	if #arg_50_0:getText() == 0 then
		onClearSearch()

		return
	end

	local var_50_0 = var_0_17 == "defaultCatMenu" and MarketCategory.First or CustomMarketCategory.First
	local var_50_1 = var_0_17 == "defaultCatMenu" and MarketCategory.Last or CustomMarketCategory.Last

	if var_0_5 then
		local var_50_2 = 0

		for iter_50_0, iter_50_1 in ipairs(var_0_1) do
			local var_50_3 = var_50_2 % 2 == 0 and "#414141" or "#484848"

			if iter_50_1[2] == var_0_5:getText() then
				var_0_5:setBackgroundColor(var_50_3)
				var_0_5:setColor("#c0c0c0")
			end

			var_50_2 = var_50_2 + 1
		end

		var_0_5 = nil
	end

	local var_50_4 = marketWindow:recursiveGetChildById("itemList")

	if not var_50_4 then
		return true
	end

	var_50_4:setVirtualOffset({
		y = 0,
		x = 0
	})

	var_0_13.SCROLL_MARKET_ITEMS.listFit = math.floor(var_50_4:getHeight() / 36) + 1
	var_0_13.SCROLL_MARKET_ITEMS.listMin = 0
	var_0_13.SCROLL_MARKET_ITEMS.listPool = {}
	var_0_13.SCROLL_MARKET_ITEMS.listData = {}

	marketWindow.contentPanel.itemList:destroyChildren()
	onClearMainMarket(true)
	marketWindow.contentPanel.mainMarket.getPotionsButton:setVisible(false)
	marketWindow.contentPanel.selectedItem:setItemId(0)

	function var_50_4.onChildFocusChange(arg_51_0, arg_51_1, arg_51_2)
		onSelectChildItem(arg_51_0, arg_51_1, arg_51_2)
	end

	if var_0_14.classFilter == -1 then
		marketWindow.contentPanel.classFilter:clearOptions()
		marketWindow.contentPanel.classFilter:addOption("All", nil, true)
		marketWindow.contentPanel.classFilter:addOption("None", nil, true)

		for iter_50_2 = 1, 4 do
			marketWindow.contentPanel.classFilter:addOption("Class " .. iter_50_2, nil, true)
		end
	end

	if var_0_14.tierFilter == 0 then
		marketWindow.contentPanel.tierFilter:clearOptions()

		for iter_50_3 = 0, 10 do
			marketWindow.contentPanel.tierFilter:addOption("Tier " .. iter_50_3, nil, true)
		end
	end

	local var_50_5 = var_0_14.tierFilter or 0
	local var_50_6 = var_0_0[MarketCategory.Custom]

	if var_50_6 and var_0_17 == "defaultCatMenu" then
		for iter_50_4, iter_50_5 in pairs(var_50_6) do
			if not checkSortMarketOptions(iter_50_5) or var_0_8 and getDepotItemCount(iter_50_5.thingType:getId(), var_50_5) == 0 then
				-- block empty
			elseif matchText(arg_50_0:getText(), iter_50_5.marketData.name) then
				table.insert(var_0_13.SCROLL_MARKET_ITEMS.listData, iter_50_5)
			end
		end
	end

	for iter_50_6 = var_50_0, var_50_1 do
		local var_50_7 = var_0_0[iter_50_6]

		if var_50_7 then
			for iter_50_7, iter_50_8 in pairs(var_50_7) do
				if not checkSortMarketOptions(iter_50_8) or var_0_8 and getDepotItemCount(iter_50_8.thingType:getId(), var_50_5) == 0 then
					-- block empty
				elseif matchText(arg_50_0:getText(), iter_50_8.marketData.name) then
					table.insert(var_0_13.SCROLL_MARKET_ITEMS.listData, iter_50_8)
				end
			end
		end
	end

	for iter_50_9, iter_50_10 in pairs(var_0_13.SCROLL_MARKET_ITEMS.listData) do
		if #var_0_13.SCROLL_MARKET_ITEMS.listPool >= var_0_13.SCROLL_MARKET_ITEMS.listFit then
			break
		end

		local var_50_8 = getDepotItemCount(iter_50_10.thingType:getId(), var_50_5)

		if not checkSortMarketOptions(iter_50_10) or var_50_8 == 0 and var_0_8 then
			-- block empty
		else
			local var_50_9 = g_ui.createWidget("MarketItemList", var_50_4)

			var_50_9:setIgnoreEqualFocus(true)
			var_50_9.item:setItemId(iter_50_10.thingType:getId())
			var_50_9.name:setText(iter_50_10.marketData.name)

			if var_50_9.name:isOfflimit() then
				var_50_9.name:setText(short_text(iter_50_10.marketData.name, 15))
				var_50_9.name:setTooltip(iter_50_10.marketData.name)
			end

			var_50_9:setBackgroundColor("#404040")
			var_50_9.item:getItem():setCount(var_50_8)
			var_50_9.item:setActionId(iter_50_9)

			local var_50_10 = iter_50_10.thingType:getCustomMarket() == CustomMarketCategory.Mounts
			local var_50_11 = iter_50_10.thingType:getCustomMarket() == CustomMarketCategory.Outfits
			local var_50_12 = iter_50_10.thingType:getCustomMarket() == CustomMarketCategory.Auras
			local var_50_13 = iter_50_10.thingType:getDisplayItem() > 0 and iter_50_10.thingType:getDisplayItem() or iter_50_10.marketData.showAs

			if var_50_10 or var_50_11 or var_50_12 then
				if var_50_10 and iter_50_10.thingType:getDisplayCreatureMale() > 0 then
					var_50_9.item:setMountTooltip(iter_50_10.thingType:getDisplayCreatureMale(), iter_50_10.marketData.name)
				elseif var_50_11 then
					if iter_50_10.thingType:getDisplayCreatureMale() > 0 then
						var_50_9.item:setOutfitTooltip(iter_50_10.thingType:getDisplayCreatureMale(), iter_50_10.thingType:getDisplayCreatureFemale(), iter_50_10.marketData.name)
					else
						var_50_9.item:setItemTooltip(var_50_13, iter_50_10.marketData.name)
					end
				elseif var_50_12 and iter_50_10.thingType:getDisplayCreatureMale() > 0 and iter_50_10.thingType:getDisplayCreatureFemale() > 0 then
					var_50_9.item:setAuraTooltip(iter_50_10.thingType:getDisplayCreatureMale(), iter_50_10.thingType:getDisplayCreatureFemale(), iter_50_10.marketData.name)
				else
					var_50_9.item:setItemTooltip(var_50_13, iter_50_10.marketData.name)
				end
			else
				var_50_9.item:setItemTooltip(var_50_13, iter_50_10.marketData.name)
			end

			if var_50_5 ~= 0 then
				var_50_9.item:getItem():setTier(var_50_5)
			end

			if not var_50_9.name:isTextWraped() then
				var_50_9.name:setMarginTop(1)
			end

			if var_50_8 > 0 then
				var_50_9.grayHover:setOpacity("0.0")
			end

			table.insert(var_0_13.SCROLL_MARKET_ITEMS.listPool, var_50_9)
		end
	end

	var_0_13.SCROLL_MARKET_ITEMS.listMax = #var_0_13.SCROLL_MARKET_ITEMS.listData

	local var_50_14 = marketWindow:recursiveGetChildById("itemListScroll")

	var_50_14:setValue(0)
	var_50_14:setMinimum(var_0_13.SCROLL_MARKET_ITEMS.listMin)
	var_50_14:setMaximum(#var_0_13.SCROLL_MARKET_ITEMS.listPool < 8 and 0 or math.max(0, var_0_13.SCROLL_MARKET_ITEMS.listMax - #var_0_13.SCROLL_MARKET_ITEMS.listPool) + 2)

	function var_50_14.onValueChange(arg_52_0, arg_52_1, arg_52_2)
		onItemListValueChange(arg_52_0, arg_52_1, arg_52_2)
	end

	var_50_4:setVirtualOffset({
		y = 0,
		x = 0
	})
end

function onShowRedirect(arg_53_0, arg_53_1)
	var_0_6 = {}

	local var_53_0 = arg_53_1 == "defaultCatMenu" and MarketCategory.First or CustomMarketCategory.First
	local var_53_1 = arg_53_1 == "defaultCatMenu" and MarketCategory.Last or CustomMarketCategory.Last

	if var_0_5 then
		local var_53_2 = 0

		for iter_53_0, iter_53_1 in ipairs(var_0_1) do
			local var_53_3 = var_53_2 % 2 == 0 and "#414141" or "#484848"

			if iter_53_1[2] == var_0_5:getText() then
				var_0_5:setBackgroundColor(var_53_3)
				var_0_5:setColor("#c0c0c0")
			end

			var_53_2 = var_53_2 + 1
		end

		var_0_5 = nil
	end

	local var_53_4 = marketWindow:recursiveGetChildById("itemList")

	if not var_53_4 then
		print("Item list not found")

		return true
	end

	var_53_4:setVirtualOffset({
		y = 0,
		x = 0
	})

	var_0_13.SCROLL_MARKET_ITEMS.listFit = math.floor(var_53_4:getHeight() / 36) + 1
	var_0_13.SCROLL_MARKET_ITEMS.listMin = 0
	var_0_13.SCROLL_MARKET_ITEMS.listPool = {}
	var_0_13.SCROLL_MARKET_ITEMS.listData = {}

	marketWindow.contentPanel.itemList:destroyChildren()
	onClearMainMarket(true)
	marketWindow.contentPanel.mainMarket.getPotionsButton:setVisible(false)
	marketWindow.contentPanel.selectedItem:setItemId(0)

	function var_53_4.onChildFocusChange(arg_54_0, arg_54_1, arg_54_2)
		onSelectChildItem(arg_54_0, arg_54_1, arg_54_2)
	end

	if var_0_14.classFilter == -1 then
		marketWindow.contentPanel.classFilter:clearOptions()
		marketWindow.contentPanel.classFilter:addOption("All", nil, true)
		marketWindow.contentPanel.classFilter:addOption("None", nil, true)

		for iter_53_2 = 1, 4 do
			marketWindow.contentPanel.classFilter:addOption("Class " .. iter_53_2, nil, true)
		end
	end

	if var_0_14.tierFilter == 0 then
		marketWindow.contentPanel.tierFilter:clearOptions()
	end

	local var_53_5 = false

	for iter_53_3 = var_53_0, var_53_1 do
		local var_53_6 = var_0_0[iter_53_3]

		if var_53_6 then
			for iter_53_4, iter_53_5 in pairs(var_53_6) do
				if arg_53_0:getId() == iter_53_5.thingType:getId() then
					var_53_5 = true

					local var_53_7 = arg_53_0:getClassification()

					if var_53_7 == 4 then
						var_53_7 = 10
					end

					for iter_53_6 = 0, var_53_7 do
						local var_53_8 = table.copy(iter_53_5)

						var_53_8.tier = iter_53_6

						table.insert(var_0_13.SCROLL_MARKET_ITEMS.listData, var_53_8)
					end

					break
				end
			end
		end
	end

	if not var_53_5 then
		return false
	end

	for iter_53_7, iter_53_8 in pairs(var_0_13.SCROLL_MARKET_ITEMS.listData) do
		if #var_0_13.SCROLL_MARKET_ITEMS.listPool >= var_0_13.SCROLL_MARKET_ITEMS.listFit then
			break
		end

		local var_53_9 = getDepotItemCount(iter_53_8.thingType:getId(), iter_53_8.tier)

		if not checkSortMarketOptions(iter_53_8) or var_53_9 == 0 and var_0_8 then
			-- block empty
		else
			local var_53_10 = g_ui.createWidget("MarketItemList", var_53_4)

			var_53_10:setIgnoreEqualFocus(true)
			var_53_10.item:setItemId(iter_53_8.thingType:getId())
			var_53_10.name:setText(iter_53_8.marketData.name)

			if var_53_10.name:isOfflimit() then
				var_53_10.name:setText(short_text(iter_53_8.marketData.name, 15))
				var_53_10.name:setTooltip(iter_53_8.marketData.name)
			end

			var_53_10:setBackgroundColor("#404040")
			var_53_10.item:getItem():setCount(var_53_9)
			var_53_10.item:setActionId(iter_53_7)
			var_53_10.item:setTooltip(tr("%s%s%s%s", comma_value(var_53_9), "x", var_53_9 > 65000 and "+ " or " ", iter_53_8.marketData.name))
			var_53_10.item:getItem():setTier(iter_53_8.tier)

			if not var_53_10.name:isTextWraped() then
				var_53_10.name:setMarginTop(1)
			end

			if var_53_9 > 0 then
				var_53_10.grayHover:setOpacity("0.0")
			end

			table.insert(var_0_13.SCROLL_MARKET_ITEMS.listPool, var_53_10)
		end
	end

	var_0_13.SCROLL_MARKET_ITEMS.listMax = #var_0_13.SCROLL_MARKET_ITEMS.listData

	local var_53_11 = marketWindow:recursiveGetChildById("itemListScroll")

	var_53_11:setValue(0)
	var_53_11:setMinimum(var_0_13.SCROLL_MARKET_ITEMS.listMin)
	var_53_11:setMaximum(#var_0_13.SCROLL_MARKET_ITEMS.listPool < 8 and 0 or math.max(0, var_0_13.SCROLL_MARKET_ITEMS.listMax - #var_0_13.SCROLL_MARKET_ITEMS.listPool) + 2)

	function var_53_11.onValueChange(arg_55_0, arg_55_1, arg_55_2)
		onItemListValueChange(arg_55_0, arg_55_1, arg_55_2)
	end

	var_53_4:setVirtualOffset({
		y = 0,
		x = 0
	})
	g_game.doThing(false)
	var_53_4:focusChild(var_53_4:getFirstChild())
	g_game.doThing(true)

	return true
end

function onClearHandFilter()
	marketWindow.contentPanel.oneButton:setEnabled(false)
	marketWindow.contentPanel.oneButton:setChecked(false)
	marketWindow.contentPanel.twoButton:setEnabled(false)
	marketWindow.contentPanel.twoButton:setChecked(false)

	var_0_14.oneButton = false
	var_0_14.twoButton = false
end

function onClearSearch(arg_57_0)
	marketWindow.contentPanel.searchText:clearText(true)
	onClearMainMarket(true)

	if arg_57_0 then
		onClearHandFilter()
	end

	marketWindow.contentPanel.itemList:updateScrollBars()
end

function checkSortMarketOptions(arg_58_0)
	local var_58_0 = g_game.getLocalPlayer()

	if not var_58_0 then
		return false
	end

	local var_58_1 = var_58_0:getLevel()
	local var_58_2 = translateWheelVocation(var_58_0:getVocation())

	if var_0_14.levelButton and var_58_1 < arg_58_0.marketData.requiredLevel then
		return false
	end

	if var_0_14.vocButton then
		local var_58_3 = arg_58_0.marketData.restrictVocation

		if #var_58_3 > 0 and not table.contains(var_58_3, var_58_2) then
			return false
		end
	end

	if var_0_14.oneButton and arg_58_0.thingType:getClothSlot() ~= 6 then
		return false
	end

	if var_0_14.twoButton and arg_58_0.thingType:getClothSlot() ~= 0 then
		return false
	end

	if var_0_14.classFilter ~= -1 and arg_58_0.thingType:getClassification() ~= var_0_14.classFilter then
		return false
	end

	if var_0_14.tierFilter > 0 and arg_58_0.thingType:getClassification() == 0 then
		return false
	end

	return true
end

function onSortMarketFields(arg_59_0, arg_59_1)
	if table.contains({
		"oneButton",
		"twoButton"
	}, arg_59_0:getId()) then
		arg_59_0:setChecked(not arg_59_1)

		var_0_14[arg_59_0:getId()] = not arg_59_1

		if arg_59_0:getId() == "oneButton" then
			var_0_14.twoButton = false

			marketWindow.contentPanel.twoButton:setChecked(false)
		elseif arg_59_0:getId() == "twoButton" then
			marketWindow.contentPanel.oneButton:setChecked(false)

			var_0_14.oneButton = false
		end
	elseif table.contains({
		"classFilter",
		"tierFilter"
	}, arg_59_0:getId()) then
		if arg_59_1 > 1 and arg_59_0:getId() == "classFilter" then
			var_0_14.classFilter = arg_59_1 - 2
		elseif arg_59_0:getId() == "tierFilter" then
			var_0_14.tierFilter = arg_59_1 - 1
		end
	elseif table.contains({
		"levelButton",
		"vocButton"
	}, arg_59_0:getId()) then
		arg_59_0:setChecked(not arg_59_1)

		var_0_14[arg_59_0:getId()] = not arg_59_1
	end

	if not var_0_5 then
		if #marketWindow.contentPanel.searchText:getText() > 0 then
			onSearchItem(marketWindow.contentPanel.searchText)
		end

		return true
	end

	var_0_6 = {}

	onClearMainMarket(true)
	onSelectChildCategory(nil, var_0_5, true)
end

function onMarketDetail(arg_60_0, arg_60_1, arg_60_2, arg_60_3, arg_60_4)
	-- nosso parseMarketDetail manda (itemId, descriptions{attr 1-based -> texto},
	-- buyStats, sellStats, tier), com stats em arrays {dia, acao, transacoes,
	-- total, maior, menor}; o engine deles mandava (itemId, tier, descriptions
	-- {0-based}, buyStats, sellStats) com stats de campos nomeados. Sem esta
	-- reordenacao o #arg_60_4 estourava (tier e' numero) e o erro em cadeia
	-- derrubava o client no proximo pacote.
	local function reshapeStats(stats)
		local out = {}

		for _, entry in ipairs(stats or {}) do
			table.insert(out, {
				numTransactions = entry[3],
				totalPrice = entry[4],
				highestPrice = entry[5],
				lowestPrice = entry[6]
			})
		end

		return out
	end

	-- o enum de atributos diverge do deles a partir do 23: nosso CURRENTTIER=23/
	-- ELEMENTALBOND=24/MANTRA=25 viram 25/23/24 na tabela MarketDetailNames, e o
	-- nosso 26 (IMBUEMENTEFFECT) nao tem rotulo la — atributo sem rotulo e'
	-- descartado (senao 'MarketDetailNames[k+1] .. texto' concatena nil e o erro
	-- em cadeia derruba o client).
	local attrRemap = {
		[23] = 25,
		[24] = 23,
		[25] = 24
	}
	local descriptions = {}

	for attr, text in pairs(arg_60_1 or {}) do
		local nameIndex = attrRemap[attr] or attr

		if MarketDetailNames[nameIndex] then
			descriptions[nameIndex - 1] = text
		end
	end

	arg_60_2, arg_60_3, arg_60_4 = descriptions, reshapeStats(arg_60_2), reshapeStats(arg_60_3)
	arg_60_1 = nil

	marketWindow.contentPanel.detailsMarket.detailsList:destroyChildren()

	for iter_60_0, iter_60_1 in pairs(arg_60_2) do
		if #iter_60_1 == 0 then
			-- block empty
		else
			g_ui.createWidget("DatailsLabel", marketWindow.contentPanel.detailsMarket.detailsList):setText(MarketDetailNames[iter_60_0 + 1] .. iter_60_1)
		end
	end

	marketWindow.contentPanel.detailsMarket.statisticsList:destroyChildren()

	local var_60_0 = g_ui.createWidget("StatisticWidget", marketWindow.contentPanel.detailsMarket.statisticsList)

	var_60_0.header:setText("Buy Offers:")

	if #arg_60_3 > 0 then
		local var_60_1 = var_60_0.transactions:getText():gsub("0", arg_60_3[1].numTransactions)

		var_60_0.transactions:setText(var_60_1)

		local var_60_2 = var_60_0.highestPrice:getText():gsub("0", comma_value(arg_60_3[1].highestPrice))

		var_60_0.highestPrice:setText(var_60_2)

		local var_60_3 = var_60_0.avgPrice:getText():gsub("0", comma_value(math.floor(arg_60_3[1].totalPrice / arg_60_3[1].numTransactions)))

		var_60_0.avgPrice:setText(var_60_3)

		local var_60_4 = var_60_0.lowPrice:getText():gsub("0", comma_value(arg_60_3[1].lowestPrice))

		var_60_0.lowPrice:setText(var_60_4)
	end

	local var_60_5 = g_ui.createWidget("StatisticWidget", marketWindow.contentPanel.detailsMarket.statisticsList)

	var_60_5.header:setText("Sell Offers:")

	if #arg_60_4 > 0 then
		local var_60_6 = var_60_5.transactions:getText():gsub("0", arg_60_4[1].numTransactions)

		var_60_5.transactions:setText(var_60_6)

		local var_60_7 = var_60_5.highestPrice:getText():gsub("0", comma_value(arg_60_4[1].highestPrice))

		var_60_5.highestPrice:setText(var_60_7)

		local var_60_8 = var_60_5.avgPrice:getText():gsub("0", comma_value(math.floor(arg_60_4[1].totalPrice / arg_60_4[1].numTransactions)))

		var_60_5.avgPrice:setText(var_60_8)

		local var_60_9 = var_60_5.lowPrice:getText():gsub("0", comma_value(arg_60_4[1].lowestPrice))

		var_60_5.lowPrice:setText(var_60_9)
	end
end

function getItemNameById(arg_61_0)
	for iter_61_0, iter_61_1 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true,
		[MarketCategory.Custom] = true,
		[MarketCategory.Unknown3] = true
	}) do
		local var_61_0 = var_0_0[iter_61_1]

		if var_61_0 then
			for iter_61_2, iter_61_3 in pairs(var_61_0) do
				if iter_61_3.thingType:getId() == arg_61_0 then
					return iter_61_3.marketData.name
				end
			end
		end
	end

	return ""
end

function onRedirect(arg_62_0, arg_62_1)
	if arg_62_1 == "weeklyMenu" then
		var_0_18 = true
		var_0_19 = "weeklyMenu"
	else
		var_0_18 = false
		var_0_19 = nil
	end

	g_game.sendMarketAction(3, arg_62_0:getId(), 0)

	function var_0_7()
		if not onShowRedirect(arg_62_0, var_0_17) then
			var_0_17 = var_0_17 == "defaultCatMenu" and "customCatMenu" or "defaultCatMenu"

			local var_63_0 = var_0_17 == "defaultCatMenu" and "defaultCategories" or "customCategories"

			loadMenu(var_63_0)
			onShowRedirect(arg_62_0, var_0_17)
		end
	end
end

function focusPrevItemWidget(arg_64_0)
	if var_0_13.SCROLL_MARKET_ITEMS.scrollDelay >= g_clock.millis() then
		return
	end

	local var_64_0 = arg_64_0:getFocusedChild()

	if not var_64_0 then
		return
	end

	local var_64_1 = arg_64_0:getChildIndex(var_64_0)
	local var_64_2 = marketWindow:recursiveGetChildById("itemListScroll")

	if var_64_2:getMaximum() > 0 and var_64_1 == 1 and var_64_2:getValue() == var_64_2:getMinimum() then
		return
	end

	if var_64_1 > 1 then
		if var_64_1 < 3 then
			arg_64_0:setVirtualOffset({
				y = 0,
				x = 0
			})
		end

		arg_64_0:focusPreviousChild(KeyboardFocusReason)
	else
		var_64_2:setValue(var_64_2:getValue() - 1)

		if var_64_1 == 1 then
			local var_64_3 = arg_64_0:getFocusedChild()
			local var_64_4 = arg_64_0:getChildByIndex(var_64_1 + 1)

			if var_64_4 then
				arg_64_0:focusChild(var_64_4)
			end

			arg_64_0:focusChild(var_64_3)
			arg_64_0:setVirtualOffset({
				y = 0,
				x = 0
			})
		end
	end

	var_0_13.SCROLL_MARKET_ITEMS.scrollDelay = g_clock.millis() + 30
end

function focusNextItemWidget(arg_65_0)
	if var_0_13.SCROLL_MARKET_ITEMS.scrollDelay >= g_clock.millis() then
		return
	end

	local var_65_0 = arg_65_0:getFocusedChild()
	local var_65_1 = arg_65_0:getChildIndex(var_65_0)
	local var_65_2 = arg_65_0:getChildCount()
	local var_65_3 = marketWindow:recursiveGetChildById("itemListScroll")

	if var_65_3:getMaximum() > 0 and var_65_1 == var_65_2 and var_65_3:getValue() == var_65_3:getMaximum() then
		return
	end

	if var_65_1 < var_65_2 then
		arg_65_0:focusNextChild(KeyboardFocusReason)

		if var_65_1 + 1 == var_65_2 then
			arg_65_0:setVirtualOffset({
				y = 28,
				x = 0
			})
		end
	else
		local var_65_4 = var_65_3:getValue()

		var_65_3:setValue(var_65_4 + 1)

		if var_65_3:getMaximum() > 0 then
			arg_65_0:setVirtualOffset({
				y = 28,
				x = 0
			})
		end

		local var_65_5 = arg_65_0:getChildByIndex(var_65_2)

		if var_65_5 then
			arg_65_0:focusChild(var_65_5, KeyboardFocusReason)
		end
	end

	var_0_13.SCROLL_MARKET_ITEMS.scrollDelay = g_clock.millis() + 30
end

function focusPrevSellLabel(arg_66_0)
	local var_66_0 = arg_66_0:getFocusedChild()

	if not var_66_0 then
		return
	end

	local var_66_1 = arg_66_0:getChildIndex(var_66_0)
	local var_66_2 = arg_66_0:getParent():recursiveGetChildById("sellOffersListScroll")

	if var_0_13.SCROLL_SELL_OFFERS.lastSelected - 1 > 0 then
		var_0_13.SCROLL_SELL_OFFERS.lastSelected = var_0_13.SCROLL_SELL_OFFERS.lastSelected - 1
	end

	if var_66_1 > 1 then
		arg_66_0:focusPreviousChild(KeyboardFocusReason)
	else
		var_66_2:setValue(var_66_2:getValue() - 1)
		arg_66_0:focusChild(var_66_0)

		if var_66_1 == 1 then
			arg_66_0:focusPreviousChild(KeyboardFocusReason)
		end
	end

	var_66_2:setValue(var_66_2:getValue())
end

function focusNextSellLabel(arg_67_0)
	local var_67_0 = arg_67_0:getParent():recursiveGetChildById("sellOffersListScroll")
	local var_67_1 = arg_67_0:getFocusedChild()
	local var_67_2 = arg_67_0:getChildIndex(var_67_1)
	local var_67_3 = arg_67_0:getChildCount()

	if var_67_2 < var_67_3 then
		arg_67_0:focusNextChild(KeyboardFocusReason)
	else
		var_67_0:setValue(var_67_0:getValue() + 1)
		arg_67_0:focusChild(var_67_1)

		if var_67_2 == var_67_3 then
			arg_67_0:focusNextChild(KeyboardFocusReason)
		end
	end

	if var_0_13.SCROLL_SELL_OFFERS.lastSelected + 1 < #var_0_13.SCROLL_SELL_OFFERS.listData then
		var_0_13.SCROLL_SELL_OFFERS.lastSelected = var_0_13.SCROLL_SELL_OFFERS.lastSelected + 1
	end
end

function focusPrevBuyLabel(arg_68_0)
	local var_68_0 = arg_68_0:getFocusedChild()

	if not var_68_0 then
		return
	end

	local var_68_1 = arg_68_0:getChildIndex(var_68_0)
	local var_68_2 = arg_68_0:getParent():recursiveGetChildById("buyOffersListScroll")

	if var_0_13.SCROLL_BUY_OFFERS.lastSelected - 1 > 0 then
		var_0_13.SCROLL_BUY_OFFERS.lastSelected = var_0_13.SCROLL_BUY_OFFERS.lastSelected - 1
	end

	if var_68_1 > 1 then
		arg_68_0:focusPreviousChild(KeyboardFocusReason)
	else
		var_68_2:setValue(var_68_2:getValue() - 1)
		arg_68_0:focusChild(var_68_0)

		if var_68_1 == 1 then
			arg_68_0:focusPreviousChild(KeyboardFocusReason)
		end
	end
end

function focusNextBuyLabel(arg_69_0)
	local var_69_0 = arg_69_0:getFocusedChild()
	local var_69_1 = arg_69_0:getChildIndex(var_69_0)
	local var_69_2 = arg_69_0:getChildCount()
	local var_69_3 = arg_69_0:getParent():recursiveGetChildById("buyOffersListScroll")

	if var_69_1 < var_69_2 then
		arg_69_0:focusNextChild(KeyboardFocusReason)
	else
		var_69_3:setValue(var_69_3:getValue() + 1)
		arg_69_0:focusChild(var_69_0)

		if var_69_1 == var_69_2 then
			arg_69_0:focusNextChild(KeyboardFocusReason)
		end
	end

	if var_0_13.SCROLL_BUY_OFFERS.lastSelected + 1 < #var_0_13.SCROLL_BUY_OFFERS.listData then
		var_0_13.SCROLL_BUY_OFFERS.lastSelected = var_0_13.SCROLL_BUY_OFFERS.lastSelected + 1
	end
end

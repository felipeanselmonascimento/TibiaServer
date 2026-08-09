MarketOwnOffers = {
	ownBuyPool = 14,
	ownSellPool = 14,
	labelSize = 16,
	bottomListFitItems = 0,
	topListFitItems = 0,
	bottomListMax = 0,
	bottomListMin = 0,
	topListMax = 0,
	topListMin = 0,
	mySellOffers = {},
	myBuyOffers = {},
	topListPool = {},
	bottomListPool = {},
	topListData = {},
	bottomListData = {},
	selectedSellCounter = {
		action = 0,
		counter = 0
	},
	selectedBuyCounter = {
		action = 0,
		counter = 0
	}
}
MarketOwnOffers.__index = MarketOwnOffers

function MarketOwnOffers.onParseMyOffers(arg_1_0, arg_1_1)
	local var_1_0 = marketWindow.MarketHistory.currentOffers

	lastSelectedMySell = nil
	lastSelectedMyBuy = nil

	var_1_0.buyCancelOffer:setVisible(true)
	var_1_0.sellCancelOffer:setVisible(true)
	var_1_0.buyCancelOffer:setEnabled(false)
	var_1_0.sellCancelOffer:setEnabled(false)

	local var_1_1 = marketWindow.MarketHistory:recursiveGetChildById("buyOffersListScroll")
	local var_1_2 = marketWindow.MarketHistory:recursiveGetChildById("sellOffersListScroll")

	var_1_1.onValueChange = nil
	var_1_2.onValueChange = nil

	local var_1_3 = false
	local var_1_4 = false

	if #arg_1_0 == 1 then
		local var_1_5 = arg_1_0[1]

		for iter_1_0, iter_1_1 in pairs(MarketOwnOffers.myBuyOffers) do
			if iter_1_1.counter == var_1_5.counter and iter_1_1.timestamp == var_1_5.timestamp then
				table.remove(MarketOwnOffers.myBuyOffers, iter_1_0)

				var_1_3 = true

				break
			end
		end
	end

	if #arg_1_1 == 1 then
		local var_1_6 = arg_1_1[1]

		for iter_1_2, iter_1_3 in pairs(MarketOwnOffers.mySellOffers) do
			if iter_1_3.counter == var_1_6.counter and iter_1_3.timestamp == var_1_6.timestamp then
				table.remove(MarketOwnOffers.mySellOffers, iter_1_2)

				var_1_4 = true

				break
			end
		end
	end

	if not var_1_3 and #arg_1_0 > 0 then
		MarketOwnOffers.myBuyOffers = arg_1_0
	end

	if not var_1_4 and #arg_1_1 > 0 then
		MarketOwnOffers.mySellOffers = arg_1_1
	end

	var_1_0.sellOffersList:destroyChildren()

	for iter_1_4 = 1, MarketOwnOffers.ownSellPool do
		local var_1_7 = MarketOwnOffers.mySellOffers[iter_1_4]

		if not var_1_7 then
			-- block empty
		else
			local var_1_8 = g_ui.createWidget("MarketCurrentWidget", var_1_0.sellOffersList)
			local var_1_9 = iter_1_4 % 2 == 0 and "#414141" or "#484848"

			var_1_8:setId(var_1_9)
			var_1_8:setActionId(iter_1_4)
			var_1_8:setBackgroundColor(var_1_9)
			var_1_8.amount:setText(var_1_7.amount)
			var_1_8.name:setText(g_things.getThingType(var_1_7.itemId):getMarketData().name)
			var_1_8.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_1_7.timestamp))

			var_1_8.counter = var_1_7.counter

			if var_1_7.itemTier > 0 then
				var_1_8.name:setText(var_1_8.name:getText() .. " (Tier " .. var_1_7.itemTier .. ")")
			end

			local var_1_10 = var_1_7.price * var_1_7.amount
			local var_1_11 = var_1_7.price

			var_1_8.piecePrice:setText(convertLongGold(var_1_11))
			var_1_8.totalPrice:setText(convertLongGold(var_1_10))

			if var_1_10 > 99999999 then
				var_1_8.totalPrice:setTooltip(comma_value(var_1_10))
			end

			if var_1_11 > 99999999 then
				var_1_8.piecePrice:setTooltip(comma_value(var_1_11))
			end
		end
	end

	MarketOwnOffers.topListMin = #MarketOwnOffers.mySellOffers > 0 and 1 or 0
	MarketOwnOffers.topListMax = #MarketOwnOffers.mySellOffers + 1
	MarketOwnOffers.topListFitItems = math.floor(var_1_0.sellOffersList:getHeight() / MarketOwnOffers.labelSize)

	var_1_2:setValue(0)
	var_1_2:setMinimum(MarketOwnOffers.topListMin)
	var_1_2:setMaximum(math.max(0, MarketOwnOffers.topListMax - MarketOwnOffers.ownSellPool))

	function var_1_2.onValueChange(arg_2_0, arg_2_1, arg_2_2)
		MarketOwnOffers.onTopListValueChange(arg_2_0, arg_2_1, arg_2_2)
	end

	var_1_0.buyOffersList:destroyChildren()

	for iter_1_5 = 1, MarketOwnOffers.ownBuyPool do
		local var_1_12 = MarketOwnOffers.myBuyOffers[iter_1_5]

		if not var_1_12 then
			-- block empty
		else
			local var_1_13 = g_ui.createWidget("MarketCurrentWidget", var_1_0.buyOffersList)
			local var_1_14 = iter_1_5 % 2 == 0 and "#414141" or "#484848"

			var_1_13:setId(var_1_14)
			var_1_13:setActionId(iter_1_5)
			var_1_13:setBackgroundColor(var_1_14)
			var_1_13.amount:setText(var_1_12.amount)
			var_1_13.name:setText(g_things.getThingType(var_1_12.itemId):getMarketData().name)
			var_1_13.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_1_12.timestamp))

			if var_1_12.itemTier > 0 then
				var_1_13.name:setText(var_1_13.name:getText() .. " (Tier " .. var_1_12.itemTier .. ")")
			end

			local var_1_15 = var_1_12.price * var_1_12.amount
			local var_1_16 = var_1_12.price

			var_1_13.piecePrice:setText(convertLongGold(var_1_16))
			var_1_13.totalPrice:setText(convertLongGold(var_1_15))

			if var_1_15 > 99999999 then
				var_1_13.totalPrice:setTooltip(comma_value(var_1_15))
			end

			if var_1_16 > 99999999 then
				var_1_13.piecePrice:setTooltip(comma_value(var_1_16))
			end
		end
	end

	MarketOwnOffers.bottomListMin = #MarketOwnOffers.myBuyOffers > 0 and 1 or 0
	MarketOwnOffers.bottomListMax = #MarketOwnOffers.myBuyOffers + 1
	MarketOwnOffers.bottomListFitItems = math.floor(var_1_0.buyOffersList:getHeight() / MarketOwnOffers.labelSize)

	var_1_1:setValue(0)
	var_1_1:setMinimum(MarketOwnOffers.bottomListMin)
	var_1_1:setMaximum(math.max(0, MarketOwnOffers.bottomListMax - MarketOwnOffers.ownBuyPool))

	function var_1_1.onValueChange(arg_3_0, arg_3_1, arg_3_2)
		MarketOwnOffers.onBottomListValueChange(arg_3_0, arg_3_1, arg_3_2)
	end

	function var_1_0.sellOffersList.onChildFocusChange(arg_4_0, arg_4_1)
		MarketOwnOffers.onSelectMyOffersChild(arg_4_0, arg_4_1, true)
	end

	function var_1_0.buyOffersList.onChildFocusChange(arg_5_0, arg_5_1)
		MarketOwnOffers.onSelectMyOffersChild(arg_5_0, arg_5_1, false)
	end

	local var_1_17 = var_1_0.sellOffersList:getChildren()[1]

	if var_1_17 then
		var_1_0.sellCancelOffer:setEnabled(true)
		var_1_0.sellOffersList:onChildFocusChange(var_1_17, nil, KeyboardFocusReason)
	end

	local var_1_18 = var_1_0.buyOffersList:getChildren()[1]

	if var_1_18 then
		var_1_0.buyCancelOffer:setEnabled(true)
		var_1_0.buyOffersList:onChildFocusChange(var_1_18, nil, KeyboardFocusReason)
	end

	var_1_0.sellOffersLabel:setText("Sell Offers (" .. #MarketOwnOffers.mySellOffers .. "):")
	var_1_0.buyOffersLabel:setText("Buy Offers (" .. #MarketOwnOffers.myBuyOffers .. "):")
end

function MarketOwnOffers.onSelectMyOffersChild(arg_6_0, arg_6_1, arg_6_2)
	if not arg_6_1 then
		return
	end

	local var_6_0 = arg_6_2 and lastSelectedMySell or lastSelectedMyBuy

	if var_6_0 then
		if not var_6_0.piecePrice then
			var_6_0 = nil
		else
			var_6_0:setBackgroundColor(var_6_0:getId())
			var_6_0.piecePrice:setColor("#c0c0c0")
			var_6_0.totalPrice:setColor("#c0c0c0")
			var_6_0.name:setColor("#c0c0c0")
			var_6_0.amount:setColor("#c0c0c0")
			var_6_0.endAt:setColor("#c0c0c0")
		end
	end

	if arg_6_2 then
		lastSelectedMySell = arg_6_1
		MarketOwnOffers.selectedSellCounter.counter = arg_6_1.counter
		MarketOwnOffers.selectedSellCounter.action = arg_6_1:getActionId()
	else
		lastSelectedMyBuy = arg_6_1
		MarketOwnOffers.selectedBuyCounter.counter = arg_6_1.counter
		MarketOwnOffers.selectedBuyCounter.action = arg_6_1:getActionId()
	end

	selectedCounter = arg_6_1.counter

	arg_6_1:setBackgroundColor("#585858")
	arg_6_1.piecePrice:setColor("#f4f4f4")
	arg_6_1.totalPrice:setColor("#f4f4f4")
	arg_6_1.name:setColor("#f4f4f4")
	arg_6_1.amount:setColor("#f4f4f4")
	arg_6_1.endAt:setColor("#f4f4f4")
end

function MarketOwnOffers.cancelMarketOffer(arg_7_0)
	local var_7_0 = marketWindow.MarketHistory.currentOffers

	if not (arg_7_0 and var_7_0.sellOffersList:getFocusedChild() or var_7_0.buyOffersList:getFocusedChild()) then
		if arg_7_0 then
			var_7_0.sellOffersList:focusChild(var_7_0.sellOffersList:getFirstChild())
		else
			var_7_0.buyOffersList:focusChild(var_7_0.buyOffersList:getFirstChild())
		end

		local var_7_1

		var_7_1 = arg_7_0 and var_7_0.sellOffersList:getFocusedChild() or var_7_0.buyOffersList:getFocusedChild()
	end

	local var_7_2 = (arg_7_0 and MarketOwnOffers.mySellOffers or MarketOwnOffers.myBuyOffers)[arg_7_0 and MarketOwnOffers.selectedSellCounter.action or MarketOwnOffers.selectedBuyCounter.action]

	if not var_7_2 then
		return true
	end

	g_game.sendMarketCancelOffer(var_7_2.timestamp, var_7_2.counter)
end

function MarketOwnOffers.onTopListValueChange(arg_8_0, arg_8_1, arg_8_2)
	local var_8_0 = marketWindow.MarketHistory.currentOffers
	local var_8_1 = math.max(MarketOwnOffers.topListMin, arg_8_1)

	if var_8_1 + MarketOwnOffers.topListFitItems - 1 > MarketOwnOffers.topListMax then
		var_8_1 = MarketOwnOffers.topListMax - MarketOwnOffers.topListFitItems + 1
	end

	for iter_8_0, iter_8_1 in ipairs(var_8_0.sellOffersList:getChildren()) do
		local var_8_2 = arg_8_1 > 0 and var_8_1 + iter_8_0 - 1 or var_8_1 + iter_8_0
		local var_8_3 = MarketOwnOffers.mySellOffers[var_8_2]

		if not var_8_3 then
			break
		end

		local var_8_4 = iter_8_0 % 2 == 0 and "#414141" or "#484848"

		iter_8_1:setId(var_8_4)
		iter_8_1:setActionId(var_8_2)
		iter_8_1:setBackgroundColor(var_8_4)
		iter_8_1.amount:setText(var_8_3.amount)
		iter_8_1.name:setText(g_things.getThingType(var_8_3.itemId):getMarketData().name)
		iter_8_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_8_3.timestamp))

		iter_8_1.counter = var_8_3.counter

		iter_8_1.piecePrice:setColor("#c0c0c0")
		iter_8_1.totalPrice:setColor("#c0c0c0")
		iter_8_1.name:setColor("#c0c0c0")
		iter_8_1.amount:setColor("#c0c0c0")
		iter_8_1.endAt:setColor("#c0c0c0")

		if var_8_3.itemTier > 0 then
			iter_8_1.name:setText(iter_8_1.name:getText() .. " (Tier " .. var_8_3.itemTier .. ")")
		end

		local var_8_5 = var_8_3.price * var_8_3.amount
		local var_8_6 = var_8_3.price

		iter_8_1.piecePrice:setText(convertLongGold(var_8_6))
		iter_8_1.totalPrice:setText(convertLongGold(var_8_5))

		if var_8_5 > 99999999 then
			iter_8_1.totalPrice:setTooltip(comma_value(var_8_5))
		end

		if var_8_6 > 99999999 then
			iter_8_1.piecePrice:setTooltip(comma_value(var_8_6))
		end

		if MarketOwnOffers.selectedSellCounter.counter == var_8_3.counter then
			iter_8_1:setBackgroundColor("#585858")
			iter_8_1.piecePrice:setColor("#f4f4f4")
			iter_8_1.totalPrice:setColor("#f4f4f4")
			iter_8_1.name:setColor("#f4f4f4")
			iter_8_1.amount:setColor("#f4f4f4")
			iter_8_1.endAt:setColor("#f4f4f4")
			var_8_0.sellOffersList:focusChild(iter_8_1)
		end
	end
end

local function var_0_0(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4)
	local var_9_0 = marketWindow.MarketHistory.currentOffers
	local var_9_1 = arg_9_2 > 0 and arg_9_3 + arg_9_4 - 1 or arg_9_3 + arg_9_4
	local var_9_2 = MarketOwnOffers.myBuyOffers[var_9_1]

	if not var_9_2 then
		return false
	end

	local var_9_3 = arg_9_1 % 2 == 0 and "#414141" or "#484848"

	arg_9_0:setId(var_9_3)
	arg_9_0:setActionId(var_9_1)
	arg_9_0:setBackgroundColor(var_9_3)
	arg_9_0.amount:setText(var_9_2.amount)
	arg_9_0.name:setText(g_things.getThingType(var_9_2.itemId):getMarketData().name)
	arg_9_0.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_9_2.timestamp))

	arg_9_0.counter = var_9_2.counter

	arg_9_0.piecePrice:setColor("#c0c0c0")
	arg_9_0.totalPrice:setColor("#c0c0c0")
	arg_9_0.name:setColor("#c0c0c0")
	arg_9_0.amount:setColor("#c0c0c0")
	arg_9_0.endAt:setColor("#c0c0c0")

	if var_9_2.itemTier > 0 then
		arg_9_0.name:setText(arg_9_0.name:getText() .. " (Tier " .. var_9_2.itemTier .. ")")
	end

	local var_9_4 = var_9_2.price * var_9_2.amount
	local var_9_5 = var_9_2.price

	arg_9_0.piecePrice:setText(convertLongGold(var_9_5))
	arg_9_0.totalPrice:setText(convertLongGold(var_9_4))

	if var_9_4 > 99999999 then
		arg_9_0.totalPrice:setTooltip(comma_value(var_9_4))
	end

	if var_9_5 > 99999999 then
		arg_9_0.piecePrice:setTooltip(comma_value(var_9_5))
	end

	if MarketOwnOffers.selectedBuyCounter.counter == var_9_2.counter then
		arg_9_0:setBackgroundColor("#585858")
		arg_9_0.piecePrice:setColor("#f4f4f4")
		arg_9_0.totalPrice:setColor("#f4f4f4")
		arg_9_0.name:setColor("#f4f4f4")
		arg_9_0.amount:setColor("#f4f4f4")
		arg_9_0.endAt:setColor("#f4f4f4")
		var_9_0.buyOffersList:focusChild(arg_9_0)
	end

	return true
end

function MarketOwnOffers.onBottomListValueChange(arg_10_0, arg_10_1, arg_10_2)
	local var_10_0 = marketWindow.MarketHistory.currentOffers
	local var_10_1 = math.max(MarketOwnOffers.bottomListMin, arg_10_1)

	if var_10_1 + MarketOwnOffers.bottomListFitItems - 1 > MarketOwnOffers.bottomListMax then
		var_10_1 = MarketOwnOffers.bottomListMax - MarketOwnOffers.bottomListFitItems + 1
	end

	local var_10_2 = 0

	for iter_10_0, iter_10_1 in ipairs(var_10_0.buyOffersList:getChildren()) do
		if var_0_0(iter_10_1, var_10_2, arg_10_1, var_10_1, iter_10_0) then
			var_10_2 = var_10_2 + 1
		end
	end
end

MarketHistory = {}
MarketHistory.__index = MarketHistory

local var_0_0
local var_0_1
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = 0
local var_0_5 = 0
local var_0_6 = 0
local var_0_7 = 0
local var_0_8 = 16
local var_0_9 = 14
local var_0_10 = {}
local var_0_11 = {}
local var_0_12 = {}
local var_0_13 = {}

function MarketHistory.onTopListValueChange(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = math.max(var_0_2, arg_1_1)

	if var_1_0 + var_0_6 - 1 > var_0_3 then
		var_1_0 = var_0_3 - var_0_6 + 1
	end

	for iter_1_0, iter_1_1 in ipairs(var_0_10) do
		local var_1_1 = arg_1_1 > 0 and var_1_0 + iter_1_0 - 1 or var_1_0 + iter_1_0
		local var_1_2 = var_0_12[var_1_1]

		if var_1_2 then
			local var_1_3 = var_1_1 % 2 == 0 and "#484848" or "#414141"

			iter_1_1:setId(var_1_3)
			iter_1_1:setActionId(var_1_1)
			iter_1_1:setBackgroundColor(var_1_3)
			iter_1_1:setColor("#c0c0c0")
			iter_1_1.amount:setText(var_1_2.amount)
			iter_1_1.name:setText(g_things.getThingType(var_1_2.itemId):getMarketData().name)
			iter_1_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_1_2.timestamp))
			iter_1_1.status:setText(MarketSellStatus[var_1_2.state])
			iter_1_1.piecePrice:setColor("#c0c0c0")
			iter_1_1.totalPrice:setColor("#c0c0c0")
			iter_1_1.name:setColor("#c0c0c0")
			iter_1_1.amount:setColor("#c0c0c0")
			iter_1_1.endAt:setColor("#c0c0c0")
			iter_1_1.status:setColor("#c0c0c0")

			if var_1_2.itemTier > 0 then
				iter_1_1.name:setText(iter_1_1.name:getText() .. " (Tier " .. var_1_2.itemTier .. ")")
			end

			local var_1_4 = var_1_2.price * var_1_2.amount
			local var_1_5 = var_1_2.price

			iter_1_1.piecePrice:setText(convertLongGold(var_1_5))
			iter_1_1.totalPrice:setText(convertLongGold(var_1_4))

			if var_1_4 > 99999999 then
				iter_1_1.totalPrice:setTooltip(comma_value(var_1_4))
			end

			if var_1_5 > 99999999 then
				iter_1_1.piecePrice:setTooltip(comma_value(var_1_5))
			end
		end
	end

	marketWindow.MarketHistory:recursiveGetChildById("sellOffersList"):focusChild(nil)

	lastSelectedHistorySell = nil
end

function MarketHistory.onBottomListValueChange(arg_2_0, arg_2_1, arg_2_2)
	local var_2_0 = math.max(var_0_4, arg_2_1)

	if var_2_0 + var_0_7 - 1 > var_0_5 then
		var_2_0 = var_0_5 - var_0_7 + 1
	end

	for iter_2_0, iter_2_1 in ipairs(var_0_11) do
		local var_2_1 = arg_2_1 > 0 and var_2_0 + iter_2_0 - 1 or var_2_0 + iter_2_0
		local var_2_2 = var_0_13[var_2_1]

		if not var_2_2 then
			break
		end

		local var_2_3 = var_2_1 % 2 == 0 and "#484848" or "#414141"

		iter_2_1:setId(var_2_3)
		iter_2_1:setActionId(var_2_1)
		iter_2_1:setBackgroundColor(var_2_3)
		iter_2_1:setColor("#c0c0c0")
		iter_2_1.amount:setText(var_2_2.amount)
		iter_2_1.name:setText(g_things.getThingType(var_2_2.itemId):getMarketData().name)
		iter_2_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_2_2.timestamp))
		iter_2_1.status:setText(MarketBuyStatus[var_2_2.state])
		iter_2_1.piecePrice:setColor("#c0c0c0")
		iter_2_1.totalPrice:setColor("#c0c0c0")
		iter_2_1.name:setColor("#c0c0c0")
		iter_2_1.amount:setColor("#c0c0c0")
		iter_2_1.endAt:setColor("#c0c0c0")
		iter_2_1.status:setColor("#c0c0c0")

		if var_2_2.itemTier > 0 then
			iter_2_1.name:setText(iter_2_1.name:getText() .. " (Tier " .. var_2_2.itemTier .. ")")
		end

		local var_2_4 = var_2_2.price * var_2_2.amount
		local var_2_5 = var_2_2.price

		iter_2_1.piecePrice:setText(convertLongGold(var_2_5))
		iter_2_1.totalPrice:setText(convertLongGold(var_2_4))

		if var_2_4 > 99999999 then
			iter_2_1.totalPrice:setTooltip(comma_value(var_2_4))
		end

		if var_2_5 > 99999999 then
			iter_2_1.piecePrice:setTooltip(comma_value(var_2_5))
		end
	end

	marketWindow.MarketHistory:recursiveGetChildById("buyOffersList"):focusChild(nil)

	lastSelectedHistoryBuy = nil
end

function MarketHistory.onParseMarketHistory(arg_3_0, arg_3_1)
	local var_3_0 = marketWindow.MarketHistory.currentOffers

	var_3_0.sellEndButton:setWidth(149)
	var_3_0.buyEndButton:setWidth(149)
	var_3_0.buySeparator:setVisible(true)
	var_3_0.buyStatusButton:setVisible(true)
	var_3_0.sellSeparator:setVisible(true)
	var_3_0.sellStatusButton:setVisible(true)
	var_3_0.buyOffersList:destroyChildren()
	var_3_0.sellOffersList:destroyChildren()
	var_3_0.buyCancelOffer:setVisible(false)
	var_3_0.sellCancelOffer:setVisible(false)

	lastSelectedHistorySell = nil
	lastSelectedHistoryBuy = nil
	var_0_6 = math.floor(var_3_0.sellOffersList:getHeight() / var_0_8)
	var_0_2 = 0
	var_0_10 = {}
	var_0_12 = arg_3_1
	var_0_3 = #arg_3_1

	for iter_3_0 = 1, var_0_9 do
		local var_3_1 = g_ui.createWidget("MarketHistoryWidget", var_3_0.sellOffersList)
		local var_3_2 = arg_3_1[iter_3_0]

		if not var_3_2 then
			var_3_1:setVisible(false)
		else
			local var_3_3 = iter_3_0 % 2 == 0 and "#414141" or "#484848"

			var_3_1:setId(var_3_3)
			var_3_1:setActionId(iter_3_0)
			var_3_1:setBackgroundColor(var_3_3)
			var_3_1.amount:setText(var_3_2.amount)
			var_3_1.name:setText(g_things.getThingType(var_3_2.itemId):getMarketData().name)
			var_3_1.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_3_2.timestamp))
			var_3_1.status:setText(MarketSellStatus[var_3_2.state])

			if var_3_2.itemTier > 0 then
				var_3_1.name:setText(var_3_1.name:getText() .. " (Tier " .. var_3_2.itemTier .. ")")
			end

			local var_3_4 = var_3_2.price * var_3_2.amount
			local var_3_5 = var_3_2.price

			var_3_1.piecePrice:setText(convertLongGold(var_3_5))
			var_3_1.totalPrice:setText(convertLongGold(var_3_4))

			if var_3_4 > 99999999 then
				var_3_1.totalPrice:setTooltip(comma_value(var_3_4))
			end

			if var_3_5 > 99999999 then
				var_3_1.piecePrice:setTooltip(comma_value(var_3_5))
			end

			table.insert(var_0_10, var_3_1)
		end
	end

	local var_3_6 = marketWindow.MarketHistory:recursiveGetChildById("sellOffersListScroll")

	var_3_6:setMinimum(var_0_2)
	var_3_6:setMaximum(math.max(0, var_0_3 - var_0_9))

	function var_3_6.onValueChange(arg_4_0, arg_4_1, arg_4_2)
		MarketHistory.onTopListValueChange(arg_4_0, arg_4_1, arg_4_2)
	end

	var_0_7 = math.floor(var_3_0.buyOffersList:getHeight() / var_0_8)
	var_0_4 = 0
	var_0_11 = {}
	var_0_13 = arg_3_0
	var_0_5 = #arg_3_0

	for iter_3_1 = 1, var_0_9 do
		local var_3_7 = g_ui.createWidget("MarketHistoryWidget", var_3_0.buyOffersList)
		local var_3_8 = arg_3_0[iter_3_1]

		if not var_3_8 then
			var_3_7:setVisible(false)
		else
			local var_3_9 = iter_3_1 % 2 == 0 and "#414141" or "#484848"

			var_3_7:setId(var_3_9)
			var_3_7:setActionId(iter_3_1)
			var_3_7:setBackgroundColor(var_3_9)
			var_3_7.amount:setText(var_3_8.amount)
			var_3_7.name:setText(g_things.getThingType(var_3_8.itemId):getMarketData().name)
			var_3_7.endAt:setText(os.date("%Y-%m-%d, %H:%M:%S", var_3_8.timestamp))
			var_3_7.status:setText(MarketBuyStatus[var_3_8.state])

			if var_3_8.itemTier > 0 then
				var_3_7.name:setText(var_3_7.name:getText() .. " (Tier " .. var_3_8.itemTier .. ")")
			end

			local var_3_10 = var_3_8.price * var_3_8.amount
			local var_3_11 = var_3_8.price

			var_3_7.piecePrice:setText(convertLongGold(var_3_11))
			var_3_7.totalPrice:setText(convertLongGold(var_3_10))

			if var_3_10 > 99999999 then
				var_3_7.totalPrice:setTooltip(comma_value(var_3_10))
			end

			if var_3_11 > 99999999 then
				var_3_7.piecePrice:setTooltip(comma_value(var_3_11))
			end

			table.insert(var_0_11, var_3_7)
		end
	end

	local var_3_12 = marketWindow.MarketHistory:recursiveGetChildById("buyOffersListScroll")

	var_3_12:setMinimum(var_0_4)
	var_3_12:setMaximum(math.max(0, var_0_5 - var_0_9))

	function var_3_12.onValueChange(arg_5_0, arg_5_1, arg_5_2)
		MarketHistory.onBottomListValueChange(arg_5_0, arg_5_1, arg_5_2)
	end

	function var_3_0.sellOffersList.onChildFocusChange(arg_6_0, arg_6_1)
		MarketHistory.onSelectHistoryChild(arg_6_0, arg_6_1, true)
	end

	function var_3_0.buyOffersList.onChildFocusChange(arg_7_0, arg_7_1)
		MarketHistory.onSelectHistoryChild(arg_7_0, arg_7_1, false)
	end

	local var_3_13 = var_3_0.sellOffersList:getChildren()[1]

	if var_3_13 then
		var_3_0.sellOffersList:onChildFocusChange(var_3_13, nil, KeyboardFocusReason)
	end

	local var_3_14 = var_3_0.buyOffersList:getChildren()[1]

	if var_3_14 then
		var_3_0.buyOffersList:onChildFocusChange(var_3_14, nil, KeyboardFocusReason)
	end

	var_3_0.sellOffersLabel:setText("Sell Offers (" .. #arg_3_1 .. "):")
	var_3_0.buyOffersLabel:setText("Buy Offers (" .. #arg_3_0 .. "):")
end

function MarketHistory.onSelectHistoryChild(arg_8_0, arg_8_1, arg_8_2)
	if not arg_8_1 then
		return
	end

	local var_8_0 = arg_8_2 and lastSelectedHistorySell or lastSelectedHistoryBuy

	if var_8_0 then
		if not var_8_0.piecePrice then
			var_8_0 = nil
		else
			local var_8_1 = arg_8_0:getChildIndex(var_8_0) % 2 == 0 and "#414141" or "#484848"

			var_8_0:setBackgroundColor(var_8_1)
			var_8_0.piecePrice:setColor("#c0c0c0")
			var_8_0.totalPrice:setColor("#c0c0c0")
			var_8_0.name:setColor("#c0c0c0")
			var_8_0.amount:setColor("#c0c0c0")
			var_8_0.endAt:setColor("#c0c0c0")
			var_8_0.status:setColor("#c0c0c0")
		end
	end

	if arg_8_2 then
		lastSelectedHistorySell = arg_8_1
	else
		lastSelectedHistoryBuy = arg_8_1
	end

	arg_8_1:setBackgroundColor("#585858")
	arg_8_1.piecePrice:setColor("#f4f4f4")
	arg_8_1.totalPrice:setColor("#f4f4f4")
	arg_8_1.name:setColor("#f4f4f4")
	arg_8_1.amount:setColor("#f4f4f4")
	arg_8_1.endAt:setColor("#f4f4f4")
	arg_8_1.status:setColor("#f4f4f4")
end

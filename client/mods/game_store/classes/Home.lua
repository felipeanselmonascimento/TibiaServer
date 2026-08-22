if not HomeOffer then
	HomeOffer = {}
	HomeOffer.__index = HomeOffer
	HomeOffer.offers = {}
	HomeOffer.dailyOffers = {}
	HomeOffer.homePanel = {}
	HomeOffer.event = nil
	HomeOffer.lastid = 0
	HomeOffer.dailyReroll = 0
	HomeOffer.dailyRerollWindow = nil
end

local function var_0_0(arg_1_0, arg_1_1)
	if not arg_1_0 or not arg_1_0:isVisible() or arg_1_1 < os.time() then
		return
	end

	local var_1_0 = arg_1_1 - os.time()
	local var_1_1 = math.floor(var_1_0 / 3600)
	local var_1_2 = math.floor(var_1_0 % 3600 / 60)
	local var_1_3 = var_1_0 % 60

	arg_1_0:setText(string.format("Ends in: %02d:%02d:%02d", var_1_1, var_1_2, var_1_3))

	if var_1_1 == 0 and var_1_2 <= 30 then
		arg_1_0:setColor("$var-text-cip-store-red")
	end

	scheduleEvent(function()
		var_0_0(arg_1_0, arg_1_1)
	end, 1000)
end

function HomeOffer.configure(arg_3_0, arg_3_1, arg_3_2, arg_3_3, arg_3_4, arg_3_5, arg_3_6, arg_3_7)
	if Offers.displayPanel then
		Offers.displayPanel:destroy()
	end

	Offers:stopAllEvents()

	Offers.displayPanel = g_ui.createWidget("HomePanel", StoreWindow.contentPanel)

	Offers.displayPanel:setId(arg_3_1)

	Offers.dailyPanel = Offers.displayPanel:recursiveGetChildById("discountOffersPanel")
	highlightWidget = Offers.displayPanel:recursiveGetChildById("borderImage")
	discountOffers = Offers.displayPanel:recursiveGetChildById("discountOffersLabel")

	highlightWidget:setImageShader("text_gold2")
	discountOffers:setImageShader("text_gold2")

	HomeOffer.offers = arg_3_2
	HomeOffer.scrolling = arg_3_3 * 1000
	HomeOffer.homePanel = arg_3_4
	HomeOffer.dailyReroll = arg_3_6
	HomeOffer.dailyOffers = arg_3_7
	Offers.reasons = arg_3_5
	Offers.reasons[#Offers.reasons + 1] = "You don't have money"

	HomeOffer:createOffers()

	HomeOffer.lastid = 0

	HomeOffer:configurePanels()

	if #HomeOffer.homePanel > 1 then
		Offers.displayPanel.prevBanner:setVisible(true)
		Offers.displayPanel.nextBanner:setVisible(true)
	end

	HomeOffer.event = cycleEvent(function()
		HomeOffer:configurePanels()
	end, HomeOffer.scrolling)

	if table.empty(HomeOffer.dailyOffers) then
		return
	end

	local var_3_0 = arg_3_7[1].expireTime

	var_0_0(Offers.dailyPanel.timerLabel, var_3_0)
	HomeOffer:createDailyOffers()

	function StoreWindow.contentPanel.onVisibilityChange(arg_5_0, arg_5_1)
		if arg_5_0:isVisible() and not table.empty(arg_3_7) then
			local var_5_0 = arg_3_7[1].expireTime

			var_0_0(Offers.dailyPanel.timerLabel, var_5_0)
		end
	end

	local var_3_1 = StoreWindow.contentPanel:recursiveGetChildById("discountRerollButton")

	if not var_3_1 then
		return
	end

	function var_3_1.onClick(arg_6_0)
		HomeOffer:onRerollDailyOffer(arg_6_0)
	end

	var_3_1:setEnabled(arg_3_6 <= Store.transferableCoins)
	var_3_1:setTooltip(string.format("Reroll offers for %d Elysera Coins", arg_3_6))
end

local function var_0_1(arg_7_0)
	if arg_7_0.itemId ~= 0 then
		return "ItemOffer"
	elseif arg_7_0.icon ~= "" then
		return "ImageOffer"
	elseif arg_7_0.offerType >= 1 and arg_7_0.offerType <= 4 then
		return "CreatureOffer"
	else
		return "ImageOffer"
	end
end

function HomeOffer.onRerollDailyOffer(arg_8_0, arg_8_1)
	if HomeOffer.dailyRerollWindow then
		HomeOffer.dailyRerollWindow:destroy()
	end

	StoreWindow:hide()

	local function var_8_0()
		HomeOffer.dailyRerollWindow:destroy()

		HomeOffer.dailyRerollWindow = nil

		g_client.setInputLockWidget(nil)
		g_game.buyStoreOffer(0, 11, "", 0, "")
	end

	local function var_8_1()
		HomeOffer.dailyRerollWindow:destroy()

		HomeOffer.dailyRerollWindow = nil

		StoreWindow:show()
		g_client.setInputLockWidget(StoreWindow)
	end

	local var_8_2 = string.format("Are you sure you want to reroll the daily offer for %d Elysera Coins?", HomeOffer.dailyReroll)

	HomeOffer.dailyRerollWindow = displayGeneralBox(tr("Confirm reroll"), tr(var_8_2), {
		{
			text = tr("Ok"),
			callback = var_8_0
		},
		{
			text = tr("Cancel"),
			callback = var_8_1
		}
	}, var_8_0, var_8_1)

	g_client.setInputLockWidget(HomeOffer.dailyRerollWindow)
end

function HomeOffer.createOffers(arg_11_0)
	local var_11_0 = Offers.displayPanel.mainOffers.offersPanel
	local var_11_1 = var_11_0:getLayout()

	if var_11_1 then
		var_11_1:disableUpdates()
	end

	var_11_0:destroyChildren()

	for iter_11_0, iter_11_1 in ipairs(HomeOffer.offers) do
		local var_11_2 = g_ui.createWidget(var_0_1(iter_11_1), Offers.displayPanel.mainOffers.offersPanel)

		var_11_2:setImageSource("/images/store/store-offer-box-home")
		var_11_2:setImageClip("0 0 254 82")
		var_11_2:setSize(tosize("254 82"))
		var_11_2:setId(iter_11_1.id)
		var_11_2.name:setText(" " .. iter_11_1.name)

		local var_11_3 = "$var-text-cip-color"

		if iter_11_1.state == OFFER_STATE_NEW then
			var_11_2.name:setColor("$var-text-cip-color-green")
			var_11_2.flag:setVisible(true)
			var_11_2.flag:setSize("78 78")
			var_11_2.flag:setImageSource("/images/store/new")

			var_11_3 = "$var-text-cip-color-green"
		elseif iter_11_1.state == OFFER_STATE_SALE then
			var_11_2.name:setColor("$var-text-cip-store-sale")
			var_11_2.flag:setVisible(true)
			var_11_2.flag:setSize("28 28")
			var_11_2.flag:setImageSource("/images/store/store-flag-sale")

			var_11_3 = "$var-text-cip-store-sale"
		elseif iter_11_1.state == OFFER_STATE_TIMED then
			var_11_2.name:setColor("$var-text-cip-store-timed")
			var_11_2.flag:setVisible(true)
			var_11_2.flag:setSize("10 15")
			var_11_2.flag:setImageSource("/images/store/store-flag-expires")

			var_11_3 = "$var-text-cip-store-timed"
		end

		function var_11_2.onHoverChange(arg_12_0, arg_12_1)
			if Offers.selectedWidget == var_11_2 then
				return
			end

			if arg_12_1 then
				var_11_2:setBorderWidth(2)
				var_11_2:setBorderColor("white")
			else
				var_11_2:setBorderWidth(0)
			end
		end

		function var_11_2.onClick()
			g_game.requestStoreOffers(SERVICE_OFFER_ID, "", iter_11_1.id)
		end

		if iter_11_1.icon ~= "" then
			local var_11_4 = var_11_2.image

			var_11_4.currentImageRequest = Store.currentRequest
			Store.imageRequests[Store.currentRequest] = var_11_4
			Store.currentRequest = Store.currentRequest + 1

			var_11_4:insertLuaCall("onDestroy")

			function var_11_4.onDestroy()
				Store.imageRequests[var_11_4.currentImageRequest] = nil
			end

			Store:downloadImage(var_11_4.currentImageRequest, "64/" .. iter_11_1.icon)
		elseif iter_11_1.itemId ~= 0 then
			var_11_2.item:setItemId(iter_11_1.itemId)
			var_11_2.item:hook()
		elseif iter_11_1.offerType == 1 then
			local var_11_5 = {
				type = iter_11_1.mountId
			}

			var_11_2.creature:setOutfit(var_11_5)

			local var_11_6 = Offers.mountScales[iter_11_1.mountId]

			if var_11_6 then
				var_11_2.creature:setForceCenter(false)
				var_11_2.creature:setScaleToFit(var_11_6.scale)
			end
		elseif iter_11_1.offerType == 2 then
			local var_11_7 = {
				addons = 3,
				type = iter_11_1.type,
				head = iter_11_1.head,
				body = iter_11_1.body,
				legs = iter_11_1.legs,
				feet = iter_11_1.feet
			}

			var_11_2.creature:setOutfit(var_11_7)
		end

		local var_11_8 = 0

		for iter_11_2 = #iter_11_1.offers, 1, -1 do
			local var_11_9 = iter_11_1.offers[iter_11_2]

			if var_11_9.coinType == COIN_TYPE_DEFAULT then
				if not Store.canPayOffer(COIN_TYPE_DEFAULT, var_11_9.price) then
					var_11_9.disabledReasons[#var_11_9.disabledReasons + 1] = {
						reasonId = #Offers.reasons
					}
				end
			elseif var_11_9.coinType == COIN_TYPE_TRANSFERABLE then
				if not Store.canPayOffer(COIN_TYPE_TRANSFERABLE, var_11_9.price) then
					var_11_9.disabledReasons[#var_11_9.disabledReasons + 1] = {
						reasonId = #Offers.reasons
					}
				end
			elseif var_11_9.coinType == COIN_TYPE_TOURNAMENT and Store.tournamentCoins < var_11_9.price then
				var_11_9.disabledReasons[#var_11_9.disabledReasons + 1] = {
					reasonId = #Offers.reasons
				}
			end

			for iter_11_3, iter_11_4 in pairs(var_11_9.disabledReasons) do
				var_11_9.disabledReason = string.format("%s* %s\n", var_11_9.disabledReason, Offers.reasons[iter_11_4.reasonId])
			end

			if var_11_9.disabledReason ~= "" then
				var_11_9.disabledReason = string.sub(var_11_9.disabledReason, 1, -2)
			end

			if var_11_8 == 0 then
				if var_11_9.price > 0 then
					var_11_2.price1:setText(formatMoney(var_11_9.price, ","))
				else
					var_11_2.price1:setText("Free")
				end

				if var_11_9.count > 1 then
					var_11_2.count1:setText(var_11_9.count .. "x")
					var_11_2.count1:setColor(var_11_3)
				else
					var_11_2.count1:setVisible(false)
				end

				if var_11_9.basePrice > 0 and var_11_9.basePrice ~= var_11_9.price then
					local var_11_10 = (var_11_9.price - var_11_9.basePrice) / var_11_9.basePrice * 100
					local var_11_11 = (var_11_9.saleValidUntilTimestamp - os.time()) / 86400 - 1

					var_11_2.priceOff:setVisible(true)
					var_11_2.priceOff:setText(formatMoney(var_11_9.basePrice, ","))
					var_11_2.priceOff:setTooltip(string.format("%d%%, %d d left", var_11_10, math.ceil(var_11_11)))
				end
			else
				var_11_2.price2:setVisible(true)

				if var_11_9.price > 0 then
					var_11_2.price2:setText(formatMoney(var_11_9.price, ","))
				else
					var_11_2.price2:setText("Free")
				end

				if var_11_9.count > 1 then
					var_11_2.count2:setVisible(true)
					var_11_2.count2:setText(var_11_9.count .. "x")
					var_11_2.count2:setColor(var_11_3)
				else
					var_11_2.count2:setVisible(false)
				end
			end

			if #var_11_9.disabledReasons > 0 then
				Offers:setDisableShader(var_11_2, var_11_9.disabledReason, false, iter_11_1.state)
			end

			var_11_8 = var_11_8 + 1
		end
	end

	if var_11_1 then
		var_11_1:enableUpdates()
		var_11_1:update()
	end
end

function HomeOffer.createDailyOffers(arg_15_0)
	local var_15_0 = Offers.dailyPanel.discountOffers:getLayout()

	if var_15_0 then
		var_15_0:disableUpdates()
	end

	for iter_15_0, iter_15_1 in ipairs(HomeOffer.dailyOffers) do
		local var_15_1 = g_ui.createWidget(var_0_1(iter_15_1), Offers.dailyPanel.discountOffers)

		var_15_1:setImageSource("/images/store/store-offer-box-home")
		var_15_1:setImageClip("0 0 254 82")
		var_15_1:setSize(tosize("254 82"))
		var_15_1:setId(iter_15_1.id)
		var_15_1.name:setText(" " .. iter_15_1.name)

		local var_15_2 = "$var-text-cip-color"

		if iter_15_1.state == OFFER_STATE_NEW then
			var_15_1.name:setColor("$var-text-cip-color-green")
			var_15_1.flag:setVisible(true)
			var_15_1.flag:setSize("78 78")
			var_15_1.flag:setImageSource("/images/store/new")

			var_15_2 = "$var-text-cip-color-green"
		elseif iter_15_1.state == OFFER_STATE_SALE then
			var_15_1.name:setColor("$var-text-cip-store-sale")
			var_15_1.flag:setVisible(true)
			var_15_1.flag:setImageSource("/images/store/store-flag-sale")

			var_15_2 = "$var-text-cip-store-sale"
		elseif iter_15_1.state == OFFER_STATE_TIMED then
			var_15_1.name:setColor("$var-text-cip-store-timed")
			var_15_1.flag:setVisible(true)
			var_15_1.flag:setSize("10 15")
			var_15_1.flag:setImageSource("/images/store/store-flag-expires")

			var_15_2 = "$var-text-cip-store-timed"
		end

		if iter_15_1.purchased then
			var_15_1.flag:setVisible(true)
			var_15_1.flag:setSize("78 78")
			var_15_1.flag:setImageSource("/images/store/sold")
		end

		function var_15_1.onHoverChange(arg_16_0, arg_16_1)
			if Offers.selectedWidget == var_15_1 then
				return
			end

			if arg_16_1 then
				var_15_1:setBorderWidth(2)
				var_15_1:setBorderColor("white")
			else
				var_15_1:setBorderWidth(0)
			end
		end

		function var_15_1.onClick()
			if var_15_1.grayHover:isVisible() then
				return
			end

			HomeOffer:processDailyOfferPurchase(iter_15_1.id)
		end

		if iter_15_1.icon ~= "" then
			local var_15_3 = var_15_1.image

			var_15_3.currentImageRequest = Store.currentRequest
			Store.imageRequests[Store.currentRequest] = var_15_3
			Store.currentRequest = Store.currentRequest + 1

			var_15_3:insertLuaCall("onDestroy")

			function var_15_3.onDestroy()
				Store.imageRequests[var_15_3.currentImageRequest] = nil
			end

			Store:downloadImage(var_15_3.currentImageRequest, "64/" .. iter_15_1.icon)
		elseif iter_15_1.itemId ~= 0 then
			var_15_1.item:setItemId(iter_15_1.itemId)
			var_15_1.item:hook()
		elseif iter_15_1.offerType == 1 then
			local var_15_4 = {
				type = iter_15_1.mountId
			}

			var_15_1.creature:setOutfit(var_15_4)

			local var_15_5 = Offers.mountScales[iter_15_1.mountId]

			if var_15_5 then
				var_15_1.creature:setForceCenter(false)
				var_15_1.creature:setScaleToFit(var_15_5.scale)
			end
		elseif iter_15_1.offerType == 2 then
			local var_15_6 = {
				addons = 3,
				type = iter_15_1.type,
				head = iter_15_1.head,
				body = iter_15_1.body,
				legs = iter_15_1.legs,
				feet = iter_15_1.feet
			}

			var_15_1.creature:setOutfit(var_15_6)
		end

		local var_15_7 = 0

		for iter_15_2 = #iter_15_1.offers, 1, -1 do
			local var_15_8 = iter_15_1.offers[iter_15_2]

			if var_15_8.coinType == COIN_TYPE_DEFAULT then
				if not Store.canPayOffer(COIN_TYPE_DEFAULT, iter_15_1.discountPrice) then
					var_15_8.disabledReasons[#var_15_8.disabledReasons + 1] = {
						reasonId = #Offers.reasons
					}
				end
			elseif var_15_8.coinType == COIN_TYPE_TRANSFERABLE and not Store.canPayOffer(COIN_TYPE_TRANSFERABLE, iter_15_1.discountPrice) then
				var_15_8.disabledReasons[#var_15_8.disabledReasons + 1] = {
					reasonId = #Offers.reasons
				}
			end

			for iter_15_3, iter_15_4 in pairs(var_15_8.disabledReasons) do
				var_15_8.disabledReason = string.format("%s* %s\n", var_15_8.disabledReason, Offers.reasons[iter_15_4.reasonId])
			end

			if var_15_8.disabledReason ~= "" then
				var_15_8.disabledReason = string.sub(var_15_8.disabledReason, 1, -2)
			end

			if iter_15_1.purchased then
				var_15_8.disabledReason = string.format("%s* %s\n", var_15_8.disabledReason, "You already bought this offer")
				var_15_8.disabledReasons[#var_15_8.disabledReasons + 1] = {
					reasonId = #Offers.reasons
				}
			end

			if var_15_7 == 0 then
				if iter_15_1.discountPrice > 0 then
					var_15_1.price1:setText(formatMoney(iter_15_1.discountPrice, ","))
				else
					var_15_1.price1:setText("Free")
				end

				if var_15_8.count > 1 then
					var_15_1.count1:setText(var_15_8.count .. "x")
					var_15_1.count1:setColor(var_15_2)
				else
					var_15_1.count1:setVisible(false)
				end

				if var_15_8.price > 0 and var_15_8.price ~= iter_15_1.discountPrice then
					var_15_1.priceOff:setVisible(true)
					var_15_1.priceOff:setText(formatMoney(var_15_8.price, ","))
				end
			else
				var_15_1.price2:setVisible(true)

				if iter_15_1.discountPrice > 0 then
					var_15_1.price2:setText(formatMoney(iter_15_1.discountPrice, ","))
				else
					var_15_1.price2:setText("Free")
				end

				if var_15_8.count > 1 then
					var_15_1.count2:setVisible(true)
					var_15_1.count2:setText(var_15_8.count .. "x")
					var_15_1.count2:setColor(var_15_2)
				else
					var_15_1.count2:setVisible(false)
				end
			end

			if #var_15_8.disabledReasons > 0 then
				Offers:setDisableShader(var_15_1, var_15_8.disabledReason, false, iter_15_1.state)
			end

			var_15_7 = var_15_7 + 1
		end
	end

	if var_15_0 then
		var_15_0:enableUpdates()
		var_15_0:update()
	end
end

function HomeOffer.configurePanels(arg_19_0)
	if #HomeOffer.homePanel <= HomeOffer.lastid then
		HomeOffer.lastid = 1
	else
		HomeOffer.lastid = HomeOffer.lastid + 1
	end

	local var_19_0 = HomeOffer.homePanel[HomeOffer.lastid]

	HTTP.downloadImage(Store.url .. var_19_0[1], function(arg_20_0, arg_20_1)
		if arg_20_1 or not Offers.displayPanel.banners then
			return
		end

		Offers.displayPanel.banners:setImageSource(arg_20_0)

		function Offers.displayPanel.banners.onClick()
			if var_19_0[2] == 2 then
				g_game.requestStoreOffers(2, var_19_0[3], 0)
			end
		end
	end)
end

function HomeOffer.showNextHomeBanner(arg_22_0)
	HomeOffer.lastid = HomeOffer.lastid + 1

	if HomeOffer.lastid > #HomeOffer.homePanel then
		HomeOffer.lastid = 1
	end

	local var_22_0 = HomeOffer.homePanel[HomeOffer.lastid]

	HTTP.downloadImage(Store.url .. var_22_0[1], function(arg_23_0, arg_23_1)
		if arg_23_1 or not Offers.displayPanel.banners then
			return
		end

		Offers.displayPanel.banners:setImageSource(arg_23_0)

		function Offers.displayPanel.banners.onClick()
			if var_22_0[2] == 2 then
				g_game.requestStoreOffers(2, var_22_0[3], 0)
			end
		end
	end)
end

function HomeOffer.showPrevHomeBanner(arg_25_0)
	HomeOffer.lastid = HomeOffer.lastid - 1

	if HomeOffer.lastid < 1 then
		HomeOffer.lastid = #HomeOffer.homePanel
	end

	local var_25_0 = HomeOffer.homePanel[HomeOffer.lastid]

	HTTP.downloadImage(Store.url .. var_25_0[1], function(arg_26_0, arg_26_1)
		if arg_26_1 or not Offers.displayPanel.banners then
			return
		end

		Offers.displayPanel.banners:setImageSource(arg_26_0)

		function Offers.displayPanel.banners.onClick()
			if var_25_0[2] == 2 then
				g_game.requestStoreOffers(2, var_25_0[3], 0)
			end
		end
	end)
end

function HomeOffer.getDailyOfferById(arg_28_0, arg_28_1)
	for iter_28_0, iter_28_1 in ipairs(HomeOffer.dailyOffers) do
		if iter_28_1.id == arg_28_1 then
			return iter_28_1
		end
	end

	return nil
end

function HomeOffer.processDailyOfferPurchase(arg_29_0, arg_29_1)
	local var_29_0 = arg_29_0:getDailyOfferById(arg_29_1)

	if not var_29_0 then
		return
	end

	if buyOfferWindow:isVisible() then
		return true
	end

	StoreWindow:hide()
	g_client.setInputLockWidget(nil)
	buyOfferWindow:show(true)
	g_client.setInputLockWidget(buyOfferWindow)
	buyOfferWindow.productWarning:setText(tr("Do you want to buy the daily offer \"%dx %s\"?", 1, var_29_0.name))
	buyOfferWindow.description.offerName:setText(tr("%dx %s", var_29_0.offers[1].count, var_29_0.name))
	buyOfferWindow.description.offerPrice:setText(tr("Price: %dx", var_29_0.discountPrice))
	buyOfferWindow.icon.creature:setOutfit({})
	buyOfferWindow.icon.image:setImageSource("")
	buyOfferWindow.icon.item:setItem(nil)
	buyOfferWindow:recursiveGetChildById("storeAskBeforeBuyingProducts"):setEnabled(false)

	local var_29_1 = var_29_0.coinType == COIN_TYPE_DEFAULT and "rubinotcoin" or "rubinotcointransferable"

	buyOfferWindow.description.coinType:setImageSource("/images/store/icon-" .. var_29_1)

	if var_29_0.icon ~= "" then
		local var_29_2 = buyOfferWindow.icon.image

		var_29_2.currentImageRequest = Store.currentRequest
		Store.imageRequests[Store.currentRequest] = var_29_2
		Store.currentRequest = Store.currentRequest + 1

		var_29_2:insertLuaCall("onDestroy")

		function var_29_2.onDestroy()
			Store.imageRequests[var_29_2.currentImageRequest] = nil
		end

		Store:downloadImage(var_29_2.currentImageRequest, "64/" .. var_29_0.icon)
	elseif var_29_0.itemId ~= 0 then
		buyOfferWindow.icon.item:setItemId(var_29_0.itemId)
	elseif var_29_0.offerType == 1 then
		local var_29_3 = {
			type = var_29_0.mountId
		}

		buyOfferWindow.icon.creature:setOutfit(var_29_3)

		local var_29_4 = Offers.mountScales[var_29_0.mountId]

		if var_29_4 then
			buyOfferWindow.icon.creature:setForceCenter(false)
			buyOfferWindow.icon.creature:setScaleToFit(var_29_4.scale)
		else
			buyOfferWindow.icon.creature:setScale(1)
		end
	elseif var_29_0.offerType == 2 then
		local var_29_5 = {
			addons = 3,
			type = var_29_0.type,
			head = var_29_0.head,
			body = var_29_0.body,
			legs = var_29_0.legs,
			feet = var_29_0.feet
		}

		buyOfferWindow.icon.creature:setOutfit(var_29_5)
	end

	function buyOfferWindow.okBuyButton.onClick()
		modules.game_store.onBuyOffer(buyOfferWindow.okBuyButton, var_29_0.id, 10, "", var_29_0.name)
	end
end

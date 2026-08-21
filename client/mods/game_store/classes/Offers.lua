if not Offers then
	Offers = {}
	Offers.__index = Offers
end

Offers.mountScales = {
	[2716] = {
		widgetSize = "128 128",
		scale = 0.99
	}
}
Offers.displayPanel = nil
Offers.redirect = nil
Offers.displayOffer = nil
Offers.offers = nil
Offers.currentFilter = ""
Offers.reasons = {}
Offers.selectedWidget = nil
Offers.preBuySelectedName = nil
Offers.event = nil
Offers.completePurchaseEvent = nil
Offers.gotoEvent = nil
Offers.coinCheck = nil
Offers.loadOffersEvent = nil
Offers.clientOffers = {}

-- ===== escala do item: tamanho NATIVO =====
--
-- O UIItem desenha o item num framebuffer e blita no retangulo de PADDING
-- (uiitem.cpp ~58, `releaseFrameBuffer(getPaddingRect())`), ou seja: estica para
-- caber, seja qual for o sprite. Com os tamanhos do .otui deles isso dava tres
-- escalas diferentes para o MESMO item na mesma loja:
--
--   lista de ofertas  64 - 2*14 = 36 px  (1,1x num item 1x1)
--   painel de detalhe 128 - 2*28 = 72 px (2,25x)
--   janela de compra  64 sem padding     (2x)
--
-- E ainda variava por item: um 2x2 (sprite de 64) saia MENOR que um 1x1 no mesmo
-- quadro. O engine deles nao estica -- desenha no tamanho nativo, medido no
-- print da loja do RubinOT: a Loot Pouch ocupa 31 px no quadro de 130, 1:1.
--
-- Aqui o mesmo efeito sai calculando o padding a partir do proprio item.
local function fitItemNative(widget)
	if not widget then
		return
	end

	local item = widget:getItem()
	local exact = item and item:getExactSize() or 32

	if exact < 32 then
		exact = 32
	end

	local size = math.min(widget:getWidth(), widget:getHeight())
	local padding = math.max(0, math.floor((size - exact) / 2))

	widget:setPadding(padding)
end

-- ===== escala do icone PNG: tambem NATIVO =====
--
-- Mesma historia do item, do outro lado: o codigo deles fixava
-- `setImageSize("126 126")` no preview e o PNG do icone (Dust.png e' 32x32)
-- saia esticado 4x -- gigante ao lado de um Exalted Core, que o fitItemNative
-- desenha nos 32 px nativos. Aqui o PNG e' desenhado no tamanho da textura,
-- centralizado na moldura (e so' encolhe se for MAIOR que ela).
function Offers.fitImageNative(widget)
	if not widget then
		return
	end

	local texW, texH = widget:getImageTextureWidth(), widget:getImageTextureHeight()

	if not texW or texW <= 0 or texH <= 0 then
		return
	end

	local boxW, boxH = widget:getWidth(), widget:getHeight()
	local w, h = texW, texH

	if boxW > 0 and boxH > 0 and (w > boxW or h > boxH) then
		local scale = math.min(boxW / w, boxH / h)

		w = math.max(1, math.floor(w * scale))
		h = math.max(1, math.floor(h * scale))
	end

	widget:setImageRect({
		x = math.max(0, math.floor((boxW - w) / 2)),
		y = math.max(0, math.floor((boxH - h) / 2)),
		width = w,
		height = h
	})
end

function Offers.stopAllEvents(arg_1_0)
	if HomeOffer.event then
		HomeOffer.event:cancel()
	end

	if Offers.gotoEvent then
		Offers.gotoEvent:cancel()
	end

	if Offers.coinCheck then
		Offers.coinCheck:cancel()
	end
end

function Offers.configure(arg_2_0, arg_2_1, arg_2_2, arg_2_3, arg_2_4, arg_2_5, arg_2_6, arg_2_7)
	if Offers.displayPanel then
		Offers.displayPanel:destroy()

		Offers.displayPanel = nil
	end

	Offers:stopAllEvents()

	Offers.displayPanel = g_ui.createWidget("GeneralOffersPanel", StoreWindow.contentPanel)

	Offers.displayPanel:setId(arg_2_1)

	Offers.offers = arg_2_2
	Offers.redirect = arg_2_3

	Offers.displayPanel.optionsMaped.customOptions:clearOptions()
	Offers.displayPanel.optionsMaped.customOptions:addOption("Show All")

	for iter_2_0, iter_2_1 in pairs(arg_2_5) do
		Offers.displayPanel.optionsMaped.customOptions:addOption(iter_2_1)
	end

	Offers.displayPanel.optionsMaped.customOptions:setCurrentOption(arg_2_6 ~= "" and "" or "Show All")

	Offers.currentFilter = arg_2_6
	Offers.reasons = arg_2_7
	Offers.reasons[#Offers.reasons + 1] = "You don't have money"
	Offers.clientOffers = {}

	Offers:checkOrder(nil, arg_2_4, arg_2_6)
end

function Offers.checkOrder(arg_3_0, arg_3_1, arg_3_2, arg_3_3)
	Offers.displayOffer = Offers.offers

	if not Offers.displayOffer then
		return Offers:refreshOffers(Offers.displayOffer, Offers.redirect, arg_3_3)
	end

	if arg_3_2 == 1 then
		table.sort(Offers.displayOffer, function(arg_4_0, arg_4_1)
			return arg_4_0.TimesBought < arg_4_1.TimesBought
		end)
	elseif arg_3_2 == 2 then
		table.sort(Offers.displayOffer, function(arg_5_0, arg_5_1)
			return arg_5_0.name:upper() < arg_5_1.name:upper()
		end)
	end

	Offers:refreshOffers(Offers.displayOffer, Offers.redirect, arg_3_3)
end

local function var_0_0(arg_6_0)
	if arg_6_0.itemId ~= 0 then
		return "ItemOffer"
	elseif arg_6_0.icon ~= "" then
		return "ImageOffer"
	elseif arg_6_0.offerType >= 1 and arg_6_0.offerType <= 4 then
		return "CreatureOffer"
	else
		return "ImageOffer"
	end
end

function calldescription(arg_7_0)
	if Offers.event then
		Offers.event:cancel()
	end

	Offers.event = scheduleEvent(function()
		g_game.doThing(false)
		g_game.requestOfferDescription(arg_7_0)
		g_game.doThing(true)
	end, Store.displayDescription)
end

function Offers.refreshOffers(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	if not arg_9_1 or not Offers.displayPanel then
		return
	end

	if offerCheckBox then
		offerCheckBox:destroy()
	end

	offerCheckBox:clearSelected()

	local var_9_0 = Offers.displayPanel:recursiveGetChildById("offers")

	if not var_9_0 then
		return
	end

	var_9_0:destroyChildren()

	if Offers.coinCheck then
		Offers.coinCheck:cancel()
	end

	if Offers.loadOffersEvent then
		removeEvent(Offers.loadOffersEvent)
	end

	Offers.loadOffersEvent = scheduleEvent(function()
		local var_10_0 = var_9_0:getLayout()

		if var_10_0 then
			var_10_0:disableUpdates()
		end

		local var_10_1 = 0

		for iter_10_0, iter_10_1 in ipairs(arg_9_1) do
			if Offers.currentFilter ~= "" and string.lower(Offers.currentFilter) ~= string.lower(iter_10_1.filter) then
				-- block empty
			else
				local var_10_2 = g_ui.createWidget(var_0_0(iter_10_1), var_9_0)

				var_10_2:setId(iter_10_1.id)
				var_10_2.name:setText(iter_10_1.name)

				Offers.clientOffers[iter_10_1.id] = ""

				local var_10_3 = ""

				if iter_10_1.state == OFFER_STATE_NEW then
					var_10_2.name:setColor("$var-text-cip-color-green")
					var_10_2.flag:setVisible(true)
					var_10_2.flag:setSize("78 78")
					var_10_2.flag:setImageSource("/images/store/new")

					var_10_3 = "$var-text-cip-color-green"
				elseif iter_10_1.state == OFFER_STATE_SALE then
					var_10_2.name:setColor("$var-text-cip-store-sale")
					var_10_2.flag:setVisible(true)
					var_10_2.flag:setSize("28 28")
					var_10_2.flag:setImageSource("/images/store/store-flag-sale")

					var_10_3 = "$var-text-cip-store-sale"
				elseif iter_10_1.state == OFFER_STATE_TIMED then
					var_10_2.name:setColor("$var-text-cip-store-timed")
					var_10_2.flag:setVisible(true)
					var_10_2.flag:setSize("10 15")
					var_10_2.flag:setImageSource("/images/store/store-flag-expires")

					var_10_3 = "$var-text-cip-store-timed"
				end

				if var_10_1 == 0 then
					function var_10_2.onClick()
						calldescription(iter_10_1.id)
					end
				end

				if iter_10_1.icon ~= "" then
					local var_10_4 = var_10_2.image

					var_10_4.currentImageRequest = Store.currentRequest
					Store.imageRequests[Store.currentRequest] = var_10_4
					Store.currentRequest = Store.currentRequest + 1

					var_10_4:insertLuaCall("onDestroy")

					function var_10_4.onDestroy()
						Store.imageRequests[var_10_4.currentImageRequest] = nil
					end

					Store:downloadImage(var_10_4.currentImageRequest, "64/" .. iter_10_1.icon)
				elseif iter_10_1.itemId ~= 0 then
					var_10_2.item:setItemId(iter_10_1.itemId)
					fitItemNative(var_10_2.item)
					var_10_2.item:hook()
				elseif iter_10_1.offerType == CATEGORY_MOUNT then
					local var_10_5 = {
						type = iter_10_1.mountId
					}

					var_10_2.creature:setOutfit(var_10_5)

					local var_10_6 = Offers.mountScales[iter_10_1.mountId]

					if var_10_6 then
						var_10_2.creature:setForceCenter(false)
						var_10_2.creature:setScaleToFit(var_10_6.scale)
					end
				elseif iter_10_1.offerType == CATEGORY_OUTFIT then
					local var_10_7 = {
						addons = 3,
						type = iter_10_1.type,
						head = iter_10_1.head,
						body = iter_10_1.body,
						legs = iter_10_1.legs,
						feet = iter_10_1.feet
					}

					var_10_2.creature:setOutfit(var_10_7)
				elseif iter_10_1.offerType == CATEGORY_HIRELING then
					local var_10_8 = {
						addons = 3,
						type = iter_10_1.maleOutfit,
						head = iter_10_1.head,
						body = iter_10_1.body,
						legs = iter_10_1.legs,
						feet = iter_10_1.feet
					}

					var_10_2.creature:setOutfit(var_10_8)
				end

				local var_10_9 = false
				local var_10_10 = 0

				for iter_10_2 = #iter_10_1.offers, 1, -1 do
					local var_10_11 = iter_10_1.offers[iter_10_2]

					if var_10_11.id == arg_9_2 then
						var_10_9 = true
					end

					if iter_10_1.state == OFFER_STATE_SALE then
						local var_10_12 = math.floor((var_10_11.saleValidUntilTimestamp - os.time()) / 86400)

						Offers.clientOffers[iter_10_1.id] = string.format("<font color=\"#ECAC46\">{star} Valid until %s{star} %d days left<br /></font>", os.date("%Y-%m-%d, %X", var_10_11.saleValidUntilTimestamp), var_10_12)
					end

					local var_10_13 = #Offers.reasons

					if var_10_11.coinType == COIN_TYPE_DEFAULT then
						if not Store.canPayOffer(COIN_TYPE_DEFAULT, var_10_11.price) then
							var_10_11.disabledReasons[#var_10_11.disabledReasons + 1] = {
								reasonId = #Offers.reasons
							}

							var_10_2:getChildById("price" .. iter_10_2):setColor("$var-text-cip-store-red")

							var_10_2.coinCheck = true
						end
					elseif var_10_11.coinType == COIN_TYPE_TRANSFERABLE then
						if not Store.canPayOffer(COIN_TYPE_TRANSFERABLE, var_10_11.price) then
							var_10_11.disabledReasons[#var_10_11.disabledReasons + 1] = {
								reasonId = #Offers.reasons
							}

							local var_10_14 = iter_10_2 == 2 and 1 or 2

							var_10_2:getChildById("price" .. var_10_14):setColor("$var-text-cip-store-red")

							var_10_2.coinCheck = true
						end
					elseif var_10_11.coinType == COIN_TYPE_TOURNAMENT and Store.tournamentCoins < var_10_11.price then
						var_10_11.disabledReasons[#var_10_11.disabledReasons + 1] = {
							reasonId = #Offers.reasons
						}

						var_10_2:getChildById("price" .. iter_10_2):setColor("$var-text-cip-store-red")

						var_10_2.coinCheck = true
					end

					local var_10_15 = false

					for iter_10_3, iter_10_4 in pairs(var_10_11.disabledReasons) do
						if var_10_13 ~= iter_10_4.reasonId then
							var_10_15 = true
						end

						var_10_11.disabledReason = string.format("%s%s %s\n", var_10_11.disabledReason, string.char(149), Offers.reasons[iter_10_4.reasonId])
					end

					if var_10_11.disabledReason ~= "" then
						var_10_11.disabledReason = string.sub(var_10_11.disabledReason, 1, -2)
					end

					if var_10_10 == 0 then
						if var_10_11.price > 0 then
							var_10_2.price1:setText(formatMoney(var_10_11.price, ","))
						else
							var_10_2.price1:setText("Free")
						end

						if var_10_11.count > 1 or #iter_10_1.offers > 1 then
							var_10_2.count1:setText(var_10_11.count .. "x")

							if not string.empty(var_10_3) then
								var_10_2.count1:setColor(var_10_3)
							end
						else
							var_10_2.count1:setVisible(false)
						end

						if var_10_11.basePrice > 0 and var_10_11.basePrice ~= var_10_11.price then
							local var_10_16 = (var_10_11.price - var_10_11.basePrice) / var_10_11.basePrice * 100
							local var_10_17 = (var_10_11.saleValidUntilTimestamp - os.time()) / 86400 - 1

							var_10_2.priceOff:setVisible(true)
							var_10_2.priceOff:setText(formatMoney(var_10_11.basePrice, ","))
							var_10_2.priceOff:setTooltip(string.format("%d%%, %d d left", var_10_16, math.ceil(var_10_17)))
						end
					else
						var_10_2.price2:setVisible(true)

						if var_10_11.price == 0 then
							var_10_2.price2:setText("Free")
						else
							var_10_2.price2:setText(formatMoney(var_10_11.price, ","))
						end

						if var_10_11.count > 1 or #iter_10_1.offers > 1 then
							var_10_2.count2:setVisible(true)
							var_10_2.count2:setText(var_10_11.count .. "x")

							if not string.empty(var_10_3) then
								var_10_2.count2:setColor(var_10_3)
							end
						else
							var_10_2.count2:setVisible(false)
						end
					end

					if #var_10_11.disabledReasons > 0 and var_10_15 then
						Offers:setDisableShader(var_10_2, var_10_11.disabledReason, false, iter_10_1.state)
					end

					if var_10_11.coinType == COIN_TYPE_TRANSFERABLE then
						var_10_2:setImageClip("0 " .. var_10_10 * 80 .. " 240 82")
					else
						var_10_2:setImageClip("0 " .. var_10_10 * 80 + 159 .. " 240 82")
					end

					var_10_10 = var_10_10 + 1
				end

				var_10_2.offer = iter_10_1

				offerCheckBox:addWidget(var_10_2)

				if arg_9_2 == 0 and iter_10_0 == 1 then
					Offers.step = var_10_1

					var_10_2:focus()
					offerCheckBox:selectWidget(var_10_2)

					Offers.gotoEvent = scheduleEvent(function()
						Offers:gotoRedirect()
					end, 300)

					calldescription(iter_10_1.id)
				elseif var_10_9 then
					Offers.step = var_10_1

					var_10_2:focus()

					Offers.gotoEvent = scheduleEvent(function()
						Offers:gotoRedirect()
					end, 300)

					offerCheckBox:selectWidget(var_10_2)
					calldescription(iter_10_1.id)
				end

				var_10_1 = var_10_1 + 1
			end
		end

		if var_10_0 then
			var_10_0:enableUpdates()
			var_10_0:update()
		end

		Offers:checkOfferValue()

		if Offers.preBuySelectedName then
			for iter_10_5, iter_10_6 in pairs(var_9_0:getChildren()) do
				if iter_10_6.name:getText() == Offers.preBuySelectedName then
					Offers:onSelectionOffer(nil, iter_10_6)
				end
			end
		end

		Offers.preBuySelectedName = nil
	end, 100)
end

function Offers.gotoRedirect(arg_15_0)
	if not Offers.displayPanel or Offers.displayPanel:getId() == "Home" then
		return
	end

	if not Offers.displayPanel.offerListScrollBar then
		return
	end

	local var_15_0 = Offers.displayPanel.offerListScrollBar

	if var_15_0 then
		var_15_0:setValue(Offers.step * 80)
	end
end

function Offers.setDisableShader(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4)
	arg_16_1.grayHover:setVisible(not arg_16_3)

	if arg_16_1.image then
		arg_16_1.image:setImageShader("image_disabled")
	end

	if not arg_16_3 then
		local var_16_0 = "$var-text-cip-store-disabled"

		if arg_16_4 == OFFER_STATE_NEW then
			var_16_0 = "$var-text-cip-color-green-disabled"
		elseif arg_16_4 == OFFER_STATE_SALE then
			var_16_0 = "$var-text-cip-store-sale-disabled"
		elseif arg_16_4 == OFFER_STATE_TIMED then
			var_16_0 = "$var-text-cip-store-timed-disabled"
		end

		arg_16_1.name:setColor(var_16_0)

		local var_16_1 = not string.find(arg_16_2, "You don't have money") and "$var-text-cip-store-disabled" or "$var-text-cip-store-red-disabled"

		arg_16_1.price1:setColor(var_16_1)
		arg_16_1.price2:setColor(var_16_1)
		arg_16_1.count1:setColor(var_16_0)
		arg_16_1.count2:setColor(var_16_0)
	end
end

function Offers.refreshOptions(arg_17_0, arg_17_1, arg_17_2)
	local var_17_0 = arg_17_2.text

	if var_17_0 == "Show All" then
		var_17_0 = ""
	end

	if var_17_0 == Offers.currentFilter then
		return
	end

	Offers.currentFilter = var_17_0

	Offers:refreshOffers(Offers.displayOffer, Offers.redirect, Offers.currentFilter)
end

function Offers.onSelectionOffer(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	if Offers.selectedWidget then
		Offers.selectedWidget:setBorderWidth(0)
	end

	local var_18_0 = Offers.selectedWidget and Offers.selectedWidget

	Offers.selectedWidget = arg_18_2

	if not arg_18_2 or not Offers.displayPanel.offerName then
		return
	end

	Offers.selectedWidget:setBorderWidth(2)
	Offers.selectedWidget:setBorderColor("#FFFFFF")
	Offers.displayPanel.offerName:setText(arg_18_2.name:getText())
	Offers.displayPanel.infopanel.outfit:setCreature(nil)
	Offers.displayPanel.infopanel.item:setItem(nil)
	Offers.displayPanel.infopanel.image:setImageSource("")

	local var_18_1 = Offers.selectedWidget.offer

	calldescription(var_18_1.id)

	if var_18_1.icon ~= "" then
		local var_18_2 = Offers.displayPanel.infopanel.image

		var_18_2.currentImageRequest = Store.currentRequest
		Store.imageRequests[Store.currentRequest] = var_18_2.image
		Store.currentRequest = Store.currentRequest + 1

		var_18_2:insertLuaCall("onDestroy")

		function var_18_2.onDestroy()
			Store.imageRequests[var_18_2.currentImageRequest] = nil
		end

		if arg_18_2.image.imagePath then
			var_18_2:setImageSmooth(false)
			var_18_2:setImageSource(arg_18_2.image.imagePath)
			Offers.fitImageNative(var_18_2)
		else
			Store:downloadImage(var_18_2.currentImageRequest, "64/" .. var_18_1.icon)
		end
	elseif var_18_1.itemId ~= 0 then
		local var_18_3 = Offers.displayPanel.infopanel.item

		var_18_3:setItemId(var_18_1.itemId)
		fitItemNative(var_18_3)
		var_18_3:hook()
	elseif var_18_1.offerType == CATEGORY_MOUNT then
		local var_18_4 = {
			type = var_18_1.mountId
		}

		Offers.displayPanel.infopanel.outfit:setOutfit(var_18_4)

		local var_18_5 = Offers.mountScales[var_18_1.mountId]

		if var_18_5 then
			Offers.displayPanel.infopanel.outfit:setScaleToFit(var_18_5.scale)
			Offers.displayPanel.infopanel.outfit:setSize(tosize(var_18_5.widgetSize))
		else
			Offers.displayPanel.infopanel.outfit:setScale(1)
			Offers.displayPanel.infopanel.outfit:setMarginTop(0)
		end
	elseif var_18_1.offerType == CATEGORY_OUTFIT then
		local var_18_6 = {
			addons = 3,
			type = var_18_1.type,
			head = var_18_1.head,
			body = var_18_1.body,
			legs = var_18_1.legs,
			feet = var_18_1.feet
		}

		Offers.displayPanel.infopanel.outfit:setOutfit(var_18_6)
	elseif var_18_1.offerType == CATEGORY_HIRELING then
		local var_18_7 = {
			addons = 3,
			type = var_18_1.maleOutfit,
			head = var_18_1.head,
			body = var_18_1.body,
			legs = var_18_1.legs,
			feet = var_18_1.feet
		}

		Offers.displayPanel.infopanel.outfit:setOutfit(var_18_7)
	end

	if var_18_1.offers[1].count > 1 then
		Offers.displayPanel.buy1:setText("Buy " .. var_18_1.offers[1].count)
	else
		Offers.displayPanel.buy1:setText("Buy")
	end

	if var_18_1.tryMode ~= 0 then
		Offers.displayPanel.tryOn:setVisible(true)

		function Offers.displayPanel.tryOn.onClick()
			g_client.setInputLockWidget(nil)
			StoreWindow:hide()

			local var_20_0 = 0

			if var_18_1.maleOutfit ~= 0 then
				var_20_0 = var_18_1.maleOutfit
				var_18_1.tryMode = 3
			elseif var_18_1.mountId ~= 0 then
				var_20_0 = var_18_1.mountId
			elseif var_18_1.type ~= 0 then
				var_20_0 = var_18_1.type
			end

			g_game.requestOutfit(var_18_1.tryMode, var_20_0)
		end
	else
		Offers.displayPanel.tryOn:setVisible(false)
	end

	local var_18_8 = false

	Offers.displayPanel.buy1:setImageSource("/images/store/buybutton")
	Offers.displayPanel.buy1:setOn(true)
	Offers.displayPanel.buy1:setTooltip("")
	Offers.displayPanel.buy2:setTooltip("")
	Offers.displayPanel.price1.price:setColor("$var-text-cip-color")
	Offers.displayPanel.price2.price:setColor("$var-text-cip-color")

	if var_18_1.offers[1].disabledReason ~= "" then
		function Offers.displayPanel.buy1.onClick()
			return
		end

		local var_18_9 = {}

		setStringColor(var_18_9, "The product is not available for this character:\n", "$var-text-cip-store-red")
		setStringColor(var_18_9, var_18_1.offers[1].disabledReason, "$var-text-cip-store-red")
		Offers.displayPanel.buy1:setTooltip(var_18_9)
		Offers.displayPanel.buy1:setImageSource("/images/store/buybutton")
		Offers.displayPanel.buy1:setOn(false)

		if string.find(var_18_1.offers[1].disabledReason, "You don't have money") then
			Offers.displayPanel.price1.price:setColor("$var-text-cip-store-red")
		end

		var_18_8 = true
	else
		function Offers.displayPanel.buy1.onClick()
			if Offers.displayPanel.buy1:isOn() then
				buyStoreOffer(var_18_1, var_18_1.offers[1])
			end
		end
	end

	if var_18_1.RequiresConfiguration == 1 then
		Offers.displayPanel.buy1:setText(tr("Configure"))
	end

	if var_18_1.offers[1].price > 0 then
		Offers.displayPanel.price1.price:setText(formatMoney(var_18_1.offers[1].price, ","))
	else
		Offers.displayPanel.price1.price:setText("Free")
	end

	Offers.displayPanel.price1.image:setImageSource(var_18_1.offers[1].coinType ~= COIN_TYPE_TRANSFERABLE and "/images/store/icon-rubinotcoin" or "/images/store/icon-rubinotcointransferable")

	if var_18_1.offers[1].basePrice > 0 and var_18_1.offers[1].basePrice ~= var_18_1.offers[1].price then
		local var_18_10 = (var_18_1.offers[1].price - var_18_1.offers[1].basePrice) / var_18_1.offers[1].basePrice * 100
		local var_18_11 = (var_18_1.offers[1].saleValidUntilTimestamp - os.time()) / 86400 - 1
		local var_18_12 = Offers.displayPanel.price1.priceOff

		var_18_12:setVisible(true)

		if var_18_12:isVisible() then
			Offers.displayPanel.price1.image:setMarginLeft(45)
		end

		Offers.displayPanel.price1.priceOff:setText(formatMoney(var_18_1.offers[1].basePrice, ","))
		Offers.displayPanel.price1.priceOff:setTooltip(string.format("%d%%, %d d left", var_18_10, math.ceil(var_18_11)))
	else
		Offers.displayPanel.price1.priceOff:setVisible(false)
	end

	if #var_18_1.offers > 1 then
		Offers.displayPanel.buy2:setVisible(true)
		Offers.displayPanel.price2:setVisible(true)
		Offers.displayPanel.buy2:setText("Buy " .. var_18_1.offers[2].count)

		if var_18_1.offers[2].price > 0 then
			Offers.displayPanel.price2.price:setText(formatMoney(var_18_1.offers[2].price, ","))
		else
			Offers.displayPanel.price2.price:setText("Free")
		end

		Offers.displayPanel.price2.image:setImageSource(var_18_1.offers[2].coinType ~= COIN_TYPE_TRANSFERABLE and "/images/store/icon-rubinotcoin" or "/images/store/icon-rubinotcointransferable")
		Offers.displayPanel.buy2:setImageSource("/images/store/buybutton")
		Offers.displayPanel.buy2:setOn(true)

		if var_18_1.offers[2].disabledReason ~= "" then
			function Offers.displayPanel.buy2.onClick()
				return
			end

			local var_18_13 = {}

			setStringColor(var_18_13, "The product is not available for this character:\n", "$var-text-cip-store-red")
			setStringColor(var_18_13, var_18_1.offers[2].disabledReason, "$var-text-cip-store-red")
			Offers.displayPanel.buy2:setOn(false)
			Offers.displayPanel.buy2:setTooltip(var_18_13)

			if string.find(var_18_1.offers[2].disabledReason, "You don't have money") then
				Offers.displayPanel.price2.price:setColor("$var-text-cip-store-red")
			end

			var_18_8 = true
		else
			function Offers.displayPanel.buy2.onClick()
				if Offers.displayPanel.buy2:isOn() then
					buyStoreOffer(var_18_1, var_18_1.offers[2])
				end
			end
		end
	else
		Offers.displayPanel.buy2:setVisible(false)
		Offers.displayPanel.price2:setVisible(false)
	end

	if var_18_8 then
		Offers.displayPanel.description.error:setText("The product is currently not available\nfor this character. See the Buy button\ntooltip for details.\n ")
		Offers.displayPanel.description.error:setHeight(60)
		Offers.displayPanel.description.error:setVisible(true)
	else
		Offers.displayPanel.description.error:setText("")
		Offers.displayPanel.description.error:setHeight(0)
		Offers.displayPanel.description.error:setVisible(false)
	end

	Offers.displayPanel.description.image:setHeight(600)
	Offers.displayPanel.description.package:destroyChildren()
	Offers.displayPanel.description.package:setHeight(20)

	if #var_18_1.bundles > 0 then
		Offers.displayPanel.description.image:setHeight(500)

		local var_18_14 = 0

		g_ui.createWidget("PackageLabel", Offers.displayPanel.description.package)

		local var_18_15 = 30

		for iter_18_0, iter_18_1 in pairs(var_18_1.bundles) do
			var_18_15 = var_18_15 + 64

			if iter_18_1.offerType == 3 then
				local var_18_16 = g_ui.createWidget("CreatureLabel", Offers.displayPanel.description.package)

				var_18_16.creature:setOutfit({
					auxType = iter_18_1.itemId
				})
				var_18_16.name:setText(iter_18_1.name)
			elseif iter_18_1.offerType == 1 then
				local var_18_17 = g_ui.createWidget("CreatureLabel", Offers.displayPanel.description.package)

				var_18_17.creature:setOutfit({
					type = iter_18_1.mountId
				})
				var_18_17.name:setText(iter_18_1.name)
			elseif iter_18_1.offerType == 2 then
				local var_18_18 = g_ui.createWidget("CreatureLabel", Offers.displayPanel.description.package)

				var_18_18.creature:setOutfit({
					addons = 3,
					type = iter_18_1.type,
					head = iter_18_1.head,
					body = iter_18_1.body,
					legs = iter_18_1.legs,
					feet = iter_18_1.feet
				})
				var_18_18.name:setText(iter_18_1.name)
			end
		end

		Offers.displayPanel.description.package:setHeight(var_18_15)
	end

	local var_18_19 = var_18_1.internalType == 37 or var_18_1.internalType == 43

	Offers.displayPanel:recursiveGetChildById("goldPriceRow"):setVisible(false)
	Offers.displayPanel:recursiveGetChildById("worldTransferLabel"):setVisible(var_18_19)
	Offers.displayPanel:recursiveGetChildById("worldTransferCombo"):setVisible(var_18_19)

	if var_18_0 and var_18_0.offer and (var_18_0.offer.internalType == 37 or var_18_0.offer.internalType == 43) then
		var_18_0:recursiveGetChildById("price1"):setText("Variable")
	end

	if var_18_19 then
		local var_18_20 = var_18_1.offers[1].price == 0 and "Free" or "Variable"
		local var_18_21 = string.empty(var_18_1.offers[1].disabledReason)
		local var_18_22 = Offers.displayPanel:recursiveGetChildById("worldTransferCombo")

		var_18_22:clearOptions()
		var_18_22:addOption("Select a World")
		var_18_22:setEnabled(var_18_1.nextTransferTime < os.time() and var_18_21)

		local var_18_23 = Store.transferableCoins < var_18_1.offers[1].price

		coinColor = var_18_23 and "$var-text-cip-store-red" or "$var-text-cip-color"

		if var_18_23 then
			coinColor = Offers.selectedWidget.grayHover:isVisible() and "$var-text-cip-store-red-disabled" or "$var-text-cip-store-red"
		end

		Offers.displayPanel.buy1:setOn(false)
		Offers.selectedWidget:recursiveGetChildById("price1"):setText(var_18_20)
		Offers.selectedWidget:recursiveGetChildById("price1"):setColor(coinColor)

		if var_18_1.nextTransferTime < os.time() and var_18_21 then
			function Offers.displayPanel.buy1.onClick()
				if Offers.displayPanel.buy1:isOn() then
					buyStoreOffer(var_18_1, Offers.selectedWidget.offer.offers[1], var_18_22:getCurrentOption().text)
				end
			end

			function var_18_22.onOptionChange(arg_26_0)
				if arg_26_0:getText() == "Select a World" and not table.empty(var_18_1.availableWorlds) then
					var_18_22:setOption(var_18_1.availableWorlds[1].world)
				end

				g_game.sendWorldTransferSelectionChange(arg_26_0:getText())
			end

			for iter_18_2, iter_18_3 in pairs(var_18_1.availableWorlds) do
				var_18_22:addOption(iter_18_3.world)
			end
		end
	end

	local var_18_24 = Offers.displayPanel.buy1

	if var_18_1.nextTransferTime > os.time() then
		var_18_24:setTimer(var_18_1.nextTransferTime, "00:00:00")
		var_18_24:setFont("$var-cip-font")
	else
		var_18_24:clearTimer()
		var_18_24:setFont("cipsoftFont")
	end
end

function Offers.configureDescription(arg_27_0, arg_27_1, arg_27_2)
	if not arg_27_2 or not Offers.clientOffers[arg_27_1] then
		return true
	end

	local var_27_0 = Offers.displayPanel:recursiveGetChildById("description")

	if not var_27_0 or not var_27_0.image then
		return
	end

	if Offers.clientOffers[arg_27_1] ~= "" then
		arg_27_2 = Offers.clientOffers[arg_27_1] .. "\n" .. arg_27_2
	end

	local var_27_1 = string.gsub(arg_27_2, "\n", "<br/>")
	local var_27_2 = string.gsub(var_27_1, "<br>", "<br/>")
	local var_27_3 = string.gsub(var_27_2, "{info}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_1.png\"  width=\"13\" height=\"13\" />")
	local var_27_4 = string.gsub(var_27_3, "{character}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_2.png\" width=\"13\" height=\"13\" />only usable by purchasing character")
	local var_27_5 = string.gsub(var_27_4, "{activated}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_11.png\"  width=\"13\" height=\"13\" />activated at purchase")
	local var_27_6 = string.gsub(var_27_5, "{useicon}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_14.png\"  width=\"13\" height=\"13\" />")
	local var_27_7 = string.gsub(var_27_6, "{limit|(%d+)}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_7.png\"  width=\"13\" height=\"13\" />maximum amount that can be owned by character: %1")
	local var_27_8 = string.gsub(var_27_7, "{house}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_6.png\"  width=\"13\" height=\"13\" />can only be unwrapped in a house owned by the purchasing character")
	local var_27_9 = string.gsub(var_27_8, "{box}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_4.png\"  width=\"13\" height=\"13\" />comes in a box which can only be unwrapped by purchasing character")
	local var_27_10 = string.gsub(var_27_9, "{storeinbox}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_5.png\"  width=\"13\" height=\"13\" />will be sent to your Store inbox and can only be stored there and in depot box")
	local var_27_11 = string.gsub(var_27_10, "{usablebyallicon}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_3.png\"  width=\"13\" height=\"13\" />")
	local var_27_12 = string.gsub(var_27_11, "{backtoinbox}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_8.png\"  width=\"13\" height=\"13\" />will be wrapped back and sent to inbox if the purchasing character is no longer the house owner")
	local var_27_13 = string.gsub(var_27_12, "{storeinboxicon}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_8.png\"  width=\"13\" height=\"13\" />")
	local var_27_14 = string.gsub(var_27_13, "{capacity}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_13.png\"  width=\"13\" height=\"13\" /><i>cannot be purchased if capacity is exceeded</i>")
	local var_27_15 = string.gsub(var_27_14, "{speedboost}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_10.png\"  width=\"13\" height=\"13\" />provides character with a speed boost")
	local var_27_16 = string.gsub(var_27_15, "{battlesign}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_12.png\"  width=\"13\" height=\"13\" />cannot be purchased by characters with protection zone block or battle sign")
	local var_27_17 = string.gsub(var_27_16, "{once}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_7.png\"  width=\"13\" height=\"13\" />can only be purchased once")
	local var_27_18 = string.gsub(var_27_17, "{star}", "<img src=\"https://raw.githubusercontent.com/Imagens404/seekanddestroy/main/R/store/13/icon-star-gold.png\"  width=\"9\" height=\"10\" />")
	local var_27_19 = string.gsub(var_27_18, "{custom1}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_4.png\"  width=\"13\" height=\"13\" />can only be unwrapped in a house")
	local var_27_20 = string.gsub(var_27_19, "{custom2}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_3.png\"  width=\"13\" height=\"13\" />can be traded through the market")
	local var_27_21 = string.gsub(var_27_20, "{custom3}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_4.png\"  width=\"13\" height=\"13\" />can only be unwrapped by the house owner")
	local var_27_22 = string.gsub(var_27_21, "{custom4}", "<img src=\"https://raw.githubusercontent.com/Imagens404/store/main/store-icons-inline_1.png\"  width=\"13\" height=\"13\" />once unwrapped, must be dragged to a wall to hang it")

	var_27_0.image:setHTML(var_27_22)
end

function buyStoreOffer(arg_28_0, arg_28_1, arg_28_2)
	if not m_settings.getOption("storeAskBeforeBuyingProducts") then
		return modules.game_store.onBuyOffer(buyOfferWindow.okBuyButton, arg_28_1.id, arg_28_0.offerType, nil, nil, arg_28_2)
	end

	if buyOfferWindow:isVisible() then
		return true
	end

	StoreWindow:hide()
	g_client.setInputLockWidget(nil)
	buyOfferWindow:show(true)
	g_client.setInputLockWidget(buyOfferWindow)
	buyOfferWindow.productWarning:setText(tr("Do you want to buy the product \"%dx %s\"?", arg_28_1.count, arg_28_0.name))

	local var_28_0 = arg_28_1.customPrice and arg_28_1.customPrice or arg_28_1.price

	buyOfferWindow.description.offerName:setText(tr("%dx %s", arg_28_1.count, arg_28_0.name))
	buyOfferWindow.description.offerPrice:setText(tr("Price: %d", var_28_0))
	buyOfferWindow.icon.creature:setOutfit({})
	buyOfferWindow.icon.image:setImageSource("")
	buyOfferWindow.icon.item:setItem(nil)

	local var_28_1 = arg_28_1.coinType == COIN_TYPE_DEFAULT and "rubinotcoin" or "rubinotcointransferable"

	buyOfferWindow.description.coinType:setImageSource("/images/store/icon-" .. var_28_1)

	if arg_28_0.icon ~= "" then
		local var_28_2 = buyOfferWindow.icon.image

		var_28_2.currentImageRequest = Store.currentRequest
		Store.imageRequests[Store.currentRequest] = var_28_2
		Store.currentRequest = Store.currentRequest + 1

		var_28_2:insertLuaCall("onDestroy")

		function var_28_2.onDestroy()
			Store.imageRequests[var_28_2.currentImageRequest] = nil
		end

		Store:downloadImage(var_28_2.currentImageRequest, "64/" .. arg_28_0.icon)
	elseif arg_28_0.itemId ~= 0 then
		buyOfferWindow.icon.item:setItemId(arg_28_0.itemId)
		fitItemNative(buyOfferWindow.icon.item)
	elseif arg_28_0.offerType == 1 then
		local var_28_3 = {
			type = arg_28_0.mountId
		}

		buyOfferWindow.icon.creature:setOutfit(var_28_3)

		local var_28_4 = Offers.mountScales[arg_28_0.mountId]

		if var_28_4 then
			buyOfferWindow.icon.creature:setForceCenter(false)
			buyOfferWindow.icon.creature:setScaleToFit(var_28_4.scale)
		else
			buyOfferWindow.icon.creature:setScale(1)
		end
	elseif arg_28_0.offerType == 2 then
		local var_28_5 = {
			addons = 3,
			type = arg_28_0.type,
			head = arg_28_0.head,
			body = arg_28_0.body,
			legs = arg_28_0.legs,
			feet = arg_28_0.feet
		}

		buyOfferWindow.icon.creature:setOutfit(var_28_5)
	end

	function buyOfferWindow.okBuyButton.onClick()
		modules.game_store.onBuyOffer(buyOfferWindow.okBuyButton, arg_28_1.id, arg_28_0.offerType, nil, nil, arg_28_2)
	end

	return true
end

function onBuyOffer(arg_31_0, arg_31_1, arg_31_2, arg_31_3, arg_31_4, arg_31_5)
	if arg_31_0:getId() == "cancelButton" or arg_31_3 == "cancelButton" then
		if buyOfferWindow and buyOfferWindow:isVisible() then
			buyOfferWindow:hide()
			g_client.setInputLockWidget(nil)
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()
		end
	elseif arg_31_0:getId() == "okBuyButton" then
		local var_31_0 = arg_31_4 and 10 or arg_31_2

		g_game.buyStoreOffer(arg_31_1, var_31_0, "", 0, arg_31_4, arg_31_5)

		Offers.preBuySelectedName = Offers.selectedWidget and Offers.selectedWidget.name:getText() or nil

		if buyOfferWindow and buyOfferWindow:isVisible() then
			buyOfferWindow:hide()
			g_client.setInputLockWidget(nil)
		end
	end

	buyOfferWindow:recursiveGetChildById("storeAskBeforeBuyingProducts"):setEnabled(true)
end

function onStorePurchase(arg_32_0)
	SucessOfferWindow:show(true)
	StoreWindow:hide()
	buyOfferWindow:hide()
	g_client.setInputLockWidget(nil)
	SucessOfferWindow.confirm.image:setImageSource("/images/store/purchasecomplete_idle")
	SucessOfferWindow.confirm.image:setImageClip("0 0 108 108")
	SucessOfferWindow.description.message:setText(arg_32_0)
	scheduleEvent(function()
		SucessOfferWindow:focus()
	end, 50)
end

local function var_0_1(arg_34_0, arg_34_1, arg_34_2, arg_34_3, arg_34_4, arg_34_5)
	if not arg_34_0 then
		return true
	end

	local var_34_0 = {}
	local var_34_1 = (arg_34_4 - arg_34_3 + 1) * arg_34_5

	for iter_34_0 = arg_34_3, arg_34_4 do
		var_34_0[iter_34_0] = arg_34_1 * (iter_34_0 - 1) .. " 0 " .. arg_34_1 .. " " .. arg_34_2
	end

	for iter_34_1 = arg_34_3, arg_34_4 do
		scheduleEvent(function()
			arg_34_0:setImageClip(var_34_0[iter_34_1])
		end, arg_34_5 * (iter_34_1 - arg_34_3 + 1))
	end

	return true
end

function completePurchase(arg_36_0, arg_36_1)
	if Offers.completePurchaseEvent then
		Offers.completePurchaseEvent:cancel()
	end

	if arg_36_0 then
		arg_36_0.image:setImageSource("/images/store/purchasecomplete_pressed", false)
		arg_36_0.image:setImageClip("0 0 108 108")
	end

	local function var_36_0()
		if SucessOfferWindow:isVisible() then
			SucessOfferWindow:hide()
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()

			Offers.preBuySelectedName = Offers.selectedWidget and Offers.selectedWidget.name:getText() or Offers.preBuySelectedName

			g_game.doThing(false)
			g_game.requestStoreOffers(OPEN_CATEGORY, Offers.displayPanel:getId(), 0)
			g_game.doThing(true)
		end
	end

	if arg_36_1 then
		var_36_0()
	else
		Offers.completePurchaseEvent = scheduleEvent(var_36_0, 1000)
	end
end

function Offers.checkOfferValue(arg_38_0)
	local var_38_0 = Offers.displayPanel.offers

	if not var_38_0 then
		return
	end

	for iter_38_0, iter_38_1 in pairs(var_38_0:getChildren()) do
		local var_38_1 = iter_38_1.offer

		for iter_38_2 = #var_38_1.offers, 1, -1 do
			local var_38_2 = var_38_1.offers[iter_38_2]

			if var_38_2.coinType == COIN_TYPE_DEFAULT then
				if not Store.canPayOffer(COIN_TYPE_DEFAULT, var_38_2.price) then
					var_38_2.disabledReasons[#var_38_2.disabledReasons + 1] = {
						reasonId = #Offers.reasons
					}

					local var_38_3 = iter_38_2 == 2 and 1 or 2

					if #var_38_1.offers == 1 then
						var_38_3 = 1
					end

					iter_38_1:getChildById("price" .. var_38_3):setColor(iter_38_1.grayHover:isVisible() and "$var-text-cip-store-red-disabled" or "$var-text-cip-store-red")

					iter_38_1.coinCheck = true
				end
			elseif var_38_2.coinType == COIN_TYPE_TRANSFERABLE then
				if not Store.canPayOffer(COIN_TYPE_TRANSFERABLE, var_38_2.price) then
					var_38_2.disabledReasons[#var_38_2.disabledReasons + 1] = {
						reasonId = #Offers.reasons
					}

					local var_38_4 = iter_38_2 == 2 and 1 or 2

					if #var_38_1.offers == 1 then
						var_38_4 = 1
					end

					iter_38_1:getChildById("price" .. var_38_4):setColor(iter_38_1.grayHover:isVisible() and "$var-text-cip-store-red-disabled" or "$var-text-cip-store-red")

					iter_38_1.coinCheck = true
				end
			elseif var_38_2.coinType == COIN_TYPE_TOURNAMENT and Store.tournamentCoins < var_38_2.price then
				var_38_2.disabledReasons[#var_38_2.disabledReasons + 1] = {
					reasonId = #Offers.reasons
				}

				local var_38_5 = iter_38_2 == 2 and 1 or 2

				if #var_38_1.offers == 1 then
					var_38_5 = 1
				end

				iter_38_1:getChildById("price" .. var_38_5):setColor(iter_38_1.grayHover:isVisible() and "$var-text-cip-store-red-disabled" or "$var-text-cip-store-red")

				iter_38_1.coinCheck = true
			end

			if #var_38_2.disabledReasons > 0 and not iter_38_1.coinCheck then
				Offers:setDisableShader(iter_38_1, var_38_2.disabledReason, false, var_38_1.state)
			end
		end
	end

	Offers.coinCheck = scheduleEvent(function()
		Offers:checkOfferValue()
	end, 1000)
end

function Offers.updateWorldTransferPrice(arg_40_0, arg_40_1, arg_40_2)
	local var_40_0 = Offers.selectedWidget.offer
	local var_40_1 = Offers.selectedWidget

	if not var_40_0 or not var_40_1 then
		return
	end

	if var_40_0.internalType ~= 37 and var_40_0.internalType ~= 43 then
		return
	end

	local var_40_2 = arg_40_1 > 0 and string.format("%d", arg_40_1) or "Free"

	Offers.selectedWidget.offer.offers[1].customPrice = arg_40_1

	var_40_1:recursiveGetChildById("price1"):setText(var_40_2)
	Offers.displayPanel:recursiveGetChildById("price"):setText(var_40_2)

	local var_40_3 = arg_40_1 > Store.transferableCoins
	local var_40_4 = var_40_1.grayHover:isVisible() and "$var-text-cip-store-disabled" or "$var-text-cip-color"

	if var_40_3 then
		var_40_4 = var_40_1.grayHover:isVisible() and "$var-text-cip-store-red-disabled" or "$var-text-cip-store-red"
	end

	Offers.displayPanel.buy1:setOn(not var_40_3)
	var_40_1:recursiveGetChildById("price1"):setColor(var_40_4)

	local var_40_5 = var_40_3 and "$var-text-cip-store-red" or "$var-text-cip-color"

	Offers.displayPanel.price1.price:setColor(var_40_5)

	var_40_1.coinCheck = var_40_3

	local var_40_6 = Offers.displayPanel:recursiveGetChildById("goldPriceRow")

	var_40_6:setVisible(arg_40_2 > 0)

	if arg_40_2 > 0 then
		local var_40_7 = arg_40_2 > g_game.getLocalPlayer():getResourceValue(ResourceBank)
		local var_40_8 = var_40_7 and "$var-text-cip-store-red" or "$var-text-cip-color"

		Offers.displayPanel.buy1:setOn(not var_40_7)
		var_40_6.goldPrice:setText(formatMoney(arg_40_2, "."))
		var_40_6.goldPrice:setColor(var_40_8)
	end

	Offers.displayPanel:recursiveGetChildById("worldTransferCombo"):removeOption("Select a World")
end

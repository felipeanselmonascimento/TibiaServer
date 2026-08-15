House = {}
House.__index = House

local var_0_0
local var_0_1 = {}
local var_0_2 = {}
local var_0_3 = 1
local var_0_4 = 1
local var_0_5 = false
local var_0_6 = ""
local var_0_7
local var_0_8 = {
	nil,
	nil,
	"Characters on the beginner's island are not allowed to rent houses.",
	nil,
	nil,
	nil,
	"The transfer has already been accepted.",
	nil,
	nil,
	nil,
	"A character of your account already holds the highest bid for\nanother house. You may only bid for one house at the same time.",
	"The characters of your account already own 1 houses. You may\nonly own 1 house at the same time.",
	"A character of this account has already accepted a house transfer.\nYou need to wait until the first transfer has been completed before you can transfer this house."
}
local var_0_9 = {
	{
		[0] = "Your bid was successful. You are currently holding the highest bid.",
		"You have successfully placed a bid but you are not holding the highest bid. Another character's bid limit was\nhigher than your maximum."
	},
	{
		[0] = "You have successfully initiated your move out."
	},
	{
		[0] = "You have successfully initiated the transfer of your house.",
		nil,
		"Setting up a house transfer failed.\nYou are not the owner of this house.",
		nil,
		"Setting up a house transfer failed.\nA character with this name does not exist.",
		nil,
		nil,
		nil,
		"Setting up a house transfer failed.\nA guildhall may only be transferred to a leader of an active guild.",
		nil,
		"Setting up a house transfer failed.\nThe characters of this account may not rent more houses.",
		nil,
		"Setting up a house transfer failed.\nThis character cannot accept a house transfer because a character of this account is currently bidding for a house.",
		nil,
		nil,
		"Setting up a house transfer failed.\nThe transfer has already been accepted.",
		"Setting up a house transfer failed.\nCharacters on the beginner's island are not allowed to rent houses.",
		nil,
		nil,
		nil,
		nil,
		"Setting up a house transfer failed.\nInternal error."
	},
	{
		[0] = "You have successfully cancelled your move out. You will keep the house."
	},
	{
		[0] = "You have successfully cancelled the transfer. You will keep the house.",
		[21] = "An internal error has ocurred."
	},
	{
		[0] = "You have successfully accepted the transfer.",
		nil,
		"Accepting the transfer failed.\nThis character is not the designated new owner of this house.",
		"Accepting the transfer failed.\nYou cannot accept a house transfer as long as one of your characters is bidding for a house.",
		nil,
		nil,
		nil,
		"Accepting the transfer failed.\nThe transfer has already been accepted.",
		"Accepting the transfer failed.\nCharacters on the beginner's island are not allowed to rent houses.",
		nil,
		nil,
		"Accepting the transfer failed.\nYou may not rent more houses.",
		[21] = "An internal error has ocurred."
	},
	{
		[0] = "You rejected the house transfer successfully.\nThe old owner will keep the house.",
		[21] = "An internal error has ocurred."
	}
}

function House.resetWindow()
	var_0_5 = false
	var_0_6 = ""
	var_0_7 = nil
	var_0_3 = 1
	var_0_4 = 1
	var_0_0 = nil
	var_0_1 = {}
	var_0_2 = {}
end

function House.refresh()
	if VisibleCyclopediaPanel.selectedBackground.panelHouse:isVisible() then
		House.selectTown(var_0_6)
	end
end

function House.closeWindows()
	if var_0_7 ~= nil then
		var_0_7:destroy()

		var_0_7 = nil
	end
end

function House.onRecvHousesData(arg_4_0)
	local var_4_0 = g_things.getHouseList()

	if not VisibleCyclopediaPanel or not VisibleCyclopediaPanel.mapViewBackground then
		return true
	end

	local var_4_1 = VisibleCyclopediaPanel.selectedBackground.panelHouse

	var_4_1:destroyChildren()

	for iter_4_0, iter_4_1 in ipairs(House.sortDataByStatus(arg_4_0)) do
		local var_4_2 = var_4_0[iter_4_1.houseId]

		if not var_4_2 then
			-- block empty
		else
			local var_4_3 = var_4_2[5]

			if var_0_5 and not var_4_3 or not var_0_5 and var_4_3 then
				-- block empty
			elseif var_0_3 == 2 and iter_4_1.state ~= 0 or var_0_3 == 3 and iter_4_1.state ~= 2 and iter_4_1.state ~= 3 and iter_4_1.state ~= 4 then
				-- block empty
			else
				local var_4_4 = g_ui.createWidget("HouseData", var_4_1)

				var_4_4.main:setText(string.capitalize(var_4_2[1]))
				var_4_4.main.sizeValueText:setText(var_4_2[4] .. " sqm")
				var_4_4.main.maxBedsValueText:setText(var_4_2[3])
				var_4_4.main.rentValueText:setText(var_4_2[2] / 1000 .. " k")

				if iter_4_1.state == 0 then
					local var_4_5 = {}

					setStringColor(var_4_5, "auctioned ", "#00f000")

					if #iter_4_1.bidderName == 0 then
						setStringColor(var_4_5, "(no bid yet)", "#c0c0c0")
					else
						local var_4_6 = iter_4_1.bidEnd - os.time()
						local var_4_7 = math.floor(var_4_6 / 3600)
						local var_4_8 = math.floor(var_4_6 % 3600 / 60)
						local var_4_9 = var_4_6 % 60
						local var_4_10 = ""

						if var_4_7 > 0 then
							var_4_10 = var_4_7 .. "h "
						end

						if var_4_7 < 1 then
							var_4_10 = var_4_10 .. var_4_8 .. "min " .. var_4_9 .. "s"
						else
							var_4_10 = var_4_10 .. var_4_8 .. "min"
						end

						setStringColor(var_4_5, "(Bid: " .. comma_value(iter_4_1.highestBid) .. " Ends in: " .. var_4_10 .. ")", "#c0c0c0")
					end

					var_4_4.main.statusValueText:setColoredText(var_4_5)
				elseif iter_4_1.state == 2 or iter_4_1.state == 4 or iter_4_1.state == 3 then
					var_4_4.main.statusValueText:setText("rented by " .. iter_4_1.owner)

					local var_4_11 = g_game.getLocalPlayer():getName()

					if iter_4_1.owner == var_4_11 then
						var_4_4.main.imageOwnHouse:setVisible(true)
					end
				end

				var_4_4.main:setActionId(iter_4_1.houseId)

				var_0_1[iter_4_1.houseId] = {
					mainData = iter_4_1,
					staticData = var_4_2
				}
			end
		end
	end

	if #var_4_1:getChildren() == 0 then
		var_4_1:setText("No result.")
		VisibleCyclopediaPanel.mapViewBackground.noSelected:setText("No house selected")
		House.setupMinimap(0)
	elseif not VisibleCyclopediaPanel.bidHouseWindow:isVisible() then
		House.onSelectHouse(var_4_1:getChildren()[1].main)
		var_4_1:setText("")
	end

	var_0_2 = arg_4_0
end

function House.onRecvHouseMessage(arg_5_0, arg_5_1, arg_5_2)
	if var_0_7 ~= nil or not cyclopediaWindow:isVisible() then
		return true
	end

	cyclopediaWindow:hide()

	local function var_5_0()
		g_game.sendHouseAction(0, var_0_6)
		House.updateHouseView(arg_5_1)

		if arg_5_1 == 2 and arg_5_2 == 0 then
			VisibleCyclopediaPanel.moveDate:setVisible(false)
			VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		elseif arg_5_1 == 3 and arg_5_2 == 0 then
			VisibleCyclopediaPanel.configureHouseTransfer:setVisible(false)
			VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		elseif arg_5_1 == 4 then
			VisibleCyclopediaPanel.keepHouse:setVisible(false)
			VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		elseif arg_5_1 == 5 then
			VisibleCyclopediaPanel.cancelTransferHouse:setVisible(false)
			VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		elseif arg_5_1 == 7 and arg_5_2 == 0 then
			VisibleCyclopediaPanel.rejectTransferHouse:setVisible(false)
			VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		end

		cyclopediaWindow:show(true)
		var_0_7:destroy()

		var_0_7 = nil
	end

	-- os indices do Canary nem sempre existem na tabela do RubinOT (ex.: erro
	-- interno de transferencia e' 32 la' e 21 aqui) -- sem fallback o tr(nil) estoura
	local var_5_1 = var_0_9[arg_5_1] and var_0_9[arg_5_1][arg_5_2] or "An internal error has ocurred."

	var_0_7 = displayGeneralBox(tr("Summary"), tr("%s", var_5_1), {
		{
			text = tr("Ok"),
			callback = var_5_0
		}
	}, var_5_0)
end

function House.updateHouseView(arg_7_0)
	if not var_0_0 then
		return true
	end

	House.onSelectHouse(var_0_0)

	if arg_7_0 == 1 then
		House.onBidButton(nil)
	end
end

function House.selectTown(arg_8_0)
	if not VisibleCyclopediaPanel or not VisibleCyclopediaPanel.mapViewBackground then
		return true
	end

	House.resetData()

	var_0_6 = arg_8_0

	g_game.sendHouseAction(0, arg_8_0)
	House.setupMinimap(0)

	var_0_0 = nil
	var_0_1 = {}

	VisibleCyclopediaPanel.mapViewBackground.noSelected:setText("")

	if VisibleCyclopediaPanel.bidHouseWindow:isVisible() then
		VisibleCyclopediaPanel.selectedBackground:setVisible(true)
		VisibleCyclopediaPanel.bidHouseWindow:setVisible(false)
	end
end

function House.setZoom(arg_9_0)
	local var_9_0 = VisibleCyclopediaPanel.mapViewBackground.houseView.houseImage

	if not var_9_0 then
		return
	end

	if arg_9_0 then
		var_9_0:zoomIn()
	else
		var_9_0:zoomOut()
	end
end

local function var_0_10(arg_10_0, arg_10_1)
	-- HD: os chunks minimap-* (sprites, gerados por tools/minimap/make_hd_chunks.py)
	-- cobrem os 16 andares e a vista fullMinimap desenha eles -- 8 px/tile contra
	-- 2 px/tile da pintura satellite da CIP. Sem o pacote HD instalado cai no
	-- comportamento antigo (satellite na superficie, OTMM embaixo).
	if g_satelliteMap.hasMinimapChunksForFloor(arg_10_1) then
		arg_10_0.view = "fullMinimap"

		arg_10_0:setCurrentView("fullMinimap")
	elseif arg_10_1 > 7 then
		arg_10_0.view = "minimap"

		arg_10_0:setCurrentView("minimap")
	else
		arg_10_0.view = "satellite"

		arg_10_0:setCurrentView("satellite")
	end

	local var_10_0 = VisibleCyclopediaPanel.mapViewBackground:recursiveGetChildById("floorPosition")

	if var_10_0 then
		var_10_0:setImageClip(14 * arg_10_1 .. " 0 14 67")
	end
end

function House.changeFloor(arg_11_0)
	local var_11_0 = VisibleCyclopediaPanel.mapViewBackground.houseView.houseImage

	if not var_11_0 then
		return
	end

	local var_11_1 = g_realMinimap.changeHouseFloor(arg_11_0)
	local var_11_2 = var_11_0:getCameraPosition()
	local var_11_3 = g_realMinimap.getHousePosition()

	if not var_11_3 then
		return
	end

	var_0_10(var_11_0, var_11_1)

	var_11_2.z = var_11_1 > 7 and var_11_1 or var_11_3.z

	RealMap.setCameraPosition(var_11_0, var_11_2)
end

function House.setupMinimap(arg_12_0)
	local var_12_0 = VisibleCyclopediaPanel.mapViewBackground.houseView.houseImage

	if not var_12_0 then
		return
	end

	-- HD: com o hdmap.bin carregado o drawHD poe os tiles com sprites nativos
	-- por cima da vista (o preview usa zoom 4, acima do minimo do drawHD)
	var_12_0:setHDMode(true)

	var_12_0:setupHouse(arg_12_0)

	if arg_12_0 == 0 then
		RealMap.setCameraPosition(var_12_0, {
			x = 0,
			z = 0,
			y = 0
		})

		return true
	end

	local var_12_1 = g_realMinimap.getHousePosition()

	var_0_10(var_12_0, var_12_1.z)
	RealMap.setRegion(var_12_0)
	RealMap.setCameraPosition(var_12_0, var_12_1)
	RealMap.hideCross(var_12_0)
	RealMap.setZoom(var_12_0, 4)
end

function House.onSelectHouse(arg_13_0)
	if var_0_0 then
		var_0_0:setBorderWidth(0)
		var_0_0:setBorderColor("alpha")
	end

	var_0_0 = arg_13_0

	arg_13_0:setBorderWidth(2)
	arg_13_0:setBorderColor("white")
	House.setupMinimap(arg_13_0:getActionId())
	VisibleCyclopediaPanel.mapViewBackground.noSelected:setText("")
	VisibleCyclopediaPanel.moveDate:setVisible(false)
	VisibleCyclopediaPanel.keepHouse:setVisible(false)
	VisibleCyclopediaPanel.cancelTransferHouse:setVisible(false)
	VisibleCyclopediaPanel.rejectTransferHouse:setVisible(false)
	VisibleCyclopediaPanel.acceptTransferHouse:setVisible(false)
	VisibleCyclopediaPanel.configureHouseTransfer:setVisible(false)

	if not VisibleCyclopediaPanel.selectedBackground:isVisible() then
		VisibleCyclopediaPanel.selectedBackground:setVisible(true)
	end

	House.resetData()

	local var_13_0 = var_0_1[arg_13_0:getActionId()]

	if not var_13_0 then
		return
	end

	local var_13_1 = var_13_0.mainData

	if not var_13_1 then
		return
	end

	local var_13_2 = VisibleCyclopediaPanel.mapViewBackground:recursiveGetChildById("panelTextsRents")

	var_13_2.rental.imageOwnHouse:setVisible(false)

	if var_13_1.state == 0 then
		var_13_2.bidButton:setOn(true)
		var_13_2.bidButton:setVisible(true)
		var_13_2.bidButton:setTooltip("")

		if var_13_1.canBidError ~= 0 then
			var_13_2.bidButton:setOn(false)
			var_13_2.bidButton:setTooltip(var_0_8[var_13_1.canBidError])
		end

		if #var_13_1.bidderName > 0 then
			var_13_2.bidInfo:setVisible(true)
			var_13_2.bidInfo.bidderName:setText(short_text(var_13_1.bidderName, 16))

			if #var_13_1.bidderName >= 16 then
				var_13_2.bidInfo.bidderName:setTooltip(var_13_1.bidderName)
			end

			var_13_2.bidInfo.endValue:setText(formatHouseDate(var_13_1.bidEnd))
			var_13_2.bidInfo.highestBidValue:setText(comma_value(var_13_1.highestBid))

			if var_13_1.bidOwner then
				var_13_2.bidInfo.auctionImage:setImageClip("0 0 234 54")
				var_13_2.bidInfo.auctionImage:setSize(tosize("234 54"))
				var_13_2.bidInfo.yourLimitValue:setText(comma_value(var_13_1.holderLimit))
			else
				var_13_2.bidInfo.auctionImage:setImageClip("0 0 234 41")
				var_13_2.bidInfo.auctionImage:setSize(tosize("234 41"))
				var_13_2.bidInfo.yourLimitValue:clearText()
			end
		else
			var_13_2.noBidHouseHeader:setVisible(true)
			var_13_2.noBidHouseText:setVisible(true)
		end
	elseif var_13_1.state == 2 or var_13_1.state == 3 or var_13_1.state == 4 then
		var_13_2.rental:setVisible(true)
		var_13_2.rental.tenantValue:setText(short_text(var_13_1.owner, 16))

		if #var_13_1.owner >= 16 then
			var_13_2.rental.tenantValue:setTooltip(var_13_1.owner)
		end

		var_13_2.rental.moveImage:setVisible(false)
		var_13_2.rental.pendingImage:setVisible(false)
		var_13_2.rental.paidValue:setText(formatHouseDate(var_13_1.paidUntil))

		if var_13_1.state == 4 and var_13_1.owner == g_game.getLocalPlayer():getName() then
			var_13_2.rental.moveImage:setVisible(true)
			var_13_2.rental.moveImage.moveValue:setText(formatHouseDate(var_13_1.scheduleTime))
			var_13_2.rental.keepButton:setVisible(true)
		elseif var_13_1.state == 2 and var_13_1.rented then
			var_13_2.rental.imageOwnHouse:setVisible(true)
			var_13_2.rental.moveButton:setVisible(true)
			var_13_2.rental.transferButton:setVisible(true)
		elseif var_13_1.state == 3 then
			var_13_2.rental.pendingImage:setVisible(true)
			var_13_2.rental.pendingImage.newOwnerValue:setText(short_text(var_13_1.targetPlayer, 16))

			if #var_13_1.targetPlayer >= 16 then
				var_13_2.rental.pendingImage.newOwnerValue:setTooltip(var_13_1.targetPlayer)
			end

			var_13_2.rental.pendingImage.dateValue:setText(formatHouseDate(var_13_1.scheduleTime))
			var_13_2.rental.pendingImage.priceValue:setText(comma_value(var_13_1.transferValue))

			if var_13_1.owner == g_game.getLocalPlayer():getName() then
				var_13_2.rental.cancelTransferButton:setVisible(true)
				var_13_2.rental.cancelTransferButton:setOn(true)
				var_13_2.rental.cancelTransferButton:setTooltip("")

				if var_13_1.ownerError > 0 then
					var_13_2.rental.cancelTransferButton:setOn(false)
					var_13_2.rental.cancelTransferButton:setTooltip(var_0_8[var_13_1.ownerError])
				end
			elseif var_13_1.targetPlayer == g_game.getLocalPlayer():getName() then
				if var_13_1.canBidError > 0 then
					var_13_2.rental.acceptTransferButton:setOn(false)
					var_13_2.rental.acceptTransferButton:setTooltip(var_0_8[var_13_1.canBidError])
					var_13_2.rental.rejectTransferButton:setOn(false)
					var_13_2.rental.rejectTransferButton:setTooltip(var_0_8[var_13_1.canBidError])
				else
					var_13_2.rental.acceptTransferButton:setOn(true)
					var_13_2.rental.acceptTransferButton:setTooltip("")
					var_13_2.rental.rejectTransferButton:setOn(true)
					var_13_2.rental.rejectTransferButton:setTooltip("")
				end

				var_13_2.rental.acceptTransferButton:setVisible(true)
				var_13_2.rental.rejectTransferButton:setVisible(true)
			end
		end
	end
end

function House.onBidButton(arg_14_0)
	if not var_0_0 or arg_14_0 and not arg_14_0:isOn() then
		return true
	end

	local var_14_0 = var_0_0:getActionId()
	local var_14_1 = var_0_1[var_14_0].staticData
	local var_14_2 = var_0_1[var_14_0].mainData

	if not var_14_1 or not var_14_2 then
		return true
	end

	local var_14_3 = VisibleCyclopediaPanel.bidHouseWindow

	var_14_3.limitBox:setText(0)
	var_14_3.nameValue:setText(string.capitalize(var_14_1[1]))
	var_14_3.sizeValue:setText(var_14_1[4] .. " sqm")
	var_14_3.bedsValue:setText(var_14_1[3])
	var_14_3.rentValue:setText(var_14_1[2] / 1000 .. " k")

	if #var_14_2.bidderName == 0 then
		var_14_3.currentAcution:setVisible(false)
		var_14_3.thereFar:setVisible(true)
		var_14_3.limitText:setMarginTop(5)
	else
		var_14_3.thereFar:setVisible(false)
		var_14_3.currentAcution:setVisible(true)
		var_14_3.currentAcution.highestBidder:setText(var_14_2.bidderName)
		var_14_3.currentAcution.endTime:setText(formatHouseDate(var_14_2.bidEnd))
		var_14_3.currentAcution.highestBid:setText(comma_value(var_14_2.highestBid))

		if var_14_2.bidOwner then
			var_14_3.currentAcution.bidLimitBid:setText(comma_value(var_14_2.holderLimit))
			var_14_3.limitBox:setText(var_14_2.holderLimit)
			var_14_3.currentAcution:setImageClip("0 0 217 54")
			var_14_3.currentAcution:setSize(tosize("217 54"))
			var_14_3.limitText:setMarginTop(47)
		else
			var_14_3.currentAcution:setImageClip("0 0 217 41")
			var_14_3.currentAcution:setSize(tosize("217 41"))
			var_14_3.limitText:setMarginTop(31)
		end
	end

	VisibleCyclopediaPanel.bidHouseWindow:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onMoveOutButton()
	if not var_0_0 then
		return true
	end

	if VisibleCyclopediaPanel.configureHouseTransfer:isVisible() then
		VisibleCyclopediaPanel.configureHouseTransfer:setVisible(false)
	end

	local var_15_0 = var_0_0:getActionId()
	local var_15_1 = var_0_1[var_15_0].staticData
	local var_15_2 = var_0_1[var_15_0].mainData

	if not var_15_1 or not var_15_2 then
		return true
	end

	local var_15_3 = os.date("*t")
	local var_15_4 = var_15_3.day
	local var_15_5 = var_15_3.month
	local var_15_6 = var_15_3.year
	local var_15_7, var_15_8, var_15_9 = getNextDay(var_15_4, var_15_5, var_15_6)

	VisibleCyclopediaPanel.moveDate.data.yearBox:addOption(var_15_9)
	VisibleCyclopediaPanel.moveDate.data.monthBox:addOption(var_15_8)
	VisibleCyclopediaPanel.moveDate.data.dayBox:addOption(var_15_7)
	VisibleCyclopediaPanel.moveDate.data.nameValue:setText(string.capitalize(var_15_1[1]))
	VisibleCyclopediaPanel.moveDate.data.sizeValue:setText(var_15_1[4] .. " sqm")
	VisibleCyclopediaPanel.moveDate.data.bedsValue:setText(var_15_1[3])
	VisibleCyclopediaPanel.moveDate.data.rentValue:setText(var_15_1[2] / 1000 .. " k")
	VisibleCyclopediaPanel.moveDate.data.paidUntilDate:setText(formatHouseDate(var_15_2.paidUntil))
	VisibleCyclopediaPanel.moveDate:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onDoMoveOut(arg_16_0)
	local var_16_0 = var_0_0:getActionId()
	local var_16_1 = var_0_1[var_16_0].staticData
	local var_16_2 = var_0_1[var_16_0].mainData

	if not var_16_1 or not var_16_2 then
		return true
	end

	cyclopediaWindow:hide()

	local var_16_3 = arg_16_0 and 4 or 2

	local function var_16_4()
		g_game.sendHouseAction(var_16_3, "", var_16_0)
		cyclopediaWindow:show()
		moveOutWindow:destroy()

		moveOutWindow = nil
	end

	local function var_16_5()
		cyclopediaWindow:show()
		moveOutWindow:destroy()

		moveOutWindow = nil
	end

	local var_16_6 = tr("Do you really want to move out of the house '%s'?\nClick on \"Yes\" to move out on %s", string.capitalize(var_16_1[1]), formatHouseDate(os.time()))

	if arg_16_0 then
		var_16_6 = tr("Do you really want to keep your house '%s'?\nYou will no longer move out on %s", string.capitalize(var_16_1[1]), formatHouseDate(var_16_2.scheduleTime))
	end

	moveOutWindow = displayGeneralBox("Confirm House Action", var_16_6, {
		{
			text = tr("Yes"),
			callback = var_16_4
		},
		{
			text = tr("No"),
			callback = var_16_5
		}
	}, var_16_4, var_16_5)
end

function House.onDoTransfer(arg_19_0)
	local var_19_0 = var_0_0:getActionId()
	local var_19_1 = var_0_1[var_19_0].staticData
	local var_19_2 = var_0_1[var_19_0].mainData

	if not var_19_1 or not var_19_2 then
		return true
	end

	cyclopediaWindow:hide()

	local var_19_3 = VisibleCyclopediaPanel.configureHouseTransfer.data
	local var_19_4 = var_19_3.newOwnerName.text
	local var_19_5 = tonumber(var_19_3.presetName:getText())
	local var_19_6 = tr("Do you really want to transfer your house '%s' to %s?\nThe transfer is scheduled for %s.\nYou have set the transfer price to %s gold coins.\nThe transfer will only take place if %s accepts it!\n\nPlease take all your personal belongings out of the house before the daily server save on the day you move\nout. Everything that remains in the house becomes the property of the new owner after the transfer. The only\nexception are items which have been purchased in the Store. They will be wrapped back up and sent to your\ninbox.", string.capitalize(var_19_1[1]), var_19_4, formatHouseDate(os.time()), var_19_5, var_19_4)

	if arg_19_0 then
		var_19_6 = tr("Do you really want to keep your house '%s'?\nYou will no longer transfer the house to %s on %s", string.capitalize(var_19_1[1]), var_19_2.targetPlayer, formatHouseDate(var_19_2.scheduleTime))
	end

	local function var_19_7()
		if arg_19_0 then
			g_game.sendHouseAction(5, "", var_19_0)
		else
			g_game.sendHouseAction(3, var_19_4, var_19_0, var_19_5)
		end

		cyclopediaWindow:show()
		transferWindow:destroy()

		transferWindow = nil
	end

	local function var_19_8()
		cyclopediaWindow:show()
		transferWindow:destroy()

		transferWindow = nil
	end

	transferWindow = displayGeneralBox("Confirm House Action", var_19_6, {
		{
			text = tr("Yes"),
			callback = var_19_7
		},
		{
			text = tr("No"),
			callback = var_19_8
		}
	}, var_19_7, var_19_8)
end

function House.onKeepHouseButton()
	if not var_0_0 then
		return true
	end

	local var_22_0 = var_0_0:getActionId()
	local var_22_1 = var_0_1[var_22_0].staticData
	local var_22_2 = var_0_1[var_22_0].mainData

	if not var_22_1 or not var_22_2 then
		return true
	end

	VisibleCyclopediaPanel.keepHouse.data.nameValue:setText(string.capitalize(var_22_1[1]))
	VisibleCyclopediaPanel.keepHouse.data.sizeValue:setText(var_22_1[4] .. " sqm")
	VisibleCyclopediaPanel.keepHouse.data.bedsValue:setText(var_22_1[3])
	VisibleCyclopediaPanel.keepHouse.data.rentValue:setText(var_22_1[2] / 1000 .. " k")
	VisibleCyclopediaPanel.keepHouse.data.paidUntilDate:setText(formatHouseDate(var_22_2.paidUntil))
	VisibleCyclopediaPanel.keepHouse.data.moveDate:setText(formatHouseDate(var_22_2.scheduleTime))
	VisibleCyclopediaPanel.keepHouse:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onTransferButton()
	if not var_0_0 then
		return true
	end

	if VisibleCyclopediaPanel.moveDate:isVisible() then
		VisibleCyclopediaPanel.moveDate:setVisible(false)
	end

	local var_23_0 = var_0_0:getActionId()
	local var_23_1 = var_0_1[var_23_0].staticData
	local var_23_2 = var_0_1[var_23_0].mainData

	if not var_23_1 or not var_23_2 then
		return true
	end

	local var_23_3 = os.date("*t")
	local var_23_4 = var_23_3.day
	local var_23_5 = var_23_3.month
	local var_23_6 = var_23_3.year
	local var_23_7, var_23_8, var_23_9 = getNextDay(var_23_4, var_23_5, var_23_6)

	VisibleCyclopediaPanel.configureHouseTransfer.data.yearBox:addOption(var_23_9)
	VisibleCyclopediaPanel.configureHouseTransfer.data.monthBox:addOption(var_23_8)
	VisibleCyclopediaPanel.configureHouseTransfer.data.dayBox:addOption(var_23_7)
	VisibleCyclopediaPanel.configureHouseTransfer.data.nameValue:setText(string.capitalize(var_23_1[1]))
	VisibleCyclopediaPanel.configureHouseTransfer.data.sizeValue:setText(var_23_1[4] .. " sqm")
	VisibleCyclopediaPanel.configureHouseTransfer.data.bedsValue:setText(var_23_1[3])
	VisibleCyclopediaPanel.configureHouseTransfer.data.rentValue:setText(var_23_1[2] / 1000 .. " k")
	VisibleCyclopediaPanel.configureHouseTransfer.data.paidUntilDate:setText(formatHouseDate(var_23_2.paidUntil))
	VisibleCyclopediaPanel.configureHouseTransfer:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onCancelTransferButton(arg_24_0)
	if not var_0_0 or not arg_24_0:isOn() then
		return true
	end

	local var_24_0 = var_0_0:getActionId()
	local var_24_1 = var_0_1[var_24_0].staticData
	local var_24_2 = var_0_1[var_24_0].mainData

	if not var_24_1 or not var_24_2 then
		return true
	end

	VisibleCyclopediaPanel.cancelTransferHouse.data.nameValue:setText(var_24_1[1])
	VisibleCyclopediaPanel.cancelTransferHouse.data.sizeValue:setText(var_24_1[4] .. " sqm")
	VisibleCyclopediaPanel.cancelTransferHouse.data.bedsValue:setText(var_24_1[3])
	VisibleCyclopediaPanel.cancelTransferHouse.data.rentValue:setText(var_24_1[2] / 1000 .. " k")
	VisibleCyclopediaPanel.cancelTransferHouse.data.paidUntilDate:setText(formatHouseDate(var_24_2.paidUntil))
	VisibleCyclopediaPanel.cancelTransferHouse.data.transferDate:setText(formatHouseDate(var_24_2.scheduleTime))
	VisibleCyclopediaPanel.cancelTransferHouse.data.price:setText(comma_value(var_24_2.transferValue))
	VisibleCyclopediaPanel.cancelTransferHouse.data.newOwner:setText(var_24_2.targetPlayer)
	VisibleCyclopediaPanel.cancelTransferHouse:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onManageTransferButton(arg_25_0, arg_25_1)
	if not var_0_0 or not arg_25_0:isOn() then
		return true
	end

	local var_25_0 = var_0_0:getActionId()
	local var_25_1 = var_0_1[var_25_0].staticData
	local var_25_2 = var_0_1[var_25_0].mainData

	if not var_25_1 or not var_25_2 then
		return true
	end

	if arg_25_1 and VisibleCyclopediaPanel.acceptTransferHouse:isVisible() then
		VisibleCyclopediaPanel.acceptTransferHouse:setVisible(false)
	end

	if not arg_25_1 and VisibleCyclopediaPanel.rejectTransferHouse:isVisible() then
		VisibleCyclopediaPanel.rejectTransferHouse:setVisible(false)
	end

	local var_25_3 = arg_25_1 and VisibleCyclopediaPanel.rejectTransferHouse or VisibleCyclopediaPanel.acceptTransferHouse

	var_25_3.data.nameValue:setText(string.capitalize(var_25_1[1]))
	var_25_3.data.sizeValue:setText(var_25_1[4] .. " sqm")
	var_25_3.data.bedsValue:setText(var_25_1[3])
	var_25_3.data.rentValue:setText(var_25_1[2] / 1000 .. " k")
	var_25_3.data.paidUntilDate:setText(formatHouseDate(var_25_2.paidUntil))
	var_25_3.data.transferDate:setText(formatHouseDate(var_25_2.scheduleTime))
	var_25_3.data.price:setText(comma_value(var_25_2.transferValue))
	var_25_3.data.newOwner:setText(var_25_2.targetPlayer)
	var_25_3:setVisible(true)
	VisibleCyclopediaPanel.selectedBackground:setVisible(false)
end

function House.onDoAcceptTransfer(arg_26_0)
	local var_26_0 = var_0_0:getActionId()
	local var_26_1 = var_0_1[var_26_0].staticData
	local var_26_2 = var_0_1[var_26_0].mainData

	if not var_26_1 or not var_26_2 then
		return true
	end

	cyclopediaWindow:hide()

	local var_26_3 = tr("Do you want to accept the house transfer offered by %s for the property '%s'?\nThe transfer is scheduled for %s.\nThe transfer price was set to %s gold coins.\n\nMake sure to have enough gold in your bank account to pay the costs for this house transfer and the next rent.\nRemember to edit the door rights as only the guest list will be reset after the transfer!", var_26_2.owner, string.capitalize(var_26_1[1]), formatHouseDate(var_26_2.scheduleTime), comma_value(var_26_2.transferValue))

	if arg_26_0 then
		var_26_3 = tr("Do you really want to reject the transfer for the house '%s' offered by %s?\nYou will not get the house. %s will keep the house and can set up a new transfer anytime.", string.capitalize(var_26_1[1]), var_26_2.targetPlayer, var_26_2.targetPlayer)
	end

	local var_26_4 = arg_26_0 and 7 or 6

	local function var_26_5()
		g_game.sendHouseAction(var_26_4, "", var_26_0)
		cyclopediaWindow:show()
		transferWindow:destroy()

		transferWindow = nil
	end

	local function var_26_6()
		cyclopediaWindow:show()
		transferWindow:destroy()

		transferWindow = nil
	end

	transferWindow = displayGeneralBox("Confirm House Action", var_26_3, {
		{
			text = tr("Yes"),
			callback = var_26_5
		},
		{
			text = tr("No"),
			callback = var_26_6
		}
	}, var_26_5, var_26_6)
end

function House.onPlaceBid(arg_29_0)
	if not arg_29_0:isOn() then
		return true
	end

	local var_29_0 = var_0_0:getActionId()
	local var_29_1 = var_0_1[var_29_0].staticData
	local var_29_2 = var_0_1[var_29_0].mainData

	if not var_29_1 or not var_29_2 then
		return true
	end

	local var_29_3 = tonumber(VisibleCyclopediaPanel.bidHouseWindow.limitBox:getText())

	cyclopediaWindow:hide()

	local function var_29_4()
		g_game.sendHouseAction(1, "", var_29_0, var_29_3)
		cyclopediaWindow:show()
		placeBidWindow:destroy()

		placeBidWindow = nil
	end

	local function var_29_5()
		cyclopediaWindow:show()
		placeBidWindow:destroy()

		placeBidWindow = nil
	end

	placeBidWindow = displayGeneralBox(tr("Confirm House Action"), tr("Do you really want to bid on the house '%s' ?\n\nYou have set your bid limit to %s.\nWhen the auction ends, the winning bid plus the rent of %s for the first month will be debited from your\nbank account.", string.capitalize(var_29_1[1]), var_29_3, var_29_1[2] / 1000 .. " k"), {
		{
			text = tr("Yes"),
			callback = var_29_4
		},
		{
			text = tr("No"),
			callback = var_29_5
		}
	}, var_29_4, var_29_5)
end

function House.onStateSort(arg_32_0, arg_32_1)
	var_0_3 = arg_32_1

	House.onRecvHousesData(var_0_2)
end

function House.onStatusSort(arg_33_0, arg_33_1)
	var_0_4 = arg_33_1

	House.onRecvHousesData(var_0_2)
end

function House.sortDataByStatus(arg_34_0)
	local var_34_0 = g_things.getHouseList()

	table.sort(arg_34_0, function(arg_35_0, arg_35_1)
		local var_35_0 = var_34_0[arg_35_0.houseId] or 0
		local var_35_1 = var_34_0[arg_35_1.houseId] or 0

		if var_0_4 == 1 then
			local var_35_2 = var_35_0[1]:split(" ")[1]
			local var_35_3 = var_35_1[1]:split(" ")[1]

			if var_35_2 == var_35_3 then
				return arg_35_0.houseId < arg_35_1.houseId
			end

			return var_35_2 < var_35_3
		end

		if var_0_4 == 2 then
			return var_35_0[4] < var_35_1[4]
		end

		if var_0_4 == 3 then
			return var_35_0[2] < var_35_1[2]
		end

		if var_0_4 == 4 then
			return arg_35_0.highestBid > arg_35_1.highestBid
		end

		if var_0_4 == 5 then
			return arg_35_0.bidEnd > arg_35_1.bidEnd
		end

		return false
	end)

	return arg_34_0
end

function House.toggleHouseChecked(arg_36_0)
	local var_36_0 = g_ui.getRootWidget():recursiveGetChildById("checkHouses")
	local var_36_1 = g_ui.getRootWidget():recursiveGetChildById("checkGuildhalls")

	if arg_36_0 then
		var_36_0:setChecked(false)
		var_36_1:setChecked(true)

		var_0_5 = true
	else
		var_36_0:setChecked(true)
		var_36_1:setChecked(false)

		var_0_5 = false
	end

	House.onRecvHousesData(var_0_2)
end

function House.onBidChangeValue(arg_37_0)
	local var_37_0 = arg_37_0:getText()

	if #var_37_0 == 0 then
		return
	end

	local var_37_1 = var_37_0:gsub("[^%d]", "")

	arg_37_0:setText(var_37_1)

	if #var_37_1 > 11 then
		var_37_1 = var_37_1:sub(1, -2)

		arg_37_0:setText(var_37_1)
	end

	local var_37_2 = tonumber(var_37_1) or 0

	if var_37_2 and var_37_2 >= 99999999999 then
		local var_37_3 = "99999999999"

		arg_37_0:setText(var_37_3)
	end

	local var_37_4 = g_game.getLocalPlayer():getResourceValue(ResourceBank)
	local var_37_5 = VisibleCyclopediaPanel.bidHouseWindow
	local var_37_6 = var_0_0:getActionId()
	local var_37_7 = var_0_1[var_37_6].staticData
	local var_37_8 = var_0_1[var_37_6].mainData

	var_37_5.infoRed:setVisible(false)
	var_37_5.infoRed:setTooltip("")
	var_37_5.infoOrange:setVisible(false)
	var_37_5.infoOrange:setTooltip("")
	var_37_5.limitBox:setColor("#c0c0c0")
	var_37_5.bidButtonHouseWindow:setOn(true)
	var_37_5.bidButtonHouseWindow:setTooltip("")

	if tonumber(var_37_2) < var_37_8.highestBid then
		var_37_5.infoOrange:setVisible(true)
		var_37_5.infoOrange:setTooltip("Your bid limit must be higher than the current highest bid.")
	end

	if var_37_4 < tonumber(var_37_2) + var_37_7[2] then
		var_37_5.infoRed:setVisible(true)
		var_37_5.infoRed:setTooltip("Your account balance is too low to pay the bid and the rent for the\nfirst month.")
		var_37_5.limitBox:setColor("#d33c3c")
		var_37_5.bidButtonHouseWindow:setOn(false)
		var_37_5.bidButtonHouseWindow:setTooltip("You need to fill in the form correctly")
	end
end

function House.onTransferTarget(arg_38_0)
	local var_38_0 = VisibleCyclopediaPanel.configureHouseTransfer.data
	local var_38_1 = arg_38_0:getText()

	if #var_38_1 == 0 then
		var_38_0.redInfo:setVisible(true)

		return
	end

	var_38_0.redInfo:setVisible(false)

	local var_38_2 = var_38_1:gsub("%d", "")

	arg_38_0:setText(var_38_2)

	arg_38_0.text = var_38_2

	if #var_38_2 > 28 then
		local var_38_3 = var_38_2:sub(1, -2)

		arg_38_0:setText(var_38_3)
	end
end

function House.onTransferValue(arg_39_0)
	local var_39_0 = VisibleCyclopediaPanel.configureHouseTransfer.data
	local var_39_1 = arg_39_0:getText()

	if #var_39_1 == 0 then
		var_39_0.redInfo:setVisible(true)

		return
	end

	local var_39_2 = var_39_1:gsub("[^%d]", "")

	arg_39_0:setText(var_39_2)

	if #var_39_2 > 11 then
		var_39_2 = var_39_2:sub(1, -2)

		arg_39_0:setText(var_39_2)
	end

	local var_39_3 = tonumber(var_39_2)

	if var_39_3 and var_39_3 >= 99999999999 then
		local var_39_4 = "99999999999"

		arg_39_0:setText(var_39_4)
	end
end

function House.resetData()
	if not VisibleCyclopediaPanel or not VisibleCyclopediaPanel.mapViewBackground then
		return true
	end

	local var_40_0 = VisibleCyclopediaPanel.mapViewBackground:recursiveGetChildById("panelTextsRents")

	var_40_0.bidButton:setVisible(false)
	var_40_0.noBidHouseHeader:setVisible(false)
	var_40_0.noBidHouseText:setVisible(false)
	var_40_0.rental:setVisible(false)
	var_40_0.bidInfo:setVisible(false)
	var_40_0.rental.moveButton:setVisible(false)
	var_40_0.rental.transferButton:setVisible(false)
	var_40_0.rental.moveImage:setVisible(false)
	var_40_0.rental.keepButton:setVisible(false)
	var_40_0.rental.acceptTransferButton:setVisible(false)
	var_40_0.rental.rejectTransferButton:setVisible(false)
	var_40_0.rental.cancelTransferButton:setVisible(false)
end

function formatHouseDate(arg_41_0)
	local var_41_0 = os.date("*t", arg_41_0)
	local var_41_1 = ({
		"Jan",
		"Feb",
		"Mar",
		"Apr",
		"May",
		"Jun",
		"Jul",
		"Aug",
		"Sep",
		"Oct",
		"Nov",
		"Dec"
	})[var_41_0.month]
	local var_41_2 = var_41_0.day
	local var_41_3 = string.format("%02d", var_41_0.hour)
	local var_41_4 = string.format("%02d", var_41_0.min)

	return var_41_1 .. " " .. var_41_2 .. ", " .. var_41_3 .. ":" .. var_41_4 .. " BRT"
end

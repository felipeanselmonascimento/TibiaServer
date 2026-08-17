if not ImbuementItem then
	ImbuementItem = {
		slots = 0,
		tier = 0,
		itemId = 0,
		selectedSlot = 0,
		activeSlots = {},
		availableImbuements = {},
		needItems = {}
	}
end

ImbuementItem.__index = ImbuementItem

local var_0_0 = ImbuementItem

function ImbuementItem.setup(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4, arg_1_5)
	var_0_0.itemId = arg_1_0
	var_0_0.tier = arg_1_1
	var_0_0.slots = arg_1_2
	var_0_0.activeSlots = {}

	for iter_1_0 = 0, #arg_1_3 do
		var_0_0.activeSlots["slot" .. iter_1_0] = arg_1_3[iter_1_0] or {}
	end

	var_0_0.availableImbuements = arg_1_4 or {}

	-- o engine entrega os "needed items" como LISTA de Items (com o count =
	-- quanto o jogador tem); o mod indexa por id. Sem a conversao o
	-- selectImbuementWidget estourava em needItems[id] .. "/" e o loop do
	-- catalogo morria no primeiro widget
	local var_1_1 = {}

	for iter_1_2, iter_1_3 in ipairs(arg_1_5 or {}) do
		if type(iter_1_3) == "userdata" then
			var_1_1[iter_1_3:getId()] = iter_1_3:getCount()
		end
	end

	var_0_0.needItems = var_1_1

	for iter_1_1 = 0, 2 do
		Imbuement.clearImbue:recursiveGetChildById("slot" .. iter_1_1):setBorderWidth(0)
		Imbuement.selectImbue:recursiveGetChildById("slot" .. iter_1_1):setBorderWidth(0)
	end

	var_0_0.selectedSlot = 0

	var_0_0.onSelectImbuementSlot(var_0_0.selectedSlot)
	var_0_0.updateWindowState()
	var_0_0.configureWindow(Imbuement.selectImbue)
	var_0_0.configureWindow(Imbuement.clearImbue)
end

function ImbuementItem.configureWindow(arg_2_0)
	local var_2_0 = arg_2_0:recursiveGetChildById("slots")

	for iter_2_0 = 1, 3 do
		local var_2_1 = var_2_0:getChildById("slot" .. iter_2_0 - 1)

		if var_2_1 then
			var_2_1.resource:setImageSource("/images/game/imbuing/imbuement-icons-64")
			var_2_1.resource:setImageClip(torect("0 0 64 64"))

			if iter_2_0 <= var_0_0.slots then
				var_2_1:setVisible(true)

				local var_2_2 = var_0_0.activeSlots["slot" .. iter_2_0 - 1]

				if var_2_2 and var_2_2[1] and var_2_2[1].id ~= 0 then
					var_2_1.resource:setImageClip(getFramePosition(var_2_2[1].imageId, 64, 64, 21) .. " 64 64")
				end
			else
				var_2_1:setVisible(false)
			end
		end
	end

	local var_2_3 = getItemNameById(var_0_0.itemId)
	local var_2_4 = arg_2_0:recursiveGetChildById("item")

	if var_2_4 then
		var_2_4:setItemId(var_0_0.itemId)
		var_2_4:setImageSmooth(true)
		var_2_4:setTier(var_0_0.tier)
		var_2_4:setItemCount(1)

		var_2_3 = var_2_4:getItem() and var_2_4:getItem():getName() or var_2_3
	end

	local var_2_5 = arg_2_0:recursiveGetChildById("titleInformation")

	if var_2_5 then
		var_2_5:setText(string.capitalize(var_2_3))
	end
end

function ImbuementItem.onSelectSlot(arg_3_0)
	local var_3_0 = arg_3_0:getId()

	ImbuementItem.onSelectImbuementSlot(arg_3_0.slot)

	local var_3_1 = var_0_0.activeSlots[var_3_0]

	var_0_0.updateWindowState(var_3_1)
end

function ImbuementItem.updateWindowState(arg_4_0)
	arg_4_0 = arg_4_0 or var_0_0.activeSlots.slot0

	if arg_4_0 and arg_4_0[1] and arg_4_0[1].id ~= 0 then
		Imbuement:toggleMenu("clearImbue")

		var_0_0.window = Imbuement.clearImbue

		var_0_0.onSelectSlotClear(arg_4_0)
	else
		Imbuement:toggleMenu("selectImbue")

		var_0_0.window = Imbuement.selectImbue

		var_0_0.onSelectSlotImbue()
	end
end

function ImbuementItem.onSelectImbuementSlot(arg_5_0)
	Imbuement.clearImbue:recursiveGetChildById("slot" .. var_0_0.selectedSlot):setBorderWidth(0)
	Imbuement.selectImbue:recursiveGetChildById("slot" .. var_0_0.selectedSlot):setBorderWidth(0)

	var_0_0.selectedSlot = arg_5_0

	Imbuement.clearImbue:recursiveGetChildById("slot" .. arg_5_0):setBorderWidth(1)
	Imbuement.clearImbue:recursiveGetChildById("slot" .. arg_5_0):setBorderColor("white")
	Imbuement.selectImbue:recursiveGetChildById("slot" .. arg_5_0):setBorderWidth(1)
	Imbuement.selectImbue:recursiveGetChildById("slot" .. arg_5_0):setBorderColor("white")
end

function ImbuementItem.shutdown(arg_6_0)
	arg_6_0.window = nil
	arg_6_0.itemId = 0
	arg_6_0.tier = 0
	arg_6_0.slots = 0
	arg_6_0.activeSlots = {}
	arg_6_0.availableImbuements = {}
	arg_6_0.needItems = {}

	if arg_6_0.confirmWindow then
		arg_6_0.confirmWindow:destroy()
	end

	if arg_6_0.lastselectedwidget then
		arg_6_0.lastselectedwidget:destroy()

		arg_6_0.lastselectedwidget = nil
	end

	arg_6_0.confirmWindow = nil
end

function ImbuementItem.onSelectSlotClear(arg_7_0)
	local var_7_0 = var_0_0.window.cleanImbuePanel:getChildById("title")

	if var_7_0 then
		var_7_0:setText(string.format("Clear Imbuement \"%s\"", arg_7_0[1].name))
	end

	local var_7_1 = var_0_0.window:recursiveGetChildById("cleanImbuementsDetails")

	if var_7_1 then
		var_7_1:setText("")
	end

	local var_7_2 = var_0_0.window:recursiveGetChildById("timeRemaining")

	if var_7_2 then
		local var_7_3 = arg_7_0[1].duration or 0

		var_7_2:setMinimum(0)
		var_7_2:setMaximum(var_7_3)
		var_7_2:setValue(arg_7_0[2], 0, var_7_3)
	end

	local var_7_4 = var_0_0.window:recursiveGetChildById("imbuementReqContent")

	if var_7_4 then
		local var_7_5 = string.format("%02.f", math.floor(arg_7_0[2] / 3600))
		local var_7_6 = string.format("%02.f", math.floor(arg_7_0[2] / 60 - var_7_5 * 60))

		var_7_4.time.textLabel:setText(string.format("%dh %dmin", var_7_5, var_7_6))

		function var_7_4.time.onHoverChange(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
			if arg_8_1 then
				var_7_1:setText(tr("Show the time the imbuement is still active for."))
			else
				var_7_1:setText("")
			end
		end
	end

	local var_7_7 = var_0_0.window:recursiveGetChildById("clearImbuementsList")

	var_7_7:destroyChildren()

	local var_7_8 = g_ui.createWidget("SlotImbuing", var_7_7)

	var_7_8.resource:setImageSource("/images/game/imbuing/imbuement-icons-64")
	var_7_8.resource:setImageClip(getFramePosition(arg_7_0[1].imageId, 64, 64, 21) .. " 64 64")
	var_7_8:setBorderWidth(1)
	var_7_8:setBorderColor("white")

	local var_7_9 = var_0_0.window:recursiveGetChildById("selectedImbuementContent")

	if var_7_9 then
		var_7_9.imbuementsDetails:setText(arg_7_0[1].description or "")
	end

	local var_7_10 = g_game.getLocalPlayer()
	local var_7_11 = var_7_10:getResourceValue(ResourceBank) + var_7_10:getResourceValue(ResourceInventary)
	local var_7_12 = var_0_0.window:recursiveGetChildById("clear")

	if var_7_12 then
		var_7_12:setEnabled(var_7_11 >= arg_7_0[3])

		function var_7_12.onClick()
			if var_0_0.confirmWindow then
				var_0_0.confirmWindow:destroy()

				var_0_0.confirmWindow = nil
			end

			Imbuement.hide()

			local function var_9_0()
				g_game.clearImbuement(var_0_0.selectedSlot)
				var_0_0.confirmWindow:destroy()

				var_0_0.confirmWindow = nil

				Imbuement.show()
			end

			local function var_9_1()
				if var_0_0.confirmWindow then
					var_0_0.confirmWindow:destroy()

					var_0_0.confirmWindow = nil
				end

				Imbuement.show()
			end

			var_0_0.confirmWindow = displayGeneralBox(tr("Confirm Clearing"), tr("Do you wish to spend %s gold coins to clear the imbuement \"%s\" from your item?", comma_value(arg_7_0[3]), string.capitalize(arg_7_0[1].name)), {
				{
					text = tr("Yes"),
					callback = var_9_0
				},
				{
					text = tr("No"),
					callback = var_9_1
				}
			}, var_9_0, var_9_1)

			g_client.setInputLockWidget(var_0_0.confirmWindow)
		end

		if var_7_11 >= arg_7_0[3] then
			var_7_12:setImageSource("/images/game/imbuing/clear")
			var_7_12:setImageClip("0 0 128 66")
		else
			var_7_12:setImageSource("/images/game/imbuing/imbue_empty")
		end

		function var_7_12.onHoverChange(arg_12_0, arg_12_1, arg_12_2, arg_12_3)
			if arg_12_1 then
				var_7_1:setText(tr("Your needs have changed? Click here to clear the imbuement from your item for a fee."))
			else
				var_7_1:setText("")
			end
		end
	end

	local var_7_13 = var_0_0.window:recursiveGetChildById("costPanel")

	if var_7_13 then
		var_7_13.cost:setText(comma_value(arg_7_0[3]))
		var_7_13.cost:setColor(var_7_11 < arg_7_0[3] and "$var-text-cip-color-light-red" or "$var-text-cip-color")
	end
end

function ImbuementItem.onSelectSlotImbue()
	var_0_0.selectBaseType("basicButton")
	var_0_0.window:recursiveGetChildById("imbuementsDetails"):setVisible(false)
end

function ImbuementItem.selectBaseType(arg_14_0)
	var_0_0.window:recursiveGetChildById("blockedPanels"):setVisible(true)

	local var_14_0 = var_0_0.window:recursiveGetChildById("qualityAndImbuementContent")

	if not var_14_0 then
		return
	end

	local var_14_1 = var_14_0.basicButton
	local var_14_2 = var_14_0.intricateButton
	local var_14_3 = var_14_0.powerfullButton
	local var_14_4 = 0

	for iter_14_0, iter_14_1 in pairs({
		var_14_1,
		var_14_2,
		var_14_3
	}) do
		iter_14_1:setOn(iter_14_1:getId() == arg_14_0)

		if iter_14_1:getId() == arg_14_0 then
			var_14_4 = iter_14_1.baseImbuement or 0
		end
	end

	local var_14_5 = var_0_0.window:recursiveGetChildById("imbuementsList")

	var_14_5:setWidth(70)
	var_14_5:destroyChildren()
	var_0_0.window:recursiveGetChildById("imbuementsDetails"):setVisible(false)

	local var_14_6 = 0

	for iter_14_2, iter_14_3 in pairs(var_0_0.availableImbuements) do
		if iter_14_3.type == var_14_4 then
			local var_14_7 = g_ui.createWidget("SlotImbuing", var_14_5)

			var_14_7:setId(tostring(iter_14_2))
			var_14_7.resource:setImageSource("/images/game/imbuing/imbuement-icons-64")
			var_14_7.resource:setImageClip(getFramePosition(iter_14_3.imageId, 64, 64, 21) .. " 64 64")

			function var_14_7.onClick()
				ImbuementItem.selectImbuementWidget(var_14_7, iter_14_3)
			end

			var_14_6 = math.min(var_14_5.maxWidth, var_14_6 + var_14_5.incrementwidth)
		end
	end

	var_14_5:setWidth(var_14_6)
end

function ImbuementItem.onSelectImbuement(arg_16_0)
	local var_16_0 = tonumber(arg_16_0:getId())
	local var_16_1 = var_0_0.availableImbuements[var_16_0]

	if not var_16_1 then
		return
	end

	var_0_0.window:recursiveGetChildById("blockedPanels"):setVisible(false)

	local var_16_2 = var_0_0.window:recursiveGetChildById("imbuementReqPanel")

	if var_16_2 then
		var_16_2.title:setText(string.format("Imbue Empty Slot with \"%s\"", var_16_1.name))
	end

	local var_16_3 = var_0_0.window:recursiveGetChildById("itensDetails")

	if var_16_3 then
		var_16_3:setText("")
	end
end

function ImbuementItem.selectImbuementWidget(arg_17_0, arg_17_1)
	if var_0_0.lastselectedwidget then
		var_0_0.lastselectedwidget:setBorderWidth(1)
		var_0_0.lastselectedwidget:setBorderColorTop("#797979")
		var_0_0.lastselectedwidget:setBorderColorLeft("#797979")
		var_0_0.lastselectedwidget:setBorderColorRight("#2e2e2e")
		var_0_0.lastselectedwidget:setBorderColorBottom("#2e2e2e")
	end

	var_0_0.lastselectedwidget = arg_17_0

	arg_17_0:setBorderWidth(1)
	arg_17_0:setBorderColor("white")
	var_0_0.onSelectImbuement(arg_17_0)

	local var_17_0 = var_0_0.window:recursiveGetChildById("imbuementsDetails")

	if var_17_0 then
		var_17_0:setVisible(true)
		var_17_0:setText(arg_17_1.description or "")
	end

	local var_17_1 = var_0_0.window:recursiveGetChildById("requiredItems")
	local var_17_2 = true

	if var_17_1 then
		for iter_17_0 = 1, 3 do
			local var_17_3 = var_17_1:getChildById("item" .. iter_17_0)

			if var_17_3 then
				local var_17_4 = arg_17_1.sources[iter_17_0]

				if var_17_4 then
					var_17_3.item:setItemId(var_17_4.item:getId())
					var_17_3:setVisible(true)
					var_17_3.count:setText(var_0_0.needItems[var_17_4.item:getId()] .. "/" .. var_17_4.item:getCount())

					if var_0_0.needItems[var_17_4.item:getId()] >= var_17_4.item:getCount() then
						var_17_3.count:setColor("$var-text-cip-color")
					else
						var_17_2 = false

						var_17_3.count:setColor("$var-text-cip-color-light-red")
					end

					function var_17_3.onHoverChange(arg_18_0, arg_18_1)
						local var_18_0 = var_0_0.window:recursiveGetChildById("itensDetails")

						if arg_18_1 then
							if var_0_0.needItems[var_17_4.item:getId()] >= var_17_4.item:getCount() then
								var_18_0:setText(string.format("The imbuement you have selected requires %s.", var_17_4.description))
							else
								var_18_0:setText(string.format("The imbuement requires %s. Unfortunately you do not own the needed amount.", var_17_4.description))
							end
						elseif var_18_0 then
							var_18_0:setText("")
						end
					end
				else
					var_17_3:setVisible(false)
				end
			end
		end
	end

	local var_17_5 = var_0_0.window:recursiveGetChildById("costPanel")

	if var_17_5 then
		local var_17_6 = arg_17_1.cost or 0

		var_17_5.cost:setText(comma_value(var_17_6))

		local var_17_7 = g_game.getLocalPlayer()
		local var_17_8 = var_17_7:getResourceValue(ResourceBank) + var_17_7:getResourceValue(ResourceInventary)

		if var_17_8 < var_17_6 then
			var_17_2 = false
		end

		var_17_5.cost:setColor(var_17_8 < var_17_6 and "$var-text-cip-color-light-red" or "$var-text-cip-color")
	end

	local var_17_9 = var_0_0.window:recursiveGetChildById("imbueApply")

	if var_17_9 then
		var_17_9:setEnabled(var_17_2)

		if not var_17_2 then
			var_17_9:setImageSource("/images/game/imbuing/imbue_empty")
			var_17_9:setImageClip("0 0 128 66")
		else
			var_17_9:setImageSource("/images/game/imbuing/imbue_green")
		end

		function var_17_9.onHoverChange(arg_19_0, arg_19_1, arg_19_2, arg_19_3)
			local var_19_0 = var_0_0.window:recursiveGetChildById("itensDetails")

			if arg_19_1 then
				var_19_0:setText(tr("Apply the selected imbuement. This will consume the required astral sources and gold."))
			elseif var_19_0 then
				var_19_0:setText("")
			end
		end

		function var_17_9.onClick()
			if var_0_0.confirmWindow then
				var_0_0.confirmWindow:destroy()

				var_0_0.confirmWindow = nil
			end

			Imbuement.hide()

			local function var_20_0()
				g_game.applyImbuement(var_0_0.selectedSlot, arg_17_1.id)
				var_0_0.confirmWindow:destroy()

				var_0_0.confirmWindow = nil

				Imbuement.show()
			end

			local function var_20_1()
				if var_0_0.confirmWindow then
					var_0_0.confirmWindow:destroy()

					var_0_0.confirmWindow = nil
				end

				Imbuement.show()
			end

			var_0_0.confirmWindow = displayGeneralBox(tr("Confirm Imbuing"), tr("You are about to imbue your item with \"%s\". This will consume the required astral sources and %s\ngold coins. Do you wish to proceed?", string.capitalize(arg_17_1.name), comma_value(arg_17_1.cost)), {
				{
					text = tr("Yes"),
					callback = var_20_0
				},
				{
					text = tr("No"),
					callback = var_20_1
				}
			}, var_20_0, var_20_1)
		end
	end
end

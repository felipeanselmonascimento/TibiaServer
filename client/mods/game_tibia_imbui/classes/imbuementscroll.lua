if not ImbuementScroll then
	ImbuementScroll = {
		itemId = 51442,
		availableImbuements = {},
		needItems = {}
	}
end

ImbuementScroll.__index = ImbuementScroll

local var_0_0 = ImbuementScroll

function ImbuementScroll.setup(arg_1_0, arg_1_1)
	var_0_0.availableImbuements = arg_1_0 or {}

	-- lista de Items -> mapa id->quantidade (mesma conversao do
	-- imbuementitem.lua; sem ela o catalogo parava no primeiro widget)
	local var_1_2 = {}

	for iter_1_0, iter_1_1 in ipairs(arg_1_1 or {}) do
		if type(iter_1_1) == "userdata" then
			var_1_2[iter_1_1:getId()] = iter_1_1:getCount()
		end
	end

	var_0_0.needItems = var_1_2
	var_0_0.window = Imbuement.scrollImbue

	local var_1_0 = var_0_0.window:recursiveGetChildById("itemScroll")

	if var_1_0 then
		var_1_0:setItemId(var_0_0.itemId)
		var_1_0:setImageSmooth(true)
		var_1_0:setItemCount(1)
	end

	var_0_0.onSelectSlotImbue()
end

function ImbuementScroll.shutdown(arg_2_0)
	arg_2_0.window = nil
	arg_2_0.confirmWindow = nil
	arg_2_0.availableImbuements = {}
	arg_2_0.needItems = {}
end

function ImbuementScroll.onSelectSlotImbue()
	var_0_0.selectBaseType("powerfullButton")
	var_0_0.window:recursiveGetChildById("imbuementsDetails"):setVisible(false)
end

function ImbuementScroll.selectBaseType(arg_4_0)
	local var_4_0 = var_0_0.window:recursiveGetChildById("qualityAndImbuementContent")

	if not var_4_0 then
		return
	end

	local var_4_1 = var_4_0.intricateButton
	local var_4_2 = var_4_0.powerfullButton
	local var_4_3 = 1

	for iter_4_0, iter_4_1 in pairs({
		var_4_1,
		var_4_2
	}) do
		iter_4_1:setOn(iter_4_1:getId() == arg_4_0)

		if iter_4_1:getId() == arg_4_0 then
			var_4_3 = iter_4_1.baseImbuement or 1
		end
	end

	local var_4_4 = var_0_0.window:recursiveGetChildById("imbuementsList")

	var_4_4:destroyChildren()
	var_0_0.window:recursiveGetChildById("imbuementsDetails"):setVisible(false)

	local var_4_5 = false

	for iter_4_2, iter_4_3 in ipairs(var_0_0.availableImbuements) do
		if iter_4_3.type == var_4_3 then
			local var_4_6 = g_ui.createWidget("SlotImbuing", var_4_4)

			var_4_6:setId(tostring(iter_4_2))
			var_4_6.resource:setImageSource("/images/game/imbuing/imbuement-icons-64")
			var_4_6.resource:setImageClip(getFramePosition(iter_4_3.imageId, 64, 64, 21) .. " 64 64")

			if not var_4_5 then
				ImbuementScroll.selectImbuementWidget(var_4_6, iter_4_3)

				var_4_5 = true
			end

			function var_4_6.onClick()
				ImbuementScroll.selectImbuementWidget(var_4_6, iter_4_3)
			end
		end
	end
end

function ImbuementScroll.selectImbuementWidget(arg_6_0, arg_6_1)
	if var_0_0.lastselectedwidget then
		var_0_0.lastselectedwidget:setBorderWidth(1)
		var_0_0.lastselectedwidget:setBorderColorTop("#797979")
		var_0_0.lastselectedwidget:setBorderColorLeft("#797979")
		var_0_0.lastselectedwidget:setBorderColorRight("#2e2e2e")
		var_0_0.lastselectedwidget:setBorderColorBottom("#2e2e2e")
	end

	var_0_0.lastselectedwidget = arg_6_0

	arg_6_0:setBorderWidth(1)
	arg_6_0:setBorderColor("white")
	var_0_0.onSelectImbuement(arg_6_0)

	local var_6_0 = var_0_0.window:recursiveGetChildById("imbuementsDetails")

	if var_6_0 then
		var_6_0:setVisible(true)
		var_6_0:setText(arg_6_1.description or "")
	end

	local var_6_1 = var_0_0.window:recursiveGetChildById("requiredItems")
	local var_6_2 = true

	if var_6_1 then
		for iter_6_0 = 1, 4 do
			local var_6_3 = var_6_1:getChildById("item" .. iter_6_0)

			if var_6_3 then
				local var_6_4 = arg_6_1.sources[iter_6_0]

				if var_6_4 then
					var_6_3.item:setItemId(var_6_4.item:getId())
					var_6_3:setVisible(true)
					var_6_3.count:setText(var_0_0.needItems[var_6_4.item:getId()] .. "/" .. var_6_4.item:getCount())

					if var_0_0.needItems[var_6_4.item:getId()] >= var_6_4.item:getCount() then
						var_6_3.count:setColor("$var-text-cip-color")
					else
						var_6_2 = false

						var_6_3.count:setColor("$var-text-cip-color-light-red")
					end

					function var_6_3.onHoverChange(arg_7_0, arg_7_1)
						local var_7_0 = var_0_0.window:recursiveGetChildById("itensDetails")

						if arg_7_1 then
							if var_0_0.needItems[var_6_4.item:getId()] >= var_6_4.item:getCount() then
								var_7_0:setText(string.format("The imbuement you have selected requires %s.", var_6_4.description))
							else
								var_7_0:setText(string.format("The imbuement requires %s. Unfortunately you do not own the needed amount.", var_6_4.description))
							end
						elseif var_7_0 then
							var_7_0:setText("")
						end
					end
				else
					var_6_3:setVisible(false)
				end
			end
		end
	end

	local var_6_5 = var_0_0.window:recursiveGetChildById("costPanel")

	if var_6_5 then
		local var_6_6 = arg_6_1.cost or 0

		var_6_5.cost:setText(comma_value(var_6_6))

		local var_6_7 = g_game.getLocalPlayer()
		local var_6_8 = var_6_7:getResourceValue(ResourceBank) + var_6_7:getResourceValue(ResourceInventary)

		if var_6_8 < var_6_6 then
			var_6_2 = false
		end

		var_6_5.cost:setColor(var_6_8 < var_6_6 and "$var-text-cip-color-light-red" or "$var-text-cip-color")
	end

	local var_6_9 = var_0_0.window:recursiveGetChildById("imbuescrollApply")

	if var_6_9 then
		var_6_9:setEnabled(var_6_2)

		if not var_6_2 then
			var_6_9:setImageSource("/images/game/imbuing/imbue_empty")
			var_6_9:setImageClip("0 0 128 66")
		else
			var_6_9:setImageSource("/images/game/imbuing/imbue_green")
		end

		function var_6_9.onHoverChange(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
			local var_8_0 = var_0_0.window:recursiveGetChildById("itensDetails")

			if arg_8_1 then
				var_8_0:setText(tr("Apply the selected imbuement. This will consume the required astral sources and gold."))
			elseif var_8_0 then
				var_8_0:setText("")
			end
		end

		function var_6_9.onClick()
			if var_0_0.confirmWindow then
				var_0_0.confirmWindow:destroy()

				var_0_0.confirmWindow = nil
			end

			Imbuement.hide()

			local function var_9_0()
				g_game.applyImbuement(0, arg_6_1.id)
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

			var_0_0.confirmWindow = displayGeneralBox(tr("Confirm Imbuing"), tr("You are about to imbue your item with \"%s\". This will consume the required astral sources and %s\ngold coins. Do you wish to proceed?", string.capitalize(arg_6_1.name), comma_value(arg_6_1.cost)), {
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
	end
end

function ImbuementScroll.onSelectImbuement(arg_12_0)
	local var_12_0 = tonumber(arg_12_0:getId())
	local var_12_1 = var_0_0.availableImbuements[var_12_0]

	if not var_12_1 then
		return
	end

	local var_12_2 = var_0_0.window:recursiveGetChildById("imbuementReqPanel")

	if var_12_2 then
		var_12_2.title:setText(string.format("Imbue Blank Scroll with \"%s\"", var_12_1.name))
	end

	local var_12_3 = var_0_0.window:recursiveGetChildById("itensDetails")

	if var_12_3 then
		var_12_3:setText("")
	end
end

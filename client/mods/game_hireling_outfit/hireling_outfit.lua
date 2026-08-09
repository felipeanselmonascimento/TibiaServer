local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4 = {}
local var_0_5
local var_0_6 = {}

function init()
	var_0_0 = g_ui.displayUI("hireling_outfit")

	var_0_0:hide()

	var_0_1 = UIRadioGroup.create()

	for iter_1_0 = 0, 6 do
		for iter_1_1 = 0, 18 do
			local var_1_0 = g_ui.createWidget("ColorBox", var_0_0.appearance.panelcolor)
			local var_1_1 = getOutfitColor(iter_1_0 * 19 + iter_1_1)

			var_1_0:setBackgroundColor(var_1_1)
			var_1_0:setId("colorBox" .. iter_1_0 * 19 + iter_1_1)

			var_1_0.colorId = iter_1_0 * 19 + iter_1_1

			if var_1_0.colorId == var_0_4.head then
				currentColorBox = var_1_0

				var_1_0:setChecked(true)
				currentColorBox:setBorderWidth(1)
				currentColorBox:setBorderColor("white")
			end

			var_0_1:addWidget(var_1_0)
		end
	end

	var_0_1.onSelectionChange = onColorCheckChange
	var_0_2 = UIRadioGroup.create()

	var_0_2:addWidget(var_0_0.appearance.panelbar.HeadButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.PrimaryButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.SecondaryButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.DetailButton)

	var_0_2.onSelectionChange = onColorModeChange

	var_0_2:selectWidget(var_0_0.appearance.panelbar.HeadButton)

	var_0_3 = UIRadioGroup.create()

	var_0_3:addWidget(var_0_0:recursiveGetChildById("femaleButton"))
	var_0_3:addWidget(var_0_0:recursiveGetChildById("maleButton"))

	var_0_3.onSelectionChange = onSexChange

	var_0_3:selectWidget(var_0_0:recursiveGetChildById("maleButton"), true)

	var_0_5 = var_0_0.preview.previewoutfit.creature

	var_0_5:setOutfit({})
	var_0_0.appearance.outfitCheck:setChecked(true)
	var_0_0:recursiveGetChildById("showfloor").showfloorCheck:setChecked(true, false)
	connect(g_game, {
		onOpenHirelingWindow = onOpenHirelingWindow
	})
end

function terminate()
	disconnect(g_game, {
		onOpenHirelingWindow = onOpenHirelingWindow
	})
end

function onOpenHirelingWindow(arg_3_0, arg_3_1, arg_3_2, arg_3_3, arg_3_4)
	local var_3_0 = {}

	for iter_3_0, iter_3_1 in pairs(arg_3_4) do
		table.insert(var_3_0, {
			iter_3_0,
			iter_3_1
		})
	end

	var_0_6 = {
		outfit = arg_3_0,
		outfits = arg_3_1,
		sex = arg_3_2,
		creatureId = arg_3_3,
		tryOnList = var_3_0
	}

	var_0_0:focus()
	var_0_0:show()
	g_client.setInputLockWidget(var_0_0)
	showOutfits()
end

function showOutfits(arg_4_0, arg_4_1)
	var_0_0.ScrollBar.selectionList.onChildFocusChange = nil

	if var_0_5:getOutfit().type == 0 then
		var_0_5:setOutfit(var_0_6.outfit)
		var_0_2:selectWidget(nil)
		var_0_2:selectWidget(var_0_0.appearance.panelbar.HeadButton)
	end

	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.filter_outfits.onlyCheck:setEnabled(true)

	local var_4_0 = #var_0_6.tryOnList > 0
	local var_4_1 = not arg_4_1 and var_0_6.sex or arg_4_1

	var_0_0:recursiveGetChildById("okButton"):setVisible(not var_4_0)
	var_0_0:setText(var_4_0 and "Try Hireling Dress" or "Customize Hireling")
	var_0_0:recursiveGetChildById("femaleButton"):setVisible(var_4_0)
	var_0_0:recursiveGetChildById("maleButton"):setVisible(var_4_0)

	local var_4_2 = {}
	local var_4_3 = {}
	local var_4_4 = var_0_0.filter_outfits.onlyCheck:isChecked()

	for iter_4_0, iter_4_1 in pairs(var_0_6.outfits) do
		if iter_4_1[4] == 0 then
			table.insert(var_4_2, iter_4_1)
		else
			table.insert(var_4_3, iter_4_1)
		end
	end

	if not var_4_4 then
		for iter_4_2, iter_4_3 in ipairs(var_4_3) do
			table.insert(var_4_2, iter_4_3)
		end
	end

	for iter_4_4, iter_4_5 in ipairs(var_4_2) do
		if arg_4_0 and not matchText(arg_4_0, iter_4_5[2]) then
			-- block empty
		else
			local var_4_5 = g_ui.createWidget("HirelingSelectionButton", var_0_0.ScrollBar.selectionList)

			var_4_5:setId(iter_4_5[1])

			local var_4_6 = table.copy(var_0_5:getOutfit())
			local var_4_7 = iter_4_5[1]

			if var_4_0 then
				for iter_4_6, iter_4_7 in pairs(var_0_6.tryOnList) do
					if var_4_7 == iter_4_7[1] or var_4_7 == iter_4_7[2] then
						var_4_7 = var_4_1 == 0 and iter_4_7[2] or iter_4_7[1]
					end
				end
			end

			var_4_6.type = var_4_7

			var_4_5.outfit:setOutfit(var_4_6)
			var_4_5.name:setText(iter_4_5[2])

			local var_4_8 = iter_4_5[4]

			if var_4_8 > 0 then
				var_4_5:setImageSource("/images/ui/large_blue_button")
				var_4_5:setActionId(var_4_8)
			end
		end
	end

	var_0_0.appearance.grayHover:setVisible(false)

	var_0_0.ScrollBar.selectionList.onChildFocusChange = onOutfitSelect

	var_0_0.ScrollBar.selectionList:show()

	local var_4_9 = var_0_0.ScrollBar.selectionList:recursiveGetChildById(var_0_5:getOutfit().type)

	if arg_4_0 then
		var_0_0.ScrollBar.selectionList:focusChild(nil)
	elseif not arg_4_0 and var_4_9 then
		var_0_0.ScrollBar.selectionList:focusChild(nil)
		var_0_0.ScrollBar.selectionList:focusChild(var_4_9)
		var_0_0.ScrollBar.selectionList:ensureChildVisible(w, {
			y = 196,
			x = 0
		})
	else
		var_0_0.ScrollBar.selectionList:focusChild(nil)
		var_0_0.ScrollBar.selectionList:focusChild(var_0_0.ScrollBar.selectionList:getFirstChild())
		var_0_0.ScrollBar.selectionList:ensureChildVisible(w, {
			y = 196,
			x = 0
		})
	end
end

function onColorModeChange(arg_5_0, arg_5_1)
	if not var_0_5 or not arg_5_1 then
		return
	end

	local var_5_0 = arg_5_1:getId()

	if var_5_0 == "HeadButton" then
		arg_5_1:getParent():setImageClip("0 0 253 18")
		var_0_1:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_5:getOutfit().head])
	elseif var_5_0 == "PrimaryButton" then
		arg_5_1:getParent():setImageClip("0 18 253 18")
		var_0_1:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_5:getOutfit().body])
	elseif var_5_0 == "SecondaryButton" then
		arg_5_1:getParent():setImageClip("0 36 253 18")
		var_0_1:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_5:getOutfit().legs])
	elseif var_5_0 == "DetailButton" then
		arg_5_1:getParent():setImageClip("0 54 253 18")
		var_0_1:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_5:getOutfit().feet])
	end
end

function onColorCheckChange(arg_6_0, arg_6_1)
	local var_6_0 = arg_6_1.colorId

	if currentColorBox then
		currentColorBox:setBorderWidth(0)
		currentColorBox:setBorderColor("alpha")
		currentColorBox:setChecked(false)
	end

	currentColorBox = arg_6_1

	arg_6_1:setBorderWidth(1)
	arg_6_1:setBorderColor("white")

	local var_6_1 = var_0_5:getOutfit()
	local var_6_2 = var_0_2:getSelectedWidget():getId()

	if var_6_2 == "HeadButton" then
		var_6_1.head = var_6_0
	elseif var_6_2 == "PrimaryButton" then
		var_6_1.body = var_6_0
	elseif var_6_2 == "SecondaryButton" then
		var_6_1.legs = var_6_0
	elseif var_6_2 == "DetailButton" then
		var_6_1.feet = var_6_0
	end

	var_0_5:setOutfit(var_6_1)
	showOutfits()
end

function onSexChange(arg_7_0, arg_7_1)
	if not arg_7_1 or not var_0_5 then
		return
	end

	local var_7_0 = arg_7_1:getId() == "femaleButton" and 0 or 1

	for iter_7_0, iter_7_1 in pairs(var_0_0.ScrollBar.selectionList:getChildren()) do
		local var_7_1 = iter_7_1.outfit:getOutfit()

		for iter_7_2, iter_7_3 in pairs(var_0_6.tryOnList) do
			if var_7_1.type == iter_7_3[1] or var_7_1.type == iter_7_3[2] then
				var_7_1.type = var_7_0 == 0 and iter_7_3[2] or iter_7_3[1]
			end
		end

		iter_7_1.outfit:setOutfit(var_7_1)
	end
end

function onOutfitSelect(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
	if not arg_8_1 or not arg_8_1.name then
		return
	end

	var_0_0.ScrollBar.selectionList:ensureChildVisible(arg_8_1, {
		y = 2,
		x = 0
	})
	var_0_0.appearance.outfit.name:setText(arg_8_1.name:getText())

	if arg_8_1:getActionId() > 0 then
		var_0_0.appearance.outfit:setImageSource("/images/ui/hlarge-blue-button")
		var_0_0.appearance.outfit.purse:setVisible(true)

		function var_0_0.appearance.outfit.onClick()
			close()
			g_game.openStore()
			g_game.requestStoreOffers(4, "", arg_8_1:getActionId())
		end

		var_0_0.okButton:setEnabled(false)
	else
		var_0_0.appearance.outfit:setImageSource("/images/ui/pressed-large-button")
		var_0_0.appearance.outfit.purse:setVisible(false)

		var_0_0.appearance.outfit.onClick = nil

		var_0_0.okButton:setEnabled(true)
	end

	local var_8_0 = var_0_5:getOutfit()

	var_8_0.type = arg_8_1.outfit:getOutfit().type

	var_0_5:setOutfit(var_8_0)
	var_0_0.appearance.grayHover:setVisible(not var_0_5:isColoredOutfit())
end

function rotate(arg_10_0)
	local var_10_0 = var_0_5:getDirection() + arg_10_0

	if var_10_0 < Directions.North then
		var_10_0 = Directions.West
	elseif var_10_0 > Directions.West then
		var_10_0 = Directions.North
	end

	var_0_5:setDirection(var_10_0)
end

function onFilterSearch(arg_11_0)
	local var_11_0 = not string.empty(arg_11_0:getText())

	showOutfits(var_11_0 and arg_11_0:getText() or nil)
end

function onClearFilterSearch(arg_12_0)
	arg_12_0:clearText(false)
	showOutfits()
end

function manageFloor(arg_13_0)
	var_0_0:recursiveGetChildById("previewoutfit"):setImageSource(arg_13_0 and "/images/game/outfit_ground" or "")
end

function setHirelingOutfit()
	if not var_0_5 then
		return
	end

	g_game.changeHirelingOutfit(var_0_5:getOutfit(), var_0_6.creatureId)
	close()
end

function close()
	var_0_0:hide()
	var_0_5:setOutfit({})
	var_0_0:recursiveGetChildById("searchfilter"):clearText(true)
	var_0_0:recursiveGetChildById("onlyCheck"):setChecked(false, true)
	var_0_0:recursiveGetChildById("showfloor").showfloorCheck:setChecked(true)
	g_client.setInputLockWidget(nil)
end

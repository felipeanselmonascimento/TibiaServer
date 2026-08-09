local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15 = 0
local var_0_16 = 1
local var_0_17 = 2
local var_0_18 = var_0_15
local var_0_19
local var_0_20
local var_0_21
local var_0_22
local var_0_23
local var_0_24
local var_0_25 = {}
local var_0_26 = {}
local var_0_27 = {}
local var_0_28 = {
	[var_0_15] = "defaultCategories",
	[var_0_16] = "customCategories",
	[var_0_17] = "battlepassCategories"
}

function init()
	var_0_0 = g_ui.displayUI("podiumwindow")

	var_0_0:hide()

	var_0_1 = UIRadioGroup.create()
	var_0_12 = var_0_0:recursiveGetChildById("femaleButton")
	var_0_13 = var_0_0:recursiveGetChildById("maleButton")

	var_0_1:addWidget(var_0_12)
	var_0_1:addWidget(var_0_13)
	var_0_1:selectWidget(var_0_13, true)

	function var_0_1.onSelectionChange(arg_2_0, arg_2_1)
		changeOutfitSex(arg_2_1)
	end

	var_0_2 = UIRadioGroup.create()
	var_0_19 = var_0_0:recursiveGetChildById("outfitCheck")
	var_0_20 = var_0_0:recursiveGetChildById("mountCheck")
	var_0_22 = var_0_0:recursiveGetChildById("auraCheck")
	var_0_21 = var_0_0:recursiveGetChildById("presetCheck")

	var_0_2:addWidget(var_0_19)
	var_0_2:addWidget(var_0_20)
	var_0_2:addWidget(var_0_22)
	var_0_2:addWidget(var_0_21)
	var_0_2:selectWidget(var_0_19, true)

	function var_0_2.onSelectionChange(arg_3_0, arg_3_1)
		onChangeOptions(arg_3_1)
	end

	var_0_3 = UIRadioGroup.create()

	for iter_1_0 = 0, 6 do
		for iter_1_1 = 0, 18 do
			local var_1_0 = g_ui.createWidget("ColorBox", var_0_0:recursiveGetChildById("panelcolor"))
			local var_1_1 = getOutfitColor(iter_1_0 * 19 + iter_1_1)

			var_1_0:setBackgroundColor(var_1_1)
			var_1_0:setId("colorBox" .. iter_1_0 * 19 + iter_1_1)

			var_1_0.colorId = iter_1_0 * 19 + iter_1_1

			var_0_3:addWidget(var_1_0)
		end
	end

	var_0_3.onSelectionChange = onColorCheckChange
	var_0_4 = UIRadioGroup.create()

	local var_1_2 = var_0_0:recursiveGetChildById("HeadButton")
	local var_1_3 = var_0_0:recursiveGetChildById("PrimaryButton")
	local var_1_4 = var_0_0:recursiveGetChildById("SecondaryButton")
	local var_1_5 = var_0_0:recursiveGetChildById("DetailButton")

	var_0_4:addWidget(var_1_2)
	var_0_4:addWidget(var_1_3)
	var_0_4:addWidget(var_1_4)
	var_0_4:addWidget(var_1_5)

	var_0_4.onSelectionChange = onColorModeChange

	var_0_4:selectWidget(var_1_2, true)

	var_0_14 = var_0_0:recursiveGetChildById("showfloorCheck")
	var_0_6 = var_0_0:recursiveGetChildById("showOutfitCheck")
	var_0_7 = var_0_0:recursiveGetChildById("mountedCheck")
	var_0_8 = var_0_0:recursiveGetChildById("showAuraCheck")
	var_0_9 = var_0_0:recursiveGetChildById("podiumCheck")
	var_0_10 = var_0_0:recursiveGetChildById("addon1Check")
	var_0_11 = var_0_0:recursiveGetChildById("addon2Check")

	connect(g_game, {
		onOpenPodiumWindow = onOpenPodiumWindow,
		onGameEnd = close
	})
end

function terminate()
	var_0_0:hide()
	disconnect(g_game, {
		onOpenPodiumWindow = onOpenPodiumWindow,
		onGameEnd = close
	})
end

function show()
	var_0_0:show()
end

function close()
	var_0_0:hide()
	g_ui.setInputLockWidget(nil)
end

function requestPodiumOutfitData(arg_7_0)
	g_game.requestPodiumData(arg_7_0)
end

function setMenuCheck(arg_8_0)
	var_0_0:recursiveGetChildById("defaultCategories"):setChecked(arg_8_0 == "defaultCategories")
	var_0_0:recursiveGetChildById("customCategories"):setChecked(arg_8_0 == "customCategories")
	var_0_0:recursiveGetChildById("battlepassCategories"):setChecked(arg_8_0 == "battlepassCategories")
end

function loadMenu(arg_9_0)
	if not var_0_19:isChecked() and not var_0_20:isChecked() then
		return
	end

	setMenuCheck(arg_9_0)

	if arg_9_0 == "defaultCategories" then
		var_0_18 = var_0_15
	elseif arg_9_0 == "customCategories" then
		var_0_18 = var_0_16
	elseif arg_9_0 == "battlepassCategories" then
		var_0_18 = var_0_17
	end

	if var_0_19:isChecked() then
		onShowPodiumOutfits(false)
	elseif var_0_20:isChecked() then
		onShowPodiumMounts()
	end
end

function onOpenPodiumWindow(arg_10_0, arg_10_1, arg_10_2, arg_10_3, arg_10_4, arg_10_5, arg_10_6)
	if not var_0_0:isVisible() then
		show()
		var_0_0:focus()
		g_ui.setInputLockWidget(var_0_0)
	end

	var_0_25 = {}
	var_0_24 = arg_10_3

	local var_10_0 = {}

	for iter_10_0, iter_10_1 in pairs(arg_10_5) do
		var_10_0[iter_10_1] = iter_10_0
	end

	local var_10_1 = {}

	for iter_10_2, iter_10_3 in pairs(arg_10_4) do
		var_10_1[iter_10_3] = iter_10_2
	end

	for iter_10_4, iter_10_5 in pairs(arg_10_1) do
		if iter_10_5[4] > 0 then
			-- block empty
		else
			local var_10_2 = iter_10_5[2]
			local var_10_3 = iter_10_5[1]
			local var_10_4 = iter_10_5[3]
			local var_10_5 = iter_10_5[5]

			if var_10_3 == arg_10_0.type then
				var_0_18 = var_10_5
			end

			if var_10_1[var_10_3] then
				local var_10_6 = arg_10_5[var_10_1[var_10_3]]

				table.insert(var_0_25, {
					name = var_10_2,
					male = var_10_3,
					female = var_10_6,
					addons = var_10_4,
					category = var_10_5
				})
			elseif var_10_0[var_10_3] then
				local var_10_7 = arg_10_4[var_10_0[var_10_3]]

				table.insert(var_0_25, {
					name = var_10_2,
					male = var_10_7,
					female = var_10_3,
					addons = var_10_4,
					category = var_10_5
				})
			end
		end
	end

	var_0_26 = arg_10_2
	var_0_27 = arg_10_6

	local var_10_8 = var_0_0:recursiveGetChildById("podiumItem")

	var_10_8:setItemId(var_0_24.itemId)

	var_0_23 = var_10_8:getItem()

	var_0_23:setPodiumDirection(var_0_24.direction)
	var_0_23:setOutfit(arg_10_0)
	var_0_0:recursiveGetChildById("searchfilter"):clearText(true)
	onShowPodiumOutfits(true)
	loadMenu(var_0_28[var_0_18])
end

function onShowPodiumOutfits(arg_11_0, arg_11_1)
	local var_11_0 = var_0_0.ScrollBar.selectionList
	local var_11_1 = var_0_23:getOutfit()

	var_11_0:destroyChildren()

	var_11_0.onChildFocusChange = nil

	var_0_1:selectWidget(var_0_13)

	local var_11_2
	local var_11_3 = false

	for iter_11_0, iter_11_1 in pairs(var_0_25) do
		local var_11_4 = iter_11_1.category

		if var_11_1.type == iter_11_1.female then
			var_11_3 = true
		end

		if var_11_4 ~= var_0_18 then
			-- block empty
		elseif arg_11_1 and not string.empty(arg_11_1) and not matchText(arg_11_1, iter_11_1.name) then
			-- block empty
		else
			local var_11_5 = g_ui.createWidget("SelectionButton", var_11_0)

			var_11_5.outfit:setOutfit({
				type = iter_11_1.male,
				head = var_11_1.head,
				body = var_11_1.body,
				legs = var_11_1.legs,
				feet = var_11_1.feet,
				addons = iter_11_1.addons
			})
			var_11_5.name:setText(iter_11_1.name)

			var_11_5.outfitInfo = iter_11_1

			if var_11_1.type == iter_11_1.male or var_11_1.type == iter_11_1.female then
				var_11_2 = var_11_5
			end
		end
	end

	local var_11_6 = var_0_0:recursiveGetChildById("mountName")

	if #var_0_26 > 0 then
		if var_0_24.mounted then
			for iter_11_2, iter_11_3 in pairs(var_0_26) do
				if var_11_1.mount == iter_11_3[1] then
					var_11_6:setText(iter_11_3[2])

					var_0_23.cachedMountId = var_11_1.mount
					var_0_23.cachedOutfitId = var_11_1.type

					break
				end
			end
		else
			var_11_6:setText(var_0_26[1][2])
		end
	end

	if arg_11_0 then
		var_0_2:selectWidget(var_0_0:recursiveGetChildById("outfitCheck"))
		var_0_6:setChecked(var_0_24.showOutfit, false)
		var_0_7:setChecked(var_0_24.mounted, false)
		var_0_8:setChecked(var_11_1.aura, false)
		var_0_9:setChecked(var_0_24.showPodium, false)
		var_0_14:setChecked(true)

		local var_11_7 = var_11_1.addons

		if var_11_7 == 3 then
			var_0_10:setChecked(true)
			var_0_11:setChecked(true)
		elseif var_11_7 == 2 then
			var_0_10:setChecked(false)
			var_0_11:setChecked(true)
		elseif var_11_7 == 1 then
			var_0_10:setChecked(true)
			var_0_11:setChecked(false)
		else
			var_0_10:setChecked(false)
			var_0_11:setChecked(false)
		end
	end

	if var_11_3 then
		var_0_1:selectWidget(var_0_12)
	end

	local var_11_8 = var_11_2 == nil and var_11_0:getFirstChild() or var_11_2

	var_11_0.onChildFocusChange = onOutfitFocusChange

	var_11_0:focusChild(nil)
	var_11_0:focusChild(var_11_8)
	var_11_0:ensureChildVisible(var_11_8)
	var_0_4:selectWidget(nil)
	var_0_4:selectWidget(var_0_0:recursiveGetChildById("HeadButton"))
end

function onShowPodiumMounts(arg_12_0)
	if not var_0_23 then
		return
	end

	local var_12_0 = var_0_0.ScrollBar.selectionList
	local var_12_1 = var_0_23:getOutfit()

	var_12_0:destroyChildren()
	var_12_0:updateScrollBars()

	var_12_0.onChildFocusChange = nil

	local var_12_2

	for iter_12_0, iter_12_1 in pairs(var_0_26) do
		if arg_12_0 and not string.empty(arg_12_0) and not matchText(arg_12_0, iter_12_1[2]) then
			-- block empty
		elseif iter_12_1[4] ~= var_0_18 then
			-- block empty
		else
			local var_12_3 = g_ui.createWidget("SelectionButton", var_12_0)

			var_12_3.outfit:setOutfit({
				type = iter_12_1[1]
			})
			var_12_3.name:setText(iter_12_1[2])

			var_12_3.mountInfo = iter_12_1

			if var_12_1.mount == iter_12_1[1] then
				var_12_2 = var_12_3
			end
		end
	end

	var_12_0.onChildFocusChange = onMountFocusChange

	var_12_0:focusChild(nil)
	var_12_0:focusChild(var_12_2 and var_12_2 or var_12_0:getFirstChild())
end

function onShowPodiumAuras(arg_13_0)
	if not var_0_23 then
		return
	end

	local var_13_0 = var_0_0.ScrollBar.selectionList
	local var_13_1 = var_0_23:getOutfit()

	var_13_0:destroyChildren()
	var_13_0:updateScrollBars()

	var_13_0.onChildFocusChange = nil

	local var_13_2

	for iter_13_0, iter_13_1 in pairs(var_0_27) do
		if arg_13_0 and not string.empty(arg_13_0) and not matchText(arg_13_0, iter_13_1[4]) then
			-- block empty
		else
			local var_13_3 = g_ui.createWidget("SelectionButton", var_13_0)
			local var_13_4 = table.copy(var_13_1)

			var_13_4.aura = iter_13_1[3]
			var_13_4.auraCategory = iter_13_1[2]

			var_13_3.outfit:setOutfit(var_13_4)
			var_13_3.name:setText(iter_13_1[4])

			var_13_3.auraInfo = iter_13_1

			if var_13_1.aura == iter_13_1[3] then
				var_13_2 = var_13_3
			end
		end
	end

	var_13_0.onChildFocusChange = onAuraFocusChange

	var_13_0:focusChild(nil)
	var_13_0:focusChild(var_13_2 and var_13_2 or var_13_0:getFirstChild())
end

function changeOutfitSex(arg_14_0)
	local var_14_0 = var_0_0.ScrollBar.selectionList

	for iter_14_0, iter_14_1 in pairs(var_14_0:getChildren()) do
		local var_14_1 = iter_14_1.outfit:getOutfit()

		var_14_1.type = arg_14_0:getId() == "maleButton" and iter_14_1.outfitInfo.male or iter_14_1.outfitInfo.female

		iter_14_1.outfit:setOutfit(var_14_1)
		iter_14_1.name:setText(iter_14_1.outfitInfo.name)
	end

	local var_14_2 = var_0_23:getOutfit()

	for iter_14_2, iter_14_3 in pairs(var_0_25) do
		if var_14_2.type == iter_14_3.female or var_14_2.type == iter_14_3.male then
			local var_14_3 = arg_14_0:getId() == "maleButton" and iter_14_3.male or iter_14_3.female

			var_0_23:setOutfit({
				type = var_14_3,
				head = var_14_2.head,
				body = var_14_2.body,
				legs = var_14_2.legs,
				feet = var_14_2.feet,
				addons = iter_14_3.addons
			})
			onUpdatePreview(var_0_23:getOutfit())
		end
	end
end

function onUpdatePreview(arg_15_0)
	if not var_0_23 then
		return
	end

	if arg_15_0 then
		var_0_23:setOutfit(arg_15_0)
	end

	var_0_23:setOutfitVisible(var_0_6:isChecked())
	var_0_23:setMountVisible(var_0_7:isChecked())
	var_0_23:setAuraVisible(var_0_8:isChecked())
	var_0_23:setPodiumVisible(var_0_9:isChecked())

	if arg_15_0 and arg_15_0.type > 0 then
		var_0_23.cachedOutfitId = arg_15_0.type
	end
end

function onOutfitFocusChange(arg_16_0, arg_16_1)
	if not arg_16_1 or not var_0_23 then
		return
	end

	local var_16_0 = arg_16_1.outfitInfo

	var_0_0:recursiveGetChildById("outfitName"):setText(var_16_0.name)

	local var_16_1 = var_16_0.addons

	var_0_10:setEnabled(var_16_1 >= 1)
	var_0_11:setEnabled(var_16_1 >= 2)

	local var_16_2 = table.copy(arg_16_1.outfit:getOutfit())

	if var_16_2 then
		if var_0_10:isChecked() and var_0_11:isChecked() and var_16_1 == 3 then
			var_16_2.addons = 3
		elseif var_0_11:isChecked() and var_16_1 > 1 then
			var_16_2.addons = 2
		elseif var_0_10:isChecked() and var_16_1 > 0 then
			var_16_2.addons = 1
		else
			var_16_2.addons = 0
		end

		if var_0_23:getOutfit().mount > 0 then
			var_16_2.mount = var_0_23:getOutfit().mount
		end

		var_16_2.aura = var_0_23:getOutfit().aura
		var_16_2.auraCategory = var_0_23:getOutfit().auraCategory

		onUpdatePreview(var_16_2)
	end
end

function onMountFocusChange(arg_17_0, arg_17_1)
	if not arg_17_1 or not var_0_23 then
		return true
	end

	local var_17_0 = var_0_23:getOutfit()

	var_0_0:recursiveGetChildById("mountName"):setText(arg_17_1.mountInfo[2])

	if var_0_7:isChecked() and not var_0_6:isChecked() then
		var_17_0.type = arg_17_1.mountInfo[1]
	elseif var_0_7:isChecked() and var_0_6:isChecked() then
		var_17_0.mount = arg_17_1.mountInfo[1]
	end

	var_0_23:setOutfit(var_17_0)
	var_0_23:setOutfitVisible(true)

	var_0_23.cachedMountId = arg_17_1.mountInfo[1]
end

function onAuraFocusChange(arg_18_0, arg_18_1)
	if not arg_18_1 or not var_0_23 then
		return true
	end

	local var_18_0 = var_0_23:getOutfit()

	var_0_0:recursiveGetChildById("auraName"):setText(arg_18_1.auraInfo[4])

	if var_0_8:isChecked() then
		var_18_0.aura = arg_18_1.auraInfo[3]
		var_18_0.auraCategory = arg_18_1.auraInfo[2]

		if var_0_7:isChecked() then
			var_0_7:setChecked(false)
		end
	end

	var_0_23:setOutfit(var_18_0)
	var_0_23:setOutfitVisible(var_0_8:isChecked() and var_0_6:isChecked())

	var_0_23.cachedAuraId = arg_18_1.auraInfo[1]
	var_0_23.cachedAuraCid = arg_18_1.auraInfo[3]
	var_0_23.cachedAuraCat = arg_18_1.auraInfo[2]
end

function onChangeOptions(arg_19_0)
	local var_19_0 = var_0_0:recursiveGetChildById("grayHover")

	if arg_19_0:getId() == "outfitCheck" then
		onShowPodiumOutfits(false)
		var_19_0:setVisible(false)
		var_0_12:setVisible(true)
		var_0_13:setVisible(true)
	elseif arg_19_0:getId() == "mountCheck" then
		onShowPodiumMounts()
		var_19_0:setVisible(true)
		var_0_12:setVisible(false)
		var_0_13:setVisible(false)
	elseif arg_19_0:getId() == "presetCheck" then
		-- block empty
	elseif arg_19_0:getId() == "auraCheck" then
		onShowPodiumAuras()
		var_19_0:setVisible(true)
		var_0_12:setVisible(false)
		var_0_13:setVisible(false)
	end
end

function onVisibleOutfit(arg_20_0)
	if not var_0_23 then
		return
	end

	if not var_0_7:isChecked() then
		var_0_23:setOutfitVisible(arg_20_0)

		return
	end

	var_0_23:setOutfitVisible(true)

	local var_20_0 = var_0_23:getOutfit()

	var_20_0.type = arg_20_0 and var_0_23.cachedOutfitId or var_20_0.mount
	var_20_0.mount = arg_20_0 and var_0_23.cachedMountId or 0

	var_0_23:setOutfit(var_20_0)
end

function onVisibleMount(arg_21_0)
	if not var_0_23 then
		return
	end

	local var_21_0 = var_0_0.ScrollBar.selectionList:getFocusedChild()

	if not var_21_0 then
		return
	end

	var_0_23:setMountVisible(arg_21_0)

	var_0_24.mounted = arg_21_0

	if var_0_2:getSelectedWidget():getId() ~= "mountCheck" then
		local var_21_1 = var_0_23:getOutfit()

		var_21_1.mount = arg_21_0 and var_0_23.cachedMountId or 0

		if var_21_1.mount > 0 then
			var_0_23.cachedMountId = var_21_1.mount
		end

		var_0_23:setOutfit(var_21_1)

		return
	end

	local var_21_2 = var_0_23:getOutfit()

	if var_0_6:isChecked() then
		var_21_2.mount = arg_21_0 and var_21_0.mountInfo[1] or 0
		var_0_23.cachedMountId = var_21_2.mount
	else
		var_0_23.cachedOutfitId = var_21_2.type
		var_21_2.type = arg_21_0 and var_21_0.mountInfo[1] or 0
	end

	var_0_23:setOutfit(var_21_2)
end

function onVisibleFloor(arg_22_0)
	local var_22_0 = var_0_0:recursiveGetChildById("previewoutfit")

	if not var_22_0 then
		return
	end

	var_22_0:setImageSource(arg_22_0 and "/images/game/outfit_ground" or "")
end

function onAuraButton(arg_23_0)
	if not var_0_23 then
		return
	end

	var_0_23:setAuraVisible(arg_23_0)
end

function onAddon1Button(arg_24_0)
	if not var_0_23 then
		return
	end

	local var_24_0 = var_0_23:getOutfit()

	if arg_24_0 and var_0_11:isChecked() then
		var_24_0.addons = 3
	elseif arg_24_0 and not var_0_11:isChecked() then
		var_24_0.addons = 2
	elseif not arg_24_0 and var_0_11:isChecked() then
		var_24_0.addons = 2
	elseif not arg_24_0 and not var_0_11:isChecked() then
		var_24_0.addons = 0
	end

	var_0_23:setOutfit(var_24_0)
end

function onAddon2Button(arg_25_0)
	if not var_0_23 then
		return
	end

	local var_25_0 = var_0_23:getOutfit()

	if arg_25_0 and var_0_10:isChecked() then
		var_25_0.addons = 3
	elseif arg_25_0 and not var_0_10:isChecked() then
		var_25_0.addons = 2
	elseif not arg_25_0 and var_0_10:isChecked() then
		var_25_0.addons = 1
	elseif not arg_25_0 and not var_0_10:isChecked() then
		var_25_0.addons = 0
	end

	var_0_23:setOutfit(var_25_0)
end

function rotatePreview(arg_26_0)
	if not var_0_23 then
		return true
	end

	local var_26_0 = var_0_23:getPodiumDir()

	if arg_26_0 then
		if var_26_0 == 0 then
			var_0_23:setPodiumDirection(3)
		else
			var_0_23:setPodiumDirection(var_26_0 - 1)
		end
	elseif var_26_0 >= 3 then
		var_0_23:setPodiumDirection(0)
	else
		var_0_23:setPodiumDirection(var_26_0 + 1)
	end
end

function onColorModeChange(arg_27_0, arg_27_1)
	if not var_0_23 or not arg_27_1 then
		return
	end

	local var_27_0 = arg_27_1:getId()
	local var_27_1 = var_0_23:getOutfit()

	if var_27_0 == "HeadButton" then
		arg_27_1:getParent():setImageClip("0 0 253 18")

		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.mountHead])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.head])
		end
	elseif var_27_0 == "PrimaryButton" then
		arg_27_1:getParent():setImageClip("0 18 253 18")

		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.mountBody])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.body])
		end
	elseif var_27_0 == "SecondaryButton" then
		arg_27_1:getParent():setImageClip("0 36 253 18")

		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.mountLegs])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.legs])
		end
	elseif var_27_0 == "DetailButton" then
		arg_27_1:getParent():setImageClip("0 54 253 18")

		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.mountFeet])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_27_1.feet])
		end
	end
end

function onColorCheckChange(arg_28_0, arg_28_1)
	local var_28_0 = arg_28_1.colorId
	local var_28_1 = var_0_4:getSelectedWidget():getId()

	if var_0_5 then
		var_0_5:setBorderWidth(0)
		var_0_5:setBorderColor("alpha")
		var_0_5:setChecked(false)
	end

	arg_28_1:setBorderWidth(1)
	arg_28_1:setBorderColor("white")

	var_0_5 = arg_28_1

	if not var_0_23 then
		return
	end

	local var_28_2 = var_0_23:getOutfit()

	if var_28_1 == "HeadButton" then
		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_28_2.mountHead = var_28_0
		else
			var_28_2.head = var_28_0
		end
	elseif var_28_1 == "PrimaryButton" then
		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_28_2.mountBody = var_28_0
		else
			var_28_2.body = var_28_0
		end
	elseif var_28_1 == "SecondaryButton" then
		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_28_2.mountLegs = var_28_0
		else
			var_28_2.legs = var_28_0
		end
	elseif var_28_1 == "DetailButton" then
		if var_0_2:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_28_2.mountFeet = var_28_0
		else
			var_28_2.feet = var_28_0
		end
	end

	var_0_23:setOutfit(var_28_2)

	local var_28_3 = var_0_0.ScrollBar.selectionList

	for iter_28_0, iter_28_1 in pairs(var_28_3:getChildren()) do
		local var_28_4 = iter_28_1.outfit:getOutfit()

		var_28_4.mountHead = var_28_2.mountHead
		var_28_4.mountBody = var_28_2.mountBody
		var_28_4.mountLegs = var_28_2.mountLegs
		var_28_4.mountFeet = var_28_2.mountFeet
		var_28_4.head = var_28_2.head
		var_28_4.body = var_28_2.body
		var_28_4.legs = var_28_2.legs
		var_28_4.feet = var_28_2.feet

		iter_28_1.outfit:setOutfit(var_28_4)
	end
end

function onChoosePodiumOutfit()
	if not var_0_23 then
		return
	end

	local var_29_0 = var_0_23:getOutfit()

	var_29_0.type = var_0_6:isChecked() and var_0_23.cachedOutfitId or 0
	var_29_0.mount = var_0_7:isChecked() and var_0_23.cachedMountId or 0

	if not var_0_8:isChecked() then
		var_29_0.auraId = 0
	else
		var_29_0.auraId = var_0_23.cachedAuraId
		var_29_0.auraCategory = var_0_23.cachedAuraCat
		var_29_0.aura = var_0_23.cachedAuraCid
	end

	g_game.changePodiumOutfit(var_29_0, var_0_24.pos, var_0_24.itemId, var_0_23:getPodiumDir(), var_0_9:isChecked())
	close()
end

function onFilterSearch(arg_30_0)
	if var_0_19:isChecked() then
		onShowPodiumOutfits(false, arg_30_0:getText())
	elseif var_0_20:isChecked() then
		onShowPodiumMounts(arg_30_0:getText())
	end
end

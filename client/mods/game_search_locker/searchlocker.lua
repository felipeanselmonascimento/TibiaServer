searchlocker = nil

local var_0_0 = {}
local var_0_1 = {
	17,
	18,
	19,
	20,
	21,
	32
}
local var_0_2 = {
	1,
	7,
	8,
	15,
	17,
	18,
	19,
	20,
	21,
	24,
	32
}
local var_0_3 = {}
local var_0_4 = {}
local var_0_5 = {}
local var_0_6
local var_0_7 = false
local var_0_8
local var_0_9
local var_0_10 = {
	classFilter = -1,
	twoButton = false,
	oneButton = false,
	vocButton = false,
	levelButton = false,
	tierFilter = 0
}
local var_0_11 = {
	max = 0,
	min = 0,
	visibleLabel = 3,
	labelSize = 36,
	maxFitItems = 0,
	labels = {}
}

local function var_0_12(arg_1_0)
	arg_1_0.bottomResizeBorder:enable()

	function arg_1_0.bottomResizeBorder.onDoubleClick()
		arg_1_0:setHeight(arg_1_0.bottomResizeBorder:getMinimum())
	end
end

function init()
	searchlocker = g_ui.displayUI("searchlocker")

	hideSearch()
	searchlocker:getChildById("upButton"):setVisible(false)
	var_0_12(searchlocker)

	searchlocker:recursiveGetChildById("lockerOnly").onCheckChange = function(arg_4_0, arg_4_1)
		toggleShowLockerOnly(arg_4_0, arg_4_1)
	end

	searchlocker:setup()

	var_0_8 = searchlocker:recursiveGetChildById("searchPage")
	var_0_9 = searchlocker:recursiveGetChildById("itemSearchPage")

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onRecvDepotLockerItems = onRecvDepotLockerItems,
		onCloseSearchLocker = onCloseSearchLocker,
		onRecvSearchItem = onRecvSearchItem
	})
end

function terminate()
	if searchlocker then
		searchlocker:destroy()

		searchlocker = nil
	end

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onRecvDepotLockerItems = onRecvDepotLockerItems,
		onCloseSearchLocker = onCloseSearchLocker,
		onRecvSearchItem = onRecvSearchItem
	})
end

function online()
	onCloseSearchLocker()
end

function offline()
	onCloseSearchLocker()
end

function toggle()
	return
end

function hideSearch()
	toggleSearchFocus(false)
	searchlocker:hide()
end

function show()
	searchlocker:show()
end

function onCloseSearchLocker()
	var_0_5 = {}
	var_0_6 = nil
	var_0_0 = {}

	searchlocker:recursiveGetChildById("headerContentPanel"):destroyChildren()
	searchlocker:recursiveGetChildById("itemListAll"):destroyChildren()
	searchlocker:recursiveGetChildById("selectedItem"):setItemId(0)
	onClearHandFilter()
	hideSearch()
end

function onSpecialContainerAvailable(arg_12_0, arg_12_1)
	if not arg_12_1 and searchlocker:isVisible() then
		g_game.doThing(false)
		g_game.closeSearchLocker()
		g_game.doThing(true)
	end
end

function configureList()
	var_0_3 = {}

	for iter_13_0, iter_13_1 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true
	}) do
		var_0_3[iter_13_1] = {}
	end

	var_0_3[MarketCategory.All] = {}

	local var_13_0 = g_things.findThingTypeByAttr(ThingAttrMarket, 0)

	for iter_13_2, iter_13_3 in pairs(var_13_0) do
		if iter_13_3:getId() == 49870 then
			-- block empty
		else
			local var_13_1 = Item.create(iter_13_3:getId())

			if var_13_1 then
				local var_13_2 = iter_13_3:getMarketData()

				if not table.empty(var_13_2) then
					var_13_1:setId(var_13_2.showAs)

					local var_13_3 = {
						displayItem = var_13_1,
						thingType = iter_13_3,
						marketData = var_13_2
					}

					if var_0_3[var_13_2.category] ~= nil then
						table.insert(var_0_3[var_13_2.category], var_13_3)
						table.insert(var_0_3[MarketCategory.All], var_13_3)
					end
				end
			end
		end
	end

	for iter_13_4 = MarketCategory.Ammunition, MarketCategory.WandsRods do
		for iter_13_5, iter_13_6 in pairs(var_0_3[iter_13_4]) do
			table.insert(var_0_3[MarketCategory.WeaponsAll], iter_13_6)
		end
	end

	local function var_13_4(arg_14_0, arg_14_1)
		return string.lower(arg_14_0.marketData.name) < string.lower(arg_14_1.marketData.name)
	end

	for iter_13_7, iter_13_8 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true
	}) do
		if var_0_3[iter_13_8] then
			table.sort(var_0_3[iter_13_8], var_13_4)
		end
	end

	table.sort(var_0_3[MarketCategory.All], var_13_4)

	var_0_4 = {}

	for iter_13_9, iter_13_10 in pairs(g_things.getMarketCategories()) do
		table.insert(var_0_4, {
			iter_13_9,
			iter_13_10
		})
	end

	table.insert(var_0_4, {
		MarketCategory.WeaponsAll,
		"Weapons: All"
	})
	table.insert(var_0_4, {
		MarketCategory.All,
		"All"
	})
	table.sort(var_0_4, function(arg_15_0, arg_15_1)
		return arg_15_0[2] < arg_15_1[2]
	end)
end

function initFields()
	configureList()

	local var_16_0 = searchlocker:recursiveGetChildById("headerContentPanel")

	var_16_0:destroyChildren()

	local var_16_1 = 0

	for iter_16_0, iter_16_1 in pairs(var_0_4) do
		local var_16_2 = g_ui.createWidget("CategoryItemListLabel", var_16_0)
		local var_16_3 = var_16_1 % 2 == 0 and "#414141" or "#484848"

		var_16_2:setActionId(iter_16_1[1])

		var_16_2.color = var_16_3

		var_16_2:setId(iter_16_1[2])
		var_16_2:setText(iter_16_1[2])

		if iter_16_1[1] == MarketCategory.Custom then
			var_16_2:setColor("$var-text-cip-store-sale")
		end

		var_16_2:setBackgroundColor(var_16_3)

		var_16_1 = var_16_1 + 1
	end

	function var_16_0.onChildFocusChange(arg_17_0, arg_17_1)
		onSelectChildCategory(arg_17_0, arg_17_1)
	end
end

function onRequestSearch()
	if not g_game.getLocalPlayer():isInMarket() then
		return true
	end

	g_game.requestSearchLocker()
end

function onRecvDepotLockerItems(arg_19_0)
	if not m_interface.addToPanels(searchlocker) then
		return false
	end

	searchlocker:getChildById("upButton"):setVisible(false)
	searchlocker:getParent():moveChildToIndex(searchlocker, #searchlocker:getParent():getChildren())

	var_0_5 = arg_19_0

	searchlocker:recursiveGetChildById("searchItemButton"):setEnabled(false)
	initFields()
	searchlocker:show()
	var_0_8:setVisible(true)
	var_0_9:setVisible(false)
	toggleSearchFocus(true)
end

function toggleShowLockerOnly(arg_20_0, arg_20_1)
	var_0_7 = arg_20_1

	onSelectChildCategory(nil, var_0_6, true)
end

function getLockerItemCount(arg_21_0, arg_21_1)
	for iter_21_0, iter_21_1 in pairs(var_0_5) do
		if iter_21_1[1] == arg_21_0 and iter_21_1[2] == arg_21_1 then
			return iter_21_1[3]
		end
	end

	return 0
end

function onClearHandFilter()
	searchlocker:recursiveGetChildById("oneButton"):setEnabled(false)
	searchlocker:recursiveGetChildById("oneButton"):setChecked(false)
	searchlocker:recursiveGetChildById("twoButton"):setEnabled(false)
	searchlocker:recursiveGetChildById("twoButton"):setChecked(false)

	var_0_10.oneButton = false
	var_0_10.twoButton = false
end

function onSortLockerFields(arg_23_0, arg_23_1)
	if table.contains({
		"oneButton",
		"twoButton"
	}, arg_23_0:getId()) then
		arg_23_0:setChecked(not arg_23_1)

		var_0_10[arg_23_0:getId()] = not arg_23_1

		if arg_23_0:getId() == "oneButton" then
			var_0_10.twoButton = false

			marketWindow.contentPanel.twoButton:setChecked(false)
		elseif arg_23_0:getId() == "twoButton" then
			marketWindow.contentPanel.oneButton:setChecked(false)

			var_0_10.oneButton = false
		end
	elseif arg_23_0:getId() == "classFilter" then
		var_0_10.classFilter = arg_23_1 > 1 and arg_23_1 - 2 or -1
	elseif arg_23_0:getId() == "tierFilter" then
		var_0_10.tierFilter = arg_23_1 - 1
	end

	onSelectChildCategory(nil, var_0_6, true)
end

function onSellerChange(arg_24_0, arg_24_1)
	onSelectChildCategory(nil, var_0_6, true)
end

local function var_0_13(arg_25_0)
	if arg_25_0 == nil then
		return false
	end

	local var_25_0 = var_0_10.tierFilter
	local var_25_1 = getLockerItemCount(arg_25_0.thingType:getId(), 0)

	if not checkSortLockerOptions(arg_25_0) or var_25_1 == 0 and var_0_7 then
		return false
	end

	if var_0_10.classFilter ~= -1 and arg_25_0.thingType:getClassification() ~= var_0_10.classFilter then
		return false
	end

	if var_25_0 > 0 and arg_25_0.thingType:getClassification() == 0 then
		return false
	end

	return true
end

local function var_0_14(arg_26_0, arg_26_1)
	if arg_26_0 == nil then
		return
	end

	if not var_0_13(arg_26_0) then
		return
	end

	var_0_11.max = var_0_11.max + 1
end

local function var_0_15(arg_27_0, arg_27_1)
	if arg_27_0 == nil then
		return
	end

	local var_27_0 = var_0_10.tierFilter
	local var_27_1 = getLockerItemCount(arg_27_0.thingType:getId(), 0)

	if not checkSortLockerOptions(arg_27_0) or var_27_1 == 0 and var_0_7 then
		return
	end

	if var_0_10.classFilter ~= -1 and arg_27_0.thingType:getClassification() ~= var_0_10.classFilter then
		return
	end

	if var_27_0 > 0 and arg_27_0.thingType:getClassification() == 0 then
		return
	end

	local var_27_2 = g_ui.createWidget("MarketItemList", arg_27_1)

	var_27_2.item:setItemId(arg_27_0.thingType:getId())
	var_27_2.name:setText(arg_27_0.marketData.name)

	if var_27_2.name:isOfflimit() then
		var_27_2.name:setText(short_text(arg_27_0.marketData.name, 15))
		var_27_2.name:setTooltip(arg_27_0.marketData.name)
	end

	var_27_2:setBackgroundColor("#404040")
	var_27_2.item:getItem():setCount(var_27_1)
	var_27_2.item:setActionId(i)
	var_27_2.item:setTooltip(tr("%s%s%s%s", comma_value(var_27_1), "x", var_27_1 > 65000 and "+ " or " ", arg_27_0.marketData.name))

	if var_27_0 ~= 0 then
		var_27_2.item:getItem():setTier(var_27_0)
	end

	if not var_27_2.name:isTextWraped() then
		var_27_2.name:setMarginTop(1)
	end

	if var_27_1 > 0 then
		var_27_2.grayHover:setOpacity("0.0")
	else
		var_27_2.grayHover:setOpacity("0.5")
	end

	function var_27_2.onDoubleClick()
		local var_28_0 = var_27_2.item:getItemId()

		if var_28_0 ~= 0 then
			g_game.requestLockerItem(var_28_0)
		end
	end

	table.insert(var_0_11.labels, var_27_2)
end

function onSelectChildCategory(arg_29_0, arg_29_1, arg_29_2)
	if not searchlocker or not arg_29_1 then
		return true
	end

	local var_29_0 = searchlocker:recursiveGetChildById("itemListAll")

	var_29_0:destroyChildren()
	searchlocker:recursiveGetChildById("searchItemButton"):setEnabled(false)

	local var_29_1

	var_29_1 = not var_0_6 or not table.contains(var_0_1, var_0_6:getActionId())

	if var_0_6 then
		var_0_6:setBackgroundColor(var_0_6.color)
		var_0_6:setColor("#c0c0c0")

		if var_0_6:getActionId() == MarketCategory.Custom then
			var_0_6:setColor("$var-text-cip-store-sale")
		end
	end

	var_0_6 = arg_29_1

	arg_29_1:setBackgroundColor("#585858")
	arg_29_1:setColor("#f4f4f4")

	if table.contains(var_0_1, arg_29_1:getActionId()) then
		searchlocker:recursiveGetChildById("oneButton"):setEnabled(true)
		searchlocker:recursiveGetChildById("twoButton"):setEnabled(true)
	else
		onClearHandFilter()
	end

	if not arg_29_2 then
		var_0_10.classFilter = -1
		var_0_10.tierFilter = 0

		local var_29_2 = searchlocker:recursiveGetChildById("classFilter")
		local var_29_3 = searchlocker:recursiveGetChildById("tierFilter")

		if table.contains(var_0_2, arg_29_1:getActionId()) then
			var_29_2:clearOptions()
			var_29_2:addOption("All", nil, true)
			var_29_2:addOption("None", nil, true)

			for iter_29_0 = 1, 4 do
				var_29_2:addOption("Class " .. iter_29_0, nil, true)
			end

			var_29_3:clearOptions()

			for iter_29_1 = 0, 10 do
				var_29_3:addOption("Tier " .. iter_29_1, nil, true)
			end
		else
			var_29_2:clearOptions()
			var_29_3:clearOptions()
		end
	end

	searchlocker:recursiveGetChildById("selectedItem"):setItemId(0)

	function var_29_0.onChildFocusChange(arg_30_0, arg_30_1)
		onSelectChildItem(arg_30_0, arg_30_1)
	end

	var_0_0 = var_0_3[arg_29_1:getActionId()]
	var_0_11.max = #var_0_0
	var_0_11.maxFitItems = math.floor(var_29_0:getHeight() / var_0_11.labelSize)

	local var_29_4 = searchlocker:recursiveGetChildById("itemListScroll")

	var_29_4:setMinimum(0)

	local var_29_5 = {}

	if var_0_7 then
		var_0_11.max = 0

		for iter_29_2 = 1, #var_0_0 do
			local var_29_6 = var_0_0[iter_29_2]

			if getLockerItemCount(var_29_6.thingType:getId(), 0) > 0 then
				var_0_11.max = var_0_11.max + 1
				var_29_5[#var_29_5 + 1] = var_29_6
			end
		end
	end

	var_29_4:setMaximum(var_0_11.max)

	function var_29_4.onValueChange(arg_31_0, arg_31_1, arg_31_2)
		onItemScrollValueChange(var_29_4, arg_31_1, arg_31_2, var_0_0, var_29_5)
	end

	for iter_29_3 = 1, #var_0_3[arg_29_1:getActionId()] do
		local var_29_7 = var_0_0[iter_29_3]

		var_0_15(var_29_7, var_29_0)

		if #var_0_11.labels >= var_0_11.visibleLabel then
			break
		end
	end

	updateItemWindow(var_0_0)
end

local function var_0_16(arg_32_0, arg_32_1, arg_32_2, arg_32_3, arg_32_4, arg_32_5)
	if not arg_32_0 then
		return false
	end

	local var_32_0 = arg_32_1 > 0 and arg_32_2 + arg_32_3 - 1 or arg_32_2 + arg_32_3
	local var_32_1 = var_0_7 and arg_32_5[var_32_0] or arg_32_4[var_32_0]

	if not var_32_1 then
		return false
	end

	local var_32_2 = var_0_10.tierFilter
	local var_32_3 = getLockerItemCount(var_32_1.thingType:getId(), 0)

	if not checkSortLockerOptions(var_32_1) or var_32_3 == 0 and var_0_7 then
		return false
	end

	local var_32_4 = var_32_0 % 2 == 0 and "#484848" or "#414141"

	arg_32_0:setBackgroundColor(var_32_4)

	arg_32_0.background = var_32_4

	if arg_32_0.item then
		arg_32_0.item:setActionId(arg_32_3)
		arg_32_0.item:setItemId(var_32_1.thingType:getId())
		arg_32_0.item:getItem():setCount(var_32_3)
		arg_32_0.item:setActionId(arg_32_3)
		arg_32_0.item:setTooltip(tr("%s%s%s%s", comma_value(var_32_3), "x", var_32_3 > 65000 and "+ " or " ", var_32_1.marketData.name))

		if var_32_2 ~= 0 then
			arg_32_0.item:getItem():setTier(var_32_2)
		end
	end

	if arg_32_0.name then
		arg_32_0.name:setText(var_32_1.marketData.name)

		if arg_32_0.name:isOfflimit() then
			arg_32_0.name:setText(short_text(var_32_1.marketData.name, 15))
			arg_32_0.name:setTooltip(var_32_1.marketData.name)
		end

		if not arg_32_0.name:isTextWraped() then
			arg_32_0.name:setMarginTop(1)
		end
	end

	arg_32_0:setBackgroundColor("#404040")

	if arg_32_0.grayHover then
		if var_32_3 > 0 then
			arg_32_0.grayHover:setOpacity("0.0")
		else
			arg_32_0.grayHover:setOpacity("0.5")
		end
	end
end

function onItemScrollValueChange(arg_33_0, arg_33_1, arg_33_2, arg_33_3, arg_33_4)
	local var_33_0 = math.max(var_0_11.min, arg_33_1)

	if var_33_0 + var_0_11.maxFitItems - 1 > var_0_11.max then
		var_33_0 = var_0_11.max - var_0_11.maxFitItems + 1
	end

	for iter_33_0, iter_33_1 in ipairs(var_0_11.labels) do
		if not iter_33_1 then
			return
		end

		var_0_16(iter_33_1, arg_33_1, var_33_0, iter_33_0, arg_33_3, arg_33_4)
	end
end

function updateItemWindow(arg_34_0)
	var_0_11.labels = {}

	local var_34_0 = searchlocker:recursiveGetChildById("itemListAll")

	var_34_0:destroyChildren()

	local var_34_1 = {}

	for iter_34_0 = 1, #arg_34_0 do
		local var_34_2 = arg_34_0[iter_34_0]

		if var_0_13(var_34_2) then
			table.insert(var_34_1, var_34_2)
		end
	end

	local var_34_3 = 0
	local var_34_4 = 0

	for iter_34_1 = 1, #var_34_1 do
		local var_34_5 = var_34_1[iter_34_1]

		var_0_15(var_34_5, var_34_0)

		if #var_0_11.labels >= var_0_11.visibleLabel then
			break
		end
	end

	var_0_11.max = #var_34_1

	local var_34_6 = searchlocker:recursiveGetChildById("itemListScroll")

	var_34_6:setValue(0)

	var_0_11.maxFitItems = math.floor(var_34_0:getHeight() / var_0_11.labelSize)

	var_34_6:setMinimum(var_0_11.min)

	local var_34_7 = {}

	if var_0_7 then
		var_0_11.max = 0

		for iter_34_2 = 1, #var_34_1 do
			local var_34_8 = var_34_1[iter_34_2]

			if getLockerItemCount(var_34_8.thingType:getId(), 0) > 0 then
				var_0_11.max = var_0_11.max + 1
				var_34_7[#var_34_7 + 1] = var_34_8
			end
		end
	end

	var_34_6:setMaximum(var_0_11.max)

	function var_34_6.onValueChange(arg_35_0, arg_35_1, arg_35_2)
		onItemScrollValueChange(arg_35_0, arg_35_1, arg_35_2, var_34_1, var_34_7)
	end
end

function onSelectChildItem(arg_36_0, arg_36_1)
	if not arg_36_1 then
		return
	end

	if lastSelectedItem then
		lastSelectedItem:setBackgroundColor("#404040")
	end

	lastSelectedItem = arg_36_1

	arg_36_1:setBackgroundColor("#585858")

	local var_36_0 = arg_36_1.item:getItemId()
	local var_36_1 = arg_36_1.item:getItem():getTier()
	local var_36_2 = searchlocker:recursiveGetChildById("selectedItem")

	var_36_2:setItemId(var_36_0)
	var_36_2:getItem():setTier(var_36_1)

	if var_36_0 == 22118 then
		var_36_2:getItem():setCount(g_game.getTransferableTibiaCoins())
	else
		var_36_2:getItem():setCount(getLockerItemCount(var_36_0, var_36_1))
	end

	searchlocker:recursiveGetChildById("searchItemButton"):setEnabled(true)

	searchlocker:recursiveGetChildById("searchItemButton").onClick = function()
		g_game.requestLockerItem(var_36_0)
	end
end

function checkSortLockerOptions(arg_38_0)
	local var_38_0 = g_game.getLocalPlayer()

	if not var_38_0 then
		return false
	end

	local var_38_1 = var_38_0:getLevel()
	local var_38_2 = translateWheelVocation(var_38_0:getVocation())

	if var_0_10.levelButton and var_38_1 < arg_38_0.marketData.requiredLevel then
		return false
	end

	if var_0_10.vocButton then
		local var_38_3 = arg_38_0.marketData.restrictVocation

		if #var_38_3 > 0 and not table.contains(var_38_3, var_38_2) then
			return false
		end
	end

	if var_0_10.oneButton and arg_38_0.thingType:getClothSlot() ~= 6 then
		return false
	end

	if var_0_10.twoButton and arg_38_0.thingType:getClothSlot() ~= 0 then
		return false
	end

	local var_38_4 = searchlocker:recursiveGetChildById("searchText"):getText():lower()

	if #var_38_4 > 2 and not arg_38_0.marketData.name:lower():find(var_38_4) then
		return false
	end

	local var_38_5 = searchlocker:recursiveGetChildById("sellerOptions"):getCurrentOption()

	if var_38_5.text ~= "All Traders" and arg_38_0.thingType and not arg_38_0.thingType:hasNpcSale(var_38_5.text) then
		return false
	end

	return true
end

function onRecvSearchItem(arg_39_0, arg_39_1, arg_39_2, arg_39_3, arg_39_4, arg_39_5, arg_39_6)
	var_0_8:setVisible(false)
	var_0_9:setVisible(true)
	searchlocker:getChildById("upButton"):setVisible(true)
	var_0_9:recursiveGetChildById("itemsNameLabel"):setText(getItemServerName(arg_39_0):lower())
	var_0_9:recursiveGetChildById("depotAmount"):setText(comma_value(arg_39_2))

	local var_39_0 = var_0_9:recursiveGetChildById("depotButton")

	var_39_0:setEnabled(arg_39_2 > 0)

	function var_39_0.onClick()
		setupSearchItemList(var_39_0, arg_39_3, arg_39_0)
	end

	var_0_9:recursiveGetChildById("stashAmount"):setText(comma_value(#arg_39_6))

	local var_39_1 = var_0_9:recursiveGetChildById("stashButton")

	var_39_1:setEnabled(#arg_39_6 > 0)

	function var_39_1.onClick()
		setupSearchItemList(var_39_1, arg_39_6, arg_39_0)
	end

	var_0_9:recursiveGetChildById("mailBoxAmount"):setText(comma_value(arg_39_4))

	local var_39_2 = var_0_9:recursiveGetChildById("mailBoxButton")

	var_39_2:setEnabled(arg_39_4 > 0)

	function var_39_2.onClick()
		setupSearchItemList(var_39_2, arg_39_5, arg_39_0)
	end

	if arg_39_2 > 0 then
		setupSearchItemList(var_39_0, arg_39_3, arg_39_0)
	elseif #arg_39_6 > 0 then
		setupSearchItemList(var_39_1, arg_39_6, arg_39_0)
	elseif arg_39_4 > 0 then
		setupSearchItemList(var_39_2, arg_39_5, arg_39_0)
	else
		setupSearchItemList(nil, {}, arg_39_0)
	end
end

function setupSearchItemList(arg_43_0, arg_43_1, arg_43_2)
	local var_43_0 = 36

	var_0_9:recursiveGetChildById("mailBoxButton"):setOn(false)
	var_0_9:recursiveGetChildById("stashButton"):setOn(false)
	var_0_9:recursiveGetChildById("depotButton"):setOn(false)

	local var_43_1 = 32

	if arg_43_0 and (arg_43_0:getId() == "depotButton" or arg_43_0:getId() == "mailBoxButton") then
		var_43_0 = 36

		arg_43_0:setOn(true)

		if arg_43_0:getId() == "mailBoxButton" then
			var_43_1 = 33
		end
	elseif arg_43_0 and arg_43_0:getId() == "stashButton" then
		var_43_0 = 1

		arg_43_0:setOn(true)
	end

	local var_43_2 = var_0_9:recursiveGetChildById("itemsList")

	var_43_2:destroyChildren()

	local var_43_3 = 1

	for iter_43_0 = 1, var_43_0 do
		local var_43_4 = g_ui.createWidget("Item", var_43_2)
		local var_43_5 = arg_43_1[iter_43_0]

		var_43_4:setBorderColor("red")

		if arg_43_0 and arg_43_0:getId() ~= "stashButton" then
			if var_43_5 then
				var_43_4:setItem(var_43_5)

				var_43_4.position = {
					x = 65535,
					y = var_43_1,
					z = iter_43_0 - 1
				}

				var_43_5:setPosition(var_43_4.position)
			end
		elseif arg_43_0 and arg_43_0:getId() == "stashButton" then
			var_43_4:setVirtual(true)
			var_43_4:setItemId(var_43_5[1])
			var_43_4:setItemCount(var_43_5[2])

			var_43_3 = var_43_5[2]
		end
	end

	local var_43_6 = var_0_9:recursiveGetChildById("retrieveButton")

	if arg_43_0 then
		var_43_6:setEnabled(true)

		function var_43_6.onClick()
			if arg_43_0:getId() == "depotButton" or arg_43_0:getId() == "mailBoxButton" then
				g_game.retrieveDisplayed(arg_43_2, var_43_1 == 32 and 1 or 2)
			else
				modules.game_stash.withdrawItemID(arg_43_2, var_43_3)
			end
		end
	else
		var_43_6:setEnabled(false)
	end
end

function toggleSearchFocus(arg_45_0)
	local var_45_0 = searchlocker:recursiveGetChildById("clickablePanel")

	if not arg_45_0 and var_45_0 then
		local var_45_1 = g_window.getMousePosition()

		if var_45_0:containsPoint(var_45_1) then
			arg_45_0 = true
		end
	end

	if arg_45_0 then
		KeyBinds:reset()
	else
		KeyBinds:setupAndReset(Options.currentHotkeySetName, Options.isChatOnEnabled and "chatOn" or "chatOff")
	end

	if var_45_0 and arg_45_0 then
		var_45_0:setPhantom(true)
	elseif var_45_0 then
		var_45_0:setPhantom(false)

		function var_45_0.onClick()
			m_interface.toggleInternalFocus()
			toggleSearchFocus(not arg_45_0)
		end
	end

	m_interface.toggleFocus(arg_45_0, "searchlocker")

	if arg_45_0 then
		searchlocker:setBorderWidth(2)
		searchlocker:setBorderColor("white")
		searchlocker:recursiveGetChildById("searchText"):recursiveFocus(ActiveFocusReason)
	else
		searchlocker:setBorderWidth(0)
	end
end

function clearSearch()
	searchlocker:recursiveGetChildById("searchText"):setText("")
end

function onTextChange()
	if not var_0_6 then
		local var_48_0 = searchlocker:recursiveGetChildById("headerContentPanel"):getChildren()

		if #var_48_0 > 0 then
			onSelectChildCategory(nil, var_48_0[1], true)
		end
	end

	updateItemWindow(var_0_0)
end

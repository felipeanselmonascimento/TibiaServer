CyclopediaItems = {}
CyclopediaItems.__index = CyclopediaItems
_G.CyclopediaItems = CyclopediaItems

local var_0_0 = {}
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5 = {}
local var_0_6 = {
	classOptions = -1,
	twoHandButton = false,
	oneHandButton = false,
	vocButton = false,
	levelButton = false
}
local var_0_7 = {
	17,
	18,
	19,
	20,
	21,
	27
}
local var_0_8 = {
	1,
	3,
	7,
	8,
	15,
	17,
	18,
	19,
	20,
	24,
	27
}

function CyclopediaItems.terminate()
	CyclopediaItems.saveJson()
end

function CyclopediaItems.loadJson()
	if not LoadedPlayer:isLoaded() then
		return true
	end

	local var_2_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/itemprices.json"

	if g_resources.fileExists(var_2_0) then
		local var_2_1, var_2_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_2_0))
		end)

		if not var_2_1 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_2_2)
		end

		var_0_5 = var_2_2
	else
		var_0_5.customSalePrices = {}
		var_0_5.primaryLootValueSources = {}

		CyclopediaItems.saveJson()
	end

	if table.empty(var_0_5) then
		var_0_5 = {
			primaryLootValueSources = {},
			customSalePrices = {}
		}
	end

	local var_2_3 = {}

	for iter_2_0, iter_2_1 in pairs(var_0_5.primaryLootValueSources) do
		table.insert(var_2_3, iter_2_0)
	end

	local var_2_4 = g_things.getItemsPrice()

	for iter_2_2, iter_2_3 in pairs(var_0_5.customSalePrices) do
		var_2_4[tonumber(iter_2_2) or iter_2_2] = iter_2_3
	end

	local var_2_5 = g_game.getLocalPlayer()

	if not var_2_5 then
		return true
	end

	var_2_5:setCyclopediaMarketList(var_2_3)
	var_2_5:setCyclopediaCustomPrice(var_2_4)
end

function CyclopediaItems.saveJson()
	if not LoadedPlayer:isLoaded() then
		return true
	end

	local var_4_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/itemprices.json"
	local var_4_1, var_4_2 = pcall(function()
		return json.encode(var_0_5, 2)
	end)

	if not var_4_1 then
		return g_logger.error("Error while saving profile itemsData. Data won't be saved. Details: " .. var_4_2)
	end

	if var_4_2:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_4_0, var_4_2)
end

function CyclopediaItems.onInspection(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	if arg_6_0 ~= 1 then
		return
	end

	CyclopediaItems.showItemDescription(arg_6_3)
end

function CyclopediaItems.loadItems()
	var_0_0 = {}

	for iter_7_0, iter_7_1 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true
	}) do
		var_0_0[iter_7_1] = {}
	end

	local var_7_0 = g_game.getUnsortedCyclopediaItems and g_game.getUnsortedCyclopediaItems() or {}
	local var_7_1 = g_things.findThingTypeByAttr(ThingAttrMarket, 0)

	for iter_7_2 = 1, #var_7_1 do
		local var_7_2 = var_7_1[iter_7_2]
		local var_7_3 = Item.create(var_7_2:getId())

		if var_7_3 then
			local var_7_4 = var_7_2:getMarketData()

			if not table.empty(var_7_4) then
				var_7_3:setId(var_7_4.showAs)

				local var_7_5 = {
					displayItem = var_7_3,
					thingType = var_7_2,
					marketData = var_7_4
				}

				if var_0_0[var_7_4.category] ~= nil then
					table.insert(var_0_0[var_7_4.category], var_7_5)
				end
			end
		end
	end

	local var_7_6 = {
		{
			name = "gold coin",
			id = 3031
		},
		{
			name = "platinum coin",
			id = 3035
		},
		{
			name = "crystal coin",
			id = 3043
		}
	}

	for iter_7_3, iter_7_4 in pairs(var_7_6) do
		local var_7_7 = g_things.getThingType(iter_7_4.id)
		local var_7_8 = Item.create(var_7_7:getId())

		if var_7_8 then
			local var_7_9 = var_7_7:getMarketData()

			var_7_9.category = 30
			var_7_9.name = iter_7_4.name

			local var_7_10 = {
				displayItem = var_7_8,
				thingType = var_7_7,
				marketData = var_7_9
			}

			table.insert(var_0_0[var_7_9.category], var_7_10)
		end
	end

	for iter_7_5, iter_7_6 in pairs(var_7_0) do
		local var_7_11 = g_things.getThingType(iter_7_5)
		local var_7_12 = Item.create(var_7_11:getId())
		local var_7_13 = var_7_11:getMarketData()

		var_7_13.category = MarketCategory.Unassigned
		var_7_13.name = iter_7_6

		local var_7_14 = {
			displayItem = var_7_12,
			thingType = var_7_11,
			marketData = var_7_13
		}

		table.insert(var_0_0[var_7_13.category], var_7_14)
	end

	for iter_7_7 = MarketCategory.Ammunition, MarketCategory.WandsRods do
		for iter_7_8, iter_7_9 in pairs(var_0_0[iter_7_7]) do
			table.insert(var_0_0[MarketCategory.WeaponsAll], iter_7_9)
		end
	end

	local function var_7_15(arg_8_0, arg_8_1)
		return string.lower(arg_8_0.marketData.name) < string.lower(arg_8_1.marketData.name)
	end

	for iter_7_10, iter_7_11 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true
	}) do
		if var_0_0[iter_7_11] then
			table.sort(var_0_0[iter_7_11], var_7_15)
		end
	end
end

function CyclopediaItems.showCategories()
	local var_9_0 = 0

	function VisibleCyclopediaPanel.leftInfo.categoriesList.onChildFocusChange(arg_10_0, arg_10_1)
		CyclopediaItems.categoryListChildFocus(arg_10_0, arg_10_1)
	end

	local var_9_1 = {}

	for iter_9_0, iter_9_1 in pairs(g_things.getMarketCategories()) do
		if iter_9_0 > 0 then
			table.insert(var_9_1, {
				iter_9_0,
				iter_9_1
			})
		end
	end

	table.insert(var_9_1, {
		30,
		"Gold"
	})
	table.insert(var_9_1, {
		MarketCategory.Unassigned,
		"Unsorted"
	})
	table.insert(var_9_1, {
		MarketCategory.WeaponsAll,
		"Weapons: All"
	})
	table.sort(var_9_1, function(arg_11_0, arg_11_1)
		return arg_11_0[2] < arg_11_1[2]
	end)

	for iter_9_2, iter_9_3 in ipairs(var_9_1) do
		local var_9_2 = g_ui.createWidget("CategoryItemListLabel", VisibleCyclopediaPanel.leftInfo.categoriesList)
		local var_9_3 = var_9_0 % 2 == 0 and "#414141" or "#484848"

		var_9_2:setActionId(iter_9_3[1])
		var_9_2:setId(iter_9_3[2])

		var_9_2.color = var_9_3

		var_9_2:setText(iter_9_3[2])

		if iter_9_3[1] == MarketCategory.Custom then
			var_9_2:setColor("$var-text-cip-store-sale")
		end

		var_9_2:setBackgroundColor(var_9_3)

		var_9_0 = var_9_0 + 1
	end

	if VisibleCyclopediaPanel.leftInfo.itemList then
		VisibleCyclopediaPanel.leftInfo.itemList:destroyChildren()
	end

	local var_9_4 = VisibleCyclopediaPanel.leftInfo.categoriesList:getFirstChild()

	VisibleCyclopediaPanel.leftInfo.categoriesList:moveChildToIndex(var_9_4, 2)

	local var_9_5 = VisibleCyclopediaPanel.leftInfo.categoriesList:getChildById("Weapons: All")

	VisibleCyclopediaPanel.leftInfo.categoriesList:moveChildToIndex(var_9_5, VisibleCyclopediaPanel.leftInfo.categoriesList:getChildCount())

	function VisibleCyclopediaPanel.leftInfo.itemList.onChildFocusChange(arg_12_0, arg_12_1)
		CyclopediaItems.itemListChildFocus(arg_12_0, arg_12_1)
	end

	VisibleCyclopediaPanel:focus()
	VisibleCyclopediaPanel:recursiveGetChildById("searchText"):focus()
end

function CyclopediaItems.categoryListChildFocus(arg_13_0, arg_13_1)
	if not VisibleCyclopediaPanel or VisibleCyclopediaPanel:getId() ~= "itemDataPanel" then
		return
	end

	if VisibleCyclopediaPanel.leftInfo.itemList then
		VisibleCyclopediaPanel.leftInfo.itemList:destroyChildren()
	end

	VisibleCyclopediaPanel.leftInfo.imageWidget.itemImage:setItemId(0)

	if #VisibleCyclopediaPanel.leftInfo.searchText:getText() > 0 then
		VisibleCyclopediaPanel.leftInfo.searchText:clearText()
	end

	if var_0_2 then
		var_0_2:setBackgroundColor(var_0_2.color)
		var_0_2:setColor("#c0c0c0")

		if var_0_2:getActionId() == MarketCategory.Custom then
			var_0_2:setColor("$var-text-cip-store-sale")
		end
	end

	var_0_2 = arg_13_1

	arg_13_1:setBackgroundColor("#585858")
	arg_13_1:setColor("#f4f4f4")

	if table.contains(var_0_7, arg_13_1:getActionId()) then
		VisibleCyclopediaPanel.leftInfo.oneHandButton:setEnabled(true)
		VisibleCyclopediaPanel.leftInfo.twoHandButton:setEnabled(true)
	else
		VisibleCyclopediaPanel.leftInfo.oneHandButton:setEnabled(false)
		VisibleCyclopediaPanel.leftInfo.twoHandButton:setEnabled(false)
		VisibleCyclopediaPanel.leftInfo.oneHandButton:setChecked(false)
		VisibleCyclopediaPanel.leftInfo.twoHandButton:setChecked(false)

		var_0_6.oneHandButton = false
		var_0_6.twoHandButton = false
	end

	if table.contains(var_0_8, arg_13_1:getActionId()) then
		VisibleCyclopediaPanel.leftInfo.classOptions:clearOptions()
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("All", nil, true)
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("None", nil, true)
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("Class 1", nil, true)
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("Class 2", nil, true)
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("Class 3", nil, true)
		VisibleCyclopediaPanel.leftInfo.classOptions:addOption("Class 4", nil, true)
	else
		VisibleCyclopediaPanel.leftInfo.classOptions:clearOptions()
	end

	function VisibleCyclopediaPanel.leftInfo.itemList.onChildFocusChange(arg_14_0, arg_14_1)
		CyclopediaItems.itemListChildFocus(arg_14_0, arg_14_1)
	end

	for iter_13_0, iter_13_1 in ipairs(var_0_0[arg_13_1:getActionId()]) do
		if not CyclopediaItems.checkSortOptions(iter_13_1) then
			-- block empty
		else
			local var_13_0 = g_ui.createWidget("ItemListLabel", VisibleCyclopediaPanel.leftInfo.itemList)

			var_13_0.item:setItemId(iter_13_1.thingType:getId())

			if #iter_13_1.marketData.name >= 20 then
				var_13_0.name:setTextWrap(true)
			end

			var_13_0.name:setText(iter_13_1.marketData.name)

			if var_13_0.name:isTextWraped() then
				var_13_0.name:setMarginTop(0)
			end

			if modules.game_analyser.isInDropTracker(iter_13_1.thingType:getId()) then
				var_13_0.name:setColor("#FF9854")
			else
				var_13_0.name:setColor("#c0c0c0")
			end

			var_13_0:setBackgroundColor("#404040")
		end
	end

	local var_13_1 = VisibleCyclopediaPanel.leftInfo.itemList:getChildren()[1]

	if var_13_1 then
		VisibleCyclopediaPanel.leftInfo.itemList:onChildFocusChange(var_13_1, nil, KeyboardFocusReason)
	end

	var_0_3 = nil
	var_0_4 = nil
end

function CyclopediaItems.itemListChildFocus(arg_15_0, arg_15_1)
	if not arg_15_1 or not arg_15_1.item then
		return
	end

	VisibleCyclopediaPanel.leftInfo.imageWidget.itemImage:setItemId(arg_15_1.item:getItemId())
	g_game.sendInspectionObject(3, arg_15_1.item:getItemId(), 0)
	VisibleCyclopediaPanel.panelitemshide:setVisible(true)
	VisibleCyclopediaPanel.leftInfo.header:setVisible(true)
	VisibleCyclopediaPanel.leftInfo.circlemarket:setVisible(true)
	VisibleCyclopediaPanel.leftInfo.circlenpc:setVisible(true)
	VisibleCyclopediaPanel.leftInfo.circlenpc:setChecked(true)
	VisibleCyclopediaPanel.emptyLabel:setVisible(false)

	local var_15_0 = arg_15_1.item:getItem()
	local var_15_1 = var_15_0:getProficiencyId()

	VisibleCyclopediaPanel.panelitemshide.proficiency:setVisible(var_15_1 > 0)

	if var_15_1 > 0 then
		function VisibleCyclopediaPanel.panelitemshide.proficiency.onClick()
			modules.game_cyclopedia.toggle()
			modules.game_proficiency.requestOpenWindow(var_15_0)
		end
	end

	if var_0_1 then
		var_0_1:setBackgroundColor("#404040")
	end

	arg_15_1:setBackgroundColor("#585858")

	var_0_1 = arg_15_1
	var_0_3 = nil
	var_0_4 = nil

	CyclopediaItems.showNpcData(arg_15_1.item:getItem())
	CyclopediaItems.showItemPrice(arg_15_1.item:getItem())

	local var_15_2 = false

	if var_0_5.primaryLootValueSources[tostring(arg_15_1.item:getItemId())] then
		VisibleCyclopediaPanel.leftInfo.circlenpc:setChecked(false)
		VisibleCyclopediaPanel.leftInfo.circlemarket:setChecked(true)
	else
		VisibleCyclopediaPanel.leftInfo.circlenpc:setChecked(true)
		VisibleCyclopediaPanel.leftInfo.circlemarket:setChecked(false)
	end

	local var_15_3 = lootData.listType
	local var_15_4 = var_15_3 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

	if var_15_4 and table.contains(var_15_4, arg_15_1.item:getItem():getId()) then
		VisibleCyclopediaPanel.panelitemshide.checkLootbox:setChecked(true)
	else
		VisibleCyclopediaPanel.panelitemshide.checkLootbox:setChecked(false)
	end

	if var_15_3 == "blacklist" then
		VisibleCyclopediaPanel.panelitemshide.lootBox:setImageSource("/mods/game_cyclopedia/images/ui/names/skipwhen")
	else
		VisibleCyclopediaPanel.panelitemshide.lootBox:setImageSource("/mods/game_cyclopedia/images/ui/names/lootwhen")
	end

	if modules.game_npctrade.inWhiteList(arg_15_1.item:getItem():getId()) then
		VisibleCyclopediaPanel.panelitemshide.quickListbox:setChecked(true)
	else
		VisibleCyclopediaPanel.panelitemshide.quickListbox:setChecked(false)
	end

	local var_15_5 = VisibleCyclopediaPanel:recursiveGetChildById("checkbox-track-drops")

	if var_15_5 then
		local var_15_6 = modules.game_analyser.isInDropTracker(arg_15_1.item:getItem():getId())

		var_15_5:setChecked(var_15_6)

		if var_15_6 then
			-- block empty
		end
	end
end

function CyclopediaItems.updateDropTracker(arg_17_0, arg_17_1)
	if not var_0_1 or not var_0_1.item then
		return
	end

	arg_17_0:setChecked(not arg_17_1)
	var_0_1.name:setColor(arg_17_1 and "#c0c0c0" or "#FF9854")
	modules.game_analyser.managerDropTracker(var_0_1.item:getItem():getId(), arg_17_0:isChecked())
end

function CyclopediaItems.showNpcData(arg_18_0)
	local var_18_0 = arg_18_0:getNPCSaleData()

	VisibleCyclopediaPanel.panelitemshide.sellToList:destroyChildren()
	VisibleCyclopediaPanel.panelitemshide.buyFromList:destroyChildren()

	local var_18_1 = 0
	local var_18_2 = 0
	local var_18_3 = false
	local var_18_4 = false

	for iter_18_0, iter_18_1 in pairs(var_18_0) do
		repeat
		local var_18_5 = iter_18_1.buyPrice
		local var_18_6 = iter_18_1.salePrice
		local var_18_7 = iter_18_1.name
		local var_18_8 = iter_18_1.location

		if var_18_5 ~= 0 then
			if var_18_7 == "Rashid" and var_18_3 or var_18_7 == "Yasir" and var_18_4 then
				break
			end

			if var_18_7 == "Rashid" then
				var_18_3 = true
				var_18_8 = "Various Locations"
			elseif var_18_7 == "Yasir" then
				var_18_4 = true
				var_18_8 = "Various Locations"
			end

			local var_18_9 = g_ui.createWidget("SaleList", VisibleCyclopediaPanel.panelitemshide.sellToList)
			local var_18_10 = var_18_1 % 2 == 0 and "#414141" or "#484848"

			var_18_9.valueLabel:setText(comma_value(var_18_5) .. " gp, " .. var_18_7)
			var_18_9.locationLabel:setText("Residence: " .. var_18_8)

			if var_18_1 == 0 then
				var_18_9:setBackgroundColor("#585858")
				var_18_9.valueLabel:setColor("#f4f4f4")
				var_18_9.locationLabel:setColor("#f4f4f4")

				var_0_3 = var_18_9
			else
				var_18_9:setBackgroundColor(var_18_10)
			end

			var_18_9:setId(var_18_10)

			var_18_1 = var_18_1 + 1
		end

		if var_18_6 ~= 0 then
			local var_18_11 = g_ui.createWidget("SaleList", VisibleCyclopediaPanel.panelitemshide.buyFromList)
			local var_18_12 = var_18_2 % 2 == 0 and "#414141" or "#484848"

			if iter_18_1.currencyQuestFlagDisplayName == "" then
				var_18_11.valueLabel:setText(comma_value(var_18_6) .. " gp, " .. var_18_7)
			else
				var_18_11.valueLabel:setText(comma_value(var_18_6) .. " x " .. iter_18_1.currencyQuestFlagDisplayName .. ", " .. var_18_7)
			end

			var_18_11.locationLabel:setText("Residence: " .. var_18_8)

			if var_18_2 == 0 then
				var_18_11:setBackgroundColor("#585858")
				var_18_11.valueLabel:setColor("#f4f4f4")
				var_18_11.locationLabel:setColor("#f4f4f4")

				var_0_4 = var_18_11
			else
				var_18_11:setBackgroundColor(var_18_12)
			end

			var_18_11:setId(var_18_12)

			var_18_2 = var_18_2 + 1
		end

		until true
	end

	function VisibleCyclopediaPanel.panelitemshide.sellToList.onChildFocusChange(arg_19_0, arg_19_1)
		CyclopediaItems.onSelectBuyChild(arg_19_0, arg_19_1)
	end

	function VisibleCyclopediaPanel.panelitemshide.buyFromList.onChildFocusChange(arg_20_0, arg_20_1)
		CyclopediaItems.onSelectSaleChild(arg_20_0, arg_20_1)
	end
end

function CyclopediaItems.onSelectBuyChild(arg_21_0, arg_21_1)
	if var_0_3 == arg_21_1 or not arg_21_1.valueLabel then
		return
	end

	if var_0_3 then
		var_0_3:setBackgroundColor(var_0_3:getId())
		var_0_3.valueLabel:setColor("#c0c0c0")
		var_0_3.locationLabel:setColor("#c0c0c0")
	end

	arg_21_1:setBackgroundColor("#585858")
	arg_21_1.valueLabel:setColor("#f7f7f7")
	arg_21_1.locationLabel:setColor("#f7f7f7")

	var_0_3 = arg_21_1
end

function CyclopediaItems.onSelectSaleChild(arg_22_0, arg_22_1)
	if var_0_4 == arg_22_1 or not arg_22_1.valueLabel then
		return
	end

	if var_0_4 then
		var_0_4:setBackgroundColor(var_0_4:getId())
		var_0_4.valueLabel:setColor("#c0c0c0")
		var_0_4.locationLabel:setColor("#c0c0c0")
	end

	arg_22_1:setBackgroundColor("#585858")
	arg_22_1.valueLabel:setColor("#f7f7f7")
	arg_22_1.locationLabel:setColor("#f7f7f7")

	var_0_4 = arg_22_1
end

function CyclopediaItems.showItemPrice(arg_23_0)
	local var_23_0 = arg_23_0:getAverageMarketValue()

	VisibleCyclopediaPanel.panelitemshide.averageMarketPrice:setText(comma_value(var_23_0))

	local var_23_1 = false

	if var_0_5.primaryLootValueSources[tostring(arg_23_0:getId())] then
		var_23_1 = true
	end

	local var_23_2 = var_23_1 and var_23_0 or arg_23_0:getDefaultValue()

	if var_23_2 == 0 then
		var_23_2 = var_23_0
	end

	if var_0_5.customSalePrices[tostring(arg_23_0:getId())] then
		var_23_2 = var_0_5.customSalePrices[tostring(arg_23_0:getId())]

		VisibleCyclopediaPanel.panelitemshide.customPrice:setText(var_23_2)
	else
		VisibleCyclopediaPanel.panelitemshide.customPrice:clearText(true)
	end

	VisibleCyclopediaPanel.panelitemshide.resultingValue:setText(comma_value(var_23_2))

	if var_23_2 == 0 then
		VisibleCyclopediaPanel.panelitemshide.itemColor:setImageSource("")
	else
		VisibleCyclopediaPanel.panelitemshide.itemColor:setImageSource("/mods/game_cyclopedia/images/ui/itemcolor/" .. getItemPriceColor(var_23_2))
	end

	return var_23_2
end

function CyclopediaItems.showItemDescription(arg_24_0)
	if not VisibleCyclopediaPanel then
		return true
	end

	local var_24_0 = VisibleCyclopediaPanel:recursiveGetChildById("basicDetails")

	if not var_24_0 then
		return true
	end

	var_24_0:destroyChildren()

	for iter_24_0, iter_24_1 in pairs(arg_24_0) do
		local var_24_1 = g_ui.createWidget("InspectLabel", var_24_0)

		var_24_1.label:setText(iter_24_1.detail .. ":")
		var_24_1.content:setText(iter_24_1.description)

		if var_24_1.content:isTextWraped() then
			local var_24_2 = var_24_1.content:getWrappedLinesCount()

			if var_24_2 == 1 then
				var_24_1:setSize(tosize("270 " .. 19 * (var_24_2 + 1)))
			else
				var_24_1:setSize(tosize("270 " .. 21 * var_24_2))
			end
		end
	end
end

function CyclopediaItems.onClickLootContainers()
	modules.game_cyclopedia.toggle()
	modules.game_quickloot.showQuickLoot()
end

local function var_0_9(arg_26_0, arg_26_1)
	for iter_26_0, iter_26_1 in pairs(arg_26_0) do
		if iter_26_1.displayItem:getId() == arg_26_1 then
			return true
		end
	end

	return false
end

function CyclopediaItems.onSearch(arg_27_0)
	local var_27_0 = {}
	local var_27_1 = arg_27_0:getText()

	var_0_1 = nil

	if #var_27_1 == 0 then
		CyclopediaItems.showSearchResult(var_27_0)

		return
	end

	local var_27_2 = 0

	for iter_27_0, iter_27_1 in ipairs(var_0_0[MarketCategory.Custom]) do
		if var_27_2 >= 200 then
			break
		end

		if matchText(var_27_1, iter_27_1.marketData.name) and not var_0_9(var_27_0, iter_27_1.displayItem:getId()) then
			table.insert(var_27_0, iter_27_1)

			var_27_2 = var_27_2 + 1
		end
	end

	for iter_27_2 = MarketCategory.First, MarketCategory.Last do
		if var_27_2 >= 200 then
			break
		end

		for iter_27_3, iter_27_4 in ipairs(var_0_0[iter_27_2]) do
			if var_27_2 >= 200 then
				break
			end

			if matchText(var_27_1, iter_27_4.marketData.name) and not var_0_9(var_27_0, iter_27_4.displayItem:getId()) then
				table.insert(var_27_0, iter_27_4)

				var_27_2 = var_27_2 + 1
			end
		end
	end

	CyclopediaItems.showSearchResult(var_27_0)
end

function CyclopediaItems.showSearchResult(arg_28_0)
	VisibleCyclopediaPanel.leftInfo.classOptions:setCurrentIndex(1)
	VisibleCyclopediaPanel.leftInfo.itemList:destroyChildren()
	VisibleCyclopediaPanel.leftInfo.imageWidget.itemImage:setItemId(0)
	VisibleCyclopediaPanel.leftInfo.oneHandButton:setEnabled(true)
	VisibleCyclopediaPanel.leftInfo.twoHandButton:setEnabled(true)

	var_0_6.classOptions = -1

	for iter_28_0, iter_28_1 in pairs(arg_28_0) do
		if not CyclopediaItems.checkSortOptions(iter_28_1) then
			-- block empty
		else
			local var_28_0 = g_ui.createWidget("ItemListLabel", VisibleCyclopediaPanel.leftInfo.itemList)

			var_28_0.item:setItemId(iter_28_1.thingType:getId())
			var_28_0.name:setText(iter_28_1.marketData.name)

			if modules.game_analyser.isInDropTracker(iter_28_1.thingType:getId()) then
				var_28_0.name:setColor("#FF9854")
			else
				var_28_0.name:setColor("#c0c0c0")
			end

			var_28_0:setBackgroundColor("#404040")
		end
	end

	local var_28_1 = VisibleCyclopediaPanel.leftInfo.itemList:getChildren()[1]

	if var_28_1 then
		VisibleCyclopediaPanel.leftInfo.itemList:onChildFocusChange(var_28_1, nil, KeyboardFocusReason)
	end
end

function CyclopediaItems.clearSearch(arg_29_0)
	if #arg_29_0:getText() > 0 then
		VisibleCyclopediaPanel.leftInfo.oneHandButton:setEnabled(false)
		VisibleCyclopediaPanel.leftInfo.twoHandButton:setEnabled(false)
		VisibleCyclopediaPanel.leftInfo.oneHandButton:setChecked(false)
		VisibleCyclopediaPanel.leftInfo.twoHandButton:setChecked(false)

		var_0_6.oneHandButton = false
		var_0_6.twoHandButton = false
		var_0_6.classOptions = -1

		arg_29_0:clearText()
		CyclopediaItems.showSearchResult({})
		VisibleCyclopediaPanel.leftInfo.itemList:updateScrollBars()
	end

	var_0_1 = nil
end

function CyclopediaItems.checkSortOptions(arg_30_0)
	local var_30_0 = g_game.getLocalPlayer()

	if not var_30_0 then
		return false
	end

	local var_30_1 = var_30_0:getLevel()
	local var_30_2 = translateWheelVocation(var_30_0:getVocation())

	if var_0_6.levelButton and var_30_1 < arg_30_0.marketData.requiredLevel then
		return false
	end

	if var_0_6.vocButton then
		local var_30_3 = arg_30_0.marketData.restrictVocation

		if #var_30_3 > 0 and not table.contains(var_30_3, var_30_2) then
			return false
		end
	end

	if var_0_6.oneHandButton and arg_30_0.thingType:getClothSlot() ~= 6 then
		return false
	end

	if var_0_6.twoHandButton and arg_30_0.thingType:getClothSlot() ~= 0 then
		return false
	end

	return true
end

function CyclopediaItems.onSortFields(arg_31_0, arg_31_1)
	if not var_0_2 then
		return true
	end

	if not g_game.getLocalPlayer() or not VisibleCyclopediaPanel then
		return
	end

	var_0_1 = nil

	if arg_31_0:getId() ~= "classOptions" then
		arg_31_0:setChecked(not arg_31_1)

		var_0_6[arg_31_0:getId()] = not arg_31_1

		if arg_31_0:getId() == "oneHandButton" then
			var_0_6.twoHandButton = false

			VisibleCyclopediaPanel.leftInfo.twoHandButton:setChecked(false)
		elseif arg_31_0:getId() == "twoHandButton" then
			VisibleCyclopediaPanel.leftInfo.oneHandButton:setChecked(false)

			var_0_6.oneHandButton = false
		end
	elseif arg_31_1 > 1 then
		var_0_6.classOptions = arg_31_1 - 2
	end

	VisibleCyclopediaPanel.leftInfo.itemList:destroyChildren()

	for iter_31_0, iter_31_1 in ipairs(var_0_0[var_0_2:getActionId()]) do
		if not CyclopediaItems.checkSortOptions(iter_31_1) then
			-- block empty
		elseif var_0_6.classOptions ~= -1 and iter_31_1.thingType:getClassification() ~= var_0_6.classOptions then
			-- block empty
		else
			local var_31_0 = g_ui.createWidget("ItemListLabel", VisibleCyclopediaPanel.leftInfo.itemList)

			var_31_0.item:setItemId(iter_31_1.thingType:getId())
			var_31_0.name:setText(iter_31_1.marketData.name)

			if modules.game_analyser.isInDropTracker(iter_31_1.thingType:getId()) then
				var_31_0.name:setColor("#FF9854")
			else
				var_31_0.name:setColor("#c0c0c0")
			end

			var_31_0:setBackgroundColor("#404040")
		end
	end
end

function CyclopediaItems.manageQuickloot(arg_32_0, arg_32_1)
	if not var_0_1 or not var_0_1.item then
		return true
	end

	if not arg_32_1 then
		modules.game_quickloot.addToQuickLoot(var_0_1.item:getItem():getId())
	else
		modules.game_quickloot.removeItemInList(var_0_1.item:getItem():getId())
	end

	arg_32_0:setChecked(not arg_32_1)
end

function CyclopediaItems.manageQuickSellWhitelist(arg_33_0, arg_33_1)
	if not var_0_1 or not var_0_1.item then
		return true
	end

	if not arg_33_1 then
		modules.game_npctrade.addToWhitelist(var_0_1.item:getItem():getId())
	else
		modules.game_npctrade.removeItemInList(var_0_1.item:getItem():getId())
	end

	arg_33_0:setChecked(not arg_33_1)
end

function CyclopediaItems.onSourceValueChange(arg_34_0, arg_34_1)
	if arg_34_0 or not var_0_1 then
		return
	end

	local var_34_0 = g_game.getLocalPlayer()
	local var_34_1 = var_0_1.item:getItem()
	local var_34_2 = var_34_1:getId()
	local var_34_3 = tostring(var_34_2)
	local var_34_4 = 0

	if arg_34_1 then
		local var_34_5 = {
			primaryLootValueSources = {}
		}

		for iter_34_0, iter_34_1 in pairs(var_0_5.primaryLootValueSources) do
			if iter_34_0 ~= var_34_3 then
				var_34_5.primaryLootValueSources[iter_34_0] = iter_34_1
			end
		end

		var_0_5.primaryLootValueSources = var_34_5.primaryLootValueSources
		var_34_4 = CyclopediaItems.showItemPrice(var_34_1)

		VisibleCyclopediaPanel.leftInfo.circlenpc:setChecked(true)
		VisibleCyclopediaPanel.leftInfo.circlemarket:setChecked(false)
		var_34_0:updateCyclopediaMarketList(var_34_2, true)
	else
		var_0_5.primaryLootValueSources[var_34_3] = "market"
		var_34_4 = CyclopediaItems.showItemPrice(var_34_1)

		VisibleCyclopediaPanel.leftInfo.circlenpc:setChecked(false)
		VisibleCyclopediaPanel.leftInfo.circlemarket:setChecked(true)
		var_34_0:updateCyclopediaMarketList(var_34_2, false)
	end

	var_34_0:updateCyclopediaCustomPrice(var_34_2, var_34_4)
	modules.game_analyser.HuntingAnalyser:updateLootedItemValue(var_34_2, var_34_4)
	modules.game_analyser.LootAnalyser:updateBasePriceFromLootedItems(var_34_2, var_34_4)

	if modules.game_analyser.getLeaderLootType() == PriceTypeEnum.Leader and modules.game_analyser.isLeaderParty() then
		local var_34_6 = {
			[tonumber(var_34_2)] = var_0_5.primaryLootValueSources[var_34_2]
		}

		g_game.sendPartyLootPrice(var_34_6)
	end
end

function CyclopediaItems.onUpdateResultingValue(arg_35_0)
	local var_35_0 = tonumber(arg_35_0) or 0

	VisibleCyclopediaPanel.panelitemshide.resultingValue:setText(comma_value(var_35_0))

	if var_35_0 == 0 then
		VisibleCyclopediaPanel.panelitemshide.itemColor:setImageSource("")
	else
		VisibleCyclopediaPanel.panelitemshide.itemColor:setImageSource("/mods/game_cyclopedia/images/ui/itemcolor/" .. getItemPriceColor(var_35_0))
	end
end

function CyclopediaItems.onChangeCustomPrice(arg_36_0)
	if not var_0_1 then
		return
	end

	local var_36_0 = g_game.getLocalPlayer()
	local var_36_1 = arg_36_0:getText()
	local var_36_2 = var_0_1.item:getItem()
	local var_36_3 = var_36_2:getId()
	local var_36_4 = tostring(var_36_3)

	if #var_36_1 == 0 then
		local var_36_5 = {
			customSalePrices = {}
		}

		for iter_36_0, iter_36_1 in pairs(var_0_5.customSalePrices) do
			if iter_36_0 ~= var_36_4 then
				var_36_5.customSalePrices[iter_36_0] = iter_36_1
			end
		end

		var_0_5.customSalePrices = var_36_5.customSalePrices

		CyclopediaItems.showItemPrice(var_36_2)

		local var_36_6 = var_36_2:getDefaultValue()

		var_36_0:updateCyclopediaCustomPrice(var_36_3, var_36_6)
		modules.game_analyser.HuntingAnalyser:updateLootedItemValue(var_36_3, var_36_6)
		modules.game_analyser.LootAnalyser:updateBasePriceFromLootedItems(var_36_3, var_36_6)

		if modules.game_analyser.getLeaderLootType() == PriceTypeEnum.Leader and modules.game_analyser.isLeaderParty() then
			local var_36_7 = {
				[var_36_3] = var_36_6
			}

			g_game.sendPartyLootPrice(var_36_7)
		end

		return
	end

	local var_36_8 = var_36_1:gsub("[^%d]", "")

	arg_36_0:setText(var_36_8)

	local var_36_9 = tonumber(var_36_8)

	if var_36_9 and var_36_9 >= 999999999 then
		var_36_8 = "999999999"

		arg_36_0:setText(var_36_8)
	end

	local var_36_10 = tonumber(var_36_8)

	if not var_36_10 then
		arg_36_0:setText("0")

		var_36_10 = 0
	end

	var_0_5.customSalePrices[var_36_4] = var_36_10

	CyclopediaItems.onUpdateResultingValue(var_36_8)
	var_36_0:updateCyclopediaCustomPrice(var_36_3, var_36_10)
	modules.game_analyser.LootAnalyser:updateBasePriceFromLootedItems(var_36_3, var_36_10)
	modules.game_analyser.HuntingAnalyser:updateLootedItemValue(var_36_3, var_36_10)

	if modules.game_analyser.getLeaderLootType() == PriceTypeEnum.Leader and modules.game_analyser.isLeaderParty() then
		local var_36_11 = {
			[var_36_3] = var_36_10
		}

		g_game.sendPartyLootPrice(var_36_11)
	end
end

function CyclopediaItems.onCyclopediaItemRedirect(arg_37_0)
	CyclopediaItems.onRedirect(arg_37_0)
end

function CyclopediaItems.onRedirect(arg_38_0)
	modules.game_cyclopedia.toggle()
	CyclopediaItems.loadItems()
	CyclopediaItems.showCategories()

	local found_38_0 = false
	for iter_38_0, iter_38_1 in orderedNumber(MarketCategory, true, {
		[MarketCategory.MetaWeapons] = true
	}) do
		for iter_38_2, iter_38_3 in ipairs(var_0_0[iter_38_1]) do
			if iter_38_3.thingType:getId() == arg_38_0 then
				local var_38_0 = g_ui.createWidget("ItemListLabel", VisibleCyclopediaPanel.leftInfo.itemList)

				var_38_0.item:setItemId(iter_38_3.thingType:getId())
				var_38_0.name:setText(iter_38_3.marketData.name)

				if modules.game_analyser.isInDropTracker(iter_38_3.thingType:getId()) then
					var_38_0.name:setColor("#FF9854")
				else
					var_38_0.name:setColor("#c0c0c0")
				end

				var_38_0:setBackgroundColor("#404040")

				found_38_0 = true break
			end
		end
		if found_38_0 then break end
	end


	local var_38_1 = VisibleCyclopediaPanel.leftInfo.itemList:getChildren()[1]

	if var_38_1 then
		VisibleCyclopediaPanel.leftInfo.itemList:onChildFocusChange(var_38_1, nil, KeyboardFocusReason)
	end
end

function CyclopediaItems.getCurrentItemValue(arg_39_0)
	local var_39_0 = arg_39_0:getAverageMarketValue()
	local var_39_1 = false

	if var_0_5.primaryLootValueSources[tostring(arg_39_0:getId())] then
		var_39_1 = true
	end

	local var_39_2 = var_39_1 and var_39_0 or arg_39_0:getDefaultValue()

	if var_39_2 == 0 then
		var_39_2 = var_39_0
	end

	if var_0_5.customSalePrices[tostring(arg_39_0:getId())] then
		var_39_2 = var_0_5.customSalePrices[tostring(arg_39_0:getId())]
	end

	return var_39_2
end

function CyclopediaItems.getMarketCategoryItemCount(arg_40_0)
	local var_40_0 = var_0_0 and var_0_0[arg_40_0]

	return var_40_0 and #var_40_0 or 0
end

function CyclopediaItems.getMarketCategoryItem(arg_41_0, arg_41_1)
	local var_41_0 = var_0_0 and var_0_0[arg_41_0]

	if not var_41_0 then
		return nil
	end

	return var_41_0[arg_41_1]
end

function CyclopediaItems.sendPartyLootItems()
	local var_42_0 = {}

	for iter_42_0, iter_42_1 in pairs(var_0_0) do
		if iter_42_0 == MarketCategory.WeaponsAll or iter_42_0 == MarketCategory.Gold then
			-- block empty
		else
			for iter_42_2, iter_42_3 in ipairs(iter_42_1) do
				var_42_0[tonumber(iter_42_3.marketData.showAs)] = CyclopediaItems.getCurrentItemValue(iter_42_3.displayItem)
			end
		end
	end

	g_game.sendPartyLootPrice(var_42_0)
end

local var_0_0
local var_0_1 = false
local var_0_2

quickLootWindow = nil
confirmWindow = nil
quickLootContainersPanel = nil
itemList = nil
quickLootCheckBox = nil
clearLootButton = nil
addToButton = nil
scrollBar = nil
quickLootFilter = nil
skippedLoot = nil
acceptedLoot = nil
allContainers = {}
obtainContainers = {}
lootData = {}

local var_0_3 = {
	listMin = 0,
	offset = 0,
	scrollDelay = 0,
	listPool = 14,
	widgetSize = 16,
	listFit = 0,
	listMax = 0,
	listData = {}
}

function saveData()
	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_1_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/lootBlackWhitelist.json"
	local var_1_1, var_1_2 = pcall(function()
		return json.encode(lootData, 2)
	end)

	if not var_1_1 then
		return g_logger.error("Error while saving profile lootData. Data won't be saved. Details: " .. var_1_2)
	end

	if var_1_2:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_1_0, var_1_2)
end

function loadData()
	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_3_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/lootBlackWhitelist.json"

	if g_resources.fileExists(var_3_0) then
		local var_3_1, var_3_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_3_0))
		end)

		if not var_3_1 then
			return g_logger.error("Error while reading profiles file. To fix this problem you can delete storage.json. Details: " .. var_3_2)
		end

		lootData = var_3_2
	else
		lootData.blacklistTypes = {}
		lootData.listType = "blacklist"
		lootData.whitelistTypes = {}
	end

	if not lootData.blacklistTypes then
		lootData.blacklistTypes = {}
	end

	if not lootData.listType then
		lootData.listType = "blacklist"
	end

	if not lootData.whitelistTypes then
		lootData.whitelistTypes = {}
	end
end

function init()
	quickLootWindow = g_ui.displayUI("quickloot")

	quickLootWindow:hide()

	var_0_2 = g_ui.createWidget("UIWidget")

	var_0_2:setVisible(false)
	var_0_2:setFocusable(false)

	var_0_2.onMouseRelease = onChooseItemMouseRelease
	skippedLoot = quickLootWindow:getChildById("quickLootButtonsPanel"):getChildById("blacklist")
	acceptedLoot = quickLootWindow:getChildById("quickLootButtonsPanel"):getChildById("whitelist")
	clearLootButton = quickLootWindow:getChildById("quickLootButtonsPanel"):getChildById("clearLootButton")
	addToButton = quickLootWindow:getChildById("quickLootButtonsPanel"):getChildById("addToButton")
	scrollBar = quickLootWindow:recursiveGetChildById("itemsScroll")
	quickLootFilter = UIRadioGroup.create()

	quickLootFilter:addWidget(skippedLoot)
	quickLootFilter:addWidget(acceptedLoot)

	quickLootContainersPanel = quickLootWindow:getChildById("quickLootContainers"):getChildById("quickLootContainersPanel")
	itemList = quickLootWindow:recursiveGetChildById("itemList")
	quickLootCheckBox = quickLootWindow:getChildById("quickLootFallback"):getChildById("quickLootFallbackToMainContainer")

	local var_5_0 = 0

	for iter_5_0, iter_5_1 in pairs(ObjectCategoryOrder) do
		if getObjectCategoryName(iter_5_1) ~= "" then
			var_5_0 = var_5_0 + 1

			local var_5_1 = g_ui.createWidget("QuicklootContainerBox", quickLootContainersPanel)
			local var_5_2 = var_5_0 % 2 == 0 and "#414141" or "#484848"

			var_5_1:setId(iter_5_1)
			var_5_1:setBackgroundColor(var_5_2)
			var_5_1:getChildById("containerType"):setText(getObjectCategoryName(iter_5_1))

			var_5_1:getChildById("buttonSelect").onClick = function()
				startChooseItem(iter_5_1, false)
			end
			var_5_1:getChildById("buttonClear").onClick = function()
				g_game.removeLootContainer(iter_5_1)

				allContainers[iter_5_1] = 0

				addEvent(refreshList, 500)
			end
			var_5_1:getChildById("obtainButtonSelect").onClick = function()
				startChooseItem(iter_5_1, true)
			end
			var_5_1:getChildById("obtainButtonClear").onClick = function()
				g_game.removeObtainContainer(iter_5_1)

				obtainContainers[iter_5_1] = 0

				addEvent(refreshList, 500)
			end

			var_5_1:getChildById("containerId"):setItem(Item.create(allContainers[iter_5_1] or 0, 1))
			var_5_1:getChildById("obtainContainerId"):setItem(Item.create(obtainContainers[iter_5_1] or 0, 1))
		end
	end

	connect(g_game, {
		onGameEnd = finish
	})
	connect(g_game, {
		onGameStart = start
	})
	connect(g_game, {
		onParseLootContainers = onParseLootContainers
	})
	connect(quickLootFilter, {
		onSelectionChange = onSelectionChange
	})
end

function terminate()
	quickLootCheckBox = nil
	quickLootContainersPanel = nil
	clearLootButton = nil
	addToButton = nil
	lootData = {}

	if var_0_2 then
		var_0_2:destroy()

		var_0_2 = nil
	end

	if quickLootWindow then
		quickLootWindow:destroy()

		quickLootWindow = nil
	end

	disconnect(g_game, {
		onGameEnd = finish
	})
	disconnect(g_game, {
		onGameStart = start
	})
	disconnect(g_game, {
		onParseLootContainers = onParseLootContainers
	})
	disconnect(quickLootFilter, {
		onSelectionChange = onSelectionChange
	})
end

local function var_0_4()
	for iter_11_0 = ObjectCategory.OBJECTCATEGORY_LAST, ObjectCategory.OBJECTCATEGORY_FIRST, -1 do
		if getObjectCategoryName(iter_11_0) ~= "" then
			local var_11_0 = quickLootContainersPanel:getChildById(iter_11_0)

			if var_11_0 then
				var_11_0:getChildById("containerId"):setItem(Item.create(allContainers[iter_11_0] or 0, 1))
				var_11_0:getChildById("obtainContainerId"):setItem(Item.create(obtainContainers[iter_11_0] or 0, 1))
			end
		end
	end
end

-- `refreshList` e chamado nos dois botoes de limpar (~134 e ~144) e NAO existia em
-- lugar nenhum: `addEvent(refreshList, 500)` virava `addEvent(nil)` e a lista nunca
-- se redesenhava depois de limpar um container. Fica DEPOIS do var_0_4 -- antes
-- dele, o `local` ainda nao esta em escopo e a chamada viraria um global nil.
function refreshList()
	var_0_4()
end

function showQuickLoot()
	quickLootWindow.searchText:clearText()
	scrollBar:setValue(0)
	quickLootWindow:show(true)
	quickLootWindow:focus()
	g_client.setInputLockWidget(quickLootWindow)
end

function hideQuickLoot()
	g_client.setInputLockWidget(nil)
	quickLootWindow:hide()
end

function onChooseItemMouseRelease(arg_14_0, arg_14_1, arg_14_2)
	local var_14_0

	if arg_14_2 == MouseLeftButton then
		local var_14_1 = m_interface.getRootPanel():recursiveGetChildByPos(arg_14_1, false)

		if var_14_1 then
			if var_14_1:getClassName() == "UIGameMap" then
				local var_14_2 = var_14_1:getTile(arg_14_1)

				if var_14_2 then
					local var_14_3 = var_14_2:getTopMoveThing()

					if var_14_3 and var_14_3:isItem() then
						var_14_0 = var_14_3
					end
				end
			elseif var_14_1:getClassName() == "UIItem" and not var_14_1:isVirtual() then
				var_14_0 = var_14_1:getItem()
			end
		end
	end

	if var_14_0 and var_14_0:isContainer() and (var_14_0:getParentContainer() or var_14_0:getPosition().x == uint16Max) and var_14_0:isPickupable() then
		g_game.updateLootContainer(var_0_1 and 4 or 0, var_0_0, var_14_0:getPosition(), var_14_0:getId(), var_14_0:getStackPos())

		var_0_0 = nil
	else
		modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))
	end

	showQuickLoot()
	g_mouse.updateGrabber(var_0_2, "target")
	var_0_2:ungrabMouse()
	g_mouse.popCursor("target")

	return true
end

function startChooseItem(arg_15_0, arg_15_1)
	if g_ui.isMouseGrabbed() then
		return
	end

	g_mouse.updateGrabber(var_0_2, "target")
	var_0_2:grabMouse()
	g_mouse.pushCursor("target")

	var_0_0 = arg_15_0
	var_0_1 = arg_15_1

	hideQuickLoot()
end

function start()
	loadData()

	local var_16_0 = lootData.listType

	if g_game.isOnline() then
		local var_16_1 = var_16_0 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

		g_game.doThing(false)
		g_game.updateLootWhiteList(var_16_0 == "whitelist", var_16_1 or {})
		g_game.doThing(true)
	end

	updateLootItems()

	if var_16_0 == "whitelist" then
		quickLootFilter:selectWidget(acceptedLoot)
		clearLootButton:setImageSource("/images/game/quickloot/clear-accepted-button")
		addToButton:setImageSource("/images/game/quickloot/add-accepted-button")
	else
		quickLootFilter:selectWidget(skippedLoot)
		clearLootButton:setImageSource("/images/game/quickloot/clear-button")
		addToButton:setImageSource("/images/game/quickloot/add-button")
	end
end

function reloadLootWhiteList()
	local var_17_0 = lootData.listType
	local var_17_1 = var_17_0 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

	g_game.doThing(false)
	g_game.updateLootWhiteList(var_17_0 == "whitelist", var_17_1 or {})
	g_game.doThing(true)
end

function finish()
	hideQuickLoot()
	saveData()

	if confirmWindow then
		confirmWindow:destroy()

		confirmWindow = nil
	end
end

function onParseLootContainers(arg_19_0, arg_19_1, arg_19_2)
	local var_19_0 = arg_19_0 == 1 and true or false

	quickLootCheckBox:setChecked(var_19_0)

	allContainers = arg_19_1
	obtainContainers = arg_19_2

	updateLootItems()
	var_0_4()
end

function addToQuickLoot(arg_20_0)
	if type(arg_20_0) ~= "number" then
		return
	end

	local var_20_0 = lootData.listType
	local var_20_1 = var_20_0 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes
	local var_20_2 = var_20_0 == "whitelist"

	if not var_20_1 then
		return
	end

	if table.contains(var_20_1, arg_20_0) then
		return
	end

	table.insert(var_20_1, arg_20_0)
	updateLootItems()
	g_game.updateLootWhiteList(var_20_2, var_20_1)
end

function updateLootItems(arg_21_0)
	local var_21_0 = lootData.listType == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

	var_21_0 = var_21_0 or {}

	if not scrollBar then
		return
	end

	itemList:destroyChildren()

	var_0_3.listFit = math.floor(itemList:getHeight() / 38) + 2
	var_0_3.listMin = 0
	var_0_3.listPool = {}
	var_0_3.listData = {}

	if not arg_21_0 or #arg_21_0 == 0 then
		var_0_3.listData = var_21_0
	else
		for iter_21_0, iter_21_1 in pairs(var_21_0) do
			local var_21_1 = getItemServerName(iter_21_1)

			if matchText(arg_21_0, var_21_1) then
				table.insert(var_0_3.listData, iter_21_1)
			end
		end
	end

	local var_21_2 = 0

	for iter_21_2, iter_21_3 in pairs(var_0_3.listData) do
		if #var_0_3.listPool >= var_0_3.listFit then
			break
		end

		var_21_2 = var_21_2 + 1

		local var_21_3 = getItemServerName(iter_21_3)
		local var_21_4 = g_ui.createWidget("QuicklootItemBox", itemList)
		local var_21_5 = var_21_2 % 2 == 0 and "#414141" or "#484848"

		var_21_4:setId(iter_21_3)
		var_21_4:setBackgroundColor(var_21_5)
		var_21_4:setItemTooltip(iter_21_3, var_21_3)
		var_21_4:getChildById("itemType"):setText(var_21_3)
		var_21_4:getChildById("itemId"):setItemId(iter_21_3)

		var_21_4:getChildById("buttonItemClear").onClick = function()
			removeItemInList(iter_21_3)
		end

		table.insert(var_0_3.listPool, var_21_4)
	end

	var_0_3.listMax = #var_0_3.listData

	scrollBar:setValue(0)
	scrollBar:setMinimum(#var_0_3.listPool > 0 and 1 or 0)
	scrollBar:setMaximum(#var_0_3.listPool < 9 and 0 or math.max(0, var_0_3.listMax - #var_0_3.listPool) + 2)

	function scrollBar.onValueChange(arg_23_0, arg_23_1, arg_23_2)
		onItemListValueChange(arg_23_0, arg_23_1, arg_23_2)
	end

	itemList:setVirtualOffset({
		x = 0,
		y = 0
	})
end

function onItemListValueChange(arg_24_0, arg_24_1, arg_24_2)
	local var_24_0 = math.max(var_0_3.listMin, arg_24_1)

	if var_24_0 + #var_0_3.listPool - 1 > var_0_3.listMax then
		var_24_0 = var_0_3.listMax - #var_0_3.listPool + 1
	end

	var_0_3.offset = var_0_3.offset + arg_24_1 % 5 * 2

	if var_0_3.offset > 20 or arg_24_1 <= 1 then
		var_0_3.offset = 0
	end

	if arg_24_1 >= #var_0_3.listData - 8 then
		var_0_3.offset = 43
	end

	itemList:setVirtualOffset({
		x = 0,
		y = var_0_3.offset
	})

	for iter_24_0, iter_24_1 in ipairs(var_0_3.listPool) do
		local var_24_1 = arg_24_1 > 0 and var_24_0 + iter_24_0 - 1 or var_24_0 + iter_24_0
		local var_24_2 = var_0_3.listData[var_24_1]

		if var_24_2 then
			local var_24_3 = var_24_1 % 2 == 0 and "#414141" or "#484848"
			local var_24_4 = getItemServerName(var_24_2)

			iter_24_1:setId(var_24_2)
			iter_24_1:setBackgroundColor(var_24_3)
			iter_24_1:setItemTooltip(var_24_2, var_24_4)
			iter_24_1:getChildById("itemType"):setText(var_24_4)
			iter_24_1:getChildById("itemId"):setItemId(var_24_2)

			iter_24_1:getChildById("buttonItemClear").onClick = function()
				removeItemInList(var_24_2)
			end
		end
	end
end

function onSelectionChange(arg_26_0, arg_26_1)
	lootData.listType = arg_26_1:getId()

	if arg_26_1:getId() == "whitelist" then
		clearLootButton:setImageSource("/images/game/quickloot/clear-accepted-button")
		addToButton:setImageSource("/images/game/quickloot/add-accepted-button")
	else
		clearLootButton:setImageSource("/images/game/quickloot/clear-button")
		addToButton:setImageSource("/images/game/quickloot/add-button")
	end

	updateLootItems()

	if g_game.isOnline() then
		local var_26_0 = lootData.listType
		local var_26_1 = var_26_0 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes
		local var_26_2 = var_26_0 == "whitelist"

		g_game.doThing(false)
		g_game.updateLootWhiteList(var_26_2, var_26_1 or {})
		g_game.doThing(true)
	end
end

function removeItemInList(arg_27_0)
	if type(arg_27_0) ~= "number" then
		return
	end

	local var_27_0 = lootData.listType
	local var_27_1 = var_27_0 == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

	if not table.contains(var_27_1, arg_27_0) then
		return
	end

	for iter_27_0, iter_27_1 in pairs(var_27_1) do
		if iter_27_1 == arg_27_0 then
			table.remove(var_27_1, iter_27_0)

			break
		end
	end

	updateLootItems()
	g_game.updateLootWhiteList(var_27_0 == "whitelist", var_27_1)
end

function inWhiteList(arg_28_0)
	arg_28_0 = arg_28_0 or 0

	local var_28_0 = (lootData.listType or "whitelist") == "whitelist" and lootData.whitelistTypes or lootData.blacklistTypes

	if not var_28_0 then
		return false
	end

	return table.contains(var_28_0, arg_28_0)
end

function GetLootContainers()
	local var_29_0 = {}

	for iter_29_0, iter_29_1 in pairs(allContainers) do
		table.insert(var_29_0, iter_29_1)
	end

	return var_29_0
end

function clearCurrentList()
	if confirmWindow then
		return
	end

	local function var_30_0()
		if lootData.listType == "whitelist" then
			lootData.whitelistTypes = {}
		else
			lootData.blacklistTypes = {}
		end

		updateLootItems()
		g_client.setInputLockWidget(nil)
		quickLootWindow:show(true)
		g_client.setInputLockWidget(quickLootWindow)
		confirmWindow:destroy()

		confirmWindow = nil
	end

	local function var_30_1()
		g_client.setInputLockWidget(nil)
		quickLootWindow:show(true)
		g_client.setInputLockWidget(quickLootWindow)
		confirmWindow:destroy()

		confirmWindow = nil
	end

	local var_30_2 = lootData.listType == "whitelist" and "Accepted" or "Skipped"

	quickLootWindow:hide()
	g_client.setInputLockWidget(nil)

	confirmWindow = displayGeneralBox(tr("Confirm Clearing of %s Loot List", var_30_2), tr("You are about to delete all objects from your %s Loot List.\nIf you click on \"Ok\", you will loot all dropped items and gold when using the quick loot function.", var_30_2), {
		{
			text = tr("Yes"),
			callback = var_30_0
		},
		{
			text = tr("No"),
			callback = var_30_1
		}
	}, var_30_0, var_30_1)

	g_client.setInputLockWidget(confirmWindow)
end

function redirectCyclopedia()
	quickLootWindow:hide()
	g_client.setInputLockWidget(nil)
	modules.game_cyclopedia:toggle()
end

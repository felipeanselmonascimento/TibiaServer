local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {
	moveNestedContainer = false,
	sortNestedContainers = false,
	sortContainerFirst = false,
	moveManualSort = false
}

-- ===== Colourise Loot Value (Options > Interface) =====
--
-- Molduras coloridas por valor do item, como no oficial/RubinOT. O valor sai,
-- nesta ordem, do preco custom do jogador (aba Items da Cyclopedia, que o
-- loadJson mescla com a media do market em setCyclopediaCustomPrice), da media
-- do market (opcode 112) e do melhor preco de NPC. Faixas/cores aproximam as
-- do oficial (nao da para medir o client do RubinOT rodando — anti-cheat).
-- Estado em _G.ElyseraLootValueState (0 None, 1 Frames, 2 Corners), setado
-- pelo shim g_game.setLootValueState do rubinot_compat.

local LOOT_VALUE_TIERS = {
	{ 1000000, "#F3C635" }, -- dourado
	{ 100000, "#C263F5" }, -- roxo
	{ 10000, "#4E9CFF" }, -- azul
	{ 1000, "#6FD96F" }, -- verde
	{ 50, "#BEBEBE" } -- cinza
}

local function lootValueColor(arg_lv_0)
	if not arg_lv_0 or arg_lv_0:isContainer() then
		return nil
	end

	local var_lv_0 = arg_lv_0:getId()
	local var_lv_1 = 0
	local var_lv_2 = g_game.getLocalPlayer()

	if var_lv_2 and var_lv_2.getCyclopediaCustomPrice then
		local var_lv_3 = var_lv_2:getCyclopediaCustomPrice()

		var_lv_1 = var_lv_3 and var_lv_3[var_lv_0] or 0
	end

	if var_lv_1 == 0 and arg_lv_0.getAverageMarketValue then
		var_lv_1 = arg_lv_0:getAverageMarketValue()
	end

	if var_lv_1 == 0 and arg_lv_0.getDefaultValue then
		var_lv_1 = arg_lv_0:getDefaultValue()
	end

	-- pilha conta inteira (100x gold coin = 100 gp)
	var_lv_1 = var_lv_1 * math.max(1, arg_lv_0:getCount() or 1)

	for iter_lv_0, iter_lv_1 in ipairs(LOOT_VALUE_TIERS) do
		if var_lv_1 >= iter_lv_1[1] then
			return iter_lv_1[2]
		end
	end

	return nil
end

function applyLootValueFrame(arg_lf_0, arg_lf_1)
	if not arg_lf_0 or arg_lf_0:isDestroyed() then
		return
	end

	local var_lf_0 = _G.ElyseraLootValueState or 1
	local var_lf_1 = arg_lf_0:getChildById("lootValueFrame")
	local var_lf_2 = var_lf_0 > 0 and lootValueColor(arg_lf_1) or nil

	if not var_lf_2 then
		if var_lf_1 then
			var_lf_1:setVisible(false)
		end

		return
	end

	if not var_lf_1 then
		var_lf_1 = g_ui.createWidget("UIWidget", arg_lf_0)

		var_lf_1:setId("lootValueFrame")
		var_lf_1:fill("parent")
		var_lf_1:setPhantom(true)
	end

	if var_lf_0 == 2 then
		var_lf_1:setImageSource("/images/game/loot/corners")
		var_lf_1:setImageBorder(5)
	else
		var_lf_1:setImageSource("/images/game/loot/frame")
		var_lf_1:setImageBorder(2)
	end

	var_lf_1:setImageColor(var_lf_2)
	var_lf_1:setVisible(true)
end

-- re-pinta todos os containers abertos (troca de modo no Options / precos novos)
function refreshLootValueFrames()
	for iter_rf_0, iter_rf_1 in pairs(g_game.getContainers()) do
		if iter_rf_1.itemsPanel then
			for iter_rf_2, iter_rf_3 in ipairs(iter_rf_1.itemsPanel:getChildren()) do
				if iter_rf_3.getItem then
					applyLootValueFrame(iter_rf_3, iter_rf_3:getItem())
				end
			end
		end
	end
end

function init()
	connect(Container, {
		onOpen = onContainerOpen,
		onClose = onContainerClose,
		onSizeChange = onContainerChangeSize,
		onRemoveItem = onRemoveItem,
		onUpdateItem = onContainerUpdateItem
	})
	connect(g_game, {
		onGameEnd = clean
	})
	reloadContainers()
end

function terminate()
	disconnect(Container, {
		onOpen = onContainerOpen,
		onClose = onContainerClose,
		onSizeChange = onContainerChangeSize,
		onRemoveItem = onRemoveItem,
		onUpdateItem = onContainerUpdateItem
	})
	disconnect(g_game, {
		onGameEnd = clean
	})
end

function reloadContainers()
	clean()

	for iter_3_0, iter_3_1 in pairs(g_game.getContainers()) do
		onContainerOpen(iter_3_1)
	end
end

function updateContainerTitleColor(arg_4_0)
	for iter_4_0, iter_4_1 in pairs(g_game.getContainers()) do
		if iter_4_1.window then
			iter_4_1.window:setColor(arg_4_0)
		end
	end
end

function clean()
	for iter_5_0, iter_5_1 in pairs(g_game.getContainers()) do
		destroy(iter_5_1)
	end
end

function destroy(arg_6_0)
	if arg_6_0.window then
		arg_6_0.window:destroy()

		arg_6_0.window = nil
		arg_6_0.itemsPanel = nil
	end
end

function refreshContainerItems(arg_7_0)
	if not arg_7_0.itemsPanel then
		return
	end

	local var_7_0 = arg_7_0.itemsPanel:getLayout()

	if var_7_0 then
		var_7_0:disableUpdates()
	end

	for iter_7_0 = 0, arg_7_0:getCapacity() - 1 do
		local var_7_1 = arg_7_0.itemsPanel:getChildById("item" .. iter_7_0)

		if var_7_1 then
			local var_7_2 = arg_7_0:getItem(iter_7_0)

			var_7_1:setItem(var_7_2)
			updateFlags(var_7_2, var_7_1)
			applyLootValueFrame(var_7_1, var_7_2)
		end
	end

	if var_7_0 then
		var_7_0:enableUpdates()
		var_7_0:update()
	end

	if arg_7_0:hasPages() then
		refreshContainerPages(arg_7_0)
	end
end

function toggleContainerPages(arg_8_0, arg_8_1)
	if arg_8_1 == arg_8_0.pagePanel:isOn() then
		return
	end

	arg_8_0.pagePanel:setOn(arg_8_1)

	if arg_8_1 then
		arg_8_0.miniwindowScrollBar:setMarginBottom(30)
		arg_8_0.contentsPanel:setMarginBottom(30)
	else
		arg_8_0.miniwindowScrollBar:setMarginBottom(5)
		arg_8_0.contentsPanel:setMarginBottom(5)
	end
end

function refreshContainerPages(arg_9_0)
	local var_9_0 = 1 + math.floor(arg_9_0:getFirstIndex() / arg_9_0:getCapacity())
	local var_9_1 = 1 + math.floor(math.max(0, arg_9_0:getSize() - 1) / arg_9_0:getCapacity())

	arg_9_0.window:recursiveGetChildById("pageLabel"):setText(string.format("Page %i of %i", var_9_0, var_9_1))

	local var_9_2 = arg_9_0.window:recursiveGetChildById("prevPageButton")

	if var_9_0 == 1 then
		var_9_2:setVisible(false)
	else
		var_9_2:setVisible(true)

		function var_9_2.onClick()
			g_game.seekInContainer(arg_9_0:getId(), arg_9_0:getFirstIndex() - arg_9_0:getCapacity())
		end
	end

	local var_9_3 = arg_9_0.window:recursiveGetChildById("nextPageButton")

	if var_9_1 <= var_9_0 then
		var_9_3:setVisible(false)
	else
		var_9_3:setVisible(true)

		function var_9_3.onClick()
			g_game.seekInContainer(arg_9_0:getId(), arg_9_0:getFirstIndex() + arg_9_0:getCapacity())
		end
	end

	local var_9_4 = arg_9_0.window:recursiveGetChildById("pagePanel")

	if var_9_4 then
		function var_9_4.onMouseWheel(arg_12_0, arg_12_1, arg_12_2)
			if var_9_1 == 1 then
				return
			end

			if arg_12_2 == MouseWheelUp then
				if not var_9_2.onClick then
					return
				end

				return var_9_2.onClick()
			else
				if not var_9_3.onClick then
					return
				end

				return var_9_3.onClick()
			end
		end
	end
end

function onContainerOpen(arg_13_0, arg_13_1)
	local var_13_0

	if arg_13_1 then
		var_13_0 = arg_13_1.window
		arg_13_1.window = nil
		arg_13_1.itemsPanel = nil
	else
		var_13_0 = g_ui.createWidget("ContainerWindow", m_interface.getContainerPanel())

		var_13_0:getParent():moveChildToIndex(var_13_0, #var_13_0:getParent():getChildren())
		var_13_0:setBorderWidth(2)
		var_13_0:setBorderColor("#FFFFFF")
		scheduleEvent(function()
			if var_13_0 then
				var_13_0:setBorderWidth(0)
			end
		end, 300)
		toggleContainerPages(var_13_0, arg_13_0:hasPages())

		if not m_interface.addToPanels(var_13_0) then
			return false
		end
	end

	if not var_13_0 then
		return
	end

	var_13_0.instance = arg_13_0:getId()
	var_13_0.isOpen = true

	var_13_0:setId("container" .. arg_13_0:getId())

	var_13_0.container = arg_13_0

	local var_13_1 = var_13_0:getChildById("contentsPanel")
	local var_13_2 = var_13_0:getChildById("containerItemWidget")

	function var_13_0.onClose()
		g_game.doThing(false)
		g_game.close(arg_13_0)
		g_game.doThing(true)
		var_13_0:close()
	end

	function var_13_0.onDrop(arg_16_0, arg_16_1, arg_16_2)
		if var_13_1:getChildByPos(arg_16_2) then
			return false
		end

		local var_16_0 = var_13_1:getNearestChild(arg_16_2)

		if var_16_0 then
			var_16_0:onDrop(arg_16_1, arg_16_2, true)
		end
	end

	function var_13_0.onMousePress(arg_17_0, arg_17_1, arg_17_2)
		xToleranceLeft = var_13_0:getX() + 5
		xToleranceRight = var_13_0:getX() + var_13_0:getWidth() - 5
		yToleranceTop = var_13_0:getY() + 2
		yToleranceBottom = var_13_0:getY() + var_13_0:getHeight() - 2

		if arg_17_1.x < xToleranceLeft or arg_17_1.x > xToleranceRight or arg_17_1.y > yToleranceBottom or arg_17_1.y < yToleranceTop then
			var_13_0:setDraggable(false)

			return false
		end

		if var_13_0:getChildByPos(arg_17_1) == var_13_1 then
			var_13_0:setDraggable(false)
		end
	end

	function var_13_0.onMouseRelease(arg_18_0, arg_18_1, arg_18_2)
		var_13_0:setDraggable(true)

		if arg_18_2 == MouseButton4 then
			if arg_13_0:hasParent() then
				return g_game.openParent(arg_13_0)
			end
		elseif arg_18_2 == MouseButton5 then
			for iter_18_0, iter_18_1 in ipairs(arg_13_0:getItems()) do
				if iter_18_1:isContainer() then
					return g_game.open(iter_18_1, arg_13_0)
				end
			end
		end
	end

	var_13_0:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})
	var_13_0:getChildById("searchButton"):setVisible(arg_13_0:hasDepotSearch())

	local var_13_3 = var_13_0:getChildById("upButton")

	function var_13_3.onClick()
		g_game.openParent(arg_13_0)
	end

	var_13_3:setVisible(arg_13_0:hasParent())

	local var_13_4 = var_13_0:getChildById("filterContainer")

	function var_13_4.onClick()
		onExtraMenu(arg_13_0:getId())
	end

	if arg_13_0:hasParent() then
		var_13_4:setMarginRight(15)
	else
		var_13_4:setMarginRight(5)
	end

	local var_13_5 = arg_13_0:getName():gsub("(%a)([%w_']*)", function(arg_21_0, arg_21_1)
		return arg_21_0:upper() .. arg_21_1:lower()
	end)

	if var_13_5:len() > 12 and var_13_5 ~= "Your Store Inbox" then
		var_13_5 = short_text(var_13_5, 12)
	end

	var_13_0:setText(var_13_5)

	local var_13_6 = arg_13_0:getContainerItem()

	var_13_2:setItemId(var_13_6:getId())

	local var_13_7 = arg_13_0:getId()
	local var_13_8 = arg_13_0:getCapacity()
	local var_13_9 = var_13_1:getLayout()

	if var_13_9 then
		var_13_9:disableUpdates()
	end

	if not var_0_1[var_13_7] then
		var_0_1[var_13_7] = {}
	end

	local var_13_10 = var_13_1:getChildren()

	for iter_13_0, iter_13_1 in ipairs(var_13_10) do
		table.insert(var_0_1[var_13_7], iter_13_1)
		var_13_1:removeChild(iter_13_1)
	end

	local var_13_11 = 1
	local var_13_12 = isCorpse(var_13_6:getId())
	local var_13_13 = not arg_13_0:isUnlocked()
	local var_13_14 = arg_13_0:getDefaultItem()

	for iter_13_2 = 0, var_13_8 - 1 do
		local var_13_15

		if var_13_11 <= #var_0_1[var_13_7] then
			var_13_15 = var_0_1[var_13_7][var_13_11]
			var_13_11 = var_13_11 + 1

			if var_13_15:getParent() then
				var_13_15:getParent():removeChild(var_13_15)
			end
		else
			var_13_15 = g_ui.createWidget("Item", var_13_1)

			-- timers do Options (Show Duration of Items in Containers): o estilo
			-- "Item" e' generico, o contexto entra por widget. Guarda para
			-- binario sem o bind (ordem de publish)
			if var_13_15.setDurationContext then
				var_13_15:setDurationContext("container")
			end
		end

		var_13_15:setId("item" .. iter_13_2)

		local var_13_16 = arg_13_0:getItem(iter_13_2)

		if var_13_15:getParent() ~= var_13_1 then
			var_13_1:addChild(var_13_15)
		end

		var_13_15:setItem(var_13_16)
		var_13_15:setMargin(0)

		var_13_15.position = arg_13_0:getSlotPosition(iter_13_2)

		if iter_13_2 == 0 and var_13_14 and not var_13_16 then
			var_13_15:setItem(var_13_14)
			var_13_15:setPhantom(true)
			var_13_15:setItemShader("item_black")
		else
			var_13_15:setItem(var_13_16)
			var_13_15:setPhantom(false)
			var_13_15:setItemShader("")
		end

		updateFlags(var_13_16, var_13_15)
		applyLootValueFrame(var_13_15, var_13_16)

		if var_13_16 and var_13_12 then
			var_13_16:setInCorpse(true)
		end

		if var_13_13 then
			var_13_15:setBorderColor("red")
		else
			var_13_15:setBorderColor("#00000000")
		end
	end

	if #var_0_1[var_13_7] > var_13_8 * 2 then
		for iter_13_3 = var_13_8 * 2 + 1, #var_0_1[var_13_7] do
			var_0_1[var_13_7][iter_13_3] = nil
		end
	end

	if var_13_9 then
		var_13_9:enableUpdates()
		var_13_9:update()
	end

	arg_13_0.window = var_13_0
	arg_13_0.itemsPanel = var_13_1

	toggleContainerPages(var_13_0, arg_13_0:hasPages())
	refreshContainerPages(arg_13_0)

	if not arg_13_1 then
		addEvent(function()
			local var_22_0 = var_13_1:getLayout()

			if not var_22_0 then
				return
			end

			local var_22_1 = var_22_0:getCellSize()

			var_13_0:setContentMinimumHeight(var_22_1.height)
			var_13_0:setContentMaximumHeight((var_22_1.height + 3) * var_22_0:getNumLines())

			if arg_13_0:hasPages() then
				local var_22_2 = var_13_0.miniwindowScrollBar:getMarginTop() + var_13_0.pagePanel:getHeight() + 17

				if var_22_2 > var_13_0:getHeight() then
					var_13_0:setHeight(var_22_2)
				end
			end

			local var_22_3 = 30

			if arg_13_0:hasPages() then
				var_22_3 = var_13_0.miniwindowScrollBar:getMarginTop() + var_13_0.pagePanel:getHeight() + 17
			end

			local var_22_4 = var_13_0:getMinimumHeight()

			if var_22_3 < var_22_4 then
				var_22_3 = var_22_4
			end

			var_13_0:setHeight(var_22_3)

			if not m_interface.addToPanels(var_13_0) then
				return false
			end

			var_13_0:getParent():moveChildToIndex(var_13_0, #var_13_0:getParent():getChildren())

			local var_22_5 = var_13_0:getParent()

			if var_22_5 then
				var_13_1:setPaddingLeft(var_22_5.horizontalPanel and 4 or 8)
			end

			local var_22_6 = math.max(math.ceil(arg_13_0:getItemsCount() / var_22_0:getNumColumns()), 1)

			if var_22_6 < var_22_0:getNumLines() then
				if arg_13_0:getItemsCount() ~= 0 then
					var_13_0:setContentHeight(var_22_6 * (var_22_1.height + 6) + 3)
				else
					var_13_0:setContentHeight(var_22_6 * (var_22_1.height + 6) - 3)
				end
			else
				var_13_0:setContentHeight(var_22_6 * (var_22_1.height + 6))
			end

			var_13_0:setup()
			var_13_0:setColor(var_0_2.moveManualSort and "#C28400" or "#909090")
		end)
	else
		addEvent(function()
			local var_23_0 = var_13_1:getLayout()

			if not var_23_0 or not var_13_0 then
				return
			end

			local var_23_1 = var_23_0:getCellSize()

			var_13_0:setContentMinimumHeight(var_23_1.height)
			var_13_0:setContentMaximumHeight((var_23_1.height + 3) * var_23_0:getNumLines())

			if arg_13_0:hasPages() and var_13_0:getContentHeight() < 83 then
				var_13_0:setHeight(84)
			end

			var_13_0:setup()
			var_13_0:setColor(var_0_2.moveManualSort and "#C28400" or "#909090")
		end)
	end
end

function onContainerClose(arg_24_0)
	local var_24_0 = arg_24_0:getId()

	if var_0_1[var_24_0] then
		var_0_1[var_24_0] = nil
	end

	destroy(arg_24_0)
end

function onContainerChangeSize(arg_25_0, arg_25_1)
	if not arg_25_0.window then
		return
	end

	refreshContainerItems(arg_25_0)
end

function onContainerUpdateItem(arg_26_0, arg_26_1, arg_26_2, arg_26_3)
	if not arg_26_0.window then
		return
	end

	local var_26_0 = arg_26_0.itemsPanel:getChildById("item" .. arg_26_1)

	var_26_0:setItem(arg_26_2)

	if var_26_0 then
		updateFlags(arg_26_2, var_26_0)
		applyLootValueFrame(var_26_0, arg_26_2)
	end
end

local function var_0_3(arg_27_0, arg_27_1, arg_27_2)
	if not arg_27_0.window then
		return
	end

	local var_27_0 = arg_27_0.itemsPanel:getChildById("item" .. arg_27_1)

	if var_27_0 then
		var_27_0.quicklootflags:setVisible(false)
		var_27_0:setItem(arg_27_0:getItem(arg_27_1))
		updateFlags(arg_27_0:getItem(arg_27_1), var_27_0)
		applyLootValueFrame(var_27_0, arg_27_0:getItem(arg_27_1))
	end
end

function onRemoveItem(arg_28_0, arg_28_1, arg_28_2)
	tryCatch(var_0_3, arg_28_0, arg_28_1, arg_28_2)
end

function move(arg_29_0, arg_29_1, arg_29_2, arg_29_3, arg_29_4, arg_29_5)
	local var_29_0 = "container" .. arg_29_0
	local var_29_1 = rootWidget:recursiveGetChildById(var_29_0)

	if not var_29_1 then
		return
	end

	var_29_1:setParent(arg_29_1)
	var_29_1:open()

	if arg_29_4 then
		var_29_1:setHeight(arg_29_2)
		var_29_1:minimize()
	else
		var_29_1:maximize()
		var_29_1:setHeight(arg_29_2)
	end

	if arg_29_5 then
		scheduleEvent(function()
			if not var_29_1 then
				return
			end

			var_29_1:lock(true)
		end, 100)
	end

	var_29_1.contentsPanel:setPaddingLeft(arg_29_1.horizontalPanel and 4 or 8)

	return var_29_1
end

function onExtraMenu(arg_31_0)
	local var_31_0 = g_window.getMousePosition()

	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_31_1 = g_ui.createWidget("PopupMenu")
	local var_31_2 = m_settings.getOption("containerSortBackpacksFirst")
	local var_31_3 = m_settings.getOption("containerSortRecursive")
	local var_31_4 = m_settings.getOption("containerMoveToManagedContainerRecursive")

	var_31_1:setGameMenu(true)
	var_31_1:addOption("Sort Ascending by Name", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.ascendingName, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Descending by Name", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.descendingName, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Ascending by Weight", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.ascendingWeight, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Descending by Weight", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.descendingWeight, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Ascending by Expire", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.ascendingExpiry, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Descending by Expire", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.descendingExpiry, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Ascending by Stack Size", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.ascendingStackSize, var_31_2, var_31_3)
	end)
	var_31_1:addOption("Sort Descending by Stack Size", function()
		g_game.sortContainer(arg_31_0, ContainerSortType.descendingStackSize, var_31_2, var_31_3)
	end)
	var_31_1:addSeparator()
	var_31_1:addCheckBoxOption("Sort Containers First", function()
		m_settings.setOption("containerSortBackpacksFirst", not var_31_2)
	end, "", var_31_2)
	var_31_1:addCheckBoxOption("Sort Nested Containers", function()
		m_settings.setOption("containerSortRecursive", not var_31_3)
	end, "", var_31_3)
	var_31_1:addCheckBoxOption("Use Manual Sort Mode", function()
		toggleManualSort()
		updateContainerTitleColor(var_0_2.moveManualSort and "#C28400" or "#909090")
	end, "", var_0_2.moveManualSort)
	var_31_1:addSeparator()
	var_31_1:addOption("Move Contents to 'Obtain' Containers", function()
		g_game.obtainContainer(arg_31_0, var_31_4)
	end)
	var_31_1:addCheckBoxOption("Move Nested Containers", function()
		m_settings.setOption("containerMoveToManagedContainerRecursive", not var_31_4)
	end, "", var_31_4)
	var_31_1:display(var_31_0)

	return true
end

function useManualSort()
	return var_0_2.moveManualSort
end

function toggleManualSort()
	var_0_2.moveManualSort = not var_0_2.moveManualSort
end

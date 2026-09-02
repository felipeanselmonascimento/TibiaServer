BUY = 1
SELL = 2
CURRENCY = "gold"
CURRENCYID = GOLD_COINS
CURRENCY_DECIMAL = false
WEIGHT_UNIT = "oz"
LAST_INVENTORY = 10
SORT_BY = "name"
npcWindow = nil
itemsPanel = nil
radioTabs = nil
radioItems = nil
searchText = nil
setupPanel = nil
quantity = nil
quantityScroll = nil
amountText = nil
idLabel = nil
nameLabel = nil
priceLabel = nil
currencyMoneyLabel = nil
moneyLabel = nil
weightDesc = nil
weightLabel = nil
capacityDesc = nil
capacityLabel = nil
tradeButton = nil
itemButton = nil
headPanel = nil
currencyItem = nil
itemBorder = nil
currencyLabel = nil
buyTab = nil
sellTab = nil
initialized = false
showWeight = true

local var_0_0 = false
local var_0_1 = false
local var_0_2 = true

showAllItems = nil
sellAllButton = nil
sellAllWithDelayButton = nil
playerFreeCapacity = 0
playerMoney = 0
tradeItems = {}
playerItems = {}
selectedItem = nil
quickSellButton = nil
cancelNextRelease = nil

function saveData()
	return
end

function loadData()
	return
end

function removeItemInList(arg_3_0)
	if type(arg_3_0) ~= "number" then
		return
	end

	g_game.removeFromBlacklist(arg_3_0)
end

function inWhiteList(arg_4_0)
	if not arg_4_0 then
		return
	end

	return g_game.isInBlacklist(arg_4_0)
end

function addToWhitelist(arg_5_0)
	if type(arg_5_0) ~= "number" then
		return
	end

	g_game.addToBlacklist(arg_5_0)
end

function init()
	npcWindow = g_ui.loadUI("npctrade", m_interface.getContainerPanel())

	npcWindow:show()
	npcWindow:setVisible(false)
	npcWindow:setContentMinimumHeight(175)
	npcWindow:setContentHeight(175)
	npcWindow:setup()

	itemsPanel = npcWindow:recursiveGetChildById("contentsPanel")
	searchText = npcWindow:recursiveGetChildById("searchText")
	setupPanel = npcWindow:recursiveGetChildById("setupPanel")
	quantityScroll = setupPanel:getChildById("quantityScroll")
	amountText = setupPanel:getChildById("amountText")
	priceLabel = setupPanel:getChildById("price")
	currencyMoneyLabel = setupPanel:getChildById("currencyMoneyLabel")
	moneyLabel = setupPanel:getChildById("money")
	itemButton = setupPanel:getChildById("item")
	tradeButton = npcWindow:recursiveGetChildById("tradeButton")
	headPanel = npcWindow:recursiveGetChildById("headPanel")
	currencyItem = headPanel:getChildById("currencyItem")
	itemBorder = headPanel:getChildById("itemBorder")
	currencyLabel = headPanel:getChildById("currencyLabel")
	buyTab = npcWindow:recursiveGetChildById("buyTab")
	sellTab = npcWindow:recursiveGetChildById("sellTab")
	quickSellButton = npcWindow:recursiveGetChildById("quickSellButton")
	radioTabs = UIRadioGroup.create()

	radioTabs:addWidget(buyTab)
	radioTabs:addWidget(sellTab)
	radioTabs:selectWidget(buyTab)

	radioTabs.onSelectionChange = onTradeTypeChange
	cancelNextRelease = false

	if g_game.isOnline() then
		playerFreeCapacity = g_game.getLocalPlayer():getFreeCapacity()
	end

	connect(g_game, {
		onGameStart = start,
		onGameEnd = hide,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = onCloseNpcTrade,
		onPlayerGoods = onPlayerGoods
	})
	connect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange,
		onInventoryChange = onInventoryChange
	})

	initialized = true
end

function terminate()
	initialized = false

	destroyQuickSellUIs()
	npcWindow:destroy()
	disconnect(g_game, {
		onGameEnd = hide,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = onCloseNpcTrade,
		onPlayerGoods = onPlayerGoods
	})
	disconnect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange,
		onInventoryChange = onInventoryChange
	})
end

function show()
	if g_game.isOnline() then
		if #tradeItems[BUY] > 0 then
			radioTabs:selectWidget(buyTab)
			quickSellButton:setEnabled(false)
		else
			radioTabs:selectWidget(sellTab)
			quickSellButton:setEnabled(true)
		end

		-- COMPAT: o ramo original era `if not m_settings.getOption(
		-- "showNpcDialogInNewWindow")`. A "janela nova" de dialogo de NPC e' C++ no
		-- cliente deles; agora ela existe aqui (mod game_npcdialog, reconstruida do
		-- binario) e traz a coluna de compra/venda dentro. Quando ela esta aberta este
		-- painel lateral fica de fora -- senao a loja aparecia nos DOIS lugares.
		-- Sem ela (NPC que so' abriu shop sem conversa) o painel continua sendo o lugar.
		-- `ownsTrade`, nao `isVisible`: no clique direito o pacote da loja chega antes
		-- da fala do NPC, entao a janela ainda nao esta' visivel neste instante e o
		-- painel lateral abria junto
		if modules.game_npcdialog and modules.game_npcdialog.ownsTrade() then
			return
		end

		npcWindow:show()

		if not m_interface.addToPanels(npcWindow) then
			return false
		end

		if npcWindow and npcWindow:isVisible() then
			npcWindow:getParent():moveChildToIndex(npcWindow, #npcWindow:getParent():getChildren())

			function npcWindow.close()
				closeNpcTrade()
			end

			npcWindow:focus()
			setupPanel:enable()
		end
	end
end

function start()
	loadData()
end

function hide()
	saveData()
	closeQuickSellUIs()

	if not npcWindow then
		return
	end

	if not npcWindow:isVisible() then
		return
	end

	saveData()
	npcWindow:hide()
	toggleNPCFocus(false)
	modules.game_console.getConsole():focus()

	local var_11_0 = itemsPanel:getLayout()

	var_11_0:disableUpdates()
	clearSelectedItem()
	searchText:clearText()
	setupPanel:disable()
	itemsPanel:destroyChildren()

	if radioItems then
		radioItems:destroy()

		radioItems = nil
	end

	var_11_0:enableUpdates()
	var_11_0:update()
end

function onItemBoxChecked(arg_12_0)
	itemButton:setItemId(0)
	quantityScroll:setValue(0)

	if arg_12_0:isChecked() then
		local var_12_0 = arg_12_0.item

		selectedItem = var_12_0

		refreshItem(var_12_0)
		tradeButton:enable()

		if getCurrentTradeType() == SELL then
			quantityScroll:setValue(quantityScroll:getMaximum())
			amountText:setText(quantityScroll:getMaximum())
		end
	end
end

function onQuantityValueChange(arg_13_0)
	if selectedItem then
		priceLabel:setText(comma_value(formatCurrency(getItemPrice(selectedItem))))
		amountText:setText(arg_13_0)
	end
end

function switchTradeButton(arg_14_0)
	tradeButton:setText(arg_14_0)
end

function onTradeTypeChange(arg_15_0, arg_15_1, arg_15_2)
	tradeButton:setText(arg_15_1:getText())
	arg_15_1:setOn(true)
	arg_15_2:setOn(false)

	if arg_15_1 == buyTab then
		quickSellButton:setEnabled(false)
	else
		quickSellButton:setEnabled(true)
	end

	refreshTradeItems()
	refreshPlayerGoods()
end

function onTradeClick()
	if not selectedItem then
		return
	end

	if getCurrentTradeType() == BUY then
		g_game.buyItem(selectedItem.ptr, quantityScroll:getValue(), var_0_1, var_0_0)
	else
		g_game.sellItem(selectedItem.ptr, quantityScroll:getValue(), var_0_2)
	end
end

function onSearchTextChange()
	refreshPlayerGoods()
	clearSelectedItem()
end

function onExtraMenu()
	local var_18_0 = g_window.getMousePosition()

	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_18_1 = g_ui.createWidget("PopupMenu")

	var_18_1:setGameMenu(true)
	var_18_1:addCheckBoxOption(tr("Sort by name"), function()
		SORT_BY = "name"

		refreshPlayerGoods()
	end, "", SORT_BY == "name")
	var_18_1:addCheckBoxOption(tr("Sort by price"), function()
		SORT_BY = "price"

		refreshPlayerGoods()
	end, "", SORT_BY == "price")
	var_18_1:addCheckBoxOption(tr("Sort by weight"), function()
		SORT_BY = "weight"

		refreshPlayerGoods()
	end, "", SORT_BY == "weight")
	var_18_1:addSeparator()

	if getCurrentTradeType() == BUY then
		if CURRENCYID == GOLD_COINS then
			var_18_1:addCheckBoxOption(tr("Buy in shopping bags"), function()
				var_0_0 = not var_0_0

				refreshPlayerGoods()
			end, "", var_0_0)
		end

		var_18_1:addCheckBoxOption(tr("Ignore capacity"), function()
			var_0_1 = not var_0_1

			refreshPlayerGoods()
		end, "", var_0_1)
	else
		local var_18_2 = true

		if var_0_2 then
			var_18_2 = false
		end

		var_18_1:addCheckBoxOption(tr("Sell equipped"), function()
			var_0_2 = not var_0_2

			refreshTradeItems()
			refreshPlayerGoods()
			g_game.setIgnoreEquipped(var_0_2)
		end, "", var_18_2)
	end

	var_18_1:addSeparator()
	var_18_1:addCheckBoxOption(tr("Show search field"), function()
		return
	end, "", true)
	var_18_1:addCheckBoxOption(tr("Do not show a warning when trading large amounts"), function()
		return
	end, "", false)
	var_18_1:display(var_18_0)

	return true
end

function itemPopup(arg_27_0, arg_27_1, arg_27_2)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_27_0 = arg_27_0:getChildById("item") or arg_27_0

	if arg_27_2 == MouseRightButton then
		local var_27_1 = g_ui.createWidget("PopupMenu")

		var_27_1:setGameMenu(true)
		var_27_1:addOption(tr("Look"), function()
			return g_game.inspectNpcTrade(var_27_0:getItem())
		end)
		var_27_1:addOption(tr("Inspect"), function()
			g_game.sendInspectionObject(3, var_27_0:getItem():getId(), 1)
		end)
		var_27_1:addSeparator()
		var_27_1:addCheckBoxOption(tr("Sort by name"), function()
			SORT_BY = "name"

			refreshPlayerGoods()
		end, "", SORT_BY == "name")
		var_27_1:addCheckBoxOption(tr("Sort by price"), function()
			SORT_BY = "price"

			refreshPlayerGoods()
		end, "", SORT_BY == "price")
		var_27_1:addCheckBoxOption(tr("Sort by weight"), function()
			SORT_BY = "weight"

			refreshPlayerGoods()
		end, "", SORT_BY == "weight")
		var_27_1:addSeparator()

		if getCurrentTradeType() == BUY then
			if CURRENCYID == GOLD_COINS then
				var_27_1:addCheckBoxOption(tr("Buy in shopping bags"), function()
					var_0_0 = not var_0_0

					refreshPlayerGoods()
				end, "", var_0_0)
			end

			var_27_1:addCheckBoxOption(tr("Ignore capacity"), function()
				var_0_1 = not var_0_1

				refreshPlayerGoods()
			end, "", var_0_1)
		else
			local var_27_2 = true

			if var_0_2 then
				var_27_2 = false
			end

			var_27_1:addCheckBoxOption(tr("Sell equipped"), function()
				var_0_2 = not var_0_2

				refreshTradeItems()
				refreshPlayerGoods()
				g_game.setIgnoreEquipped(var_0_2)
			end, "", var_27_2)
		end

		var_27_1:addSeparator()
		var_27_1:addCheckBoxOption(tr("Show search field"), function()
			return
		end, "", true)
		var_27_1:addCheckBoxOption(tr("Do not show a warning when trading large amounts"), function()
			return
		end, "", false)
		var_27_1:display(arg_27_1)

		return true
	elseif g_mouse.isPressed(MouseLeftButton) and arg_27_2 == MouseRightButton or g_mouse.isPressed(MouseRightButton) and arg_27_2 == MouseLeftButton then
		cancelNextRelease = true

		g_game.inspectNpcTrade(var_27_0:getItem())

		return true
	end

	return false
end

function onBuyWithBackpackChange()
	if selectedItem then
		refreshItem(selectedItem)
	end
end

function onIgnoreCapacityChange()
	refreshPlayerGoods()
end

function onIgnoreEquippedChange()
	refreshPlayerGoods()
end

function onShowAllItemsChange()
	refreshPlayerGoods()
end

function setCurrency(arg_42_0, arg_42_1)
	CURRENCY = arg_42_0
	CURRENCY_DECIMAL = arg_42_1
end

function setShowWeight(arg_43_0)
	showWeight = arg_43_0
end

function setShowYourCapacity(arg_44_0)
	return
end

function clearSelectedItem()
	priceLabel:setText("0")
	quantityScroll:setMinimum(0)
	quantityScroll:setMaximum(0)
	quantityScroll:setValue(0)
	quantityScroll:setOn(true)
	amountText:setText("0")

	if selectedItem then
		radioItems:selectWidget(nil)

		selectedItem = nil
	end
end

function getCurrentTradeType()
	if tradeButton:getText() == tr("Buy") then
		return BUY
	else
		return SELL
	end
end

function getItemPrice(arg_47_0, arg_47_1)
	local var_47_0 = 1

	if not (arg_47_1 or false) then
		var_47_0 = quantityScroll:getValue()
	end

	if getCurrentTradeType() == BUY and var_0_0 then
		if arg_47_0.ptr:isStackable() then
			return arg_47_0.price * var_47_0 + 20
		else
			return arg_47_0.price * var_47_0 + math.ceil(var_47_0 / 20) * 20
		end
	end

	return arg_47_0.price * var_47_0
end

function getSellQuantity(arg_48_0)
	if not arg_48_0 or not playerItems[arg_48_0:getId()] then
		return 0
	end

	local var_48_0 = 0

	if var_0_2 then
		local var_48_1 = g_game.getLocalPlayer()

		for iter_48_0 = 1, LAST_INVENTORY do
			local var_48_2 = var_48_1:getInventoryItem(iter_48_0)

			if var_48_2 and var_48_2:getId() == arg_48_0:getId() and var_48_2:getTier() == arg_48_0:getTier() then
				var_48_0 = var_48_0 + var_48_2:getCount()
			end
		end
	end

	return playerItems[arg_48_0:getId()] - var_48_0
end

function canTradeItem(arg_49_0)
	if getCurrentTradeType() == BUY then
		return (var_0_1 or not var_0_1 and playerFreeCapacity >= arg_49_0.weight) and getPlayerMoney() >= getItemPrice(arg_49_0, true)
	else
		return getSellQuantity(arg_49_0.ptr) > 0
	end
end

function refreshItem(arg_50_0)
	priceLabel:setText(formatCurrency(getItemPrice(arg_50_0)))
	itemButton:setItem(arg_50_0.ptr)

	itemButton.onMouseRelease = itemPopup

	if getCurrentTradeType() == BUY then
		local var_50_0 = math.floor(playerFreeCapacity / arg_50_0.weight)

		if var_0_1 then
			var_50_0 = uint32Max
		end

		local var_50_1 = math.floor(getPlayerMoney() / getItemPrice(arg_50_0, true))
		local var_50_2 = math.max(0, math.min(getMaxAmount(arg_50_0), math.min(var_50_1, var_50_0)))

		quantityScroll:setMinimum(1)
		quantityScroll:setMaximum(var_50_2)
	else
		quantityScroll:setMinimum(1)
		quantityScroll:setMaximum(math.max(0, math.min(getMaxAmount(arg_50_0), getSellQuantity(arg_50_0.ptr))))
	end

	local var_50_3 = tonumber(amountText:getText())

	if not var_50_3 then
		amountText:setText(quantityScroll:getMinimum())
	elseif var_50_3 < quantityScroll:getMinimum() then
		amountText:setText(quantityScroll:getMinimum())
	elseif var_50_3 > quantityScroll:getMaximum() then
		amountText:setText(quantityScroll:getMaximum())
	end

	setupPanel:enable()
	g_mouse.bindPress(itemButton, function(arg_51_0, arg_51_1)
		if g_keyboard.isShiftPressed() then
			g_game.inspectNpcTrade(itemButton:getItem())
		end
	end)
end

function refreshTradeItems()
	if not g_game.isOnline() or not itemsPanel:isVisible() then
		return
	end

	local var_52_0 = itemsPanel:getLayout()

	var_52_0:disableUpdates()
	clearSelectedItem()
	searchText:clearText()
	itemsPanel:destroyChildren()

	if radioItems then
		radioItems:destroy()
	end

	radioItems = UIRadioGroup.create()

	local var_52_1 = tradeItems[getCurrentTradeType()]

	for iter_52_0, iter_52_1 in ipairs(var_52_1) do
		if getCurrentTradeType() == SELL and not canTradeItem(iter_52_1) then
			-- block empty
		else
			local var_52_2 = g_ui.createWidget("NPCItemBox", itemsPanel)

			var_52_2:setId("itemBox_" .. iter_52_1.name)

			var_52_2.item = iter_52_1

			local var_52_3 = formatCurrency(iter_52_1.price)
			local var_52_4 = "Price " .. var_52_3

			if showWeight and iter_52_1.weight > 0 then
				local var_52_5 = string.format("%.2f", iter_52_1.weight) .. " " .. WEIGHT_UNIT

				var_52_4 = var_52_4 .. ", " .. var_52_5
			end

			local var_52_6 = string.format("%s\n%s", short_text(iter_52_1.name, 15), short_text(var_52_4, 16))

			var_52_2.nameLabel:setText(var_52_6, true)
			var_52_2:getChildById("item"):setItem(iter_52_1.ptr)

			var_52_2.onMouseRelease = itemPopup

			if string.len(iter_52_1.name) > 15 or string.len(var_52_4) > 16 then
				var_52_2:setTooltip(string.format("%s\n%s", iter_52_1.name, var_52_4))
			end

			if not canTradeItem(iter_52_1) then
				var_52_2.nameLabel:setColor("#707070")
			end

			radioItems:addWidget(var_52_2)
		end
	end

	var_52_0:enableUpdates()
	var_52_0:update()
end

function refreshPlayerGoods()
	if not initialized then
		return
	end

	moneyLabel:setText(comma_value(formatCurrency(getPlayerMoney())))

	local var_53_0 = getCurrentTradeType()
	local var_53_1 = searchText:getText():lower()
	local var_53_2 = false
	local var_53_3 = {}
	local var_53_4 = itemsPanel:getChildCount()

	for iter_53_0 = 1, var_53_4 do
		local var_53_5 = itemsPanel:getChildByIndex(iter_53_0)

		table.insert(var_53_3, var_53_5)
	end

	local function var_53_6(arg_54_0, arg_54_1)
		return arg_54_0.item.name:lower() < arg_54_1.item.name:lower()
	end

	local function var_53_7(arg_55_0, arg_55_1)
		return arg_55_0.item.price < arg_55_1.item.price
	end

	local function var_53_8(arg_56_0, arg_56_1)
		return arg_56_0.item.weight < arg_56_1.item.weight
	end

	if SORT_BY == "name" then
		table.sort(var_53_3, var_53_6)
	elseif SORT_BY == "price" then
		table.sort(var_53_3, var_53_7)
	elseif SORT_BY == "weight" then
		table.sort(var_53_3, var_53_8)
	end

	for iter_53_1, iter_53_2 in ipairs(var_53_3) do
		itemsPanel:moveChildToIndex(iter_53_2, iter_53_1)
	end

	for iter_53_3, iter_53_4 in ipairs(var_53_3) do
		local var_53_9 = iter_53_4.item
		local var_53_10 = canTradeItem(var_53_9)

		iter_53_4:setOn(var_53_10)
		iter_53_4.nameLabel:setEnabled(var_53_10)

		local var_53_11 = string.searchEscape(var_53_1)
		local var_53_12 = var_53_11 == "" or var_53_11 ~= "" and string.find(var_53_9.name:lower(), var_53_11) ~= nil
		local var_53_13 = var_53_0 == BUY or var_53_0 == SELL and var_53_10

		iter_53_4:setVisible(var_53_12 and var_53_13)

		if selectedItem == var_53_9 and iter_53_4:isEnabled() and iter_53_4:isVisible() then
			var_53_2 = true
		end
	end

	if not var_53_2 then
		clearSelectedItem()
	end

	if selectedItem then
		refreshItem(selectedItem)
	end

	-- lista do quick sell aberta acompanha o inventario (definida mais abaixo)
	refreshOpenQuickSellUIs()
end

-- COMPAT: o engine deles entrega DUAS listas prontas (compra e venda) de tabelas
-- com campos nomeados; o nosso `parseOpenNpcTrade` entrega UMA lista de tuplas
-- posicionais {ptr, nome, peso, precoCompra, precoVenda} -- item que so' vende
-- vem com precoCompra 0 e vice-versa. Peso chega em centesimos de oz (a
-- capacidade livre com que o `canTradeItem` compara e' em oz).
local function splitNpcTradeLists(tuples)
	local buy = {}
	local sell = {}

	for _, entry in ipairs(tuples or {}) do
		local ptr, name, weight, buyPrice, sellPrice = entry[1], entry[2], entry[3], entry[4], entry[5]
		local common = { ptr = ptr, name = name, weight = (weight or 0) / 100 }

		if (buyPrice or 0) > 0 then
			table.insert(buy, { ptr = common.ptr, name = common.name, weight = common.weight, price = buyPrice })
		end

		if (sellPrice or 0) > 0 then
			table.insert(sell, { ptr = common.ptr, name = common.name, weight = common.weight, price = sellPrice })
		end
	end

	return buy, sell
end

function onOpenNpcTrade(arg_57_0, arg_57_1, arg_57_2, arg_57_3)
	-- Duas assinaturas chegam aqui. A do RubinOT e' (compra, venda, moeda, nome);
	-- a do NOSSO engine e' (lista unica, moeda, nome) -- ver
	-- Game::processOpenNpcTrade. O segundo argumento desempata: tabela = RubinOT,
	-- numero/nil = engine daqui. Ate 2026-09-02 o parse do client DESCARTAVA a
	-- moeda e este ramo forcava gold, entao loja de silver token (Cledwyn)
	-- aparecia como "Gold Coin" -- o servidor cobrava o token do mesmo jeito.
	if type(arg_57_1) ~= "table" then
		local currencyId, currencyName = arg_57_1, arg_57_2

		arg_57_0, arg_57_1 = splitNpcTradeLists(arg_57_0)
		arg_57_2 = currencyId or GOLD_COINS
		arg_57_3 = currencyName or ""
	end

	CURRENCYID = arg_57_2

	currencyItem:setItemId(arg_57_2)
	currencyItem:setVisible(true)
	itemBorder:setVisible(true)
	currencyItem:setItemCount(100)
	currencyItem:setShowCount(false)
	currencyMoneyLabel:setText("Gold:")

	if arg_57_2 ~= GOLD_COINS and arg_57_3 == "" then
		arg_57_3 = getItemServerName(arg_57_2)
		var_0_0 = false

		currencyMoneyLabel:setText("Stock:")
	elseif arg_57_3 ~= "" then
		currencyItem:setVisible(false)
		itemBorder:setVisible(false)
		currencyMoneyLabel:setText("Stock:")
	end

	local var_57_0 = arg_57_3 ~= "" and arg_57_3 or "Gold Coin"

	currencyLabel:setText(short_text(var_57_0, 11))
	currencyLabel:removeTooltip()

	if #var_57_0 > 11 then
		currencyLabel:setTooltip(var_57_0)
	end

	tradeItems[BUY] = arg_57_0
	tradeItems[SELL] = arg_57_1

	addEvent(show)
	scheduleEvent(refreshTradeItems, 50)
	scheduleEvent(refreshPlayerGoods, 50)

	if tradeButton:getText() == "Ok" then
		tradeButton:setText("Buy")
	end
end

function closeNpcTrade()
	g_game.doThing(false)
	g_game.closeNpcTrade()
	g_game.doThing(true)
	addEvent(hide)
end

function onCloseNpcTrade()
	-- no modo game_npcdialog o npcWindow lateral nem esta visivel e o hide()
	-- abaixo nao roda -- mas as janelas do quick sell precisam morrer junto
	closeQuickSellUIs()

	if not npcWindow:isVisible() then
		return
	end

	addEvent(hide)
end

-- COMPAT: no engine deles o evento leva SO' o mapa {[itemId] = quantidade}; o
-- nosso `processPlayerGoods` manda (dinheiro, lista de tuplas {ptr, quantidade}).
-- Sem isto o `pairs` abaixo recebia o dinheiro -- "table expected, got number",
-- estouro no meio do sinal e o client caia logo depois.
function onPlayerGoods(arg_60_0, arg_60_1)
	if arg_60_1 ~= nil then
		local byId = {}

		for _, good in ipairs(arg_60_1) do
			local item, amount = good[1], good[2]

			if item then
				local id = item:getId()

				byId[id] = (byId[id] or 0) + amount
			end
		end

		arg_60_0 = byId
	end

	playerItems = {}

	for iter_60_0, iter_60_1 in pairs(arg_60_0) do
		if not playerItems[iter_60_0] then
			playerItems[iter_60_0] = iter_60_1
		else
			playerItems[iter_60_0] = playerItems[iter_60_0] + iter_60_1
		end
	end

	refreshPlayerGoods()
end

function onFreeCapacityChange(arg_61_0, arg_61_1, arg_61_2)
	playerFreeCapacity = arg_61_1

	if npcWindow:isVisible() then
		refreshPlayerGoods()
	end
end

function onInventoryChange(arg_62_0, arg_62_1, arg_62_2)
	refreshPlayerGoods()
end

function getTradeItemData(arg_63_0, arg_63_1)
	if table.empty(tradeItems[arg_63_1]) then
		return false
	end

	if arg_63_1 then
		for iter_63_0, iter_63_1 in pairs(tradeItems[arg_63_1]) do
			if iter_63_1.ptr and iter_63_1.ptr:getId() == arg_63_0 then
				return iter_63_1
			end
		end
	else
		for iter_63_2, iter_63_3 in pairs(tradeItems) do
			for iter_63_4, iter_63_5 in pairs(iter_63_3) do
				if iter_63_5.ptr and iter_63_5.ptr:getId() == arg_63_0 then
					return iter_63_5
				end
			end
		end
	end

	return false
end

function checkSellAllTooltip()
	sellAllButton:setEnabled(true)
	sellAllButton:removeTooltip()
	sellAllWithDelayButton:setEnabled(true)
	sellAllWithDelayButton:removeTooltip()

	local var_64_0 = 0
	local var_64_1 = ""
	local var_64_2 = true

	for iter_64_0, iter_64_1 in pairs(playerItems) do
		local var_64_3 = getTradeItemData(iter_64_0, SELL)

		if var_64_3 then
			iter_64_1 = getSellQuantity(var_64_3.ptr)

			if iter_64_1 > 0 and var_64_3 and iter_64_1 > 0 then
				var_64_1 = var_64_1 .. (not var_64_2 and "\n" or "") .. iter_64_1 .. " " .. var_64_3.name .. " (" .. var_64_3.price * iter_64_1 .. " gold)"
				var_64_0 = var_64_0 + var_64_3.price * iter_64_1
				var_64_2 = var_64_2 and false
			end
		end
	end

	if var_64_1 ~= "" then
		local var_64_4 = var_64_1 .. "\nTotal: " .. var_64_0 .. " gold"

		sellAllButton:setTooltip(var_64_4)
		sellAllWithDelayButton:setTooltip(var_64_4)
	else
		sellAllButton:setEnabled(false)
		sellAllWithDelayButton:setEnabled(false)
	end
end

function formatCurrency(arg_65_0)
	if CURRENCY_DECIMAL then
		return string.format("%.02f", arg_65_0 / 100)
	else
		return arg_65_0
	end
end

function getMaxAmount(arg_66_0)
	if arg_66_0 and arg_66_0.ptr:isStackable() then
		return 10000
	end

	return 100
end

function getPlayerMoney()
	playerMoney = g_game.getLocalPlayer():getResourceValue(ResourceBank) + g_game.getLocalPlayer():getResourceValue(ResourceInventary)

	if CURRENCYID ~= GOLD_COINS and CURRENCYID > 0 then
		playerMoney = g_game.getLocalPlayer():getResourceValue(ResourceNpcTrade)
	elseif CURRENCYID == 0 then
		playerMoney = g_game.getLocalPlayer():getResourceValue(ResourceNpcStorageTrade)
	end

	return playerMoney
end

function onAmountEdit(arg_68_0)
	local var_68_0 = tonumber(arg_68_0:getText())

	if not var_68_0 then
		return
	end

	local var_68_1 = quantityScroll:getMinimum()
	local var_68_2 = quantityScroll:getMaximum()

	if var_68_0 < var_68_1 then
		arg_68_0:setText(var_68_1, false)

		var_68_0 = var_68_1
	elseif var_68_2 < var_68_0 then
		arg_68_0:setText(var_68_2, false)

		var_68_0 = var_68_2
	end

	quantityScroll:setValue(var_68_0)
	onQuantityValueChange(tonumber(var_68_0))
end

function clearSearch()
	searchText:setText("")
	clearSelectedItem()
end

function onTypeFieldsHover(arg_70_0, arg_70_1)
	if not npcWindow then
		return true
	end

	if not arg_70_1 and npcWindow:getBorderTopWidth() > 0 then
		return
	end

	m_interface.toggleFocus(arg_70_1, "npctrade")
end

function toggleNPCFocus(arg_71_0)
	m_interface.toggleFocus(arg_71_0, "npctrade")

	if arg_71_0 then
		npcWindow:setBorderWidth(2)
		npcWindow:setBorderColor("white")
	else
		npcWindow:setBorderWidth(0)
		m_interface.toggleInternalFocus()
	end
end

function checkItemToSell(arg_72_0)
	local var_72_0 = arg_72_0:getParent()
	local var_72_1 = var_72_0:recursiveGetChildById("sellCheckbox")
	local var_72_2 = var_72_0:recursiveGetChildById("gray")

	if var_72_1:isChecked() then
		arg_72_0:setBackgroundColor("#404040")
		var_72_1:setChecked(false)
		var_72_2:setVisible(true)
	else
		arg_72_0:setBackgroundColor("#585858")
		var_72_1:setChecked(true)
		var_72_2:setVisible(false)
	end
end

-- ===== Quick Sell ("Sell All") =====
--
-- COMPAT: no client deles o botao chama doOpenSellAll(), bind C++ (esta na lista
-- dos 1290 binds do binario). A janela REAL deles (sellAllWindow) e da UI nova
-- (T_/flecs) e nao tem .otui -- o layout de styles/sellall.otui foi
-- reconstruido de foto + o cluster de strings do rubinot_dx.exe (ids, arte e a
-- folha das tabs em /images/game/npcicons/sellall-button; ver o cabecalho do
-- proprio .otui). Duas tabs (Sell All / BlackList), linhas com overlay cinza
-- para excluir (clique) e clique direito para a blacklist, barra Sale Progress
-- e o Sale value com moeda. O aviso de "abaixo da media" compara com a media
-- dos precos que os NPCs pagam (npcData do appearances). A venda sai em lotes
-- espacados: o servidor tem exhaust de UI de 250 ms por pacote
-- (Game::playerSellItem -> isUIExhausted) e ENGOLE em silencio lote mais
-- rapido. A blacklist persiste por personagem em
-- /characterdata/<id>/quickSellBlacklist.json -- o client deles faz o mesmo
-- (string /sellAllWhitelist.json no binario).

local QUICK_SELL_STEP_MS = 400 -- folga sobre os 250 ms de exhaust de UI do servidor

local quickSellWindow = nil
local quickSellWarning = nil
local quickSellQueue = nil
local quickSellQueueTotal = 0
local quickSellEvent = nil
local quickSellBlacklist = {}
local quickSellBlacklistOwner = nil

local refreshQuickSellList, refreshBlackList, onQuickSellConfirm, selectSellAllTab

local function quickSellBlacklistPath()
	return "/characterdata/" .. quickSellBlacklistOwner .. "/quickSellBlacklist.json"
end

local function ensureBlacklistLoaded()
	if not LoadedPlayer or not LoadedPlayer:isLoaded() then
		return
	end

	local ownerId = LoadedPlayer:getId()

	if quickSellBlacklistOwner == ownerId then
		return
	end

	quickSellBlacklistOwner = ownerId
	quickSellBlacklist = {}

	local path = quickSellBlacklistPath()

	if g_resources.fileExists(path) then
		local ok, ids = pcall(function()
			return json.decode(g_resources.readFileContents(path))
		end)

		if ok and type(ids) == "table" then
			for _, id in ipairs(ids) do
				if tonumber(id) then
					quickSellBlacklist[tonumber(id)] = true
				end
			end
		else
			g_logger.error("Error while reading quick sell blacklist: " .. tostring(ids))
		end
	end
end

local function saveBlacklist()
	if not quickSellBlacklistOwner then
		return
	end

	local ids = {}

	for id in pairs(quickSellBlacklist) do
		table.insert(ids, id)
	end

	table.sort(ids)

	local ok, data = pcall(function()
		return json.encode(ids, 2)
	end)

	if not ok then
		return g_logger.error("Error while saving quick sell blacklist: " .. tostring(data))
	end

	if g_resources.makeDir then
		g_resources.makeDir("/characterdata")
		g_resources.makeDir("/characterdata/" .. quickSellBlacklistOwner)
	end

	g_resources.writeFileContents(quickSellBlacklistPath(), data)
end

-- sobrescrevem os stubs do rubinot_compat (no-op/false): quem chama e o clique
-- direito do gameinterface/stash e o inWhiteList deste modulo
function g_game.isInBlacklist(itemId)
	if type(itemId) ~= "number" then
		return false
	end

	ensureBlacklistLoaded()

	return quickSellBlacklist[itemId] == true
end

function g_game.addToBlacklist(itemId)
	if type(itemId) ~= "number" then
		return
	end

	ensureBlacklistLoaded()

	quickSellBlacklist[itemId] = true

	saveBlacklist()
	refreshOpenQuickSellUIs()
end

function g_game.removeFromBlacklist(itemId)
	if type(itemId) ~= "number" then
		return
	end

	ensureBlacklistLoaded()

	quickSellBlacklist[itemId] = nil

	saveBlacklist()
	refreshOpenQuickSellUIs()
end

local function getQuickSellEntries()
	local entries = {}

	for _, data in ipairs(tradeItems[SELL] or {}) do
		local quantity = getSellQuantity(data.ptr)

		if quantity > 0 and not g_game.isInBlacklist(data.ptr:getId()) then
			table.insert(entries, {
				data = data,
				quantity = quantity
			})
		end
	end

	return entries
end

local function collectCheckedEntries()
	local checked = {}

	for _, row in ipairs(quickSellWindow:recursiveGetChildById("itensList"):getChildren()) do
		if row.entry and not row.excluded then
			table.insert(checked, row.entry)
		end
	end

	return checked
end

-- sem exigir isVisible: o doOpenSellAll popula a lista ANTES do show() e o
-- primeiro open ficava com o placeholder do .otui
function updateQuickSellTotal()
	if not quickSellWindow then
		return
	end

	local total = 0

	for _, entry in ipairs(collectCheckedEntries()) do
		total = total + entry.data.price * entry.quantity
	end

	quickSellWindow:recursiveGetChildById("saleValue"):setText(comma_value(formatCurrency(total)))
	quickSellWindow:recursiveGetChildById("sellAllButton"):setEnabled(total > 0 and not quickSellQueue)
end

-- clique na linha: alterna o overlay cinza (item fora da venda). Chamado pelo
-- @onClick do SellAllItemBox (styles/sellall.otui)
function toggleSellAllItem(button)
	local row = button:getParent()

	row.excluded = not row.excluded

	row:recursiveGetChildById("grayOverlay"):setVisible(row.excluded == true)
	updateQuickSellTotal()
end

refreshQuickSellList = function()
	local list = quickSellWindow:recursiveGetChildById("itensList")
	local excluded = {}

	-- preserva o que o jogador excluiu quando a lista e reconstruida (o
	-- refreshPlayerGoods repopula a cada mudanca de inventario)
	for _, row in ipairs(list:getChildren()) do
		if row.entry and row.excluded then
			excluded[row.entry.data.ptr:getId()] = true
		end
	end

	list:destroyChildren()

	for _, entry in ipairs(getQuickSellEntries()) do
		local row = g_ui.createWidget("SellAllItemBox", list)

		row.entry = entry

		local id = entry.data.ptr:getId()
		local itemWidget = row:recursiveGetChildById("item")

		-- setItemId (nao setItem): o ptr e compartilhado com a lista lateral e
		-- um setItemCount nele vazaria a contagem para la
		itemWidget:setItemId(id)

		if entry.data.ptr:isStackable() then
			itemWidget:setItemCount(entry.quantity)
		end

		row:recursiveGetChildById("nameLabel"):setText(entry.quantity .. "x " .. entry.data.name)
		row:recursiveGetChildById("priceLabel"):setText(comma_value(formatCurrency(entry.data.price * entry.quantity)))

		if excluded[id] then
			row.excluded = true

			row:recursiveGetChildById("grayOverlay"):setVisible(true)
		end

		-- clique direito = menu da blacklist (os textos sao os do binario deles)
		row:recursiveGetChildById("itemButton").onMouseRelease = function(_, mousePos, mouseButton)
			if mouseButton == MouseRightButton then
				local menu = g_ui.createWidget("PopupMenu")

				menu:setGameMenu(true)
				menu:addOption(tr("Add to Blacklist"), function()
					g_game.addToBlacklist(id)
				end)
				menu:display(mousePos)

				return true
			end

			return false
		end
	end

	updateQuickSellTotal()
end

local function setSaleProgress(done, total)
	local bar = quickSellWindow and quickSellWindow:recursiveGetChildById("sellProgressBar")

	if bar then
		bar:setPercent(total > 0 and math.floor(done * 100 / total) or 0)
	end
end

local function pumpQuickSellQueue()
	quickSellEvent = nil

	if not quickSellQueue or not g_game.isOnline() then
		quickSellQueue = nil

		updateQuickSellTotal()

		return
	end

	local chunk = table.remove(quickSellQueue, 1)

	if not chunk then
		quickSellQueue = nil

		updateQuickSellTotal()

		return
	end

	g_game.sellItem(chunk.ptr, chunk.amount, var_0_2)
	setSaleProgress(quickSellQueueTotal - #quickSellQueue, quickSellQueueTotal)

	if #quickSellQueue > 0 then
		quickSellEvent = scheduleEvent(pumpQuickSellQueue, QUICK_SELL_STEP_MS)
	else
		quickSellQueue = nil

		-- reabilita o Sell All; a lista se esvazia sozinha quando o
		-- refreshPlayerGoods traz o inventario novo
		updateQuickSellTotal()
	end
end

local function startQuickSell(entries)
	quickSellQueue = {}

	for _, entry in ipairs(entries) do
		local remaining = entry.quantity
		local step = getMaxAmount(entry.data) -- 10000 stackable / 100 nao (limite do servidor por pacote)

		while remaining > 0 do
			local amount = math.min(remaining, step)

			table.insert(quickSellQueue, {
				ptr = entry.data.ptr,
				amount = amount
			})

			remaining = remaining - amount
		end
	end

	quickSellQueueTotal = #quickSellQueue

	-- a janela FICA aberta acompanhando a Sale Progress (comportamento deles)
	setSaleProgress(0, quickSellQueueTotal)
	quickSellWindow:recursiveGetChildById("sellAllButton"):setEnabled(false)

	if quickSellWarning then
		quickSellWarning:hide()
	end

	pumpQuickSellQueue()
end

local function ensureWarningWindow()
	if quickSellWarning then
		return
	end

	quickSellWarning = g_ui.createWidget("WarningQuickWindow", g_ui.getRootWidget())

	quickSellWarning:hide()
	quickSellWarning:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
	quickSellWarning:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	quickSellWarning:recursiveGetChildById("itemTextWarning"):setEditable(false)

	quickSellWarning.onEscape = function()
		quickSellWarning:hide()
	end

	quickSellWarning:recursiveGetChildById("cancelButton").onClick = function()
		quickSellWarning:hide()
	end
end

-- media do que os NPCs PAGAM pelo item (buyPrice do npcsaledata do proprio
-- appearances; salePrice e o que o NPC cobra). So conta quem compra de verdade
-- -- o getMeanPrice do C++ divide pelo total de NPCs e dilui a media.
local function meanNpcBuyPrice(ptr)
	local total, count = 0, 0

	for _, npc in ipairs(ptr:getNpcSaleData() or {}) do
		if (npc.buyPrice or 0) > 0 then
			total = total + npc.buyPrice
			count = count + 1
		end
	end

	if count > 0 then
		return math.floor(total / count)
	end

	return ptr:getMeanPrice()
end

onQuickSellConfirm = function()
	local entries = collectCheckedEntries()

	if #entries == 0 then
		return
	end

	local below = {}

	for _, entry in ipairs(entries) do
		local mean = meanNpcBuyPrice(entry.data.ptr)

		if mean > 0 and entry.data.price < mean then
			table.insert(below, entry.quantity .. "x " .. entry.data.name .. " (" .. entry.data.price .. " vs. " .. mean .. " gold)")
		end
	end

	if #below == 0 then
		return startQuickSell(entries)
	end

	ensureWarningWindow()
	quickSellWarning:recursiveGetChildById("itemTextWarning"):setText(table.concat(below, "\n"))

	quickSellWarning:recursiveGetChildById("okButton").onClick = function()
		startQuickSell(entries)
	end

	quickSellWarning:show()
	quickSellWarning:raise()
	quickSellWarning:focus()
end

refreshBlackList = function()
	if not quickSellWindow then
		return
	end

	local list = quickSellWindow:recursiveGetChildById("blacklistPanel")

	list:destroyChildren()
	ensureBlacklistLoaded()

	local ids = {}

	for id in pairs(quickSellBlacklist) do
		table.insert(ids, id)
	end

	table.sort(ids)

	for _, id in ipairs(ids) do
		local row = g_ui.createWidget("SellAllBlacklistBox", list)

		row:recursiveGetChildById("item"):setItemId(id)

		local name = getItemServerName(id)

		row:recursiveGetChildById("nameLabel"):setText(name ~= "" and name or "item " .. id)

		row:recursiveGetChildById("buttonItemClear").onClick = function()
			g_game.removeFromBlacklist(id) -- ja salva e repopula a janela aberta
		end
	end
end

-- as duas faixas de cada tab na folha: y 0/68 = normal, y 34/102 = acesa
selectSellAllTab = function(tab)
	local selling = tab ~= "blacklist"

	quickSellWindow:recursiveGetChildById("itensList"):setVisible(selling)
	quickSellWindow:recursiveGetChildById("itensListScrollBar"):setVisible(selling)
	quickSellWindow:recursiveGetChildById("blacklistPanel"):setVisible(not selling)
	quickSellWindow:recursiveGetChildById("blacklistScrollBar"):setVisible(not selling)
	quickSellWindow:recursiveGetChildById("sellAllMenu"):setImageClip({
		x = 0,
		y = selling and 34 or 0,
		width = 315,
		height = 34
	})
	quickSellWindow:recursiveGetChildById("blackListMenu"):setImageClip({
		x = 0,
		y = selling and 68 or 102,
		width = 315,
		height = 34
	})

	if not selling then
		refreshBlackList()
	end
end

local function ensureQuickSellWindow()
	if quickSellWindow then
		return
	end

	quickSellWindow = g_ui.loadUI("styles/sellall", g_ui.getRootWidget())

	quickSellWindow:hide()

	quickSellWindow:recursiveGetChildById("closeButton").onClick = function()
		quickSellWindow:hide()
	end

	quickSellWindow:recursiveGetChildById("sellAllButton").onClick = onQuickSellConfirm

	quickSellWindow:recursiveGetChildById("sellAllMenu").onClick = function()
		selectSellAllTab("sell")
	end

	quickSellWindow:recursiveGetChildById("blackListMenu").onClick = function()
		selectSellAllTab("blacklist")
	end
end

function refreshOpenQuickSellUIs()
	if quickSellWindow and quickSellWindow:isVisible() then
		refreshQuickSellList()
		refreshBlackList()
	end
end

function closeQuickSellUIs()
	if quickSellEvent then
		removeEvent(quickSellEvent)

		quickSellEvent = nil
	end

	quickSellQueue = nil

	if quickSellWindow then
		quickSellWindow:hide()
	end

	if quickSellWarning then
		quickSellWarning:hide()
	end
end

function destroyQuickSellUIs()
	closeQuickSellUIs()

	if quickSellWindow then
		quickSellWindow:destroy()

		quickSellWindow = nil
	end

	if quickSellWarning then
		quickSellWarning:destroy()

		quickSellWarning = nil
	end
end

function doOpenSellAll()
	if not g_game.isOnline() then
		return
	end

	ensureQuickSellWindow()
	refreshQuickSellList()
	selectSellAllTab("sell")

	if not quickSellQueue then
		setSaleProgress(0, 0)
	end

	quickSellWindow:show()
	quickSellWindow:raise()
	quickSellWindow:focus()
end

-- o botao Sell All da janela de dialogo de NPC (mod game_npcdialog) procura por
-- este nome: `if T and T.quickSell then T.quickSell() end`
quickSell = doOpenSellAll

function onTradeAllClick()
	doOpenSellAll()
end

function isIgnoreEquipped()
	return var_0_2
end

function isIgnoreCapacity()
	return var_0_1
end

function isBuyWithBackpack()
	return var_0_0
end

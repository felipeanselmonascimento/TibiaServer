StoreWindow = nil
offerCheckBox = nil
buyOfferWindow = nil
SucessOfferWindow = nil
nameChangePanel = nil
hirelingWindow = nil
hirelingNameWindow = nil
bazaarWindow = nil
pixWindow = nil
OFFERID = nil
OFFERTYPE = nil
onCloseRedirectWidget = nil
giftWindow = nil

local var_0_0 = {
	"styles/buttons",
	"styles/home",
	"styles/offers",
	"styles/buypanel",
	"styles/gift",
	"styles/hirelingwindow",
	"styles/hirelingname",
	"styles/history",
	"styles/namechange",
	"styles/sucessofferwindow",
	"styles/bazaar",
	"styles/pixdonate"
}

function init()
	StoreWindow = g_ui.displayUI("store")

	StoreWindow:hide()

	for iter_1_0, iter_1_1 in pairs(var_0_0) do
		g_ui.importStyle(iter_1_1)
	end

	buyOfferWindow = g_ui.createWidget("BuyOfferWindow", rootWidget)

	buyOfferWindow:hide()

	SucessOfferWindow = g_ui.createWidget("SucessOfferWindow", rootWidget)

	SucessOfferWindow:hide()

	nameChangePanel = g_ui.createWidget("NameChangeWindow", rootWidget)

	nameChangePanel:hide()

	hirelingWindow = g_ui.createWidget("HirelingWindow", rootWidget)

	hirelingWindow:hide()

	hirelingNameWindow = g_ui.createWidget("HirelingNameChange", rootWidget)

	hirelingNameWindow:hide()

	bazaarWindow = g_ui.createWidget("BazaarWindow", rootWidget)

	bazaarWindow:hide()

	pixWindow = g_ui.createWidget("PixWindow", rootWidget)

	pixWindow:hide()

	offerCheckBox = UIRadioGroup.create()

	connect(g_game, {
		onStoreInit = onStoreInit,
		onGameStart = onGameStart,
		onGameEnd = onGameEnd,
		onCoinBalance = onCoinBalance,
		onStoreCategories = onStoreCategories,
		onStoreHomeOffers = onStoreHomeOffers,
		onStoreOffers = onStoreOffers,
		onStoreDescription = onStoreDescription,
		onStoreError = onStoreError,
		onRequestPurchaseData = onRequestPurchaseData,
		onStoreTransactionHistory = onStoreTransactionHistory,
		onStorePurchase = onStorePurchase,
		onStoreSearchOffers = onStoreSearchOffers,
		onCharacterBazarRequeriments = Bazaar.onCharacterBazarRequeriments,
		onCharacterBazarItems = Bazaar.onCharacterBazarItems,
		onCharacterBazarStoreItems = Bazaar.onCharacterBazarStoreItems,
		onCharacterBazarInformations = Bazaar.onCharacterBazarInformations,
		onRequestWorldTransferData = onRequestWorldTransferData,
		onHirelingNameChange = onHirelingNameChange,
		onRecvPixData = onRecvPixData,
		onRecvPixURL = onRecvPixURL,
		onUpdateWorldTransferPrice = onUpdateWorldTransferPrice,
		onCharacterBazarCheckInformations = onCharacterBazarCheckInformations,
		onCoinBalanceUpdate = onCoinBalanceUpdate
	})
	connect(offerCheckBox, {
		onSelectionChange = onSelectionOffer
	})
end

function terminate()
	if g_game.isOnline() then
		onGameEnd()
	end

	if StoreWindow then
		StoreWindow:destroy()
	end

	StoreWindow = nil

	disconnect(g_game, {
		onStoreInit = onStoreInit,
		onGameEnd = onGameEnd,
		onCoinBalance = onCoinBalance,
		onStoreCategories = onStoreCategories,
		onStoreHomeOffers = onStoreHomeOffers,
		onStoreOffers = onStoreOffers,
		onStoreDescription = onStoreDescription,
		onStoreError = onStoreError,
		onRequestPurchaseData = onRequestPurchaseData,
		onStoreTransactionHistory = onStoreTransactionHistory,
		onStorePurchase = onStorePurchase,
		onStoreSearchOffers = onStoreSearchOffers,
		onCharacterBazarRequeriments = Bazaar.onCharacterBazarRequeriments,
		onCharacterBazarItems = Bazaar.onCharacterBazarItems,
		onCharacterBazarStoreItems = Bazaar.onCharacterBazarStoreItems,
		onCharacterBazarInformations = Bazaar.onCharacterBazarInformations,
		onRequestWorldTransferData = onRequestWorldTransferData,
		onHirelingNameChange = onHirelingNameChange,
		onRecvPixData = onRecvPixData,
		onRecvPixURL = onRecvPixURL,
		onCharacterBazarCheckInformations = onCharacterBazarCheckInformations,
		onCoinBalanceUpdate = onCoinBalanceUpdate
	})
	disconnect(offerCheckBox, {
		onSelectionChange = onSelectionOffer
	})

	offerCheckBox = nil

	if buyOfferWindow then
		buyOfferWindow:destroy()

		buyOfferWindow = nil
	end

	if SucessOfferWindow then
		SucessOfferWindow:destroy()

		SucessOfferWindow = nil
	end

	if nameChangePanel then
		nameChangePanel:destroy()

		nameChangePanel = nil
	end

	if hirelingWindow then
		hirelingWindow:destroy()

		hirelingWindow = nil
	end

	if hirelingNameWindow then
		hirelingNameWindow:destroy()

		hirelingNameWindow = nil
	end

	if bazaarWindow then
		bazaarWindow:destroy()

		bazaarWindow = nil
	end

	if pixWindow then
		pixWindow:destroy()

		pixWindow = nil
	end
end

function onGameEnd()
	if StoreWindow:isVisible() then
		StoreWindow:hide()
	end

	g_client.setInputLockWidget(nil)

	if buyOfferWindow:isVisible() then
		buyOfferWindow:hide()
	end

	Offers:stopAllEvents()

	if hirelingWindow:isVisible() then
		hirelingWindow:hide()
	end

	if hirelingNameWindow:isVisible() then
		hirelingNameWindow:hide()
	end

	if nameChangePanel:isVisible() then
		nameChangePanel:hide()
	end

	if bazaarWindow:isVisible() then
		bazaarWindow:hide()
	end

	if pixWindow:isVisible() then
		pixWindow:hide()
	end

	if transferError and transferError:isVisible() then
		transferError:destroy()

		transferError = nil
	end

	if giftWindow and giftWindow:isVisible() then
		giftWindow:destroy()

		giftWindow = nil
	end

	if HomeOffer and HomeOffer.dailyRerollWindow then
		HomeOffer.dailyRerollWindow:destroy()

		HomeOffer.dailyRerollWindow = nil
	end

	onCloseRedirectWidget = nil
end

function closeStore()
	if StoreWindow:isVisible() then
		StoreWindow:hide()
	end

	g_client.setInputLockWidget(nil)

	if buyOfferWindow:isVisible() then
		buyOfferWindow:hide()
	end

	Offers:stopAllEvents()

	if StoreWindow.searchText then
		StoreWindow.searchText:setText("")
	end

	if onCloseRedirectWidget then
		onCallRedirectWidget()
	end
end

function onUpdateWorldTransferPrice(arg_5_0, arg_5_1)
	Offers:updateWorldTransferPrice(arg_5_0, arg_5_1)
end

function showStoreWindow()
	-- (o RubinOT devolvia aqui em isMobile(); no celular a janela cabe porque o
	-- gameinterface afasta o zoom enquanto ela esta' aberta — como o outfit)
	StoreWindow:show(true)
	StoreWindow:raise()
	StoreWindow:focus()
	g_client.setInputLockWidget(StoreWindow)

	if StoreWindow.searchText then
		StoreWindow.searchText:focus()
	end

	if Offers.completePurchaseEvent then
		Offers.completePurchaseEvent:cancel()
	end
end

function onStoreInit(arg_7_0, arg_7_1)
	Store.url = arg_7_0

	-- Client no browser: o coinImagesURL do servidor (https://updates.elysera.online/
	-- store/) e' outra origem e o navegador barra o fetch (CORS, net::ERR_FAILED —
	-- loja abria sem nenhuma imagem). A pagina ja' tem o proxy de mesma origem
	-- /updates (TIBIASERVER_UPDATE_URL, dev.html/serve_web/Caddy): troca a base.
	local updateUrl = os.getenv and os.getenv("TIBIASERVER_UPDATE_URL") or ""

	if g_app.getOs and g_app.getOs() == "browser" or (updateUrl ~= "" and updateUrl:find("^https?://[^/]+/updates")) then
		if updateUrl ~= "" then
			Store.url = updateUrl:gsub("/$", "") .. "/store/"
		end
	end
	Store.coinsPacketSize = arg_7_1
end

-- Assinatura barata de um pacote (tabelas aninhadas, chaves ordenadas): serve
-- para NAO reconstruir a UI quando o servidor manda exatamente o mesmo conteudo.
local function packetSignature(value, depth)
	depth = depth or 0

	if type(value) ~= "table" then
		return tostring(value)
	end

	if depth > 6 then
		return "{...}"
	end

	local keys = {}

	for k in pairs(value) do
		keys[#keys + 1] = k
	end

	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)

	local parts = {}

	for _, k in ipairs(keys) do
		parts[#parts + 1] = tostring(k) .. "=" .. packetSignature(value[k], depth + 1)
	end

	return "{" .. table.concat(parts, ",") .. "}"
end

-- Loja pre-aquecida: montar a janela custa ~1 s de Lua no browser (categorias
-- 614 ms + home 368 ms, sem LuaJIT) e no celular vira segundos de tela travada.
-- (1) a UI so' e' reconstruida se o pacote mudou (assinatura acima); (2) alguns
-- segundos apos entrar no jogo o client pede a loja com a janela ESCONDIDA
-- (storePrewarming): categorias, home e imagens ficam prontas; a abertura de
-- verdade vem com os mesmos pacotes e nao reconstroi nada.
-- (locais: a tabela Store so' nasce em classes/Store.lua, carregado DEPOIS deste)
local storePrewarming = false
local storePrewarmed = false
local lastCategoriesSignature = nil
local lastHomeSignature = nil

function onStoreCategories(arg_8_0)
	if not StoreWindow:isVisible() and not storePrewarming then
		showStoreWindow()
	end

	local signature = packetSignature(arg_8_0)

	if signature == lastCategoriesSignature and StoreWindow.categories and StoreWindow.categories:getChildCount() > 0 then
		return
	end

	lastCategoriesSignature = signature

	Categories:configure(arg_8_0)
end

function prewarmStore()
	if storePrewarmed or not g_game.isOnline() or StoreWindow:isVisible() then
		return
	end

	storePrewarmed = true
	storePrewarming = true

	g_game.openStore()

	-- rede de seguranca: se a resposta nao vier, nao deixar a loja "muda" para
	-- a proxima abertura de verdade
	scheduleEvent(function()
		storePrewarming = false
	end, 15000)
end

function onGameStart()
	storePrewarmed = false
	storePrewarming = false
	lastCategoriesSignature = nil
	lastHomeSignature = nil

	scheduleEvent(prewarmStore, 6000)
end

function onCoinBalance(arg_9_0, arg_9_1, arg_9_2)
	-- SEM guarda de visibilidade (o codigo deles so' aplicava com a loja ou a
	-- janela de sucesso na tela): o pacote de saldo chega logo DEPOIS do pacote
	-- de compra, e nesse instante nenhuma das duas esta' visivel -- o dialogo de
	-- confirmacao escondeu o StoreWindow (buyStoreOffer -> StoreWindow:hide()) e
	-- a janela de sucesso so' aparece 650 ms depois. O saldo novo era jogado
	-- fora e a loja so' se acertava quando o jogador FECHAVA E REABRIA (e' o
	-- openStore que reenvia o saldo). Escrever nos widgets escondidos e' inocuo.
	if StoreWindow then
		-- O painel mostra o que da' para GASTAR: o 1o campo do 0xDF, que ja' e' o
		-- TOTAL (normal + transferivel) -- ver Store.canPayOffer. O codigo deles
		-- exibia o 2o campo (so' o transferivel), entao quem tem coin so' na
		-- carteira normal via 0 de saldo com a loja cheia de ofertas. O detalhe
		-- de quanto e' transferivel fica no tooltip.
		StoreWindow.coinsPanel.coinPanel.tibiacointransferable:setText(formatMoney(arg_9_0 or 0, ","))

		Store.coins = arg_9_0
		Store.transferableCoins = arg_9_1

		local var_9_0 = GameInfo.CoinName or "Elysera Coins"

		StoreWindow.coinsPanel.coinPanel:setTooltip(string.format("%s: %s (%s transferable)", var_9_0, formatMoney(arg_9_0 or 0, ","), formatMoney(arg_9_1 or 0, ",")))
		StoreWindow.coinsPanel.streamerPanel:setVisible(Store.isStreamer)
		StoreWindow.coinsPanel.coinPanel:setMarginLeft(Store.isStreamer and 5 or 0)

		if Store.isStreamer then
			Store.coins = arg_9_0 or 0

			StoreWindow.coinsPanel.streamerPanel.streamerCoin:setText(formatMoney(arg_9_0 or 0, ","))
			StoreWindow.coinsPanel.streamerPanel:setTooltip("Streamer Coins")
		end

		bazaarWindow.contentPanel.rulesPanel:recursiveGetChildById("coin"):setText(formatMoney(arg_9_1, ","))
		bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("coin"):setText(formatMoney(arg_9_1, ","))
		Offers:refreshOffers(Offers.displayOffer, Offers.redirect, Offers.filter)
	end
end

function onCoinBalanceUpdate(arg_10_0)
	if arg_10_0 then
		return
	end

	if StoreWindow:isVisible() then
		StoreWindow.coinsPanel.coinPanel.tibiacointransferable:setText("Updating...")
	end

	if bazaarWindow:isVisible() then
		bazaarWindow.contentPanel.rulesPanel:recursiveGetChildById("coin"):setText("Updating...")
		bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("coin"):setText("Updating...")
	end
end

function onStoreHomeOffers(arg_11_0, arg_11_1, arg_11_2, arg_11_3, arg_11_4, arg_11_5, arg_11_6)
	local signature = packetSignature({ arg_11_0, arg_11_1, arg_11_2, arg_11_3, arg_11_4, arg_11_5, arg_11_6 })
	local wasPrewarming = storePrewarming

	storePrewarming = false

	-- mesmo pacote e o painel da Home ainda montado (o jogador fechou a loja na
	-- Home): nada a refazer
	if signature == lastHomeSignature and Offers.displayPanel and not Offers.displayPanel:isDestroyed()
		and Offers.displayPanel:getId() == arg_11_1 then
		if not wasPrewarming then
			Offers.displayPanel:show()
		end

		return
	end

	lastHomeSignature = signature

	HomeOffer:configure(arg_11_0, arg_11_1, arg_11_2, arg_11_3, arg_11_4, arg_11_5, arg_11_6)
end

function onStoreOffers(arg_12_0, arg_12_1, arg_12_2, arg_12_3, arg_12_4, arg_12_5, arg_12_6)
	Offers:configure(arg_12_0, arg_12_1, arg_12_2, arg_12_3, arg_12_4, arg_12_5, arg_12_6)
end

function onSelectionOffer(arg_13_0, arg_13_1)
	Offers:onSelectionOffer(arg_13_0, arg_13_1)
end

function onStoreDescription(arg_14_0, arg_14_1)
	Offers:configureDescription(arg_14_0, arg_14_1)
end

function showError(arg_15_0, arg_15_1)
	if transferError then
		return
	end

	local function var_15_0()
		transferError:destroy()

		transferError = nil

		g_client.setInputLockWidget(StoreWindow)
		showStoreWindow()
	end

	transferError = displayGeneralBox(tr(arg_15_0), tr(arg_15_1), {
		{
			text = tr("Ok"),
			callback = var_15_0
		},
		anchor = AnchorHorizontalCenter
	}, var_15_0)

	return true
end

function onStoreError(arg_17_0, arg_17_1)
	StoreWindow:hide()
	g_client.setInputLockWidget(nil)
	showError("Purchase Error", arg_17_1)
end

function onGiftWindow()
	if g_game.getTransferableTibiaCoins() < Store.coinsPacketSize then
		return showError("Gifting not possible", "You don't have enough coins to gift.")
	end

	GiftCoins:onGiftWindow()
end

function requestHistory()
	Store.historySearch = ""

	StoreWindow.clearHistorySearch:setVisible(false)
	g_game.openTransactionHistory(Store.requestPerPage)
end

function onStoreTransactionHistory(arg_20_0, arg_20_1, arg_20_2)
	if Offers.displayPanel then
		Offers.displayPanel:destroy()
	end

	Offers:stopAllEvents()

	Offers.displayPanel = g_ui.createWidget("HistoryPanel", StoreWindow.contentPanel)

	Offers.displayPanel:setId("history")
	Offers.displayPanel.pageState:setText(string.format("Page %d/%d", arg_20_0 + 1, math.max(1, arg_20_1)))

	local var_20_0 = arg_20_1 - 1

	if arg_20_0 > 0 then
		function Offers.displayPanel.previousButton.onClick()
			g_game.requestTransactionHistory(arg_20_0 - 1, Store.requestPerPage, Store.historySearch)
		end
	end

	if arg_20_0 <= var_20_0 - 1 then
		function Offers.displayPanel.nextButton.onClick()
			g_game.requestTransactionHistory(arg_20_0 + 1, Store.requestPerPage, Store.historySearch)
		end
	end

	if Store.historySearch ~= "" then
		Offers.displayPanel.searchText:setText(Store.historySearch)
		Offers.displayPanel.searchText.searchIcon:setEnabled(true)
		StoreWindow.clearHistorySearch:setVisible(true)
	end

	for iter_20_0, iter_20_1 in pairs(Offers.displayPanel.historyListPanel:getChildren()) do
		iter_20_1:destroy()

		iter_20_1 = nil
	end

	local var_20_1 = 0

	for iter_20_2, iter_20_3 in pairs(arg_20_2) do
		local var_20_2 = g_ui.createWidget("HistoryLabel", Offers.displayPanel.historyListPanel)
		local var_20_3 = var_20_1 % 2 == 0 and "#484848" or "#414141"

		var_20_2:setBackgroundColor(var_20_3)

		if var_20_1 == 0 then
			var_20_2:setMarginTop(16)
		end

		var_20_1 = var_20_1 + 1

		var_20_2.date:setText(short_text(iter_20_3.description, 23))
		var_20_2.date.desc:setTooltip(iter_20_3.description)

		if iter_20_3.price < 0 then
			var_20_2.balance:setText(iter_20_3.price)
			var_20_2.balance:setColor("$var-text-cip-store-red")
		else
			var_20_2.balance:setText("+" .. iter_20_3.price)
			var_20_2.balance:setColor("$var-text-cip-color-green")
		end

		local var_20_4 = 41

		var_20_2.description:setText(short_text(iter_20_3.name, var_20_4))

		if var_20_4 < #iter_20_3.name then
			var_20_2.description:setTooltip(iter_20_3.name)
		end
	end
end

function onRequestPurchaseData(arg_23_0, arg_23_1)
	OFFERID = nil
	OFFERTYPE = nil

	if arg_23_1 == OFFER_BUY_TYPE_NAMECHANGE then
		nameChangePanel:show()
		closeStore()

		OFFERID = arg_23_0
		OFFERTYPE = arg_23_1
	elseif arg_23_1 == OFFER_BUY_TYPE_HIRELING then
		hirelingWindow:show()
		hirelingWindow.nameText:setText("")
		closeStore()

		OFFERID = arg_23_0
		OFFERTYPE = arg_23_1
	elseif arg_23_1 == OFFER_BUY_TYPE_TRANSFER then
		closeStore()

		OFFERID = arg_23_0
		OFFERTYPE = arg_23_1

		modules.game_transfer.show()
	end
end

function onRequestWorldTransferData(arg_24_0, arg_24_1, arg_24_2, arg_24_3, arg_24_4, arg_24_5, arg_24_6, arg_24_7)
	if arg_24_1 == OFFER_BUY_TYPE_TRANSFER then
		closeStore()

		OFFERID = arg_24_0
		OFFERTYPE = arg_24_1

		modules.game_transfer.configure(arg_24_0, arg_24_1, arg_24_2, arg_24_3, arg_24_4, arg_24_5, arg_24_6, arg_24_7)
	end
end

function onNameTextChange(arg_25_0)
	if not nameChangePanel:isVisible() then
		return
	end

	if #arg_25_0:getText() < 2 then
		nameChangePanel.okNameChangeButton:setEnabled(false)
	else
		nameChangePanel.okNameChangeButton:setEnabled(true)
	end
end

function onNameHirelingTextChange(arg_26_0)
	if not hirelingWindow then
		return
	end

	if #arg_26_0:getText() < 3 then
		hirelingWindow.okHirelingButton:setEnabled(false)
	else
		hirelingWindow.okHirelingButton:setEnabled(true)
	end
end

function onClickNameChange(arg_27_0)
	if arg_27_0:getId() == "cancelButton" then
		if nameChangePanel:isVisible() then
			nameChangePanel:hide()
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()
		end
	elseif arg_27_0:getId() == "cancelHirelingButton" then
		if hirelingWindow then
			hirelingWindow:hide()
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()
		end
	elseif arg_27_0:getId() == "okHirelingButton" then
		g_game.buyStoreOffer(OFFERID, OFFER_BUY_TYPE_HIRELING, hirelingWindow.nameText:getText(), hirelingWindow.sexOptions.currentIndex == 1 and 1 or 0)

		if hirelingWindow then
			hirelingWindow:hide()
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()
		end
	elseif arg_27_0:getId() == "okNameChangeButton" then
		g_game.buyStoreOffer(OFFERID, OFFER_BUY_TYPE_NAMECHANGE, nameChangePanel.nameText:getText())

		if nameChangePanel then
			nameChangePanel:hide()
		end

		if not StoreWindow:isVisible() then
			showStoreWindow()
		end
	end

	if not StoreWindow:isVisible() then
		showStoreWindow()
	end

	OFFERID = nil
	OFFERTYPE = nil
end

function onSearchEdit(arg_28_0)
	if arg_28_0:getText():len() < 3 then
		StoreWindow.searchText.searchIcon:setEnabled(false)

		return
	end

	StoreWindow.searchText.searchIcon:setEnabled(true)
end

function onEnterSearch()
	if Offers.displayPanel and Offers.displayPanel:getId() == "history" then
		onHistoryEnterSearch(Offers.displayPanel.searchText)

		return
	end

	local var_29_0 = StoreWindow.searchText:getText()

	if var_29_0:len() < 3 then
		return
	end

	g_game.requestStoreOffers(OPEN_SEARCH, var_29_0, 0)
	StoreWindow.searchText:setText("")
end

function onHistorySearchEdit(arg_30_0)
	local var_30_0 = arg_30_0:getText()

	arg_30_0.searchIcon:setEnabled(var_30_0:len() >= 3)
	StoreWindow.clearHistorySearch:setVisible(var_30_0:len() > 0)
end

function onHistoryEnterSearch(arg_31_0)
	local var_31_0 = arg_31_0:getText()

	if var_31_0:len() < 3 then
		return
	end

	Store.historySearch = var_31_0

	g_game.requestTransactionHistory(0, Store.requestPerPage, var_31_0)
end

function clearHistorySearch()
	Store.historySearch = ""

	if Offers.displayPanel then
		Offers.displayPanel.searchText:setText("")
		Offers.displayPanel.searchText.searchIcon:setEnabled(false)
	end

	StoreWindow.clearHistorySearch:setVisible(false)
	requestHistory()
end

function onStoreSearchOffers(arg_33_0, arg_33_1, arg_33_2, arg_33_3)
	Categories:setupSearch(false)
	Offers:configure(arg_33_0, arg_33_1, 0, 0, {}, "", arg_33_3)
end

function openBaazarWindow()
	closeStore()
	g_client.setInputLockWidget(bazaarWindow)
	bazaarWindow:show(true)
	g_game.requestCharacterRequeriments()
end

function onHirelingNameChange(arg_35_0, arg_35_1)
	g_ui.setInputLockWidget(hirelingNameWindow)
	hirelingNameWindow:show()
	hirelingNameWindow:focus()

	hirelingNameWindow.cache = {
		hirelingId = arg_35_0,
		creatureId = arg_35_1
	}
end

function onNameChangeText(arg_36_0)
	if not hirelingNameWindow then
		return
	end

	if #arg_36_0:getText() < 3 then
		hirelingNameWindow.contentPanel.ok:setEnabled(false)
	else
		hirelingNameWindow.contentPanel.ok:setEnabled(true)
	end
end

function onCloseHirelingNameWindow(arg_37_0)
	local var_37_0 = hirelingNameWindow:recursiveGetChildById("hirelingName")

	if not var_37_0 then
		return true
	end

	if arg_37_0 then
		g_game.sendHirelingNameChange(var_37_0:getText(), hirelingNameWindow.cache.creatureId, hirelingNameWindow.cache.hirelingId)
	end

	var_37_0:clearText()
	g_ui.setInputLockWidget(nil)

	hirelingNameWindow.cache = {}

	hirelingNameWindow:hide()
end

function pixPlataform()
	transferError:destroy()

	transferError = nil

	g_client.setInputLockWidget(nil)
	g_game.requestPixPrice()
end

function choseBuyCoins()
	if transferError then
		return
	end

	local function var_39_0()
		transferError:destroy()

		transferError = nil

		showStoreWindow()
	end

	local function var_39_1()
		var_39_0()

		local var_41_0 = Services.Coins
		local var_41_1 = G.server and modules.client_login.getServerInfoByName(G.server)

		if var_41_1 and var_41_1.googleLogin then
			var_41_0 = var_41_1.googleLogin .. "/shop"
		end

		g_platform.openUrl(var_41_0)
	end

	transferError = displayGeneralBox(tr("Info"), "Select a payment method below.", {
		{
			text = tr("Pix"),
			callback = pixPlataform
		},
		{
			text = tr("Website"),
			callback = var_39_1
		},
		{
			text = tr("Cancel"),
			callback = var_39_0
		}
	}, var_39_1, var_39_0)

	StoreWindow:hide()
end

function createDonateRules()
	local var_42_0 = pixWindow:recursiveGetChildById("rules")

	if var_42_0 then
		var_42_0:destroyChildren()

		local var_42_1 = "Extended Terms of Conditions for Paid Services\n\n" .. "These Terms of Service establish the conditions under which D FATO GAMES LTDA provides 'VIP Time,' 'Elysera Coins,' and 'Additional Services' (referred to as 'Paid Services') for the online RPG game 'Elysera.' This document complements the 'Elysera Service Agreement,' which all users must accept when creating an account.\n\n" .. "1 - Object of the Term\n\n" .. "1.1. 'VIP Time' grants temporary exclusive abilities and benefits to the account holder ('VIP Account') that are not available to free accounts. D FATO GAMES LTDA reserves the right to add, modify, or remove such abilities and benefits at any time, respecting the principles of good faith and social function in accordance with the Brazilian Civil Code. The VIP Account is for personal and non-transferable use.\n\n" .. "1.2. 'Elysera Coins' are virtual currency used to purchase exclusive products and benefits in the games store. D FATO GAMES LTDA reserves the right to add, alter, or remove products at any time. Elysera Coins may be transferred between accounts depending on conditions and the payment method, always in compliance with security standards.\n\n" .. "1.3. 'Additional Services' are special functionalities that assist in managing Elysera accounts and are non-transferable between accounts.\n\n" .. "2 - Payment of Fees\n\n" .. "2.1. Fees for Paid Services must be paid in advance, with acquisition considered full acceptance of the terms herein. Prices are listed on the Elysera website and may be changed by D FATO GAMES LTDA, with new prices applicable to future purchases only.\n\n" .. "2.2. Fees are non-refundable, except as provided by law, such as cases of proven technical failure or cancellation within the legal withdrawal period (7 days under Brazilian Consumer Protection Code).\n\n" .. "3 - Termination and Limitations\n\n" .. "3.1. Accounts inactive for two years will have unused Paid Services canceled without refund. D FATO GAMES LTDA reserves the right to deactivate such accounts, upholding transparency and good faith.\n\n" .. "3.2. Upon VIP Time expiration, the account reverts to free status, and VIP benefits end. Users are notified in advance of expiration.\n\n" .. "4 - Right to Cancellation\n\n" .. "4.1. Users may cancel within 7 days of acceptance if the service has not been used, per article 49 of the Brazilian Consumer Protection Code. The cancellation request must be sent via email to pagamentos@elysera.online.\n\n" .. "4.2. Refunds for cancellations will be processed within 7 calendar days, using the original payment method.\n\n" .. "5 - User Responsibilities\n\n" .. "5.1. Users are fully responsible for protecting their login credentials and for activities under their ownership. Secure passwords and regular changes are recommended.\n\n" .. "5.2. Sharing or transferring access information to third parties is prohibited. Suspected compromise must be reported immediately.\n\n" .. "5.3. D FATO GAMES LTDA is not liable for damages from compromised accounts due to user negligence.\n\n" .. "6 - Game Access Suspension\n\n" .. "6.1. Users must comply with Elysera rules, available on the official website. Violation may result in account suspension without a refund.\n\n" .. "6.2. D FATO GAMES LTDA may modify Elysera Rules at any time, with 30 days notice for significant changes.\n\n" .. "6.3. Elysera holds the right to ban accounts for bot usage, following a chance for the user to explain.\n\n" .. "7 - Limitation of Warranties\n\n" .. "7.1. D FATO GAMES LTDA will make reasonable efforts to maintain game operation but does not guarantee uninterrupted or error-free service.\n\n" .. "7.2. The company is not responsible for internet or equipment failures beyond its control.\n\n" .. "8 - Limitation of Liability\n\n" .. "8.1. D FATO GAMES LTDA is not responsible for financial, moral, material, or consequential damages from game usage or data loss.\n\n" .. "8.2. The company disclaims responsibility for indirect damages from software failures or gameplay adjustments.\n\n" .. "9 - Forum and Jurisdiction\n\n" .. "9.1. These Terms are governed by Brazilian law, with disputes resolved in S?o Paulo/SP.\n\n" .. "10 - Final Provisions\n\n" .. "10.1. D FATO GAMES LTDA may amend these Terms in whole or in part, with changes communicated at least 30 days in advance on the Elysera website.\n\n" .. "10.2. Invalid provisions will be replaced, while remaining provisions continue in force.\n\n" .. "10.3. By using D FATO GAMES LTDAs services, users accept these Terms, understanding their rights, obligations, and responsibilities.\n\n" .. "10.4. By electronically accepting these Terms, users confirm their commitment to all clauses."
		local var_42_2 = g_ui.createWidget("UILabel", var_42_0)

		var_42_2:setText(var_42_1)
		var_42_2:setColor("$var-text-cip-color")
		var_42_2:setFont("$var-cip-font")
		var_42_2:setTextWrap(true)
		var_42_2:setTextAutoResize(true)
		var_42_2:setMarginRight(15)
		var_42_2:setBackgroundColor("#414141")

		local var_42_3 = pixWindow:recursiveGetChildById("rulesScrollBar")

		if var_42_3 then
			var_42_0:setVerticalScrollBar(var_42_3)
		end
	end
end

function onCpfChange(arg_43_0, arg_43_1)
	local var_43_0 = pixWindow:recursiveGetChildById("donaterInfo")
	local var_43_1 = string.gsub(arg_43_1, "%D", "")

	var_43_0:getChildById("next"):setEnabled(var_43_1:len() == 11)
	arg_43_0:setText(format_cpf(arg_43_1), false)
end

function onRecvPixData(arg_44_0)
	if not pixWindow:isVisible() then
		pixWindow:show()
	end

	local var_44_0 = pixWindow:recursiveGetChildById("donateRules")
	local var_44_1 = pixWindow:recursiveGetChildById("donaterInfo")

	g_client.setInputLockWidget(pixWindow)
	pixWindow:recursiveGetChildById("donateRules"):setVisible(true)
	pixWindow:recursiveGetChildById("donaterInfo"):setVisible(false)
	pixWindow:recursiveGetChildById("qrCode"):setVisible(false)
	pixWindow:recursiveGetChildById("success"):setVisible(false)

	if var_44_0:isVisible() then
		pixWindow:setHeight(520)
		pixWindow:setWidth(520)
		var_44_0:getChildById("next"):setEnabled(false)
		var_44_0:getChildById("termCondition"):setChecked(false)
		createDonateRules()
	end

	var_44_0:getChildById("next").onClick = function()
		pixWindow:recursiveGetChildById("donateRules"):setVisible(false)
		pixWindow:recursiveGetChildById("donaterInfo"):setVisible(true)
		pixWindow:setHeight(220)
		pixWindow:setWidth(250)
	end

	local var_44_2 = var_44_1:recursiveGetChildById("donaterCpf")
	local var_44_3 = var_44_1:recursiveGetChildById("coinsValue")

	var_44_3:clear()

	local var_44_4 = {}

	for iter_44_0, iter_44_1 in pairs(arg_44_0) do
		table.insert(var_44_4, {
			coin = iter_44_0,
			value = iter_44_1
		})
	end

	table.sort(var_44_4, function(arg_46_0, arg_46_1)
		return arg_46_0.value < arg_46_1.value
	end)

	for iter_44_2, iter_44_3 in ipairs(var_44_4) do
		var_44_3:addOption(string.format("%s Coins (R$ %.2f)", iter_44_3.coin, iter_44_3.value / 100), {
			coin = iter_44_3.coin,
			value = iter_44_3.value
		})
	end

	var_44_1:getChildById("next").onClick = function()
		pixWindow:setHeight(250)

		local var_47_0 = var_44_3:getCurrentOption().data

		if var_47_0 and var_47_0.coin then
			local var_47_1 = string.gsub(var_44_2:getText(), "%D", "")

			g_game.requestPixURL(var_47_0.coin, var_47_1)
			closePix()
		end
	end
end

function closePix()
	pixWindow:hide()
	g_client.setInputLockWidget(nil)
end

function onTermConditionChange(arg_49_0, arg_49_1)
	pixWindow:recursiveGetChildById("donateRules"):getChildById("next"):setEnabled(arg_49_1)
end

function onRecvPixURL(arg_50_0, arg_50_1)
	if not pixWindow:isVisible() then
		pixWindow:show()
	end

	pixWindow:recursiveGetChildById("donateRules"):setVisible(false)
	pixWindow:recursiveGetChildById("donaterInfo"):setVisible(false)
	pixWindow:recursiveGetChildById("qrCode"):setVisible(true)
	pixWindow:recursiveGetChildById("success"):setVisible(false)

	local var_50_0 = pixWindow:recursiveGetChildById("qrCode")

	var_50_0:recursiveGetChildById("qrCodePanel").code:setImageSource("/images/store/store-flag-expires", false)
	HTTP.downloadImage(arg_50_0, function(arg_51_0, arg_51_1)
		if arg_51_1 then
			if DEVELOPERMODE then
				g_logger.warning("HTTP error: " .. arg_51_1 .. " - " .. arg_50_0)
			end

			return
		end

		local var_51_0 = var_50_0:recursiveGetChildById("qrCodePanel").code

		if var_51_0 then
			var_51_0:setImageSource(arg_51_0, false)
		end
	end)
	var_50_0:recursiveGetChildById("pixKey"):setText(arg_50_1)
end

function copyCode()
	local var_52_0 = pixWindow:recursiveGetChildById("qrCode"):recursiveGetChildById("pixKey"):getText()

	g_window.setClipboardText(var_52_0)
end

function onCharacterBazarCheckInformations(arg_53_0)
	Bazaar.initialFee = arg_53_0
end

function chooseTextMode(arg_54_0, arg_54_1)
	local var_54_0 = pixWindow:recursiveGetChildById(arg_54_1)
	local var_54_1 = pixWindow:recursiveGetChildById(arg_54_0)

	isButtonPressed = not isButtonPressed

	if isButtonPressed then
		var_54_0:setOn(true)
		var_54_1:setTextHidden(true)
	else
		var_54_0:setOn(false)
		var_54_1:setTextHidden(false)
	end
end

function setRedirectWidget(arg_55_0)
	onCloseRedirectWidget = arg_55_0
end

function onCallRedirectWidget()
	if onCloseRedirectWidget then
		if onCloseRedirectWidget:getId() == "battlePassWindow" then
			openBattlePass()

			onCloseRedirectWidget = nil

			return
		end

		onCloseRedirectWidget:show()
		g_client.setInputLockWidget(onCloseRedirectWidget)

		onCloseRedirectWidget = nil
	end
end

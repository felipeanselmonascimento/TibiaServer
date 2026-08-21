if not Store then
	Store = {}
	Store.__index = Store
end

Store.url = ""
Store.coinsPacketSize = 25
Store.coins = 0
Store.transferableCoins = 0
Store.tournamentCoins = 0
Store.streamerCoins = 0
Store.isStreamer = false
Store.displayDescription = 100
Store.requestPerPage = 33
Store.historySearch = ""
Store.imageRequests = {}
Store.currentRequest = 0
OPEN_HOME = 0
OPEN_REDIRECT = 1
OPEN_CATEGORY = 2
OPEN_USEFUL_THINGS = 3
OPEN_OFFER = 4
OPEN_SEARCH = 5
OFFER_BUY_TYPE_OTHERS = 0
OFFER_BUY_TYPE_NAMECHANGE = 1
OFFER_BUY_TYPE_TRANSFER = 2
OFFER_BUY_TYPE_HIRELING = 3
SERVICE_HOME = 0
SERVICE_CATEGORY_TYPE = 1
SERVICE_CATEGORY_NAME = 2
SERVICE_OFFER_TYPE = 3
SERVICE_OFFER_ID = 4
SERVICE_OFFER_NAME = 5
CATEGORY_NONE = 0
CATEGORY_MOUNT = 1
CATEGORY_OUTFIT = 2
CATEGORY_ITEM = 3
CATEGORY_HIRELING = 4
CATEGORY_HIRELING_OUTFIT = 6
OFFER_STATE_NONE = 0
OFFER_STATE_NEW = 1
OFFER_STATE_SALE = 2
OFFER_STATE_TIMED = 3
COIN_TYPE_DEFAULT = 0
COIN_TYPE_TRANSFERABLE = 1
COIN_TYPE_TOURNAMENT = 2
COIN_TYPE_RESERVED = 3

-- ===== quem paga a oferta =====
--
-- ATENCAO ao significado dos dois numeros do pacote 0xDF: o PRIMEIRO campo
-- (Store.coins) ja' e' o TOTAL gastavel na loja -- o sender do Canary manda
-- `regularCoins + transferableCoins` ali (gamestore/senders.lua,
-- sendUpdatedStoreBalances, que fecha o openStore e roda de novo a cada
-- compra). O segundo campo (Store.transferableCoins) e' o SUBCONJUNTO
-- transferivel. Somar os dois conta a parte transferivel duas vezes.
--
-- Oferta transferable (coinType 1, o default do Canary quando o catalogo nao
-- diz nada) e' paga com as duas carteiras somadas no servidor
-- (gamestore/player.lua, canPayForOffer) -- ou seja, contra o TOTAL. O codigo
-- deles comparava so' os transferable: quem tivesse coin so' na carteira
-- normal via a loja INTEIRA cinza com "You don't have money" e o servidor
-- teria aceitado a compra.
function Store.canPayOffer(coinType, price)
	price = price or 0

	if coinType == COIN_TYPE_TOURNAMENT then
		return (Store.tournamentCoins or 0) >= price
	end

	if coinType == COIN_TYPE_TRANSFERABLE then
		return (Store.coins or 0) >= price
	end

	-- oferta de coin normal: o servidor cobra so' da carteira normal
	-- (canRemoveCoins), que aqui e' total - transferivel
	return math.max(0, (Store.coins or 0) - (Store.transferableCoins or 0)) >= price
end

function Store.downloadImage(arg_1_0, arg_1_1, arg_1_2, arg_1_3)
	HTTP.downloadImage(Store.url .. arg_1_2, function(arg_2_0, arg_2_1)
		if arg_2_1 then
			if DEVELOPERMODE then
				g_logger.warning("HTTP error: " .. arg_2_1 .. " - " .. Store.url .. arg_1_2)
			end

			return
		end

		local var_2_0 = Store.imageRequests[arg_1_1]

		if var_2_0 then
			var_2_0:setImageSource(arg_2_0, false)

			var_2_0.imagePath = arg_2_0

			if arg_1_3 then
				var_2_0.disabled:setVisible(true)
			end
		end
	end)
end

function Store.openHome(arg_3_0)
	scheduleEvent(function()
		g_game.doThing(false)
		g_game.requestStoreOffers(OPEN_HOME, "", 0)
		g_game.doThing(true)
	end, 100)
end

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

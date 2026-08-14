-- Average Market Price: recebe do server a media das vendas concluidas do market
-- (server/data/scripts/creaturescripts/others/market_avg_prices.lua, extended
-- opcode 112, chunks no modelo do huntfinder) e preenche a tabela global
-- ElyseraMarketAvgPrices, que o rubinot_compat le em Item:getAverageMarketValue
-- e g_things.getItemsPrice.

MarketAvg = MarketAvg or {
	OPCODE = 112,
	parts = {},
	received = 0,
	total = 0
}

local function apply(payload)
	-- a tabela e criada pelo rubinot_compat; daqui so se muta o conteudo
	-- (atribuicao global de modulo sandboxed nao enxergaria o _G)
	local prices = ElyseraMarketAvgPrices

	if not prices then
		return
	end

	for id in pairs(prices) do
		prices[id] = nil
	end

	for entry in payload:gmatch("[^;]+") do
		local itemId, avg = entry:match("^(%d+):(%d+)$")

		if itemId then
			prices[tonumber(itemId)] = tonumber(avg)
		end
	end

	-- a cyclopedia semeia a tabela de precos do jogador (analysers) no proprio
	-- onGameStart, antes destes dados chegarem; re-rodar o loadJson re-semeia
	-- com as medias ja na mao
	local cyclopedia = modules.game_cyclopedia

	if cyclopedia and cyclopedia.CyclopediaItems and cyclopedia.CyclopediaItems.loadJson then
		pcall(cyclopedia.CyclopediaItems.loadJson)
	end
end

function MarketAvg.onOpcode(protocol, opcode, buffer)
	local index, total, payload = buffer:match("^(%d+)/(%d+)|(.*)$")

	if not index then
		return
	end

	index = tonumber(index)
	total = tonumber(total)

	local r = MarketAvg

	if r.total ~= total then
		r.parts = {}
		r.received = 0
		r.total = total
	end

	if not r.parts[index] then
		r.parts[index] = payload
		r.received = r.received + 1
	end

	if r.received == r.total then
		local joined = table.concat(r.parts, ";")

		r.parts = {}
		r.received = 0
		r.total = 0

		apply(joined)
	end
end

-- pedido explicito no onGameStart (modelo pull: push no login se perde no
-- takeover de sessao fantasma, e pedindo aqui o dado chega quando o client
-- esta pronto)
function MarketAvg.request()
	local protocol = g_game.getProtocolGame()

	if protocol then
		protocol:sendExtendedOpcode(MarketAvg.OPCODE, "get")
	end
end

function MarketAvg.init()
	ProtocolGame.registerExtendedOpcode(MarketAvg.OPCODE, MarketAvg.onOpcode)
	connect(g_game, {
		onGameStart = MarketAvg.request
	})

	if g_game.isOnline() then
		MarketAvg.request()
	end
end

function MarketAvg.terminate()
	ProtocolGame.unregisterExtendedOpcode(MarketAvg.OPCODE)
	disconnect(g_game, {
		onGameStart = MarketAvg.request
	})
end

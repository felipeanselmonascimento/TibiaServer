-- Average Market Price da cyclopedia: media ponderada das vendas CONCLUIDAS do
-- market, por item. Modelo identico ao huntfinder_monster_info: o client pede
-- (extended opcode 112 no onGameStart) e o server responde "itemId:media" em
-- chunks; o receptor (client mods/game_marketavg) preenche a tabela que o
-- Item:getAverageMarketValue do compat le.
--
-- A media sai do market_history com state = 3 (OFFERSTATE_ACCEPTED, a linha do
-- dono da oferta; a 255 e o espelho do outro participante do mesmo negocio --
-- entraria em dobro), ponderada pela quantidade. Cache de 5 minutos: um preco
-- de mercado nao precisa de mais frescor e isso tira o banco do caminho do login.
--
-- Nao usa Player.sendExtendedOpcode: o helper recusa quando o client se apresenta
-- com OS de cliente oficial (isUsingOtClient), e o nosso launcher faz exatamente isso.

local OPCODE = 112
local CHUNK_MAX = 7500
local CACHE_SECONDS = 300

local cachedChunks = nil
local cachedAt = 0

local function buildChunks()
	local entries = {}
	local resultId = db.storeQuery([[
		SELECT `itemtype`, SUM(`amount` * `price`) AS `total`, SUM(`amount`) AS `pieces`
		FROM `market_history`
		WHERE `state` = 3
		GROUP BY `itemtype`
	]])

	if resultId then
		repeat
			local itemType = Result.getNumber(resultId, "itemtype")
			local total = Result.getNumber(resultId, "total")
			local pieces = Result.getNumber(resultId, "pieces")

			if itemType > 0 and pieces > 0 then
				entries[#entries + 1] = string.format("%d:%d", itemType, math.floor(total / pieces))
			end
		until not Result.next(resultId)

		Result.free(resultId)
	end

	-- corta em chunks por entrada inteira (o client junta com ";")
	local chunks = {}
	local current = {}
	local currentLen = 0

	for _, entry in ipairs(entries) do
		if currentLen > 0 and currentLen + #entry + 1 > CHUNK_MAX then
			chunks[#chunks + 1] = table.concat(current, ";")
			current = {}
			currentLen = 0
		end

		current[#current + 1] = entry
		currentLen = currentLen + #entry + 1
	end

	if #current > 0 then
		chunks[#chunks + 1] = table.concat(current, ";")
	end

	-- sem venda nenhuma ainda: responder "1/1|" vazio mesmo assim, senao o
	-- client fica sem saber que a resposta veio
	if #chunks == 0 then
		chunks[1] = ""
	end

	return chunks
end

local function sendChunks(player)
	if not cachedChunks or os.time() - cachedAt > CACHE_SECONDS then
		cachedChunks = buildChunks()
		cachedAt = os.time()
	end

	for i, chunk in ipairs(cachedChunks) do
		local msg = NetworkMessage()
		msg:addByte(0x32) -- GameServerExtendedOpcode
		msg:addByte(OPCODE)
		msg:addString(string.format("%d/%d|%s", i, #cachedChunks, chunk), "marketAvgPrices - chunk")
		msg:sendToPlayer(player)
		msg:delete()
	end
end

local marketAvgPrices = CreatureEvent("MarketAvgPrices")

function marketAvgPrices.onExtendedOpcode(player, opcode, buffer)
	if opcode == OPCODE then
		sendChunks(player)
	end

	return true
end

marketAvgPrices:register()

-- o registro fica no objeto Player, entao sobrevive a reconexao/takeover
local marketAvgPricesLogin = CreatureEvent("MarketAvgPricesLogin")

function marketAvgPricesLogin.onLogin(player)
	player:registerEvent("MarketAvgPrices")
	return true
end

marketAvgPricesLogin:register()

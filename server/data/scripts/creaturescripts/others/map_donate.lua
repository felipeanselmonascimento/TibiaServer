-- Doacao de mapa / Improved Respawn Rate (aba Map da cyclopedia).
--
-- Espelho do huntfinder_monster_info / market_avg_prices: extended opcode em string,
-- NetworkMessage cru no server->client (o helper sendExtendedOpcode recusa porque o
-- nosso client se apresenta com OS de cliente oficial). Opcode 113 (110 huntfinder,
-- 111 !target, 112 market avg).
--
-- O jogador doa gold (banco + inventario) para uma subarea; quando o total acumulado
-- da area cruza MAP_BOOST_PRICE, a area ganha "Improved Respawn Rate" por
-- BOOST_DURATION e o total sobra o excedente (re-armavel). Estado persistido em
-- `map_area_donations`. O efeito real no respawn e' C++ (Game:setAreaRespawnBoost,
-- pendente pro live) -- aqui, se o bind existir, ele e' acionado; senao so' o estado
-- e a UI funcionam.
--
-- Protocolo:
--   client -> server: "get"                       (snapshot)
--                      "donate|<areaId>|<amount>"
--   server -> client: "snapshot|<price>|<areaId>:<total>:<until>,..."

local OPCODE = 113

-- Tunaveis. Preco = quanto o mundo inteiro precisa doar por area para ativar o boost.
local MAP_BOOST_PRICE = 100000000          -- 100kk gold
local BOOST_DURATION = 7 * 24 * 60 * 60    -- 7 dias, em segundos
local BOOST_RATE = 0.5                      -- respawn a metade do tempo enquanto ativo

-- Estado em memoria: areaId -> { total = <gold acumulado>, until = <os.time expira> }
local state = {}
local loaded = false

local function ensureTable()
	db.query([[
		CREATE TABLE IF NOT EXISTS `map_area_donations` (
			`area_id` INT UNSIGNED NOT NULL,
			`total_gold` BIGINT UNSIGNED NOT NULL DEFAULT 0,
			`boosted_until` BIGINT UNSIGNED NOT NULL DEFAULT 0,
			PRIMARY KEY (`area_id`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8;
	]])
end

-- Aciona o efeito real no respawn (C++). Ausente ate o rebuild da imagem: entao
-- so' o estado/UI valem. Guardado para nao estourar antes do M4 entrar.
local function applyBoost(areaId, boostedUntil)
	if not Game.setAreaRespawnBoost then
		return
	end

	local rect = MapAreaRegions[areaId]

	if not rect then
		return
	end

	Game.setAreaRespawnBoost(
		Position(rect.fromx, rect.fromy, rect.fromz),
		Position(rect.tox, rect.toy, rect.toz),
		boostedUntil,
		BOOST_RATE
	)
end

local function loadState()
	if loaded then
		return
	end

	ensureTable()

	local resultId = db.storeQuery("SELECT `area_id`, `total_gold`, `boosted_until` FROM `map_area_donations`")

	if resultId then
		repeat
			local areaId = Result.getNumber(resultId, "area_id")

			state[areaId] = {
				total = Result.getNumber(resultId, "total_gold"),
				until_ = Result.getNumber(resultId, "boosted_until"),
			}
		until not Result.next(resultId)

		Result.free(resultId)
	end

	loaded = true

	-- re-aplica boosts que ainda estao valendo (ex.: depois de um restart)
	local now = os.time()

	for areaId, s in pairs(state) do
		if s.until_ and s.until_ > now then
			applyBoost(areaId, s.until_)
		end
	end
end

local function persist(areaId)
	local s = state[areaId]

	db.query(string.format(
		"INSERT INTO `map_area_donations` (`area_id`, `total_gold`, `boosted_until`) VALUES (%d, %d, %d) " ..
		"ON DUPLICATE KEY UPDATE `total_gold` = %d, `boosted_until` = %d",
		areaId, s.total, s.until_ or 0, s.total, s.until_ or 0))
end

local function buildSnapshot()
	local now = os.time()
	local parts = {}

	for areaId, s in pairs(state) do
		local boostedUntil = (s.until_ and s.until_ > now) and s.until_ or 0

		-- so' manda area com total > 0 ou boost ativo (mantem a string curta)
		if (s.total and s.total > 0) or boostedUntil > 0 then
			parts[#parts + 1] = string.format("%d:%d:%d", areaId, s.total or 0, boostedUntil)
		end
	end

	return string.format("snapshot|%d|%s", MAP_BOOST_PRICE, table.concat(parts, ","))
end

local function sendSnapshot(player)
	local msg = NetworkMessage()
	msg:addByte(0x32) -- GameServerExtendedOpcode
	msg:addByte(OPCODE)
	msg:addString(buildSnapshot(), "mapDonate - snapshot")
	msg:sendToPlayer(player)
	msg:delete()
end

local function doDonate(player, areaId, amount)
	if not MapAreaRegions[areaId] then
		player:sendTextMessage(MESSAGE_FAILURE, "This area cannot receive donations.")
		return
	end

	if amount <= 0 then
		return
	end

	if not player:removeMoneyBank(amount) then
		player:sendTextMessage(MESSAGE_FAILURE, "You do not have enough gold to donate that amount.")
		return
	end

	local s = state[areaId] or { total = 0, until_ = 0 }
	s.total = (s.total or 0) + amount

	local now = os.time()
	local activated = false

	-- cruzou o preco: ativa (ou estende) o boost e sobra o excedente
	while s.total >= MAP_BOOST_PRICE do
		s.total = s.total - MAP_BOOST_PRICE
		s.until_ = math.max(s.until_ or 0, now) + BOOST_DURATION
		activated = true
	end

	state[areaId] = s
	persist(areaId)

	if activated then
		applyBoost(areaId, s.until_)

		local name = MapAreaRegions[areaId].name or ("area " .. areaId)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
			string.format("The Improved Respawn Rate is now active for %s!", name))
		Game.broadcastMessage(
			string.format("%s has been granted an Improved Respawn Rate thanks to donations!", name),
			MESSAGE_STATUS_WARNING)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
			string.format("You donated %d gold for the improved respawn rate.", amount))
	end

	sendSnapshot(player)
end

local mapDonate = CreatureEvent("MapDonate")

function mapDonate.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return true
	end

	loadState()

	if buffer == "get" then
		sendSnapshot(player)
		return true
	end

	local areaId, amount = buffer:match("^donate|(%d+)|(%d+)$")

	if areaId then
		doDonate(player, tonumber(areaId), tonumber(amount))
	end

	return true
end

mapDonate:register()

-- registro no objeto Player, sobrevive a reconexao/takeover (igual huntfinder)
local mapDonateLogin = CreatureEvent("MapDonateLogin")

function mapDonateLogin.onLogin(player)
	player:registerEvent("MapDonate")
	return true
end

mapDonateLogin:register()

-- No boot: carrega os totais do banco e re-aplica os boosts ainda validos, sem
-- esperar um jogador abrir a cyclopedia (senao o Improved Respawn Rate ficaria off
-- ate' o primeiro opcode depois de cada restart).
local mapDonateStartup = GlobalEvent("MapDonateStartup")

function mapDonateStartup.onStartup()
	loadState()
	return true
end

mapDonateStartup:register()

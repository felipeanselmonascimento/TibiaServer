-- A Long Lost Treasure: cavar o X do tesouro (31948,31924,7) com a pa abre o
-- buraco para a caverna do bau (z8). No mapa (cache do RubinOT) o X e o ground
-- 53631. O buraco fecha sozinho em 30s.
--
-- O estado aberto era 53633 por um chute de "id vizinho": 53632 nao existe no
-- appearances, entao supos-se que o par seria 53633. Nao e - 53633 e a "beaver
-- of wisdom", um boneco, e cavar plantava o boneco no lugar do X. O 53631 nem
-- tem par aberto: e um ground de areia de pattern 4x4 (16 sprites), nao um par
-- fechado/aberto. O aberto agora e o 607, o "hole" oficial com borda de AREIA
-- (o 594 e o de grama), que ja vem com floorchange = down.
--
-- NAO registra Action na pa: a stock ja tem (shovel.lua) e duplicar o id gera
-- warning e conflito. Em vez disso, EMBRULHA a global onUseShovel do
-- register_actions.lua — mesmo padrao dos ganchos de quest que ja moram nela.
local X_POS = Position(31948, 31924, 7)
local CAVERNA = Position(31948, 31924, 8)
local GROUND_FECHADO = 53631
local GROUND_ABERTO = 607 -- "hole" de areia, floorchange down

local function fechar()
	local tile = Tile(X_POS)
	local ground = tile and tile:getGround()
	if ground and ground:getId() == GROUND_ABERTO then
		ground:transform(GROUND_FECHADO)
	end
end

local baseOnUseShovel = onUseShovel

function onUseShovel(player, item, fromPosition, target, toPosition, isHotkey)
	if toPosition.x == X_POS.x and toPosition.y == X_POS.y and toPosition.z == X_POS.z then
		local tile = Tile(X_POS)
		local ground = tile and tile:getGround()
		if ground and ground:getId() == GROUND_FECHADO then
			ground:transform(GROUND_ABERTO)
			X_POS:sendMagicEffect(CONST_ME_POFF)
			addEvent(fechar, 30 * 1000)
			-- quem cavou DE CIMA do X cai junto: o floorchange do engine so
			-- redireciona quem ENTRA no tile (Tile::queryDestination), e o
			-- stepin abaixo tambem nao dispara para quem ja esta parado ali.
			if player:getPosition() == X_POS then
				player:teleportTo(CAVERNA)
			end
			return true
		elseif ground and ground:getId() == GROUND_ABERTO then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The hole is already open. Hurry down!")
			return true
		end
	end
	return baseOnUseShovel(player, item, fromPosition, target, toPosition, isHotkey)
end

local descer = MoveEvent()

function descer.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	local tile = Tile(X_POS)
	local ground = tile and tile:getGround()
	if ground and ground:getId() == GROUND_ABERTO then
		player:teleportTo(CAVERNA)
	end
	return true
end

descer:type("stepin")
descer:position(X_POS)
descer:register()

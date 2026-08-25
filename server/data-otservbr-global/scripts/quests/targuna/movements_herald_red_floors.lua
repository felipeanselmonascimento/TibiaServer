-- Burning Heat: as tres placas da sala do Herald of Fire. Pisar nas tres
-- limpa a sala (fire fields + summons), sobrando so o Herald; depois resetam.
-- Portado do crystalserver e ADAPTADO ao nosso mapa (cache do RubinOT): as
-- placas la sao GROUND 53095 com decoracao 53006 em cima — em vez de
-- transformar itens 53096/53095 como o crystal, o estado fica em memoria e o
-- feedback e por efeito magico. Reset tambem quando o boss some (BossLever
-- derruba a sala) — o estado zera por tempo.
local PLATES = {
	Position(32496, 32649, 15),
	Position(32503, 32656, 15),
	Position(32496, 32663, 15),
}

local FIRE_FIELD_IDS = { 2118, 2119, 2120 }

-- limites da arena (mesmo specPos da alavanca)
local AREA_FROM = Position(32487, 32649, 15)
local AREA_TO = Position(32504, 32664, 15)
local HERALD_CENTER = Position(32496, 32656, 15)
local HERALD_NAME = "herald of fire"
local RESET_S = 60 -- placas pisadas expiram sozinhas

local pisada = {} -- [indice da placa] = os.time() do passo

local function chave(position)
	for i, pos in ipairs(PLATES) do
		if position.x == pos.x and position.y == pos.y and position.z == pos.z then
			return i
		end
	end
	return nil
end

local function todasPisadas(agora)
	for i = 1, #PLATES do
		if not pisada[i] or agora - pisada[i] > RESET_S then
			return false
		end
	end
	return true
end

local function clearRoom()
	for x = AREA_FROM.x, AREA_TO.x do
		for y = AREA_FROM.y, AREA_TO.y do
			local tile = Tile(Position(x, y, AREA_FROM.z))
			if tile then
				for _, id in ipairs(FIRE_FIELD_IDS) do
					local field = tile:getItemById(id)
					if field then
						field:remove()
					end
				end
			end
		end
	end

	for _, creature in ipairs(Game.getSpectators(HERALD_CENTER, false, false, 12, 12, 12, 12)) do
		if creature:isMonster() and creature:getName():lower() ~= HERALD_NAME then
			creature:remove()
		end
	end
end

local redFloor = MoveEvent()

function redFloor.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local i = chave(position)
	if not i then
		return true
	end

	local agora = os.time()
	if pisada[i] and agora - pisada[i] <= RESET_S then
		return true -- ja pisada nesta rodada
	end

	pisada[i] = agora
	position:sendMagicEffect(CONST_ME_MAGIC_RED)
	player:say("Click!", TALKTYPE_MONSTER_SAY, false, nil, position)

	if todasPisadas(agora) then
		pisada = {}
		clearRoom()
		HERALD_CENTER:sendMagicEffect(CONST_ME_FIREAREA)
	end
	return true
end

redFloor:type("stepin")
for _, pos in ipairs(PLATES) do
	redFloor:position(pos)
end
redFloor:register()

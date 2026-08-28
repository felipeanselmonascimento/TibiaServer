-- Burning Heat: as quatro pressure plates (chao 53096) espalhadas pelo andar 14
-- do Crimson Court. Pisar numa delas apaga o piso de fogo (53556) do trecho a
-- frente por 30s; depois o fogo volta sozinho.
--
-- A arte das placas ja vinha no mapa (veio do cache do RubinOT junto com a area),
-- mas nenhum script as usava: o unico mecanismo de placa portado do crystalserver
-- foi o das TRES da arena do Herald (movements_herald_red_floors.lua, chao 53095).
-- Sem isto pisar nelas nao fazia nada.
--
-- O pareamento placa -> bloco saiu de BFS pela planta do andar (distancia andando,
-- 8 direcoes): cada placa ficou com o(s) bloco(s) de que ela e a mais proxima. Se
-- algum trecho parecer o errado ao caminhar, e so remapear em PLATES.blocks.
--
-- O andar 13 tambem tem fogo (76 tiles) e NAO tem placa: la queima sempre, de proposito.
local FIRE_ID = 53556
local DURATION = 30 -- segundos apagado

-- os seis blocos de fogo do andar 14, na ordem oeste->leste (gerados do .otbm)
local BLOCKS = {
	-- bloco 1: 18 tiles, 32413-32415 x 32636-32641
	{
		Position(32413, 32636, 14), Position(32413, 32637, 14), Position(32413, 32638, 14),
		Position(32413, 32639, 14), Position(32413, 32640, 14), Position(32413, 32641, 14),
		Position(32414, 32636, 14), Position(32414, 32637, 14), Position(32414, 32638, 14),
		Position(32414, 32639, 14), Position(32414, 32640, 14), Position(32414, 32641, 14),
		Position(32415, 32636, 14), Position(32415, 32637, 14), Position(32415, 32638, 14),
		Position(32415, 32639, 14), Position(32415, 32640, 14), Position(32415, 32641, 14),
	},
	-- bloco 2: 18 tiles, 32424-32427 x 32666-32671
	{
		Position(32424, 32671, 14), Position(32425, 32666, 14), Position(32425, 32667, 14),
		Position(32425, 32668, 14), Position(32425, 32669, 14), Position(32425, 32670, 14),
		Position(32425, 32671, 14), Position(32426, 32666, 14), Position(32426, 32667, 14),
		Position(32426, 32668, 14), Position(32426, 32669, 14), Position(32426, 32670, 14),
		Position(32426, 32671, 14), Position(32427, 32666, 14), Position(32427, 32667, 14),
		Position(32427, 32668, 14), Position(32427, 32669, 14), Position(32427, 32670, 14),
	},
	-- bloco 3: 9 tiles, 32426-32428 x 32651-32653
	{
		Position(32426, 32651, 14), Position(32426, 32652, 14), Position(32426, 32653, 14),
		Position(32427, 32651, 14), Position(32427, 32652, 14), Position(32427, 32653, 14),
		Position(32428, 32651, 14), Position(32428, 32652, 14), Position(32428, 32653, 14),
	},
	-- bloco 4: 9 tiles, 32430-32432 x 32640-32642
	{
		Position(32430, 32640, 14), Position(32430, 32641, 14), Position(32430, 32642, 14),
		Position(32431, 32640, 14), Position(32431, 32641, 14), Position(32431, 32642, 14),
		Position(32432, 32640, 14), Position(32432, 32641, 14), Position(32432, 32642, 14),
	},
	-- bloco 5: 11 tiles, 32437-32439 x 32642-32645
	{
		Position(32437, 32642, 14), Position(32437, 32643, 14), Position(32437, 32644, 14),
		Position(32437, 32645, 14), Position(32438, 32642, 14), Position(32438, 32643, 14),
		Position(32438, 32644, 14), Position(32439, 32642, 14), Position(32439, 32643, 14),
		Position(32439, 32644, 14), Position(32439, 32645, 14),
	},
	-- bloco 6: 12 tiles, 32439-32441 x 32653-32656
	{
		Position(32439, 32653, 14), Position(32439, 32654, 14), Position(32439, 32655, 14),
		Position(32439, 32656, 14), Position(32440, 32653, 14), Position(32440, 32654, 14),
		Position(32440, 32655, 14), Position(32440, 32656, 14), Position(32441, 32653, 14),
		Position(32441, 32654, 14), Position(32441, 32655, 14), Position(32441, 32656, 14),
	},
}

local PLATES = {
	{ pos = Position(32412, 32619, 14), blocks = { 1 } },
	{ pos = Position(32437, 32627, 14), blocks = { 4, 5 } },
	{ pos = Position(32399, 32658, 14), blocks = { 2 } },
	{ pos = Position(32446, 32664, 14), blocks = { 3, 6 } },
}

local state = {} -- [bloco] = { gen = n }; gen invalida o addEvent antigo
for i = 1, #BLOCKS do
	state[i] = { gen = 0 }
end

local function relight(index, generation)
	local st = state[index]
	if not st or st.gen ~= generation then
		return -- alguem pisou de novo no meio do caminho; aquele evento manda
	end
	for _, pos in ipairs(BLOCKS[index]) do
		local tile = Tile(pos)
		if tile and not tile:getItemById(FIRE_ID) then
			Game.createItem(FIRE_ID, 1, pos)
			pos:sendMagicEffect(CONST_ME_FIREAREA)
		end
	end
end

local function douse(index)
	local st = state[index]
	st.gen = st.gen + 1
	for _, pos in ipairs(BLOCKS[index]) do
		local tile = Tile(pos)
		local fire = tile and tile:getItemById(FIRE_ID)
		if fire then
			fire:remove()
			pos:sendMagicEffect(CONST_ME_POFF)
		end
	end
	addEvent(relight, DURATION * 1000, index, st.gen)
end

local function plateAt(position)
	for _, plate in ipairs(PLATES) do
		if position.x == plate.pos.x and position.y == plate.pos.y and position.z == plate.pos.z then
			return plate
		end
	end
	return nil
end

local plate = MoveEvent()

function plate.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local entry = plateAt(position)
	if not entry then
		return true
	end

	for _, index in ipairs(entry.blocks) do
		douse(index)
	end

	position:sendMagicEffect(CONST_ME_MAGIC_RED)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You hear a hiss as the flames ahead die down.")
	return true
end

plate:type("stepin")
for _, entry in ipairs(PLATES) do
	plate:position(entry.pos)
end
plate:register()

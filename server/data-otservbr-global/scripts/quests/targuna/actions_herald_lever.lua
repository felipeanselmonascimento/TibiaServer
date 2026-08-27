-- Burning Heat: alavanca do Herald of Fire (Crimson Court, z15).
-- Portado do crystalserver, mas a SALA DA ALAVANCA do nosso mapa (pintada do
-- cache do RubinOT) esta 1 tile a OESTE da oficial: a alavanca (2342+8911) mora
-- em 32434,32653 e a faixa de piso vai de 32654 a 32658 no mesmo x. Com o x=32435
-- do crystal a Action nao casava com item nenhum e puxar a alavanca nao fazia nada.
-- A sala do BOSS nao esta deslocada; so o ultimo slot de teleporte saiu da borda
-- de lava (32493,32663 e rocha) e desceu para a faixa 32657..32661.
local HERALD_SPAWN = Position(32496, 32656, 15)

local config = {
	boss = {
		name = "Herald of Fire",
		createFunction = function()
			return Game.createMonster("Herald of Fire", HERALD_SPAWN, true, true)
		end,
	},
	requiredLevel = 12,
	-- tiles dos jogadores (sala da alavanca) -> sala do boss
	playerPositions = {
		{ pos = Position(32434, 32654, 15), teleport = Position(32493, 32657, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32434, 32655, 15), teleport = Position(32493, 32658, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32434, 32656, 15), teleport = Position(32493, 32659, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32434, 32657, 15), teleport = Position(32493, 32660, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32434, 32658, 15), teleport = Position(32493, 32661, 15), effect = CONST_ME_TELEPORT },
	},
	specPos = {
		from = Position(32487, 32649, 15),
		to = Position(32504, 32664, 15),
	},
	exit = Position(32418, 32686, 13),
}

local lever = BossLever(config)
lever:position(Position(32434, 32653, 15))
lever:register()

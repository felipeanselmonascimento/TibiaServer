-- Burning Heat: alavanca do Herald of Fire (Crimson Court, z15).
-- Portado do crystalserver — coordenadas oficiais, sem mudanca.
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
		{ pos = Position(32435, 32654, 15), teleport = Position(32493, 32659, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32435, 32655, 15), teleport = Position(32493, 32660, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32435, 32656, 15), teleport = Position(32493, 32661, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32435, 32657, 15), teleport = Position(32493, 32662, 15), effect = CONST_ME_TELEPORT },
		{ pos = Position(32435, 32658, 15), teleport = Position(32493, 32663, 15), effect = CONST_ME_TELEPORT },
	},
	specPos = {
		from = Position(32487, 32649, 15),
		to = Position(32504, 32664, 15),
	},
	exit = Position(32418, 32686, 13),
}

local lever = BossLever(config)
lever:position(Position(32435, 32653, 15))
lever:register()

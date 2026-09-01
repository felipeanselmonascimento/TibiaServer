local mType = Game.createMonsterType("Crusader Guardian")
local monster = {}

monster.description = "a crusader guardian"
monster.experience = 0
monster.outfit = {
	lookType = 1847,
	lookHead = 58,
	lookBody = 58,
	lookLegs = 58,
	lookFeet = 58,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 3400
monster.maxHealth = 3400
monster.race = "ink"
monster.corpse = 28601
monster.speed = 120
monster.manaCost = 0

monster.voices = {
	interval = 5000,
	chance = 10,
}

monster.loot = {
	-- sem loot no oficial (TibiaWiki: nenhum item)
}

monster.defenses = {
	defense = 65,
	armor = 52,
	mitigation = 0.99,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -10 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -10 },
	{ type = COMBAT_EARTHDAMAGE, percent = 5 },
	{ type = COMBAT_FIREDAMAGE, percent = -5 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 10 },
	{ type = COMBAT_HOLYDAMAGE, percent = -10 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

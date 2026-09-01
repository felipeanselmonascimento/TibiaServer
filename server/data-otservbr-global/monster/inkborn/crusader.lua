local mType = Game.createMonsterType("Crusader")
local monster = {}

monster.description = "a crusader"
monster.experience = 3300
monster.outfit = {
	lookType = 1847,
	lookHead = 95,
	lookBody = 0,
	lookLegs = 43,
	lookFeet = 78,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2677
monster.Bestiary = {
	class = "Inkborn",
	race = BESTY_RACE_INKBORN,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Book World.",
}

monster.health = 3400
monster.maxHealth = 3400
monster.race = "ink"
monster.corpse = 51497
monster.speed = 120
monster.manaCost = 0

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Surrender or die!", yell = false },
	{ text = "You will bleach out!", yell = false },
	{ text = "The pen is *not* mightier than the sword!", yell = false },
}

monster.loot = {
	{ name = "gold coin", chance = 84545, minCount = 1, maxCount = 100 },
	{ name = "platinum coin", chance = 62820, minCount = 1, maxCount = 12 },
	{ name = "torn page", chance = 7548 },
	{ name = "small topaz", chance = 6483, minCount = 1, maxCount = 3 },
	{ name = "strong health potion", chance = 5165 },
	{ id = 281, chance = 3450 }, -- giant shimmering pearl
	{ name = "knight axe", chance = 3295 },
	{ id = 51424, chance = 3033 }, -- cookbook
	{ name = "ancient shield", chance = 1405 },
	{ name = "warrior helmet", chance = 320 },
	{ name = "onyx chip", chance = 10 },
}

monster.attacks = {
	-- Physical: Melee (100-330)
	{ name = "melee", interval = 2000, chance = 100, minDamage = -100, maxDamage = -330 },
	-- Physical: Exori Hur (0-250)
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = 0, maxDamage = -250, radius = 3, effect = CONST_ME_EXPLOSIONAREA, target = false },
	-- Death: Death Strike (180-220)
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_DEATHDAMAGE, minDamage = -180, maxDamage = -220, range = 7, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA, target = true },
	-- Death: Death Ball (200-230)
	{ name = "combat", interval = 2000, chance = 18, type = COMBAT_DEATHDAMAGE, minDamage = -200, maxDamage = -230, range = 7, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_SMALLCLOUDS, target = true },
}

monster.defenses = {
	defense = 65,
	armor = 52,
	mitigation = 0.99,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 10 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 10 },
	{ type = COMBAT_EARTHDAMAGE, percent = -5 },
	{ type = COMBAT_FIREDAMAGE, percent = 5 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 10 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

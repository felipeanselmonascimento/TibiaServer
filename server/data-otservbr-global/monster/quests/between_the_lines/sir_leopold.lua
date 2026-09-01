local mType = Game.createMonsterType("Sir Leopold")
local monster = {}

monster.description = "sir leopold"
monster.experience = 26000
monster.outfit = {
	lookType = 1847,
	lookHead = 78,
	lookBody = 19,
	lookLegs = 94,
	lookFeet = 95,
	lookAddons = 3,
	lookMount = 0,
}

monster.bosstiary = {
	bossRaceId = 2694,
	bossRace = RARITY_NEMESIS,
}

monster.health = 81000
monster.maxHealth = 81000
monster.race = "undead"
monster.corpse = 28601
monster.speed = 85
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
}

monster.strategiesTarget = {
	nearest = 70,
	health = 10,
	damage = 10,
	random = 10,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = false,
	rewardBoss = false,
	illusionable = false,
	canPushItems = true,
	canPushCreatures = true,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 2,
	color = 132,
}

monster.voices = {
	interval = 5000,
	chance = 10,
}

monster.loot = {
	{ name = "blank imbuement scroll", chance = 100000 },
	{ name = "etcher", chance = 100000 },
	{ name = "platinum coin", chance = 100000, minCount = 20, maxCount = 69 },
	{ name = "proficiency catalyst", chance = 100000 },
	{ name = "blue gem", chance = 72727, minCount = 1, maxCount = 2 },
	{ name = "colourful quill", chance = 36364 },
	{ name = "white gem", chance = 36364, minCount = 1, maxCount = 2 },
	{ name = "protection amulet", chance = 29545 },
	{ name = "silver amulet", chance = 27273 },
	{ name = "bronze amulet", chance = 20455 },
	{ name = "knight axe", chance = 11364 },
	{ name = "knight legs", chance = 11364 },
	{ id = 3053, chance = 9091 }, -- time ring
	{ id = 6299, chance = 6818 }, -- death ring
	{ id = 3092, chance = 4545 }, -- axe ring
	{ name = "warrior helmet", chance = 4545 },
	{ name = "ancient shield", chance = 2273 },
	{ name = "stone skin amulet", chance = 2273 },
	{ name = "knight armor", chance = 3800 },
}

-- missing spells
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -50, maxDamage = -250 },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_ICEDAMAGE, minDamage = -100, maxDamage = -350, range = 5, radius = 2, shootEffect = CONST_ANI_ICE, effect = CONST_ME_ICETORNADO, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_HOLYDAMAGE, minDamage = -100, maxDamage = -250, range = 7, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA, target = true },
}

monster.defenses = {
	defense = 25,
	armor = 15,
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_HEALING, minDamage = 40, maxDamage = 80, effect = CONST_ME_MAGIC_BLUE, target = false },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

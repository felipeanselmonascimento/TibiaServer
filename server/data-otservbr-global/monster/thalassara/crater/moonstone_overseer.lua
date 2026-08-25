local mType = Game.createMonsterType("Moonstone Overseer")
local monster = {}

monster.description = "a moonstone overseer"
monster.experience = 4920
monster.outfit = {
	lookType = 1956,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2858 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Human",
	race = BESTY_RACE_HUMAN,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Moonstone Crater",
}

monster.health = 5450
monster.maxHealth = 5450
monster.race = "blood"
monster.corpse = 61377 -- dead moonstone overseer (oficial 15.30, casado por arte)
monster.speed = 125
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
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "The holy mission will not be delayed!", yell = false },
	{ text = "The moonsilver must flow!", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 431 kills)
monster.loot = {
	{ name = "platinum coin", chance = 61949, maxCount = 10 },
	{ id = 3039, chance = 4640 }, -- red gem
	{ name = "green gem", chance = 4176 },
	{ name = "blue gem", chance = 3480 },
	{ name = "yellow gem", chance = 3480 },
	{ name = "crystal sword", chance = 2784 },
	{ name = "iron ore", chance = 928 },
	{ name = "plate armor", chance = 928 },
	{ name = "diamond", chance = 696 },
	{ name = "moonstone", chance = 464 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -109 },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_PHYSICALDAMAGE, minDamage = -59, maxDamage = -103, radius = 2, effect = CONST_ME_GROUNDSHAKER, target = false },
}

monster.defenses = {
	defense = 22,
	armor = 45,
	mitigation = 2.44,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -10 },
	{ type = COMBAT_EARTHDAMAGE, percent = 30 },
	{ type = COMBAT_FIREDAMAGE, percent = -10 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 5 },
	{ type = COMBAT_HOLYDAMAGE, percent = 15 },
	{ type = COMBAT_DEATHDAMAGE, percent = 25 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

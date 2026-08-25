local mType = Game.createMonsterType("Jaracal")
local monster = {}

monster.description = "a jaracal"
monster.experience = 2460
monster.outfit = {
	lookType = 1961,
	lookHead = 82,
	lookBody = 97,
	lookLegs = 76,
	lookFeet = 76,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2856 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Mammal",
	race = BESTY_RACE_MAMMAL,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Emerald Gardens",
}

monster.health = 3200
monster.maxHealth = 3200
monster.race = "blood"
monster.corpse = 61381 -- dead jaracal (oficial 15.30, casado por arte)
monster.speed = 180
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
	{ text = "Grrrrr.", yell = false },
	{ text = "Roarrr!", yell = false },
	{ text = "Rawww!", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 1062 kills)
monster.loot = {
	{ name = "platinum coin", chance = 89925, maxCount = 16 },
	{ name = "strong health potion", chance = 13653 },
	{ name = "furry club", chance = 4143 },
	{ name = "beastslayer axe", chance = 3107 },
	{ name = "ham", chance = 2260 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -54, condition = { type = CONDITION_BLEEDING, totalDamage = 120, interval = 4000 } },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_PHYSICALDAMAGE, minDamage = -29, maxDamage = -51, range = 1, effect = CONST_ME_DRAWBLOOD, target = true },
}

monster.defenses = {
	defense = 32,
	armor = 65,
	mitigation = 3.08,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -5 },
	{ type = COMBAT_EARTHDAMAGE, percent = -5 },
	{ type = COMBAT_FIREDAMAGE, percent = 15 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 10 },
	{ type = COMBAT_DEATHDAMAGE, percent = 10 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

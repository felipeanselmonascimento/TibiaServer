local mType = Game.createMonsterType("Silverfrost Sentinel")
local monster = {}

monster.description = "a silverfrost sentinel"
monster.experience = 7700
monster.outfit = {
	lookType = 1951,
	lookHead = 81,
	lookBody = 113,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2804 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Construct",
	race = BESTY_RACE_CONSTRUCT,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Asura Citadel",
}

monster.health = 9500
monster.maxHealth = 9500
monster.race = "blood"
monster.corpse = 61369 -- dead silverfrost sentinel (oficial 15.30, casado por arte)
monster.speed = 140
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
	{ text = "Chrrrk ...", yell = false },
	{ text = "Krrrshhh!", yell = false },
	{ text = "*crack*", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 766 kills)
monster.loot = {
	{ name = "platinum coin", chance = 87859, maxCount = 20 },
	{ name = "small sapphire", chance = 20888, maxCount = 3 },
	{ name = "crystal coin", chance = 8616 },
	{ name = "ice shard", chance = 3916, maxCount = 9 },
	{ name = "diamond sceptre", chance = 3525 },
	{ name = "ice rapier", chance = 2742 },
	{ name = "blue gem", chance = 2219 },
	{ name = "glacier mask", chance = 1044 },
	{ id = 3007, chance = 914 }, -- crystal ring
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -171 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_ICEDAMAGE, minDamage = -94, maxDamage = -162, radius = 3, effect = CONST_ME_ICEATTACK, target = false },
	{ name = "speed", interval = 2000, chance = 10, speedChange = -450, radius = 1, effect = CONST_ME_ICEATTACK, target = true, duration = 12000 },
}

monster.defenses = {
	defense = 55,
	armor = 110,
	mitigation = 2.99,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -10 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 10 },
	{ type = COMBAT_EARTHDAMAGE, percent = -10 },
	{ type = COMBAT_FIREDAMAGE, percent = -5 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 15 },
	{ type = COMBAT_HOLYDAMAGE, percent = 10 },
	{ type = COMBAT_DEATHDAMAGE, percent = -10 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

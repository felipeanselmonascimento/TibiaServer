local mType = Game.createMonsterType("Iceplume Strider")
local monster = {}

monster.description = "an iceplume strider"
monster.experience = 7500
monster.outfit = {
	lookType = 1950,
	lookHead = 0,
	lookBody = 51,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2803 -- oficial (staticdata.dat do client)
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

monster.health = 8500
monster.maxHealth = 8500
monster.race = "blood"
monster.corpse = 61365 -- dead iceplume strider (oficial 15.30, casado por arte)
monster.speed = 170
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
	{ text = "*clink*", yell = false },
	{ text = "*crack*", yell = false },
	{ text = "Krrrk ... krrk ...", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 817 kills)
monster.loot = {
	{ name = "platinum coin", chance = 89596, maxCount = 15 },
	{ name = "small sapphire", chance = 15177, maxCount = 3 },
	{ name = "crystal coin", chance = 6977 },
	{ name = "ice shard", chance = 4529, maxCount = 19 },
	{ name = "blue gem", chance = 2693 },
	{ name = "northwind rod", chance = 1958 },
	{ id = 3007, chance = 857 }, -- crystal ring
	{ name = "blue robe", chance = 734 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -166 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_ICEDAMAGE, minDamage = -91, maxDamage = -157, radius = 3, effect = CONST_ME_ICEATTACK, target = false },
	{ name = "speed", interval = 2000, chance = 10, speedChange = -450, radius = 1, effect = CONST_ME_ICEATTACK, target = true, duration = 12000 },
}

monster.defenses = {
	defense = 42,
	armor = 85,
	mitigation = 3.68,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 10 },
	{ type = COMBAT_EARTHDAMAGE, percent = -5 },
	{ type = COMBAT_FIREDAMAGE, percent = -5 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 10 },
	{ type = COMBAT_DEATHDAMAGE, percent = -5 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

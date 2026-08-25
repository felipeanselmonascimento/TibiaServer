local mType = Game.createMonsterType("Moonspawn Oozecrown")
local monster = {}

monster.description = "a moonspawn oozecrown"
monster.experience = 7320
monster.outfit = {
	lookType = 1971,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2852 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Plant",
	race = BESTY_RACE_PLANT,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Funghus Bog - Sapful Plains",
}

monster.health = 9200
monster.maxHealth = 9200
monster.race = "venom"
monster.corpse = 61413 -- dead moonspawn oozecrown (oficial 15.30, casado por arte)
monster.speed = 162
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
	{ text = "<Blrrrpp>", yell = false },
	{ text = "<Pffshhht>", yell = false },
	{ text = "<Shlooom>", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 270 kills)
monster.loot = {
	{ name = "platinum coin", chance = 80000, maxCount = 28 },
	{ name = "mushroom pie", chance = 10000 },
	{ name = "moonspawn tentacle", chance = 6296 },
	{ name = "dark mushroom", chance = 4074 },
	{ name = "yellow gem", chance = 2222 },
	{ name = "wand of decay", chance = 1852 },
	{ name = "lunar staff", chance = 741 },
	{ name = "magic sulphur", chance = 370 },
	{ name = "mushroom backpack", chance = 370 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -162 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_EARTHDAMAGE, minDamage = -89, maxDamage = -153, range = 7, radius = 2, shootEffect = CONST_ANI_POISON, effect = CONST_ME_GREEN_RINGS, target = true },
	{ name = "poisonfield", interval = 2000, chance = 10, range = 7, radius = 2, shootEffect = CONST_ANI_POISON, target = true },
}

monster.defenses = {
	defense = 37,
	armor = 75,
	mitigation = 3.45,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 18 },
	{ type = COMBAT_FIREDAMAGE, percent = -8 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -6 },
	{ type = COMBAT_HOLYDAMAGE, percent = -6 },
	{ type = COMBAT_DEATHDAMAGE, percent = 10 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

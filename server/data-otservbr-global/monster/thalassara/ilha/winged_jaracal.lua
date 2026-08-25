local mType = Game.createMonsterType("Winged Jaracal")
local monster = {}

monster.description = "a winged jaracal"
monster.experience = 7200
monster.outfit = {
	lookType = 1961,
	lookHead = 113,
	lookBody = 40,
	lookLegs = 95,
	lookFeet = 95,
	lookAddons = 1,
	lookMount = 0,
}

monster.raceId = 2802 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Mammal",
	race = BESTY_RACE_MAMMAL,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Asura Citadel",
}

monster.health = 8200
monster.maxHealth = 8200
monster.race = "blood"
monster.corpse = 61417 -- dead winged jaracal (oficial 15.30, casado por arte)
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
	{ text = "Rawww!", yell = false },
	{ text = "Roarrr!", yell = false },
	{ text = "Grrrr!", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 2426 kills)
monster.loot = {
	{ name = "platinum coin", chance = 90849, maxCount = 16 },
	{ name = "strong health potion", chance = 14509 },
	{ name = "crystal coin", chance = 5894 },
	{ name = "furry club", chance = 5317 },
	{ name = "beastslayer axe", chance = 2762 },
	{ name = "ham", chance = 2185 },
	{ id = 3049, chance = 1525 }, -- stealth ring
	{ name = "catnip", chance = 1278 },
	{ name = "dark shield", chance = 1195 },
	{ name = "fur armor", chance = 453 },
	{ name = "skullcracker armor", chance = 330 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -160, condition = { type = CONDITION_BLEEDING, totalDamage = 120, interval = 4000 } },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_PHYSICALDAMAGE, minDamage = -88, maxDamage = -152, range = 1, effect = CONST_ME_DRAWBLOOD, target = true },
}

monster.defenses = {
	defense = 37,
	armor = 75,
	mitigation = 3.92,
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

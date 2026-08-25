local mType = Game.createMonsterType("True Feverbloom Asura")
local monster = {}

monster.description = "a true feverbloom asura"
monster.experience = 7850
monster.outfit = {
	lookType = 1068,
	lookHead = 62,
	lookBody = 61,
	lookLegs = 114,
	lookFeet = 15,
	lookAddons = 1,
	lookMount = 0,
}

monster.raceId = 2805 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Demon",
	race = BESTY_RACE_DEMON,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Forbidden Gardens",
}

monster.health = 8600
monster.maxHealth = 8600
monster.race = "blood"
monster.corpse = 21987 -- placeholder de especie parecida (corpse 15.30 sem id mapeado)
monster.speed = 175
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
	{ text = "Pain and poison!", yell = false },
	{ text = "Our lips are venomous poison!", yell = false },
	{ text = "Bow before the beauty of thorns!", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 1041 kills)
monster.loot = {
	{ name = "platinum coin", chance = 87320, maxCount = 15 },
	{ name = "flask of demonic blood", chance = 20173 },
	{ name = "peacock feather fan", chance = 19789 },
	{ name = "golden lotus brooch", chance = 18444 },
	{ name = "demonic essence", chance = 13833 },
	{ name = "pyrophyte seed pod", chance = 9798 },
	{ name = "seeds", chance = 7781 },
	{ name = "wild flowers", chance = 6820 },
	{ name = "crystal coin", chance = 5764 },
	{ name = "muck rod", chance = 1249 },
	{ name = "oriental shoes", chance = 1249 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -174 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_FIREDAMAGE, minDamage = -95, maxDamage = -165, radius = 3, effect = CONST_ME_FIREAREA, target = false },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_DEATHDAMAGE, minDamage = -78, maxDamage = -147, range = 7, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MORTAREA, target = true },
}

monster.defenses = {
	defense = 45,
	armor = 90,
	mitigation = 3.45,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 15 },
	{ type = COMBAT_FIREDAMAGE, percent = 150 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = -5 },
	{ type = COMBAT_DEATHDAMAGE, percent = -10 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

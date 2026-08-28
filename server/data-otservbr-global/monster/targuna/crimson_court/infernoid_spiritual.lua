local mType = Game.createMonsterType("Infernoid Spiritual")
local monster = {}

monster.description = "an infernoid spiritual"
monster.experience = 120
monster.outfit = {
	lookType = 243,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2789
monster.Bestiary = {
	class = "Elemental",
	race = BESTY_RACE_ELEMENTAL,
	toKill = 500,
	FirstUnlock = 25,
	SecondUnlock = 250,
	CharmsPoints = 15,
	Stars = 2,
	Occurrence = 0,
	Locations = "Targuna (Crimson Court).",
}

monster.health = 102
monster.maxHealth = 102
monster.race = "fire"
monster.corpse = 53128 -- corpse Targuna (appearances.dat)
monster.speed = 92
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
}

monster.strategiesTarget = {
	nearest = 100,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = false,
	rewardBoss = false,
	illusionable = true,
	canPushItems = true,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 5,
	color = 199,
}

-- Loot Statistics do TibiaWiki (3866 kills), chances = times/kills
monster.loot = {
	{ name = "gold coin", chance = 75763, maxCount = 22 },
	{ id = 3449, chance = 31945, maxCount = 9 }, -- burst arrow
	{ name = "mana potion", chance = 26177 },
	{ name = "health potion", chance = 14899 },
	{ name = "infernoid ember", chance = 8148 },
	{ name = "fire mushroom", chance = 3078 },
	{ id = 12600, chance = 466 }, -- coal
	{ name = "might ring", chance = 78 },
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -25 },
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_FIREDAMAGE, minDamage = 0, maxDamage = -20, range = 1, effect = CONST_ME_HITBYFIRE, target = true },
}

monster.defenses = {
	defense = 15,
	armor = 3,
	mitigation = 0.2,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -10 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 100 }, -- infernoide anda no piso de fogo do Crimson Court
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)

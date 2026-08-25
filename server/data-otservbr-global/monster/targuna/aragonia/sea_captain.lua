local mType = Game.createMonsterType("Sea Captain")
local monster = {}

monster.description = "a sea captain"
monster.experience = 280
monster.outfit = {
	lookType = 98,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2780
monster.Bestiary = {
	class = "Human",
	race = BESTY_RACE_HUMAN,
	toKill = 1000,
	FirstUnlock = 50,
	SecondUnlock = 500,
	CharmsPoints = 15,
	Stars = 2,
	Occurrence = 0,
	Locations = "Targuna (Aragonia).",
}

monster.events = {
	"TargunaPirateDeath",
}

monster.health = 190
monster.maxHealth = 190
monster.race = "blood"
monster.corpse = 53119 -- corpse Targuna (appearances.dat)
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
	illusionable = false,
	canPushItems = true,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = false,
	canWalkOnPoison = false,
}

monster.light = {
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "I am the master of this ship!", yell = false },
}

-- Loot Statistics do TibiaWiki (916 kills), chances = times/kills
monster.loot = {
	{ name = "gold coin", chance = 100000, maxCount = 30 },
	{ name = "health potion", chance = 31114, maxCount = 4 },
	{ name = "mana potion", chance = 27293, maxCount = 3 },
	{ name = "gold tooth", chance = 20524 },
	{ name = "sabre", chance = 9279 },
	{ name = "gold coin", chance = 8734, maxCount = 30 },
	{ name = "sailor's burn cure", chance = 8734 },
	{ name = "sailor's burn cure", chance = 4476 },
	{ name = "mana potion", chance = 2729, maxCount = 3 },
	{ name = "health potion", chance = 2511, maxCount = 4 },
	{ name = "gold tooth", chance = 1638 },
	{ name = "pirate bag", chance = 1201 },
	{ name = "sabre", chance = 1092 },
	{ name = "pirate backpack", chance = 873 },
	{ name = "pirate hat", chance = 764 },
	{ name = "rum flask", chance = 764 },
	{ name = "pirate boots", chance = 437 },
	{ name = "rum flask", chance = 437 },
	{ name = "piggy bank", chance = 109 },
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -35 },
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_ICEDAMAGE, minDamage = 0, maxDamage = -25, range = 1, effect = CONST_ME_ICEATTACK, target = true },
}

monster.defenses = {
	defense = 24,
	armor = 4,
	mitigation = 0.24,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 5 },
	{ type = COMBAT_HOLYDAMAGE, percent = 5 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

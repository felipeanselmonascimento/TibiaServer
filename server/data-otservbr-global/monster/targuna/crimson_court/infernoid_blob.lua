local mType = Game.createMonsterType("Infernoid Blob")
local monster = {}

monster.description = "an infernoid blob"
monster.experience = 100
monster.outfit = {
	lookType = 49,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2786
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

monster.health = 85
monster.maxHealth = 85
monster.race = "fire"
monster.corpse = 53132 -- corpse Targuna (appearances.dat)
monster.speed = 85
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
	canWalkOnPoison = false,
}

monster.light = {
	level = 4,
	color = 199,
}

-- Loot Statistics do TibiaWiki (9834 kills), chances = times/kills
monster.loot = {
	{ name = "gold coin", chance = 59060, maxCount = 14 },
	{ name = "mana potion", chance = 24395 },
	{ name = "sail pass", chance = 9986 },
	{ name = "infernoid ember", chance = 5573 },
	{ name = "fire mushroom", chance = 2115 },
	{ id = 12600, chance = 407 }, -- coal
	{ name = "might ring", chance = 163 },
	{ name = "lesser spiritualist gem", chance = 10 },
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -25 },
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_FIREDAMAGE, minDamage = 0, maxDamage = -25, range = 1, effect = CONST_ME_HITBYFIRE, target = true },
}

monster.defenses = {
	defense = 12,
	armor = 2,
	mitigation = 0.12,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -10 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 100 }, -- infernoide anda no piso de fogo do Crimson Court
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -15 },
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

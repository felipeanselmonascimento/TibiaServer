-- The Lightbearer (evento de novembro, 8.54): criatura da bacia do Tarpit Tomb.
-- Ficha da TibiaWiki (125 hp / 100 xp, armor 9, mit 0.80/1.6=0.50). Looktype
-- aproximado: 194 (adepto do culto).
local mType = Game.createMonsterType("Doomsday Cultist")
local monster = {}

monster.description = "a doomsday cultist"
monster.experience = 100
monster.outfit = {
	lookType = 194,
	lookHead = 0,
	lookBody = 95,
	lookLegs = 95,
	lookFeet = 95,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 583
monster.Bestiary = {
	class = "Human",
	race = BESTY_RACE_HUMAN,
	toKill = 5,
	FirstUnlock = 1,
	SecondUnlock = 2,
	CharmsPoints = 50,
	Stars = 2,
	Occurrence = 3,
	Locations = "Tarpit Tomb, during the Lightbearer event.",
}

monster.health = 125
monster.maxHealth = 125
monster.race = "blood"
monster.corpse = 4256
monster.speed = 75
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
	canWalkOnPoison = true,
}

monster.light = {
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "The end is nigh!", yell = false },
	{ text = "Darkness will swallow us all!", yell = false },
}

monster.loot = {
	{ id = 9615, chance = 1000 }, -- midnight shard
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -50 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_LIFEDRAIN, minDamage = 0, maxDamage = -30, range = 3, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MAGIC_RED, target = true },
}

monster.defenses = {
	{ name = "combat", interval = 3000, chance = 15, type = COMBAT_HEALING, minDamage = 10, maxDamage = 20, effect = CONST_ME_MAGIC_BLUE, target = false },
	defense = 9,
	armor = 9,
	mitigation = 0.50,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 30 },
	{ type = COMBAT_EARTHDAMAGE, percent = 20 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = -25 },
	{ type = COMBAT_DEATHDAMAGE, percent = 100 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

-- The Lightbearer (evento de novembro, 8.54): criatura da bacia de Dwacatra.
-- Ficha da TibiaWiki (275 hp / 450 xp, armor 15, mit 1.01/1.6=0.63). Looktype
-- oficial nao esta em fonte nenhuma acessivel — 58 (priestess) e aproximacao
-- visual (mulher espectral de negro).
local mType = Game.createMonsterType("Bride of Night")
local monster = {}

monster.description = "a bride of night"
monster.experience = 450
monster.outfit = {
	lookType = 58,
	lookHead = 0,
	lookBody = 114,
	lookLegs = 114,
	lookFeet = 114,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 587
monster.Bestiary = {
	class = "Human",
	race = BESTY_RACE_HUMAN,
	toKill = 5,
	FirstUnlock = 1,
	SecondUnlock = 2,
	CharmsPoints = 50,
	Stars = 2,
	Occurrence = 3,
	Locations = "Dwacatra, during the Lightbearer event.",
}

monster.health = 275
monster.maxHealth = 275
monster.race = "blood"
monster.corpse = 4240
monster.speed = 125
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
	{ text = "The night is my veil...", yell = false },
	{ text = "Come closer, my love.", yell = false },
}

monster.loot = {
	{ id = 9615, chance = 3000 }, -- midnight shard
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -43, condition = { type = CONDITION_POISON, totalDamage = 5, interval = 4000 } },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_LIFEDRAIN, minDamage = -40, maxDamage = -60, range = 3, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MAGIC_RED, target = true },
}

monster.defenses = {
	defense = 15,
	armor = 15,
	mitigation = 0.63,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 15 },
	{ type = COMBAT_EARTHDAMAGE, percent = -10 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 10 },
	{ type = COMBAT_DEATHDAMAGE, percent = -10 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

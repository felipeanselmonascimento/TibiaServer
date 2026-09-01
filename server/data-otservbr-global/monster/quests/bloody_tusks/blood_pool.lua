-- Bloody Tusks (Summer Update 2025): as pocas de sangue da luta do Vladrukh.
-- Wiki: tres nascem logo no inicio, atacam SO com life drain (demon skeleton e imune) e
-- nao somem quando ele some. A wiki nao tem stats nem outfit: HP e o visual (lookTypeEx do
-- respingo 2697 que decora a arena) sao escolha nossa.
local mType = Game.createMonsterType("Blood Pool")
local monster = {}

monster.description = "a blood pool"
monster.experience = 0
monster.outfit = {
	lookTypeEx = 2697, -- respingo de sangue (o mesmo que decora o chao da arena)
}

monster.health = 15000
monster.maxHealth = 15000
monster.race = "blood"
monster.corpse = 0
monster.speed = 60
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 20,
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
	canPushItems = false,
	canPushCreatures = false,
	staticAttackChance = 95,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 2,
	color = 180,
}

monster.voices = {
	interval = 5000,
	chance = 5,
	{ text = "<gurgle>", yell = false },
}

-- monster.loot = {} -- sem loot: e parte da mecanica do boss

monster.attacks = {
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_LIFEDRAIN, minDamage = -350, maxDamage = -650, range = 1, effect = CONST_ME_DRAWBLOOD, target = true },
	{ name = "combat", interval = 3000, chance = 30, type = COMBAT_LIFEDRAIN, minDamage = -300, maxDamage = -500, radius = 3, effect = CONST_ME_SMALLCLOUDS, target = false },
}

monster.defenses = {
	defense = 40,
	armor = 40,
	mitigation = 1.5,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 100 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = true },
}

mType:register(monster)

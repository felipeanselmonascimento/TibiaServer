-- Between the Lines Quest (Summer Update 2025): invocado pelo Tropical Desolator.
-- Wiki: 2000 HP, exp 0, ranged; aparece na luta do Blight Mariner. Enquanto vivo,
-- dano no boss vira cura de 5000 (actions_stolen_accessories.lua).
local mType = Game.createMonsterType("Drowned Deck Hand")
local monster = {}

monster.description = "a drowned deck hand"
monster.experience = 0
monster.outfit = {
	lookType = 196, -- Pirate Ghost (marujo afogado)
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 2000
monster.maxHealth = 2000
monster.race = "undead"
monster.corpse = 5565
monster.speed = 105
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
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 4,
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
	chance = 0,
}

monster.loot = {
	-- sem loot (wiki: summon de quest, exp 0)
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 30, minDamage = -40, maxDamage = -120 },
	{ name = "combat", interval = 2000, chance = 70, type = COMBAT_DROWNDAMAGE, minDamage = -90, maxDamage = -220, range = 5, radius = 1, target = true, shootEffect = CONST_ANI_ICE, effect = CONST_ME_WATERSPLASH },
}

monster.defenses = {
	defense = 20,
	armor = 20,
	mitigation = 1.0,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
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
	{ type = "bleed", condition = false },
}

mType:register(monster)

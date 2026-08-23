local mType = Game.createMonsterType("The Corruptor")
local monster = {}

monster.description = "The Corruptor"
monster.experience = 170
monster.outfit = {
	lookType = 233,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); boss, fica fora do bestiario
monster.raceId = 2710

monster.health = 100
monster.maxHealth = 100
monster.race = "undead"
monster.corpse = 5972
monster.speed = 70
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 0,
}

monster.strategiesTarget = {
	nearest = 100,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = true,
	rewardBoss = false,
	illusionable = false,
	canPushItems = true,
	canPushCreatures = false,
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
	chance = 12,
	{ text = "Glonk!", yell = false },
	{ text = "Let me corrupt you!", yell = false },
}

-- Tabela do crystalserver (estatistica de kills), ids traduzidos por nome
-- para o nosso items.xml (o crystal usa o espaco de ids antigo do TFS),
-- completada em 2026-08-23 com os very rare da tabela do wiki que faltavam —
-- inclusive o refined bow, que ficou de fora por "nao existir no 15.25" mas a
-- arte sempre esteve no appearances (registrado no items.xml junto).
monster.loot = {
	{ id = 3031, chance = 100000, minCount = 13, maxCount = 46 }, -- gold coin
	{ id = 266, chance = 23810, minCount = 1, maxCount = 3 }, -- health potion
	{ id = 268, chance = 23810, minCount = 1, maxCount = 3 }, -- mana potion
	{ id = 3338, chance = 14290 }, -- bone sword
	{ id = 3359, chance = 4760 }, -- brass armor
	{ id = 7991, chance = 4760 }, -- magician's robe
	{ id = 3375, chance = 4760 }, -- soldier helmet
	{ id = 3074, chance = 4760 }, -- wand of vortex
	{ id = 3723, chance = 4760, maxCount = 2 }, -- white mushroom
	{ id = 51760, chance = 4760 }, -- refined bow
	{ id = 3285, chance = 2380 }, -- longsword
	{ id = 3066, chance = 2380 }, -- snakebite rod
	{ id = 3571, chance = 2380 }, -- ranger's cloak
	{ id = 50166, chance = 2380 }, -- simple jo staff
	{ id = 50195, chance = 2380 }, -- harmony amulet
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 18, attack = 22 },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_LIFEDRAIN, minDamage = -5, maxDamage = -15, range = 1, effect = CONST_ME_MAGIC_RED, target = true },
}

monster.defenses = {
	defense = 10,
	armor = 8,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

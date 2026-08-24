local mType = Game.createMonsterType("Muglex Clan Chief")
local monster = {}

monster.description = "a muglex clan chief"
monster.experience = 175
monster.outfit = {
	lookType = 297,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); boss, fica fora do bestiario
monster.raceId = 2711

monster.health = 100
monster.maxHealth = 100
monster.race = "blood"
monster.corpse = 6002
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
	canPushItems = false,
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
	chance = 15,
	{ text = "Die, you intruder!", yell = false },
	{ text = "You belong to us now!", yell = false },
}

-- Tabela do crystalserver (estatistica de 53 kills), ids traduzidos por nome
-- para o nosso items.xml (o crystal usa o espaco de ids antigo do TFS).
-- "refined bow" voltou em 2026-08-23: a arte sempre esteve no appearances
-- 15.25 (o "nao existe" antigo era so a falta do registro no items.xml).
monster.loot = {
	{ id = 3031, chance = 100000, minCount = 10, maxCount = 50 }, -- gold coin
	{ id = 266, chance = 54720, minCount = 1, maxCount = 2 }, -- health potion
	{ id = 3578, chance = 24530, minCount = 1, maxCount = 3 }, -- fish
	{ id = 268, chance = 18870, minCount = 1, maxCount = 3 }, -- mana potion
	{ id = 3277, chance = 16980, minCount = 1, maxCount = 3 }, -- spear
	{ id = 3286, chance = 15090 }, -- mace
	{ id = 7992, chance = 7550 }, -- mage hat
	{ id = 3059, chance = 5660 }, -- spellbook
	{ id = 3074, chance = 5660 }, -- wand of vortex
	{ id = 3285, chance = 3770 }, -- longsword
	{ id = 8095, chance = 3770 }, -- ranger legs
	{ id = 3003, chance = 3770 }, -- rope
	{ id = 3372, chance = 1890 }, -- brass legs
	{ id = 51760, chance = 1890 }, -- refined bow (5.66% no crystal; registrado no items.xml em 2026-08-23)
	{ id = 50195, chance = 1890 }, -- harmony amulet
	{ id = 51119, chance = 1890 }, -- simple jo staff
	{ id = 3066, chance = 1890 }, -- snakebite rod
	{ id = 3409, chance = 1890 }, -- steel shield
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 15, attack = 18 },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_EARTHDAMAGE, minDamage = -5, maxDamage = -20, range = 7, shootEffect = CONST_ANI_SMALLSTONE, effect = CONST_ME_GREEN_RINGS, target = true },
}

monster.defenses = {
	defense = 8,
	armor = 6,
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

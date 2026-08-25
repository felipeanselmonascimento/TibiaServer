local mType = Game.createMonsterType("Corrupted Ghost")
local monster = {}

monster.description = "a corrupted ghost"
monster.experience = 29
monster.outfit = {
	lookType = 48,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); bestiario Undead, classe Trivial
monster.raceId = 2708
monster.Bestiary = {
	class = "Undead",
	race = BESTY_RACE_UNDEAD,
	toKill = 250,
	FirstUnlock = 10,
	SecondUnlock = 100,
	CharmsPoints = 5,
	Stars = 1,
	Occurrence = 1, -- Uncommon (wikitext oficial)
	Locations = "Corrupted Mines on Newhaven and Yalahar Cemetery Quarter.",
}

monster.health = 30
monster.maxHealth = 30
monster.race = "undead"
monster.corpse = 5993
monster.speed = 58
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
	illusionable = true,
	canPushItems = false,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	-- wiki: "Walks Around: Energy, Fire, Poison" (desvia dos campos)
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
	{ text = "Boo!", yell = false },
	{ text = "Swishh!", yell = false },
}

-- Tabela do Loot Statistics do wiki (o wiki nota que o loot varia com a
-- vocacao de quem deu mais dano — aqui fica a estatistica agregada).
monster.loot = {
	{ id = 3031, chance = 100000, maxCount = 14 }, -- gold coin
	{ id = 266, chance = 21000 }, -- health potion
	{ id = 268, chance = 19700 }, -- mana potion
	{ id = 3723, chance = 11700, maxCount = 2 }, -- white mushroom
	{ id = 3565, chance = 2900 }, -- cape
	{ id = 21351, chance = 1600, maxCount = 2 }, -- light stone shower rune
	{ id = 21352, chance = 1300, maxCount = 5 }, -- lightest missile rune
	{ id = 3571, chance = 150 }, -- ranger's cloak
	{ id = 3081, chance = 150 }, -- stone skin amulet
	{ id = 3375, chance = 100 }, -- soldier helmet
	{ id = 7991, chance = 50 }, -- magician's robe
	{ id = 50257, chance = 50 }, -- plain monk robe
}

-- O wiki nao publica as habilidades do ghost (abilities em branco, so
-- maxdmg 10 e usespells yes); o toque de lifedrain veio do crystal, mas
-- limitado para a soma melee+drain nao passar do maxdmg 10 da ficha.
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 8, attack = 8 },
	{ name = "combat", interval = 2000, chance = 12, type = COMBAT_LIFEDRAIN, minDamage = -1, maxDamage = -2, range = 1, effect = CONST_ME_MAGIC_RED, target = true },
}

monster.defenses = {
	defense = 2,
	armor = 0,
	mitigation = 0.04,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 5 },
	{ type = COMBAT_FIREDAMAGE, percent = -10 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = -5 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 10 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)

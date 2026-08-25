local mType = Game.createMonsterType("Corrupted Skeleton")
local monster = {}

monster.description = "a corrupted skeleton"
monster.experience = 34
monster.outfit = {
	lookType = 298,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); bestiario Undead, classe Trivial
monster.raceId = 2709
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

monster.health = 45
monster.maxHealth = 45
monster.race = "undead"
monster.corpse = 5972
monster.speed = 65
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
	chance = 8,
	{ text = "Clirr!", yell = false },
	{ text = "Srng!", yell = false },
}

-- Tabela do Loot Statistics do wiki (o wiki nota que o loot varia com a
-- vocacao de quem deu mais dano — aqui fica a estatistica agregada).
monster.loot = {
	{ id = 3031, chance = 100000, maxCount = 15 }, -- gold coin
	{ id = 266, chance = 26000 }, -- health potion
	{ id = 3723, chance = 14700, maxCount = 2 }, -- white mushroom
	{ id = 3337, chance = 4600 }, -- bone club
	{ id = 21470, chance = 2400, maxCount = 14 }, -- simple arrow
	{ id = 3115, chance = 2300 }, -- bone
	{ id = 3375, chance = 810 }, -- soldier helmet
	{ id = 3571, chance = 240 }, -- ranger's cloak
	{ id = 50257, chance = 140 }, -- plain monk robe
	{ id = 7991, chance = 140 }, -- magician's robe
	{ id = 3081, chance = 95 }, -- stone skin amulet
}

monster.attacks = {
	-- skill 10 / atk 25 = max exatamente 25, o Est. Max Dmg da ficha
	-- (formula do engine: ceil(skill*atk*0.05 + atk*0.5))
	{ name = "melee", interval = 2000, chance = 100, skill = 10, attack = 25 },
}

monster.defenses = {
	defense = 5,
	armor = 0,
	mitigation = 0.04,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = -10 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = -25 },
	{ type = COMBAT_DEATHDAMAGE, percent = 10 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)

local mType = Game.createMonsterType("Clavius")
local monster = {}

monster.description = "Clavius"
monster.experience = 75000
monster.outfit = {
	lookType = 1902,
	lookHead = 94,
	lookBody = 19,
	lookLegs = 36,
	lookFeet = 56,
	lookAddons = 0,
	lookMount = 0,
}

monster.bosstiary = {
	bossRaceId = 2755,
	bossRace = RARITY_BANE,
}

monster.health = 40000
monster.maxHealth = 40000
monster.race = "undead"
monster.corpse = 52857
monster.speed = 175
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000, -- não confirmado
	chance = 15, -- não confirmado
}

monster.strategiesTarget = {
	nearest = 70, -- não confirmado
	health = 10, -- não confirmado
	damage = 10, -- não confirmado
	random = 10, -- não confirmado
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = false,
	rewardBoss = true,
	illusionable = false, -- não confirmado
	canPushItems = true,
	canPushCreatures = true, -- não confirmado
	staticAttackChance = 90, -- não confirmado
	targetDistance = 1,
	runHealth = 0, -- não confirmado
	healthHidden = false, -- não confirmado
	isBlockable = false, -- não confirmado
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 2, -- não confirmado
	color = 45, -- não confirmado
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Never will I let your agression stand!", yell = false },
}

monster.loot = {
	{ name = "platinum coin", chance = 100000, minCount = 10, maxCount = 50 },
	{ id = 3039, chance = 15000 }, -- red gem
	{ name = "yellow gem", chance = 15000 },
	{ name = "dark armor", chance = 8000 },
	{ name = "small sapphire", chance = 8000, minCount = 3, maxCount = 5 },
	{ name = "small diamond", chance = 8000, minCount = 3, maxCount = 5 },
	{ name = "small ruby", chance = 8000, minCount = 3, maxCount = 5 },
	{ id = 52664, chance = 8000 }, -- stag parchment
	{ name = "green gem", chance = 8000 },
	{ id = 52637, chance = 8000 }, -- repair kit for boats
	{ name = "black pearl", chance = 8000 },
	{ name = "blue gem", chance = 8000 },
	{ name = "white pearl", chance = 8000 },
	{ id = 6299, chance = 8000 }, -- death ring
	{ name = "wand of cosmic energy", chance = 8000 },
	{ id = 52816, chance = 8000 }, -- personal letter of Clavius
	{ name = "silver poniard", chance = 8000 },
	{ name = "gold ingot", chance = 8000 },
	{ id = 52635, chance = 8000 }, -- salvaged iron parts
	{ id = 3059, chance = 8000 }, -- spellbook
	{ name = "terra hood", chance = 3000 },
	{ name = "violet gem", chance = 3000 },
	{ name = "magma monocle", chance = 3000 },
	{ name = "clerical mace", chance = 3000 },
	{ name = "white gem", chance = 3000 },
	{ name = "wand of starstorm", chance = 3000 },
	{ name = "shockwave amulet", chance = 3000 },
	{ name = "lightning robe", chance = 3000 },
	{ name = "wooden spellbook", chance = 3000 },
	{ name = "strange helmet", chance = 3000 },
	{ name = "magma amulet", chance = 300 },
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -950 }, -- não confirmado
	{ name = "combat", interval = 2500, chance = 24, type = COMBAT_DEATHDAMAGE, minDamage = -600, maxDamage = -1100, range = 6, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA, target = true }, -- não confirmado
	{ name = "combat", interval = 3000, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = -700, maxDamage = -1200, radius = 4, effect = CONST_ME_GROUNDSHAKER, target = false }, -- não confirmado
	{ name = "combat", interval = 2800, chance = 18, type = COMBAT_DEATHDAMAGE, minDamage = -550, maxDamage = -1000, length = 6, spread = 2, effect = CONST_ME_BLACKSMOKE, target = false }, -- não confirmado
	{ name = "condition", type = CONDITION_CURSED, interval = 4000, chance = 12, minDamage = -150, maxDamage = -300, radius = 4, effect = CONST_ME_BLACKSMOKE, target = false }, -- não confirmado
}

monster.defenses = {
	defense = 88, -- não confirmado
	armor = 88, -- não confirmado
	mitigation = 2.60, -- não confirmado
	{ name = "combat", interval = 3000, chance = 15, type = COMBAT_HEALING, minDamage = 900, maxDamage = 1600, effect = CONST_ME_MAGIC_BLUE, target = false }, -- não confirmado
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 }, -- não confirmado
	{ type = COMBAT_MANADRAIN, percent = 0 }, -- não confirmado
	{ type = COMBAT_DROWNDAMAGE, percent = 0 }, -- não confirmado
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false }, -- não confirmado
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false }, -- não confirmado
}

mType:register(monster)

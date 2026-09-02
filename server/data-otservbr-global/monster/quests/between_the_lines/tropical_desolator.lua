local mType = Game.createMonsterType("Tropical Desolator")
local monster = {}

monster.description = "tropical desolator"
monster.experience = 23000
monster.outfit = {
	lookType = 1589,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 3,
	lookMount = 0,
}

monster.bosstiary = {
	bossRaceId = 2683,
	bossRace = RARITY_ARCHFOE,
}

monster.events = {
	--"TropicalDesolatorMonsterDeath", -- EVENT TO REGISTER THE BOSS DEATH FOR BETWEEN THE LINES QUEST
}

monster.health = 20500
monster.maxHealth = 20500
monster.race = "undead"
monster.corpse = 28601
monster.speed = 85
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
	canPushCreatures = true,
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
	level = 2,
	color = 132,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "NAAARRRGH!!!", yell = true },
	{ text = "OOOMPH!!!", yell = true },
}

-- Wiki (Ability List): Summon 2x Bound Ape, Bound Cave Spider, Bound Iks Aucar
monster.summon = {
	maxSummons = 4,
	summons = {
		{ name = "Bound Ape", chance = 15, interval = 4000, count = 2 },
		{ name = "Bound Cave Spider", chance = 10, interval = 4000, count = 1 },
		{ name = "Bound Iks Aucar", chance = 10, interval = 4000, count = 1 },
	},
}

monster.loot = {
	{ name = "platinum coin", chance = 100000, minCount = 15, maxCount = 94 },
	{ name = "white pearl", chance = 52819, minCount = 1, maxCount = 6 },
	{ name = "black pearl", chance = 49555, minCount = 1, maxCount = 6 },
	{ name = "mango", chance = 40356, minCount = 1, maxCount = 6 },
	{ name = "coconut", chance = 37685, minCount = 1, maxCount = 6 },
	{ name = "melon", chance = 37685, minCount = 1, maxCount = 6 },
	{ name = "banana", chance = 33828, minCount = 1, maxCount = 5 },
	{ name = "pineapple", chance = 33531, minCount = 1, maxCount = 5 },
	{ name = "opal", chance = 29674, minCount = 1, maxCount = 6 },
	{ name = "gold ingot", chance = 27596, minCount = 1, maxCount = 2 },
	{ name = "rainbow quartz", chance = 25816, minCount = 1, maxCount = 5 },
	{ name = "green crystal shard", chance = 23145, minCount = 1, maxCount = 4 },
	{ id = 3039, chance = 21958, minCount = 1, maxCount = 2 }, -- red gem
	{ name = "green gem", chance = 15727, minCount = 1, maxCount = 2 },
	{ id = 281, chance = 13650, minCount = 1, maxCount = 2 }, -- giant shimmering pearl
	{ name = "proficiency catalyst", chance = 9199 },
	{ name = "etcher", chance = 8309 },
	{ name = "scallop shell", chance = 3561 },
	{ id = 23543, chance = 2077 }, -- collar of green plasma
	{ id = 23544, chance = 2077 }, -- collar of red plasma
	{ id = 50152, chance = 890 }, -- collar of orange plasma
	{ id = 23526, chance = 593 }, -- collar of blue plasma
}

-- missing spells
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -50, maxDamage = -250 },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_ICEDAMAGE, minDamage = -100, maxDamage = -350, range = 5, radius = 2, shootEffect = CONST_ANI_ICE, effect = CONST_ME_ICETORNADO, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_HOLYDAMAGE, minDamage = -100, maxDamage = -250, range = 7, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA, target = true },
}

monster.defenses = {
	defense = 25,
	armor = 15,
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_HEALING, minDamage = 40, maxDamage = 80, effect = CONST_ME_MAGIC_BLUE, target = false },
}

monster.elements = {
	{ type = COMBAT_EARTHDAMAGE, percent = 5 },
	{ type = COMBAT_ICEDAMAGE, percent = -3 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

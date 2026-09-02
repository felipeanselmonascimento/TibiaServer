local mType = Game.createMonsterType("Court Warlock")
local monster = {}

monster.description = "a court warlock"
monster.experience = 147000
monster.outfit = {
	lookType = 1903,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 1,
	lookMount = 0,
}

monster.bosstiary = {
	bossRaceId = 2741,
	bossRace = RARITY_BANE,
}

monster.health = 120000
monster.maxHealth = 120000
monster.race = "blood"
monster.corpse = 52696
monster.speed = 170
monster.manaCost = 0

monster.changeTarget = {
	interval = 3500, -- não confirmado
	chance = 18, -- não confirmado
}

monster.strategiesTarget = {
	nearest = 60, -- não confirmado
	health = 15, -- não confirmado
	damage = 15, -- não confirmado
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
	staticAttackChance = 85, -- não confirmado
	targetDistance = 1,
	runHealth = 500, -- não confirmado
	healthHidden = false, -- não confirmado
	isBlockable = false, -- não confirmado
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 3, -- não confirmado
	color = 60, -- não confirmado
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "I welcome you, towitness the spectacular destruction of the outside menace that cost so many of your dear bretheren's lives!", yell = false },
	{ text = "You're just flies in my bed-chamber.", yell = false },
	{ text = "Oh? Maybe it shold get a little more COSY IN HERE!", yell = true },
	{ text = "Enough of this! Stop gawking and GET OVER THERE TO FINIFH IT!", yell = true },
	{ text = "DO I REALLY HAVE TO DO EVERYTHING... EEEVERYTHIIING MYSELF!", yell = true },
	{ text = "Your medding with my affairs was a grave mistake!", yell = false },
	{ text = "NO, not like this, not without... NOOO!!!", yell = true },
}

monster.loot = {
	{ name = "platinum coin", chance = 100000, minCount = 1, maxCount = 50 },
	{ name = "ultimate health potion", chance = 60000, minCount = 10, maxCount = 20 },
	{ name = "ultimate mana potion", chance = 60000, minCount = 10, maxCount = 20 },
	{ name = "ultimate spirit potion", chance = 40000, minCount = 10, maxCount = 20 },
	{ name = "blue gem", chance = 30000, minCount = 1, maxCount = 2 },
	{ id = 3039, chance = 30000, minCount = 1, maxCount = 2 }, -- red gem
	{ name = "crystal coin", chance = 30000, minCount = 1, maxCount = 2 },
	{ name = "lightning headband", chance = 20000 },
	{ name = "magma coat", chance = 20000 },
	{ id = 8074, chance = 20000 }, -- spellbook of mind control
	{ name = "terra hood", chance = 20000 },
	{ name = "wooden spellbook", chance = 20000 },
	{ id = 52746, chance = 1000 }, -- twisted marionette
	{ name = "crystal coin", chance = 300, minCount = 500, maxCount = 500 },
	{ id = 52348, chance = 300 }, -- stag helmet
	{ id = 52349, chance = 300 }, -- stag robe
	{ id = 52350, chance = 300 }, -- stag plate
	{ id = 52351, chance = 300 }, -- stag legs
	{ id = 52352, chance = 300 }, -- stag shinguards
	{ id = 52353, chance = 300 }, -- stag boots
	{ id = 52354, chance = 300 }, -- stag footwraps
	{ id = 52355, chance = 300 }, -- stag spellbook
	{ id = 52356, chance = 300 }, -- stag scrolls
	{ id = 52357, chance = 300 }, -- stag shield
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -700 }, -- não confirmado
	{ name = "combat", interval = 2000, chance = 28, type = COMBAT_FIREDAMAGE, minDamage = -700, maxDamage = -1300, range = 7, shootEffect = CONST_ANI_FIRE, effect = CONST_ME_FIREATTACK, target = true }, -- não confirmado
	{ name = "combat", interval = 2500, chance = 25, type = COMBAT_ENERGYDAMAGE, minDamage = -650, maxDamage = -1200, range = 7, shootEffect = CONST_ANI_ENERGY, effect = CONST_ME_ENERGYHIT, target = true }, -- não confirmado
	{ name = "combat", interval = 3000, chance = 22, type = COMBAT_DEATHDAMAGE, minDamage = -600, maxDamage = -1100, radius = 5, effect = CONST_ME_MORTAREA, target = false }, -- não confirmado
	{ name = "combat", interval = 2800, chance = 18, type = COMBAT_FIREDAMAGE, minDamage = -800, maxDamage = -1400, length = 7, spread = 2, effect = CONST_ME_FIREAREA, target = false }, -- não confirmado
	{ name = "combat", interval = 3500, chance = 15, type = COMBAT_ENERGYDAMAGE, minDamage = -700, maxDamage = -1250, radius = 4, effect = CONST_ME_ENERGYAREA, target = false }, -- não confirmado
	{ name = "condition", type = CONDITION_FIRE, interval = 4000, chance = 12, minDamage = -200, maxDamage = -350, radius = 4, effect = CONST_ME_HITBYFIRE, target = false }, -- não confirmado
}

monster.defenses = {
	defense = 75, -- não confirmado
	armor = 80, -- não confirmado
	mitigation = 2.40, -- não confirmado
	{ name = "combat", interval = 3000, chance = 18, type = COMBAT_HEALING, minDamage = 1000, maxDamage = 1800, effect = CONST_ME_MAGIC_BLUE, target = false }, -- não confirmado
	{ name = "invisible", interval = 6000, chance = 8, effect = CONST_ME_MAGIC_RED }, -- não confirmado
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

monster.events = {
	"stag.courtWarlockDeath",
}

mType:register(monster)

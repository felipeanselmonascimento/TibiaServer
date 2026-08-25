local mType = Game.createMonsterType("Herald of Fire")
local monster = {}

monster.description = "Herald of Fire"
monster.experience = 1350
monster.outfit = {
	lookType = 1931,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- Mini boss: not part of the bestiary (no charm/raceId).

monster.events = {
	"TargunaHeraldDeath",
	"TargunaHeraldImmunity",
}

monster.health = 900
monster.maxHealth = 900
monster.race = "fire"
monster.corpse = 53108 -- corpse Targuna (appearances.dat)
monster.speed = 180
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
	targetDistance = 4,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 8,
	color = 199,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "ASH AND EMBER PROTECT ME!!!", yell = false },
	{ text = "BUUUUUURN!!!!", yell = false },
	{ text = "I will burn you to a crisp!", yell = false },
	{ text = "Let me show you what real power feels like!", yell = false },
	{ text = "THERE IS NO ESCAPING!!!", yell = false },
	{ text = "You're nothing to me!", yell = false },
}

-- Loot Statistics do TibiaWiki (135 kills), chances = times/kills
monster.loot = {
	{ name = "gold coin", chance = 219259, maxCount = 100 },
	{ name = "platinum coin", chance = 219259 },
	{ name = "small ruby", chance = 141481 },
	{ name = "infernoid ember", chance = 140000 },
	{ name = "gold coin", chance = 100000, maxCount = 100 },
	{ name = "platinum coin", chance = 100000 },
	{ name = "health potion", chance = 100000, maxCount = 5 },
	{ name = "mana potion", chance = 96296, maxCount = 5 },
	{ name = "small ruby", chance = 69630 },
	{ name = "infernoid ember", chance = 61481 },
	{ name = "charred mask", chance = 61481 },
	{ name = "mana potion", chance = 60000, maxCount = 5 },
	{ name = "health potion", chance = 57778, maxCount = 5 },
	{ name = "charred mask", chance = 30370 },
	{ id = 12600, chance = 17778 }, -- coal
	{ name = "moonlight rod", chance = 13333 },
	{ name = "ratana", chance = 11852 },
	{ name = "battle axe", chance = 11111 },
	{ name = "elvish bow", chance = 11111 },
	{ name = "battle hammer", chance = 10370 },
	{ name = "pair of monk fists", chance = 10370 },
	{ name = "wand of dragonbreath", chance = 9630 },
	{ id = 12600, chance = 8148 }, -- coal
	{ name = "ratana", chance = 8148 },
	{ name = "moonlight rod", chance = 5926 },
	{ name = "pair of monk fists", chance = 5185 },
	{ name = "wand of dragonbreath", chance = 4444 },
	{ name = "elvish bow", chance = 2963 },
	{ name = "lesser proficiency catalyst", chance = 2963 },
	{ name = "battle hammer", chance = 2222 },
	{ name = "lesser proficiency catalyst", chance = 2222 },
	{ name = "battle axe", chance = 1481 },
	{ name = "proficiency catalyst", chance = 1481 },
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -25 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_FIREDAMAGE, minDamage = 0, maxDamage = -25, range = 7, shootEffect = CONST_ANI_FIRE, effect = CONST_ME_FIREAREA, target = true },
	{ name = "heraldoffirefields", interval = 8000, chance = 100, target = false },
}

monster.defenses = {
	defense = 20,
	armor = 10,
	mitigation = 0.80,
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_HEALING, minDamage = 10, maxDamage = 20, effect = CONST_ME_MAGIC_RED, target = false },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -6 },
	{ type = COMBAT_EARTHDAMAGE, percent = 10 },
	{ type = COMBAT_FIREDAMAGE, percent = 30 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 5 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

local mType = Game.createMonsterType("Moonspawn Blightspitter")
local monster = {}

monster.description = "a moonspawn blightspitter"
monster.experience = 6670
monster.outfit = {
	lookType = 1970,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2851 -- oficial (staticdata.dat do client)
monster.Bestiary = {
	class = "Plant",
	race = BESTY_RACE_PLANT,
	toKill = 2500,
	FirstUnlock = 100,
	SecondUnlock = 1000,
	CharmsPoints = 50,
	Stars = 4,
	Occurrence = 0,
	Locations = "Funghus Bog - Sapful Plains",
}

monster.health = 8500
monster.maxHealth = 8500
monster.race = "venom"
monster.corpse = 61409 -- dead moonspawn blightspitter (oficial 15.30, casado por arte)
monster.speed = 168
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
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "<Splorch>", yell = false },
	{ text = "<Slushhhh>", yell = false },
	{ text = "<Glrrrkk>", yell = false },
}

-- loot REAL (TibiaWiki Loot Statistics, 235 kills)
monster.loot = {
	{ name = "platinum coin", chance = 76596, maxCount = 22 },
	{ name = "mushroom pie", chance = 7660 },
	{ name = "moonspawn headpiece", chance = 5106 },
	{ name = "green mushroom", chance = 3830 },
	{ name = "terra amulet", chance = 3830 },
	{ name = "green gem", chance = 2979 },
	{ name = "muck rod", chance = 2128 },
	{ name = "terra legs", chance = 2128 },
	{ name = "terra boots", chance = 1702 },
	{ name = "terra mantle", chance = 1702 },
	{ name = "moonstone", chance = 1277 },
	{ name = "mushroom backpack", chance = 426 },
}

-- ataques ESTIMADOS por tier/tema (wiki sem abilities ainda)
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -148 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_EARTHDAMAGE, minDamage = -81, maxDamage = -140, range = 7, radius = 2, shootEffect = CONST_ANI_POISON, effect = CONST_ME_GREEN_RINGS, target = true },
	{ name = "poisonfield", interval = 2000, chance = 10, range = 7, radius = 2, shootEffect = CONST_ANI_POISON, target = true },
}

monster.defenses = {
	defense = 40,
	armor = 80,
	mitigation = 3.22,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 15 },
	{ type = COMBAT_EARTHDAMAGE, percent = 25 },
	{ type = COMBAT_FIREDAMAGE, percent = -12 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = -2 },
	{ type = COMBAT_DEATHDAMAGE, percent = 15 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)

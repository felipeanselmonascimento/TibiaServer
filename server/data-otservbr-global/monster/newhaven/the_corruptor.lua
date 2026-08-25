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

-- Loot COMUM apenas (wiki BR: "Nas demais: 0-50 gold, 0-3 white mushroom,
-- 0-4 health potions, bag, bone sword"). O equipamento de vocacao NAO entra
-- aqui: ele e o kit unico por personagem do eventcallbacks_corruptor_loot.lua
-- — na estatistica de 21 kills do wiki cada peca aparece 1/21 (4,76%), que
-- sao os kits dos registradores, nao drop aleatorio; te-las na tabela dobrava
-- o drop e deixava o boss farmavel.
monster.loot = {
	{ id = 3031, chance = 100000, minCount = 1, maxCount = 50 }, -- gold coin
	{ id = 266, chance = 23810, minCount = 1, maxCount = 4 }, -- health potion
	{ id = 268, chance = 23810, minCount = 1, maxCount = 3 }, -- mana potion
	{ id = 3338, chance = 14290 }, -- bone sword
	{ id = 3723, chance = 4760, maxCount = 3 }, -- white mushroom
}

-- Ficha do wiki BR: Melee 5-15, Death Strike 5-15, Death Beam 5-10 (o fandom
-- tem as abilities em branco). skill 5/atk 20 = melee max exatamente 15 pela
-- formula do engine; o comprimento do beam nao e publicado — 5 e chute.
monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 5, attack = 20 },
	{ name = "combat", interval = 2000, chance = 12, type = COMBAT_DEATHDAMAGE, minDamage = -5, maxDamage = -15, range = 1, effect = CONST_ME_MORTAREA, target = true }, -- death strike
	{ name = "combat", interval = 2000, chance = 8, type = COMBAT_DEATHDAMAGE, minDamage = -5, maxDamage = -10, length = 5, spread = 0, effect = CONST_ME_MORTAREA, target = false }, -- death beam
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

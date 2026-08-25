local mType = Game.createMonsterType("Muglex Clan Assassin")
local monster = {}

-- Rebalanceado para o spec 15.12 (TibiaWiki, 2026-08-23): hp 45, exp 34, a
-- pedra virou EARTH (hit verde) e os truques de drunk/invisible/haste sairam
-- (usespells/senseinvis = no na ficha nova). Loot da tabela nova.
monster.description = "a muglex clan assassin"
monster.experience = 34
monster.outfit = {
	lookType = 296,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); entrou no bestiario com a Newhaven, classe Trivial
monster.raceId = 1078
monster.Bestiary = {
	class = "Humanoid",
	race = BESTY_RACE_HUMANOID,
	toKill = 250,
	FirstUnlock = 10,
	SecondUnlock = 100,
	CharmsPoints = 5,
	Stars = 1,
	Occurrence = 1, -- Uncommon (wikitext oficial)
	Locations = "Muglex Clan Camp on Newhaven, Edron Goblin Den and Edron Surroundings.",
}

monster.events = {
	"NewhavenMuglexDeath",
}

monster.health = 45
monster.maxHealth = 45
monster.race = "blood"
monster.corpse = 6002
monster.speed = 70
monster.manaCost = 0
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
	canPushItems = true, -- wiki: "Pushes: sim"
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
	chance = 10,
	{ text = "Thua!", yell = false },
	{ text = "Shhh!", yell = false },
}

-- Tabela do Loot Statistics do wiki (o wiki nota que o loot varia com a
-- vocacao de quem deu mais dano — aqui fica a estatistica agregada).
monster.loot = {
	{ id = 3031, chance = 100000, maxCount = 16 }, -- gold coin
	{ id = 268, chance = 20000 }, -- mana potion
	{ id = 3578, chance = 13700 }, -- fish
	{ id = 3294, chance = 7400 }, -- short sword
	{ id = 3003, chance = 4900 }, -- rope
	{ id = 3372, chance = 850 }, -- brass legs
	{ id = 3571, chance = 280 }, -- ranger's cloak
	{ id = 50257, chance = 70 }, -- plain monk robe
	{ id = 3059, chance = 70 }, -- spellbook
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 10, attack = 10 },
	-- a pedra do oficial: EARTH 0-12 — hit verde junto do vermelho
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_EARTHDAMAGE, minDamage = 0, maxDamage = -12, range = 7, shootEffect = CONST_ANI_SMALLSTONE, effect = CONST_ME_GREEN_RINGS, target = true },
}

monster.defenses = {
	defense = 2,
	armor = 0,
	mitigation = 0.04,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -10 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -5 },
	{ type = COMBAT_EARTHDAMAGE, percent = -5 },
	{ type = COMBAT_FIREDAMAGE, percent = 5 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 20 },
	{ type = COMBAT_DEATHDAMAGE, percent = -10 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)

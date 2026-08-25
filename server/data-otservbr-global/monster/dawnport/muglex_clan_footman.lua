local mType = Game.createMonsterType("Muglex Clan Footman")
local monster = {}

-- Rebalanceado para o spec 15.12 (TibiaWiki, 2026-08-23): a Newhaven reaproveitou
-- o goblin da Dawnport com stats novos — hp 30, exp 24, e a lanca de EARTH (o
-- "hit verde" do oficial) no lugar da pedra fisica. Loot da tabela nova.
monster.description = "a muglex clan footman"
monster.experience = 24
monster.outfit = {
	lookType = 61,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- race id oficial (wiki); entrou no bestiario com a Newhaven, classe Trivial
monster.raceId = 1067
monster.Bestiary = {
	class = "Humanoid",
	race = BESTY_RACE_HUMANOID,
	toKill = 250,
	FirstUnlock = 10,
	SecondUnlock = 100,
	CharmsPoints = 5,
	Stars = 1,
	Occurrence = 1,
	Locations = "Muglex Clan Camp on Newhaven, Edron Goblin Den and Edron Surroundings.",
}

monster.events = {
	"MorrisGoblinDeath",
	"NewhavenMuglexDeath",
}

monster.health = 30
monster.maxHealth = 30
monster.race = "blood"
monster.corpse = 6002
monster.speed = 60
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
	{ text = "Take that!", yell = false },
	{ text = "Hiyahh!!", yell = false },
}

-- Tabela do Loot Statistics do wiki (o wiki nota que o loot varia com a
-- vocacao de quem deu mais dano — aqui fica a estatistica agregada).
monster.loot = {
	{ id = 3031, chance = 100000, maxCount = 14 }, -- gold coin
	{ id = 266, chance = 18600 }, -- health potion
	{ id = 3578, chance = 13900 }, -- fish
	{ id = 21470, chance = 6700, maxCount = 14 }, -- simple arrow
	{ id = 3448, chance = 6300, maxCount = 4 }, -- poison arrow
	{ id = 1781, chance = 5900 }, -- small stone
	{ id = 3372, chance = 790 }, -- brass legs
	{ id = 3571, chance = 530 }, -- ranger's cloak
	{ id = 3059, chance = 260 }, -- spellbook
	{ id = 3274, chance = 110 }, -- axe
	{ id = 50257, chance = 110 }, -- plain monk robe
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 10, attack = 8 },
	-- a lanca do oficial: EARTH 0-10 — e o hit verde que sai junto do vermelho
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_EARTHDAMAGE, minDamage = 0, maxDamage = -10, range = 7, shootEffect = CONST_ANI_SPEAR, effect = CONST_ME_GREEN_RINGS, target = true },
}

monster.defenses = {
	defense = 2,
	armor = 0,
	mitigation = 0.04,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = -10 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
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

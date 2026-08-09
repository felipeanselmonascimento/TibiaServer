PERK_WEAPON_ATTACK = 0
PERK_SHIELD_DEFENSE = 1
PERK_WEAPON_DEFENSE = 2
PERK_SKILL_BONUS = 3
PERK_MAGIC_BONUS = 4
PERK_SPELL_AUGMENT = 5
PERK_BESTIARY_DAMAGE = 6
PERK_POWERFUL_FOE_DAMAGE = 7
PERK_CRITICAL_CHANCE = 8
PERK_ELEMENTAL_CRITICAL_CHANCE = 9
PERK_RUNE_CRITICAL_CHANCE = 10
PERK_MELEE_CRITICAL_CHANCE = 11
PERK_CRITICAL_DAMAGE = 12
PERK_ELEMENTAL_CRITICAL_DAMAGE = 13
PERK_RUNE_CRITICAL_DAMAGE = 14
PERK_MELEE_CRITICAL_DAMAGE = 15
PERK_MANA_LEECH = 16
PERK_LIFE_LEECH = 17
PERK_MANA_ON_HIT = 18
PERK_LIFE_ON_HIT = 19
PERK_MANA_ON_KILL = 20
PERK_LIFE_ON_KILL = 21
PERK_PERFECT_SHOT = 22
PERK_HIT_CHANCE = 23
PERK_ATTACK_RANGE = 24
PERK_MELEE_SKILL_FLAT_DAMAGE = 25
PERK_SPELL_SKILL_FLAT_DAMAGE = 26
PERK_HEALING_SKILL_FLAT_DAMAGE = 27
PERK_ALPHA_STRIKE = 28
PERK_OMEGA_STRIKE = 29
PERK_ARMOR_PENETRATION = 30
PERK_ELEMENTAL_PIERCE = 31
AUGMENT_NONE = 0
AUGMENT_BASE_BASE = 2
AUGMENT_HEALING = 3
AUGMENT_CHAIN_LENGHT = 5
AUGMENT_COOLDOWN = 6
AUGMENT_LIFE_LEECH = 14
AUGMENT_MANA_LEECH = 15
AUGMENT_CRITICAL_DAMAGE = 16
AUGMENT_CRITICAL_CHANCE = 17
ExperienceTable = {
	{
		crossbow = 600,
		knight = 1250,
		regular = 1750
	},
	{
		crossbow = 8000,
		knight = 20000,
		regular = 25000
	},
	{
		crossbow = 30000,
		knight = 80000,
		regular = 100000
	},
	{
		crossbow = 150000,
		knight = 300000,
		regular = 400000
	},
	{
		crossbow = 650000,
		knight = 1500000,
		regular = 2000000
	},
	{
		crossbow = 2500000,
		knight = 6000000,
		regular = 8000000
	},
	{
		crossbow = 10000000,
		knight = 20000000,
		regular = 30000000
	},
	{
		crossbow = 20000000,
		knight = 40000000,
		regular = 60000000
	},
	{
		crossbow = 30000000,
		knight = 60000000,
		regular = 90000000
	}
}
ElementalMask = {
	{
		imageOffset = "0 0",
		name = "Physical"
	},
	[4] = {
		imageOffset = "0 0",
		name = "Physical"
	},
	[8] = {
		imageOffset = "64 0",
		name = "Fire"
	},
	[16] = {
		imageOffset = "192 0",
		name = "Earth"
	},
	[32] = {
		imageOffset = "128 0",
		name = "Energy"
	},
	[64] = {
		imageOffset = "256 0",
		name = "Ice"
	},
	[128] = {
		imageOffset = "384 0",
		name = "Holy"
	},
	[256] = {
		imageOffset = "320 0",
		name = "Death"
	},
	[512] = {
		imageOffset = "0 0",
		name = "Healing"
	},
	[1024] = {
		imageOffset = "0 0",
		name = "Drown"
	},
	[2048] = {
		imageOffset = "0 0",
		name = "Lifedrain"
	},
	[4096] = {
		imageOffset = "0 0",
		name = "Manadrain"
	},
	[8192] = {
		imageOffset = "0 0",
		name = "Agony"
	},
	[16384] = {
		imageOffset = "0 0",
		name = "Undefined"
	},
	[1048576] = {
		imageOffset = "0 0",
		name = "Healing"
	}
}
MagicBoostMask = {
	[8] = {
		imageOffset = "0 0",
		name = "Fire"
	},
	[16] = {
		imageOffset = "128 0",
		name = "Earth"
	},
	[32] = {
		imageOffset = "192 0",
		name = "Energy"
	},
	[64] = {
		imageOffset = "64 0",
		name = "Ice"
	},
	[128] = {
		imageOffset = "320 0",
		name = "Holy"
	},
	[256] = {
		imageOffset = "256 0",
		name = "Death"
	},
	[1048576] = {
		imageOffset = "384 0",
		name = "Healing"
	}
}
SkillTypes = {
	{
		imageOffset = "256 0",
		name = "Magic Level"
	},
	[6] = {
		imageOffset = "320 0",
		name = "Shielding"
	},
	[7] = {
		imageOffset = "384 0",
		name = "Distance Fighting"
	},
	[8] = {
		imageOffset = "0 0",
		name = "Sword Fighting"
	},
	[9] = {
		imageOffset = "128 0",
		name = "Club Fighting"
	},
	[10] = {
		imageOffset = "64 0",
		name = "Axe Fighting"
	},
	[11] = {
		imageOffset = "192 0",
		name = "Fist Fighting"
	},
	[13] = {
		imageOffset = "448 0",
		name = "Fishing"
	}
}
BestiaryCategories = {
	Amphibic = {
		imageOffset = "0 0"
	},
	Aquatic = {
		imageOffset = "64 0"
	},
	Bird = {
		imageOffset = "128 0"
	},
	Construct = {
		imageOffset = "192 0"
	},
	Demon = {
		imageOffset = "256 0"
	},
	Dragon = {
		imageOffset = "320 0"
	},
	Elemental = {
		imageOffset = "384 0"
	},
	["Extra Dimensional"] = {
		imageOffset = "1216 0"
	},
	Fey = {
		imageOffset = "448 0"
	},
	Giant = {
		imageOffset = "512 0"
	},
	Human = {
		imageOffset = "576 0"
	},
	Humanoid = {
		imageOffset = "640 0"
	},
	Inkborn = {
		imageOffset = "1280 0"
	},
	Lycanthrope = {
		imageOffset = "704 0"
	},
	Magical = {
		imageOffset = "768 0"
	},
	Mammal = {
		imageOffset = "832 0"
	},
	Plant = {
		imageOffset = "896 0"
	},
	Reptile = {
		imageOffset = "960 0"
	},
	Slime = {
		imageOffset = "1024 0"
	},
	Undead = {
		imageOffset = "1088 0"
	},
	Vermin = {
		imageOffset = "1152 0"
	}
}
SpellAugmentIcons = {
	{
		imageOffset = "0 0",
		name = "Light Healing"
	},
	{
		imageOffset = "64 0",
		name = "Intense Healing"
	},
	[13] = {
		imageOffset = "128 0",
		name = "Energy Wave"
	},
	[19] = {
		imageOffset = "192 0",
		name = "Fire Wave"
	},
	[22] = {
		imageOffset = "192 192",
		name = "Energy Beam"
	},
	[23] = {
		imageOffset = "256 0",
		name = "Great Energy Beam"
	},
	[24] = {
		imageOffset = "320 0",
		name = "Hell's Core"
	},
	[43] = {
		imageOffset = "384 0",
		name = "Strong Ice Wave"
	},
	[56] = {
		imageOffset = "256 192",
		name = "Wrath of Nature"
	},
	[57] = {
		imageOffset = "448 0",
		name = "Strong Ethereal Spear"
	},
	[59] = {
		imageOffset = "512 0",
		name = "Front Sweep"
	},
	[61] = {
		imageOffset = "576 0",
		name = "Brutal Strike"
	},
	[62] = {
		imageOffset = "640 0",
		name = "Annihilation"
	},
	[80] = {
		imageOffset = "704 0",
		name = "Berserk"
	},
	[84] = {
		imageOffset = "768 0",
		name = "Heal Friend"
	},
	[87] = {
		imageOffset = "832 0",
		name = "Death Strike"
	},
	[88] = {
		imageOffset = "896 0",
		name = "Energy Strike"
	},
	[89] = {
		imageOffset = "960 0",
		name = "Flame Strike"
	},
	[105] = {
		imageOffset = "1024 0",
		name = "Fierce Berserk"
	},
	[106] = {
		imageOffset = "1088 0",
		name = "Groundshaker"
	},
	[107] = {
		imageOffset = "1152 0",
		name = "Whirlwind Throw"
	},
	[112] = {
		imageOffset = "1216 0",
		name = "Ice Strike"
	},
	[113] = {
		imageOffset = "0 64",
		name = "Terra Strike"
	},
	[118] = {
		imageOffset = "64 64",
		name = "Eternal Winter"
	},
	[119] = {
		imageOffset = "128 64",
		name = "Rage of the Skies"
	},
	[120] = {
		imageOffset = "192 64",
		name = "Terra Wave"
	},
	[121] = {
		imageOffset = "256 64",
		name = "Ice Wave"
	},
	[122] = {
		imageOffset = "320 64",
		name = "Divine Missile"
	},
	[123] = {
		imageOffset = "384 64",
		name = "Wound Cleansing"
	},
	[124] = {
		imageOffset = "448 64",
		name = "Divine Caldera"
	},
	[125] = {
		imageOffset = "512 64",
		name = "Divine Healing"
	},
	[141] = {
		imageOffset = "576 64",
		name = "Inflict Wound"
	},
	[148] = {
		imageOffset = "640 64",
		name = "Physical Strike"
	},
	[150] = {
		imageOffset = "704 64",
		name = "Strong Flame Strike"
	},
	[153] = {
		imageOffset = "768 64",
		name = "Strong Terra Strike"
	},
	[154] = {
		imageOffset = "832 64",
		name = "Ultimate Flame Strike"
	},
	[155] = {
		imageOffset = "896 64",
		name = "Ultimate Energy Strike"
	},
	[156] = {
		imageOffset = "960 64",
		name = "Ultimate Ice Strike"
	},
	[157] = {
		imageOffset = "1024 64",
		name = "Ultimate Terra Strike"
	},
	[158] = {
		imageOffset = "1088 64",
		name = "Intense Wound Cleansing"
	},
	[169] = {
		imageOffset = "1152 64",
		name = "Apprentice's Strike"
	},
	[173] = {
		imageOffset = "1216 64",
		name = "Chill Out"
	},
	[177] = {
		imageOffset = "0 128",
		name = "Buzz"
	},
	[178] = {
		imageOffset = "64 128",
		name = "Scorch"
	},
	[238] = {
		imageOffset = "128 128",
		name = "Divine Dazzle"
	},
	[240] = {
		imageOffset = "192 128",
		name = "Great Fire Wave"
	},
	[258] = {
		imageOffset = "256 128",
		name = "Divine Grenade"
	},
	[260] = {
		imageOffset = "320 128",
		name = "Great Death Beam"
	},
	[261] = {
		imageOffset = "384 128",
		name = "Executioner Throw"
	},
	[263] = {
		imageOffset = "448 128",
		name = "Ice Burst"
	},
	[264] = {
		imageOffset = "512 128",
		name = "Avatar of Steel"
	},
	[265] = {
		imageOffset = "576 128",
		name = "Avatar of Light"
	},
	[266] = {
		imageOffset = "640 128",
		name = "Avatar of Storm"
	},
	[267] = {
		imageOffset = "704 128",
		name = "Avatar of Nature"
	},
	[268] = {
		imageOffset = "768 128",
		name = "Divine Empowerment"
	},
	[270] = {
		imageOffset = "832 128",
		name = "Lesser Ethereal Spear"
	},
	[271] = {
		imageOffset = "896 128",
		name = "Lesser Front Sweep"
	},
	[283] = {
		imageOffset = "960 128",
		name = "Avatar of Balance"
	},
	[287] = {
		imageOffset = "1024 128",
		name = "Flurry of Blows"
	},
	[288] = {
		imageOffset = "1088 128",
		name = "Chained Penance"
	},
	[289] = {
		imageOffset = "1152 128",
		name = "Greater Flurry of Blows"
	},
	[290] = {
		imageOffset = "1216 128",
		name = "Mystic Repulse"
	},
	[292] = {
		imageOffset = "0 192",
		name = "Greater Tiger Clash"
	},
	[293] = {
		imageOffset = "64 192",
		name = "Devastating Knockout"
	},
	[294] = {
		imageOffset = "128 192",
		name = "Sweeping Takedown"
	}
}
AugmentPerkIcons = {
	[AUGMENT_HEALING] = {
		imageOffset = "192 0",
		desc = "+%s%% healing for %s"
	},
	[AUGMENT_COOLDOWN] = {
		imageOffset = "160 0",
		desc = "%ds cooldown for %s"
	},
	[AUGMENT_BASE_BASE] = {
		imageOffset = "192 0",
		desc = "+%s%% base damage for %s"
	},
	[AUGMENT_LIFE_LEECH] = {
		imageOffset = "352 0",
		desc = "+%s%% life leech for %s"
	},
	[AUGMENT_MANA_LEECH] = {
		imageOffset = "384 0",
		desc = "+%s%% mana leech for %s"
	},
	[AUGMENT_CRITICAL_DAMAGE] = {
		imageOffset = "224 0",
		desc = "+%s%% critical extra damage for %s"
	},
	[AUGMENT_CRITICAL_CHANCE] = {
		imageOffset = "224 0",
		desc = "+%s%% critical hit chance for %s"
	}
}
PerkVisualData = {
	[PERK_WEAPON_ATTACK] = {
		offset = "0 0",
		source = "icons-0"
	},
	[PERK_SHIELD_DEFENSE] = {
		offset = "64 0",
		source = "icons-0"
	},
	[PERK_WEAPON_DEFENSE] = {
		offset = "128 0",
		source = "icons-0"
	},
	[PERK_SKILL_BONUS] = {
		offset = "0 0",
		source = "icons-7"
	},
	[PERK_MAGIC_BONUS] = {
		offset = "0 0",
		source = "icons-8"
	},
	[PERK_SPELL_AUGMENT] = {
		offset = "0 0",
		source = "icons-9"
	},
	[PERK_BESTIARY_DAMAGE] = {
		offset = "0 0",
		source = "icons-3"
	},
	[PERK_POWERFUL_FOE_DAMAGE] = {
		offset = "192 0",
		source = "icons-0"
	},
	[PERK_CRITICAL_CHANCE] = {
		offset = "256 0",
		source = "icons-0"
	},
	[PERK_ELEMENTAL_CRITICAL_CHANCE] = {
		offset = "0 0",
		source = "icons-2"
	},
	[PERK_RUNE_CRITICAL_CHANCE] = {
		offset = "320 0",
		source = "icons-0"
	},
	[PERK_MELEE_CRITICAL_CHANCE] = {
		offset = "384 0",
		source = "icons-0"
	},
	[PERK_CRITICAL_DAMAGE] = {
		offset = "448 0",
		source = "icons-0"
	},
	[PERK_ELEMENTAL_CRITICAL_DAMAGE] = {
		offset = "0 0",
		source = "icons-1"
	},
	[PERK_RUNE_CRITICAL_DAMAGE] = {
		offset = "512 0",
		source = "icons-0"
	},
	[PERK_MELEE_CRITICAL_DAMAGE] = {
		offset = "576 0",
		source = "icons-0"
	},
	[PERK_LIFE_LEECH] = {
		offset = "640 0",
		source = "icons-0"
	},
	[PERK_MANA_LEECH] = {
		offset = "704 0",
		source = "icons-0"
	},
	[PERK_LIFE_ON_HIT] = {
		offset = "768 0",
		source = "icons-0"
	},
	[PERK_MANA_ON_HIT] = {
		offset = "832 0",
		source = "icons-0"
	},
	[PERK_LIFE_ON_KILL] = {
		offset = "896 0",
		source = "icons-0"
	},
	[PERK_MANA_ON_KILL] = {
		offset = "960 0",
		source = "icons-0"
	},
	[PERK_PERFECT_SHOT] = {
		offset = "1024 0",
		source = "icons-0"
	},
	[PERK_HIT_CHANCE] = {
		offset = "1088 0",
		source = "icons-0"
	},
	[PERK_ATTACK_RANGE] = {
		offset = "1152 0",
		source = "icons-0"
	},
	[PERK_MELEE_SKILL_FLAT_DAMAGE] = {
		offset = "0 0",
		source = "icons-4"
	},
	[PERK_SPELL_SKILL_FLAT_DAMAGE] = {
		offset = "0 0",
		source = "icons-5"
	},
	[PERK_HEALING_SKILL_FLAT_DAMAGE] = {
		offset = "0 0",
		source = "icons-6"
	},
	[PERK_ALPHA_STRIKE] = {
		offset = "1216 0",
		source = "icons-0"
	},
	[PERK_OMEGA_STRIKE] = {
		offset = "1280 0",
		source = "icons-0"
	},
	[PERK_ARMOR_PENETRATION] = {
		offset = "1344 0",
		source = "icons-0"
	},
	[PERK_ELEMENTAL_PIERCE] = {
		offset = "0 0",
		source = "icons-10"
	}
}
PerkTextData = {
	[PERK_WEAPON_ATTACK] = {
		desc = "+%d attack",
		name = "Attack Damage"
	},
	[PERK_SHIELD_DEFENSE] = {
		desc = "+%d defence",
		name = "Defence"
	},
	[PERK_WEAPON_DEFENSE] = {
		desc = "+%d defence modifier",
		name = "Weapon Shield Mod"
	},
	[PERK_SKILL_BONUS] = {
		desc = "+%d %s",
		name = "Skill Bonus"
	},
	[PERK_MAGIC_BONUS] = {
		desc = "+%d %s Magic Level",
		name = "Special Magic Boost"
	},
	[PERK_SPELL_AUGMENT] = {
		desc = "Variable...",
		name = "Spell Augment"
	},
	[PERK_BESTIARY_DAMAGE] = {
		desc = "+%s%% damage against %s",
		name = "Bestiary Damage"
	},
	[PERK_POWERFUL_FOE_DAMAGE] = {
		desc = "+%s%% damage against bosses and Sinister Embraced",
		name = "Powerful Foe Bonus"
	},
	[PERK_CRITICAL_CHANCE] = {
		desc = "+%s%% critical hit chance",
		name = "Critical Hit Chance"
	},
	[PERK_ELEMENTAL_CRITICAL_CHANCE] = {
		desc = "+%s%% critical hit chance for %s spells and runes",
		name = "Element Critical Hit Chance"
	},
	[PERK_RUNE_CRITICAL_CHANCE] = {
		desc = "+%s%% critical hit chance for offensive runes",
		name = "Rune Critical Hit Chance"
	},
	[PERK_MELEE_CRITICAL_CHANCE] = {
		desc = "+%s%% critical hit chance for auto-attacks",
		name = "Auto-Attack Critical Hit Chance"
	},
	[PERK_CRITICAL_DAMAGE] = {
		desc = "+%s%% critical extra damage",
		name = "Critical Extra Damage"
	},
	[PERK_ELEMENTAL_CRITICAL_DAMAGE] = {
		desc = "+%s%% critical extra damage for %s spells and runes",
		name = "Element Critical Extra Damage"
	},
	[PERK_RUNE_CRITICAL_DAMAGE] = {
		desc = "+%s%% critical extra damage for offensive runes",
		name = "Rune Critical Extra Damage"
	},
	[PERK_MELEE_CRITICAL_DAMAGE] = {
		desc = "+%s%% critical extra damage for auto-attacks",
		name = "Auto-Attack Critical Extra Damage"
	},
	[PERK_LIFE_LEECH] = {
		desc = "+%s%% life leech",
		name = "Life Leech"
	},
	[PERK_MANA_LEECH] = {
		desc = "+%s%% mana leech",
		name = "Mana Leech"
	},
	[PERK_LIFE_ON_HIT] = {
		desc = "+%d hit points on hit",
		name = "Life Gain on Hit"
	},
	[PERK_MANA_ON_HIT] = {
		desc = "+%d mana on hit",
		name = "Mana Gain on Hit"
	},
	[PERK_LIFE_ON_KILL] = {
		desc = "+%d hit points on kill",
		name = "Life Gain on Kill"
	},
	[PERK_MANA_ON_KILL] = {
		desc = "+%d mana on kill",
		name = "Mana Gain on Kill"
	},
	[PERK_PERFECT_SHOT] = {
		desc = "+%d damage at range %d",
		name = "Perfect Shot Damage"
	},
	[PERK_HIT_CHANCE] = {
		desc = "+%s%% hit chance",
		name = "Ranged Hit Chance"
	},
	[PERK_ATTACK_RANGE] = {
		desc = "+%d range",
		name = "Attack Range"
	},
	[PERK_MELEE_SKILL_FLAT_DAMAGE] = {
		desc = "+%s%% of your %s as extra damage for auto-attacks",
		name = "Skill Percentage Auto-Attack Damage"
	},
	[PERK_SPELL_SKILL_FLAT_DAMAGE] = {
		desc = "+%s%% of your %s as extra damage for your spells",
		name = "Skill Percentage Spell Damage"
	},
	[PERK_HEALING_SKILL_FLAT_DAMAGE] = {
		desc = "+%s%% of your %s as extra healing for your spells",
		name = "Skill Percentage Spell Healing"
	},
	[PERK_ALPHA_STRIKE] = {
		desc = "+%s%% damage against targets above 95%% hit points",
		name = "Alpha Strike Extra Damage"
	},
	[PERK_OMEGA_STRIKE] = {
		desc = "+%s%% damage against targets below 30%% hit points",
		name = "Omega Strike Extra Damage"
	},
	[PERK_ARMOR_PENETRATION] = {
		desc = "+%s%% armor penetration",
		name = "Armor Penetration"
	},
	[PERK_ELEMENTAL_PIERCE] = {
		desc = "+%s%% %s pierce",
		name = "Elemental Pierce"
	}
}
ElementalCritical_t = {
	[PERK_ELEMENTAL_CRITICAL_CHANCE] = true,
	[PERK_ELEMENTAL_CRITICAL_DAMAGE] = true,
	[PERK_ELEMENTAL_PIERCE] = true
}
FlatDamageBonus_t = {
	[PERK_MELEE_SKILL_FLAT_DAMAGE] = true,
	[PERK_SPELL_SKILL_FLAT_DAMAGE] = true,
	[PERK_HEALING_SKILL_FLAT_DAMAGE] = true,
	[PERK_SKILL_BONUS] = true
}
WeaponStringToCategory = {
	["Weapons: Distance"] = 19,
	["Weapons: Clubs"] = 18,
	["Weapons: Axes"] = 17,
	["Weapons: All"] = 32,
	["Weapons: Wands"] = 21,
	["Weapons: Swords"] = 20,
	["Weapons: Fist"] = 27
}
WeaponCategoryToString = {
	[18] = "Weapons: Clubs",
	[32] = "Weapons: All",
	[27] = "Weapons: Fist",
	[17] = "Weapons: Axes",
	[19] = "Weapons: Distance",
	[20] = "Weapons: Swords",
	[21] = "Weapons: Wands"
}
PercentageTypes = {
	PERK_HIT_CHANCE,
	PERK_SPELL_AUGMENT,
	PERK_MELEE_CRITICAL_DAMAGE,
	PERK_SPELL_SKILL_FLAT_DAMAGE,
	PERK_MELEE_SKILL_FLAT_DAMAGE,
	PERK_HEALING_SKILL_FLAT_DAMAGE,
	PERK_ALPHA_STRIKE,
	PERK_OMEGA_STRIKE,
	PERK_ARMOR_PENETRATION,
	PERK_ELEMENTAL_CRITICAL_DAMAGE
}
UnknownCategories = {
	[WEAPON_AXE] = MarketCategory.Axes,
	[WEAPON_BOW] = MarketCategory.DistanceWeapons,
	[WEAPON_CLUB] = MarketCategory.Clubs,
	[WEAPON_FIST] = MarketCategory.FistWeapons,
	[WEAPON_SWORD] = MarketCategory.Swords,
	[WEAPON_THROW] = MarketCategory.DistanceWeapons,
	[WEAPON_WANDROD] = MarketCategory.WandsRods,
	[WEAPON_CROSSBOW] = MarketCategory.DistanceWeapons
}

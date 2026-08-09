MarketCategory = {
	Containers = 4,
	Decoration = 5,
	Food = 6,
	WeaponsAll = 32,
	Custom = 250,
	MetaWeapons = 255,
	Unknown3 = 28,
	FistWeapons = 27,
	SoulCore = 26,
	Quivers = 25,
	CreatureProducs = 24,
	TibiaCoins = 23,
	PremiumScrolls = 22,
	WandsRods = 21,
	Swords = 20,
	DistanceWeapons = 19,
	Clubs = 18,
	Axes = 17,
	Ammunition = 16,
	Valuables = 15,
	Tools = 14,
	Shields = 13,
	Runes = 12,
	Rings = 11,
	Potions = 10,
	Others = 9,
	Legs = 8,
	HelmetsHats = 7,
	Unassigned = 31,
	Gold = 30,
	Unknown4 = 29,
	Boots = 3,
	Amulets = 2,
	Armors = 1,
	All = 0
}
MarketCategory.First = MarketCategory.Armors
MarketCategory.Last = MarketCategory.Unassigned
CustomMarketCategory = {
	Coins = 5,
	ItemChests = 4,
	Backpacks = 3,
	Mounts = 2,
	Auras = 1,
	None = 0,
	Others = 23,
	Containers = 10,
	Pedestal = 22,
	Trophy = 21,
	Outfits = 20,
	Thrones = 19,
	RewardChests = 18,
	Orbs = 17,
	Mailboxes = 16,
	Lockers = 15,
	ImbuingShrines = 14,
	Dustbins = 13,
	Dummies = 12,
	RewardShrines = 11,
	Sparkles = 9,
	RubiniToys = 8,
	InfluencerDolls = 7,
	InfiniteFoods = 6
}
CustomMarketCategory.First = CustomMarketCategory.Auras
CustomMarketCategory.Last = CustomMarketCategory.Others
MarketDetailNames = {
	"Armor: ",
	"Attack: ",
	"Capacity: ",
	"Defence: ",
	"Description: ",
	"Expires after: ",
	"Protection: ",
	"Minimum Required Level: ",
	"Minimum Required Magic Level: ",
	"Vocations: ",
	"Spell: ",
	"Skill Boost: ",
	"Charges: ",
	"Weapon Type: ",
	"Weight: ",
	"Augments: ",
	"Imbuement Slots: ",
	"Magic Shield Capacity: ",
	"Cleave: ",
	"Damage Reflection: ",
	"Perfect Shot: ",
	"Classification: ",
	"Elemental Bond: ",
	"Mantra: ",
	"Tier: "
}
MarketSellStatus = {
	"cancelled",
	"expired",
	"sold"
}
MarketBuyStatus = {
	"cancelled",
	"expired",
	"bought"
}

function getCoinStepValue(arg_1_0)
	if arg_1_0 == 22118 then
		return 25
	end

	return 1
end

function getCoinMultiply(arg_2_0)
	if arg_2_0 % 25 == 0 then
		return arg_2_0
	end

	local var_2_0 = math.ceil(arg_2_0 / 25) * 25
	local var_2_1 = math.floor(arg_2_0 / 25) * 25

	if math.abs(var_2_0 - arg_2_0) < math.abs(var_2_1 - arg_2_0) then
		return var_2_0
	else
		return var_2_1
	end
end

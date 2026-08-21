-- Arvore no formato da loja do RubinOT (prints de 2026-08-15):
-- Home | RubinOT Special | Premium Services | Consumables | Bundles |
-- Cosmetics | House | Extras
return {
	rubinot_special = {
		icons = { "r_logo.png" },
		name = "Elysera Special",
		rookgaard = true,
		subclasses = { "Items", "Others", "Sparks", "Tokens", "Tools" },
	},
	premium_services = {
		icons = { "Category_PremiumTime.png" },
		name = "Premium Services",
		rookgaard = true,
		subclasses = { "VIP Account", "XP Boost" },
	},
	consumables = {
		icons = { "Category_Consumables.png" },
		name = "Consumables",
		rookgaard = true,
		subclasses = { "Blessings", "Casks", "Exercise Weapons", "Kegs", "Potions", "Runes" },
	},
	cosmetics = {
		icons = { "Category_Cosmetics.png" },
		name = "Cosmetics",
		rookgaard = true,
		subclasses = { "Exclusive Outfits", "Exclusive Mounts", "Mounts", "Outfits" },
	},
	house = {
		icons = { "Category_HouseTools.png" },
		name = "House",
		rookgaard = true,
		subclasses = {
			"Decorations",
			"Furniture",
			"Upgrades",
			"Hirelings",
			"Hirelings Dresses",
			-- House Items do RubinOT (gen_rubinot_house_tabs.py)
			"Containers",
			"Daily Rewards",
			"Dummies",
			"Dustbins",
			"Imbuing Shrines",
			"Lockers",
			"Mailboxes",
			"Orbs",
			"Pedestals",
			"House Others",
			"Reward Chests",
			"Thrones",
		},
	},
	extras = {
		icons = { "Category_Extras.png" },
		name = "Extras",
		rookgaard = true,
		subclasses = { "Extra Services", "Useful Things" },
	},
}

-- Arvore no formato da loja do RubinOT (prints de 2026-08-15):
-- Home | RubinOT Special | Premium Services | Consumables | House Customs |
-- Cosmetics | House | Extras
return {
	rubinot_special = {
		-- o "R" deles virou o "E" da Elysera (tools/branding/make_store_logo.py)
		icons = { "e_logo.png" },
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
	house_customs = {
		icons = { "Category_Bundles.png" },
		name = "House Customs",
		rookgaard = true,
		-- as tabs de House Items do RubinOT (gen_rubinot_house_tabs.py) moraram
		-- em House ate 2026-08-22; sairam de la para nao afogar as abas oficiais
		subclasses = {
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
		},
	},
	extras = {
		icons = { "Category_Extras.png" },
		name = "Extras",
		rookgaard = true,
		subclasses = { "Extra Services", "Useful Things" },
	},
}

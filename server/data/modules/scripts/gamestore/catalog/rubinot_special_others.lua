-- RubinOT Special > Others (precos dos prints da loja deles, 2026-08-15).
-- Exalted Dust nao existe como item no Canary: OFFER_TYPE_FORGE_DUST credita o
-- recurso do forge direto (processForgeDustPurchase).
return {
	icons = { "Category_ItemsG.png" },
	name = "Others",
	parent = "RubinOT Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Dust.png" },
			name = "Exalted Dust",
			price = 4,
			count = 1,
			description = "{character}\n{activated}\n{info} adds 1 exalted dust to your Forge supplies\n{info} cannot exceed your maximum dust capacity",
			type = GameStore.OfferTypes.OFFER_TYPE_FORGE_DUST,
		},
		{
			icons = { "Dust.png" },
			name = "Exalted Dust",
			price = 40,
			count = 10,
			description = "{character}\n{activated}\n{info} adds 10 exalted dust to your Forge supplies\n{info} cannot exceed your maximum dust capacity",
			type = GameStore.OfferTypes.OFFER_TYPE_FORGE_DUST,
		},
		{
			icons = { "Exalted_Core.png" },
			name = "Exalted Core",
			price = 100,
			itemtype = 37110,
			count = 1,
			description = "{character}\n{storeinbox}\n{info} used in the Exaltation Forge",
			type = GameStore.OfferTypes.OFFER_TYPE_STACKABLE,
		},
	},
}

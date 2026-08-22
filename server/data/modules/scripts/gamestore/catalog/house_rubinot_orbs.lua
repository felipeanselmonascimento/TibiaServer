-- Gerado por tools/store/gen_rubinot_house_tabs.py — House Items do RubinOT
-- (wiki.rubinot.com). ATENCAO: itemtype e PLACEHOLDER oficial ate o port dos
-- itens custom (ver tools/rubinot_items/ e add_rubinot_items.py).
return {
	icons = { "Category_HouseRubinot_Orbs.png" },
	name = "Orbs",
	parent = "House Customs",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Crimsonevil_Prestige_Orb.png" },
			name = "Crimsonevil Prestige Orb",
			price = 150,
			itemtype = 55131,
			count = 1,
			description = "<i>Part of the 2025 Halloween event.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Draconic_Prestige_Orb.png" },
			name = "Draconic Prestige Orb",
			price = 150,
			itemtype = 55070,
			count = 1,
			description = "<i>Obtained as a Deluxe reward from Season 02 of the Battle Pass.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Spectral_Prestige_Orb.png" },
			name = "Spectral Prestige Orb",
			price = 150,
			itemtype = 55136,
			count = 1,
			description = "<i>Part of the 2026 Birthday event.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
	},
}

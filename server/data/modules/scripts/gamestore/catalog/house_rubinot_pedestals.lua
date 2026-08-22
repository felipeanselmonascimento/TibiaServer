-- Gerado por tools/store/gen_rubinot_house_tabs.py — House Items do RubinOT
-- (wiki.rubinot.com). ATENCAO: itemtype e PLACEHOLDER oficial ate o port dos
-- itens custom (ver tools/rubinot_items/ e add_rubinot_items.py).
return {
	icons = { "Category_HouseRubinot_Pedestals.png" },
	name = "Pedestals",
	parent = "House Customs",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Crimsonevil_Pedestal.png" },
			name = "Crimsonevil Pedestal",
			price = 150,
			itemtype = 55132,
			count = 1,
			description = "<i>Part of the 2025 Halloween event.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Luminous_Pedestal.png" },
			name = "Luminous Pedestal",
			price = 150,
			itemtype = 54336,
			count = 1,
			description = "<i>Part of the fourth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Lunar_Pedestal.png" },
			name = "Lunar Pedestal",
			price = 150,
			itemtype = 54960,
			count = 1,
			description = "<i>Part of the 2026 Birthday event.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Nightfall_Pedestal.png" },
			name = "Nightfall Pedestal",
			price = 150,
			itemtype = 54337,
			count = 1,
			description = "<i>Part of the fourth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Solzarith_Pedestal.png" },
			name = "Sol'zarith Pedestal",
			price = 150,
			itemtype = 54858,
			count = 1,
			description = "<i>Part of the sixth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
	},
}

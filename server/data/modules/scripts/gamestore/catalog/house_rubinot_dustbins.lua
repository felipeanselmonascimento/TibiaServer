-- Gerado por tools/store/gen_rubinot_house_tabs.py — House Items do RubinOT
-- (wiki.rubinot.com). ATENCAO: itemtype e PLACEHOLDER oficial ate o port dos
-- itens custom (ver tools/rubinot_items/ e add_rubinot_items.py).
return {
	icons = { "Category_HouseRubinot_Dustbins.png" },
	name = "Dustbins",
	parent = "House Customs",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Cosmic_Dustbin.png" },
			name = "Cosmic Dustbin",
			price = 100,
			itemtype = 54980,
			count = 1,
			description = "<i>Part of the seventh season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Elysara_Dustbin.png" },
			name = "Elysara Dustbin",
			price = 100,
			itemtype = 54373,
			count = 1,
			description = "<i>Part of the fifth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Treeshade_Dustbin.png" },
			name = "Treeshade Dustbin",
			price = 100,
			itemtype = 55109,
			count = 1,
			description = "<i>Part of the fifth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Voidcaster_Dustbin.png" },
			name = "Voidcaster Dustbin",
			price = 100,
			itemtype = 55107,
			count = 1,
			description = "<i>Part of the fifth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
		{
			icons = { "Voltbringer_Dustbin.png" },
			name = "Voltbringer Dustbin",
			price = 100,
			itemtype = 55108,
			count = 1,
			description = "<i>Part of the fifth season of the drop system.</i>\n\n{house}\n{box}\n{storeinbox}\n{backtoinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_HOUSE,
		},
	},
}

-- RubinOT Special > Items (precos dos prints da loja deles, 2026-08-15).
-- PENDENTES (itens custom deles, sem entrada no nosso items.xml/appearances):
--   Mystic Bag (1x 160 / 5x 800) e Roulette Coin (1x 95 / 5x 475)
return {
	icons = { "Category_Items.png" },
	name = "Items",
	parent = "RubinOT Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Supreme_Cube.png" },
			name = "Supreme Cube",
			price = 390,
			itemtype = 31633,
			count = 1,
			description = "{character}\n{storeinbox}\n{useicon} use it to teleport to your home temple\n{info} can also refill exercise weapons",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Gold_Pouch.png" },
			name = "Loot Pouch",
			price = 390,
			itemtype = 23721,
			count = 1,
			description = "<i>Carries as many gold, platinum or crystal coins as your capacity allows, however, no other items.</i>\n\n{character}\n{storeinbox}\n{once}\n{useicon} use it to open it",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM_UNIQUE,
		},
	},
}

-- PROMO 1a SEMANA (2026-08-27): precos ZERADOS de proposito, e TEMPORARIO --
-- os cosmeticos (outfits + montarias) e a Loot Pouch saem de graca na semana
-- de estreia. Depois disso o Felipe vai passar os valores reais; ate la nao
-- tome `price = 0` como definitivo. Reverter = restaurar os precos anteriores
-- (git log deste arquivo) e `docker restart otbr-server-1`.
-- RubinOT Special > Items (precos dos prints da loja deles, 2026-08-15).
-- Mystic Bag e Roulette Coin sao custom portados do dat deles
-- (tools/add_rubinot_items.py --id 61607 61608; ids nossos no map.json).
return {
	icons = { "Category_Items.png" },
	name = "Items",
	parent = "Elysera Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Supreme_Cube.png" },
			name = "Supreme Cube",
			price = 390,
			itemtype = 31633,
			count = 1,
			description = "{character}\n{storeinbox}\n{useicon} use it to teleport to your home temple (2 hours cooldown, not usable while in a fight)\n{info} use an exercise weapon on the cube to refill its charges - this consumes the cube",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "RubiniPouch.png" },
			name = "Mystic Bag",
			price = 160,
			itemtype = 55003,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{info} when opening this bag, you can find any item in the game, include bosses\n{info} you will only find items for conventional use, don't expect a ferumbras' hat\n{info} (except 'uniques' ex. golden helmet)",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "RubiniPouch.png" },
			name = "Mystic Bag",
			price = 800,
			itemtype = 55003,
			count = 5,
			movable = true,
			description = "{character}\n{storeinbox}\n{info} when opening this bag, you can find any item in the game, include bosses\n{info} you will only find items for conventional use, don't expect a ferumbras' hat\n{info} (except 'uniques' ex. golden helmet)",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "RubiniPouch.png" },
			name = "Roulette Coin",
			price = 95,
			itemtype = 54270,
			count = 1,
			description = "{character}\n{storeinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "RubiniPouch.png" },
			name = "Roulette Coin",
			price = 475,
			itemtype = 54270,
			count = 5,
			description = "{character}\n{storeinbox}",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Gold_Pouch.png" },
			name = "Loot Pouch",
			price = 0,
			itemtype = 23721,
			count = 1,
			description = "{character}\n\n<i>A infinity bag where you can hold items from your auto loot system.</i>\n\nTo use this system, configure your Quick Loot list and enable the event through the item menu",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM_UNIQUE,
		},
	},
}

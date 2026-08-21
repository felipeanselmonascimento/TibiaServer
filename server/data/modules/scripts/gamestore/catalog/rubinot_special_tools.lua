-- RubinOT Special > Tools (precos dos prints da loja deles, 2026-08-15).
-- `movable = true` em todos: sem isso o Player:addItemStoreInbox carimba
-- ITEM_ATTRIBUTE_STORE + dono e o item fica preso na Store Inbox (so sai para
-- depot ou chao de casa propria). Pior que o incomodo de arrastar: pilha
-- carimbada NAO empilha com a que voce loota (Item::equals compara isStoreItem
-- e ownerId), nao pode ser anunciada no Market e nao pode ser trocada com outro
-- jogador -- justamente o que se faz com token e ferramenta.
return {
	icons = { "Category_Utilities.png" },
	name = "Tools",
	parent = "Elysera Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Whacking_Driller_of_Fate.png" },
			name = "Whacking Driller of Fate",
			price = 140,
			itemtype = 9598,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{useicon} use it to mine, squeeze juice and pick holes",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Squeezing_Gear_of_Girlpower.png" },
			name = "Squeezing Gear of Girlpower",
			price = 140,
			itemtype = 9596,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{useicon} use it to mine, squeeze juice and pick holes",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Sneaky_Stabber_of_Eliteness.png" },
			name = "Sneaky Stabber of Eliteness",
			price = 140,
			itemtype = 9594,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{useicon} use it to mine, squeeze juice and pick holes",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Blessed_Wooden_Stake.png" },
			name = "Blessed Wooden Stake",
			price = 90,
			itemtype = 5942,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{useicon} use it on vampires and demons to obtain dust",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
		{
			icons = { "Obsidian_Knife.png" },
			name = "Obsidian Knife",
			price = 90,
			itemtype = 5908,
			count = 1,
			movable = true,
			description = "{character}\n{storeinbox}\n{useicon} use it to skin creatures",
			type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
		},
	},
}

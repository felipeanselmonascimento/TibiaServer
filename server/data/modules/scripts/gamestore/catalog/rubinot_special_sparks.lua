-- RubinOT Special > Sparks — os 16 Sparkles (160 cada, prints de 2026-08-15).
-- Itens custom portados do dat deles (tools/add_rubinot_items.py --id 61625..61640);
-- ids nossos em tools/rubinot_items/map.json, entradas no items.xml.
local price = 160
local description = "{character}\n{storeinbox}"

local sparkles = {
	{ "Mystic Sparkles (green)", 54284 },
	{ "Mystic Sparkles (blue)", 54283 },
	{ "Mystic Sparkles (red)", 54285 },
	{ "Mystic Sparkles (yellow)", 54282 },
	{ "Magical Sparkles (yellow)", 54273 },
	{ "Magical Sparkles (blue)", 54274 },
	{ "Magical Sparkles (green)", 55004 },
	{ "Magical Sparkles (red)", 54275 },
	{ "Divine Sparkles (blue)", 54280 },
	{ "Divine Sparkles (green)", 55006 },
	{ "Divine Sparkles (red)", 54281 },
	{ "Divine Sparkles (yellow)", 54279 },
	{ "Special Sparkles (green)", 55005 },
	{ "Special Sparkles (yellow)", 54276 },
	{ "Special Sparkles (blue)", 54277 },
	{ "Special Sparkles (red)", 54278 },
}

local offers = {}
for _, sparkle in ipairs(sparkles) do
	offers[#offers + 1] = {
		icons = { "spark.png" },
		name = sparkle[1],
		price = price,
		itemtype = sparkle[2],
		count = 1,
		-- Sem isto o addItemStoreInbox carimba ITEM_ATTRIBUTE_STORE + dono no
		-- item, e o checkMoveItemToCylinder so deixa ele sair da Store Inbox
		-- para depot ou para o chao de uma casa PROPRIA -- na mochila, nunca.
		-- Sparkle e enfeite solto (flag `take` no appearances, sem `unmove`):
		-- tem que andar como qualquer item.
		movable = true,
		description = description,
		type = GameStore.OfferTypes.OFFER_TYPE_ITEM,
	}
end

return {
	icons = { "spark.png" },
	name = "Sparks",
	parent = "Elysera Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = offers,
}

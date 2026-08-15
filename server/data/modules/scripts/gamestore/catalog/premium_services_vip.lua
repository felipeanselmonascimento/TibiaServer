-- Premium Services > VIP Account (precos dos prints da loja do RubinOT,
-- 2026-08-15). "VIP" aqui = premium time do Canary (processPremiumPurchase:
-- dias = id - 3000). O "+ 1 Loyalty Point" do 30 dias deles ficou de fora:
-- nao temos sistema de loyalty.
local description =
	"<i>Enhance your gaming experience by gaining additional abilities and advantages:</i>\n\n&#8226; access to Premium areas\n&#8226; use Tibia's transport system (ships, carpet)\n&#8226; more spells\n&#8226; rent houses\n&#8226; found guilds\n&#8226; offline training\n&#8226; larger depots\n&#8226; and many more\n\n{usablebyallicon} valid for all characters on this account\n{activated}"

return {
	icons = { "Category_PremiumTime.png" },
	name = "VIP Account",
	parent = "Premium Services",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Premium_Time_180.png" },
			name = "30 Days of VIP Account",
			price = 290,
			id = 3030,
			validUntil = 30,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
		{
			icons = { "Premium_Time_90.png" },
			name = "15 Days of VIP Account",
			price = 160,
			id = 3015,
			validUntil = 15,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
		{
			icons = { "Premium_Time_30.png" },
			name = "7 Days of VIP Account",
			price = 90,
			id = 3007,
			validUntil = 7,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
	},
}

-- Premium Services > VIP Account (precos dos prints da loja do RubinOT,
-- 2026-08-15). "VIP" aqui = premium time do Canary (processPremiumPurchase:
-- dias = id - 3000). Bonus (2026-08-16, print do RubinOT): +10% XP
-- (vipBonusExp no config-overrides), +10% exercise speed
-- (exercise_training_weapons.lua) e regen 10 hp/20 mana por 3 s
-- (creaturescripts/custom/vip_bonus.lua). Ficaram de fora ate' os sistemas
-- existirem: "+ 1 Loyalty Point" (sem loyalty) e benevolent mounts.
local description =
	"<i>Enhance your gaming experience by gaining additional abilities and advantages:</i>\n\n{info} +10% monster experience\n{info} +10% exercise weapon speed\n{info} 10 health each 3 seconds\n{info} 20 mana each 3 seconds\n{info} access to Premium areas, more spells, rent houses, found guilds, offline training and many more\n\n{usablebyallicon} valid for all characters on this account\n{activated}"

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

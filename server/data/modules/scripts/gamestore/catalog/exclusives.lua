-- Categoria custom (port RubinOT): outfits/mounts exclusivos ja instalados no
-- nosso appearances (ver tools/outfits/ e tools/mounts/).
--
-- ATENCAO: os PRECOS sao placeholder no padrao oficial (870) ate o Felipe
-- passar os valores reais da loja do RubinOT. Os icons dos offers nao sao
-- usados pelo client para outfit/mount (ele renderiza o sprite vivo), mas o
-- catalog_loader exige a lista nao-vazia.

local description = "{character}\n{info} colours can be changed using the Outfit dialog\n{info} includes basic outfit and 2 addons which can be selected individually"
local mountDescription = "{character}\n{speedboost}"

return {
	icons = { "Category_Cosmetics.png" },
	name = "Exclusives",
	parent = "Cosmetics",
	rookgaard = true,
	state = GameStore.States.STATE_NEW,
	offers = {
		{
			icons = { "Outfit_Default.png" },
			name = "Full Assassin Fire Outfit",
			price = 870,
			sexId = { male = 2689, female = 2690 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
			state = GameStore.States.STATE_NEW,
			home = true,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Special Hunter Energy Outfit",
			price = 870,
			sexId = { male = 2628, female = 2629 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
			state = GameStore.States.STATE_NEW,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Abyssal Archmage Outfit",
			price = 870,
			sexId = { male = 2516, female = 2524 },
			addon = 3,
			description = description .. "\n\n<i>The male outfit is the Abyssal Archmage; the female counterpart is the Illuminated Witch.</i>",
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Darkness Sentinel Outfit",
			price = 870,
			sexId = { male = 2518, female = 2523 },
			addon = 3,
			description = description .. "\n\n<i>The male outfit is the Darkness Sentinel; the female counterpart is the Celestial Protector.</i>",
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Flamebringer Outfit",
			price = 870,
			sexId = { male = 2606, female = 2607 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Frostbringer Outfit",
			price = 870,
			sexId = { male = 2604, female = 2605 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Saintblade Outfit",
			price = 870,
			sexId = { male = 2665, female = 2666 },
			addon = 3,
			description = description .. "\n\n<i>The male outfit is the Saintblade; the female counterpart is the Saintbloom.</i>",
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Eclipse Priest (Paladin) Outfit",
			price = 870,
			sexId = { male = 2718, female = 2719 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Eclipse Priest (Sorcerer/Druid) Outfit",
			price = 870,
			sexId = { male = 2720, female = 2721 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Eclipse Priest (Knight) Outfit",
			price = 870,
			sexId = { male = 2722, female = 2723 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Outfit_Default.png" },
			name = "Full Eclipse Priest (Monk) Outfit",
			price = 870,
			sexId = { male = 2724, female = 2725 },
			addon = 3,
			description = description,
			type = GameStore.OfferTypes.OFFER_TYPE_OUTFIT,
		},
		{
			icons = { "Frozen_Vulpes.png" },
			name = "Frozen Vulpes",
			price = 870,
			id = 300, -- mounts.xml
			description = mountDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_MOUNT,
			state = GameStore.States.STATE_NEW,
			home = true,
		},
	},
}

-- Categoria custom (port RubinOT): as montarias exclusivas ja instaladas no
-- nosso appearances (ver tools/mounts/). Irma da `exclusives_outfits.lua` -- as
-- duas abas foram separadas a pedido do Felipe.
--
-- ATENCAO: os PRECOS sao placeholder no padrao oficial (870) ate o Felipe
-- passar os valores reais da loja do RubinOT. O icon do offer nao e usado pelo
-- client para mount (ele renderiza o sprite vivo), mas o catalog_loader exige a
-- lista nao-vazia.

local mountDescription = "{character}\n{speedboost}"

return {
	icons = { "Category_Mounts.png" },
	name = "Exclusive Mounts",
	parent = "Cosmetics",
	rookgaard = true,
	state = GameStore.States.STATE_NEW,
	offers = {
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

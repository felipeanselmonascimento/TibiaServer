-- PROMO 1a SEMANA (2026-08-27): precos ZERADOS de proposito, e TEMPORARIO --
-- os cosmeticos (outfits + montarias) e a Loot Pouch saem de graca na semana
-- de estreia. Depois disso o Felipe vai passar os valores reais; ate la nao
-- tome `price = 0` como definitivo. Reverter = restaurar os precos anteriores
-- (git log deste arquivo) e `docker restart otbr-server-1`.
-- Categoria custom (port RubinOT): as montarias exclusivas ja instaladas no
-- nosso appearances (ver tools/mounts/). Irma da `exclusives_outfits.lua` -- as
-- duas abas foram separadas a pedido do Felipe.
--
-- ARMADILHA: o `id` daqui e o do mounts.xml, e no Canary ele e uint8_t
-- (Mounts::loadFromXml faz static_cast<uint8_t>). Id acima de 255 vira outro
-- mount por truncamento -- 300 virava 44 (Azudocus) e a loja mostrava a arte
-- dele. Os oficiais vao ate 236, entao so sobram 237..255 para os custom.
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
			price = 0,
			id = 237, -- mounts.xml (o id interno e uint8_t no Canary -- ver comentario no topo)
			description = mountDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_MOUNT,
			state = GameStore.States.STATE_NEW,
			home = true,
		},
	},
}

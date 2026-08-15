-- RubinOT Special > Sparks — os 16 Sparkles (Mystic/Magical/Divine/Special em
-- green/blue/red/yellow, 160 cada nos prints de 2026-08-15) sao itens CUSTOM do
-- RubinOT: ainda nao existem no nosso items.xml/appearances. A categoria fica
-- registrada (arvore igual a deles) e vazia ate o port dos itens
-- (pipeline: tools/add_rubinot_items.py + entrada no items.xml).
return {
	icons = { "spark.png" },
	name = "Sparks",
	parent = "RubinOT Special",
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {},
}

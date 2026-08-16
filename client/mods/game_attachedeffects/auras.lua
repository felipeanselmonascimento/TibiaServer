-- Auras da Customize Character (arte portada do RubinOT por tools/auras/add_aura.py).
-- ARQUIVO GERADO — reinstalar as auras reescreve este arquivo.
--
-- O id do registro TEM que ser o proprio id do attachedeffects.xml: o Canary
-- entrega a aura pelo canal de attached effect (0x34/0x35 e a lista do
-- AddCreature) usando o id cru do XML — o campo lookAura do outfit so alimenta
-- a janela. Por isso os ids 1..N ficam reservados para aura (os registros demo
-- do mehah em effects.lua foram removidos).

g_attachedEffects.registerByThing(1, "Ember Wisps", 2764, ThingCategoryCreature)
g_attachedEffects.registerByThing(2, "Blazing Core", 2765, ThingCategoryCreature)
g_attachedEffects.registerByThing(3, "Verdant Motes", 2766, ThingCategoryCreature)
g_attachedEffects.registerByThing(4, "Pale Feather", 2767, ThingCategoryCreature)
g_attachedEffects.registerByThing(5, "Golden Trail", 2557, ThingCategoryCreature)
g_attachedEffects.registerByThing(6, "Crimson Swarm", 2642, ThingCategoryCreature)
g_attachedEffects.registerByThing(7, "Frost Shards", 2669, ThingCategoryCreature)
g_attachedEffects.registerByThing(8, "Arcane Bloom", 2727, ThingCategoryCreature)

-- Auras da Customize Character (arte portada do RubinOT por tools/auras/add_aura.py).
-- ARQUIVO GERADO — reinstalar as auras reescreve este arquivo.
--
-- O id do registro TEM que ser o proprio id do attachedeffects.xml: o Canary
-- entrega a aura pelo canal de attached effect (0x34/0x35 e a lista do
-- AddCreature) usando o id cru do XML — o campo lookAura do outfit so alimenta
-- a janela. Por isso os ids 1..N ficam reservados para aura (os registros demo
-- do mehah em effects.lua foram removidos).
--
-- setOnTop(true): no engine do RubinOT a aura do personagem e desenhada DEPOIS
-- do outfit (na frente) — lido do Creature::internalDraw do rubinot_dx.exe.
-- setOffset: o displacement (attr 25) do thing deles, com sinal — o desenhador
-- subtrai do dest, igualzinho ao offset do AttachedEffect daqui.

local aura1 = g_attachedEffects.registerByThing(1, "Ember Wisps", 3001, ThingCategoryCreature)
aura1:setOnTop(true)
aura1:setOffset(-7, -5)
local aura2 = g_attachedEffects.registerByThing(2, "Blazing Core", 3002, ThingCategoryCreature)
aura2:setOnTop(true)
aura2:setOffset(-7, -5)
local aura3 = g_attachedEffects.registerByThing(3, "Verdant Motes", 3003, ThingCategoryCreature)
aura3:setOnTop(true)
aura3:setOffset(-5, -5)
local aura4 = g_attachedEffects.registerByThing(4, "Pale Feather", 3004, ThingCategoryCreature)
aura4:setOnTop(true)
aura4:setOffset(-5, -5)
local aura5 = g_attachedEffects.registerByThing(5, "Golden Trail", 3005, ThingCategoryCreature)
aura5:setOnTop(true)
local aura6 = g_attachedEffects.registerByThing(6, "Crimson Swarm", 3006, ThingCategoryCreature)
aura6:setOnTop(true)
aura6:setOffset(-24, -21)
local aura7 = g_attachedEffects.registerByThing(7, "Frost Shards", 3007, ThingCategoryCreature)
aura7:setOnTop(true)
aura7:setOffset(-40, -40)
local aura8 = g_attachedEffects.registerByThing(8, "Arcane Bloom", 3008, ThingCategoryCreature)
aura8:setOnTop(true)
aura8:setOffset(-31, -30)

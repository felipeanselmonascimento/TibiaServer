-- Lesser Mystic Repulse: a gemea fraca da Mystic Repulse, do update 15.12
-- (Newhaven). O Canary 3.6.1 nao a trouxe; os numeros vem do Magical Archive
-- oficial (extraido do client do RubinOT): base power 25, level 6, mana 30,
-- cooldown 20 s, free, autoUnlock (libera pelo level, sem shrine — a cheia
-- exige o Shrine of Respect). Formula e efeitos identicos aos da
-- mystic_repulse.lua, que e a referencia calibrada.
local SPELL_BASE_POWER = 25

local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_BLOW_WHITE)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)
combat:setParameter(COMBAT_PARAM_USECHARGES, 1)

function onGetFormulaValues(player, skill, attack, factor)
	local damageHealing = player:calculateFlatDamageHealing()

	local damage = SPELL_BASE_POWER * (skill / 100) * (attack / 10) + damageHealing

	local min = damage - (damage / 10)
	local max = damage + (damage / 10)

	return min, max
end

combat:setCallback(CALLBACK_PARAM_SKILLVALUE, "onGetFormulaValues")

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	return combat:execute(creature, var)
end

spell:group("attack")
spell:id(300)
spell:name("Lesser Mystic Repulse")
spell:words("exori infir amp pug")
spell:castSound(SOUND_EFFECT_TYPE_SPELL_OR_RUNE)
spell:impactSound(SOUND_EFFECT_TYPE_SPELL_WHIRLWIND_THROW)
spell:level(6)
spell:mana(30)
spell:isPremium(false)
spell:range(7)
spell:needTarget(true)
spell:blockWalls(true)
spell:cooldown(20 * 1000)
spell:groupCooldown(2 * 1000)
spell:monkSpellType(MonkSpell_Builder)
spell:vocation("monk;true", "exalted monk;true")
spell:register()

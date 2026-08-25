local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	-- 17512 = lightest magic missile rune (level 1, a do Dawnport/15.12);
	-- o stock conjurava 3174, a light magic missile rune normal, que so level 15+ usa
	return creature:conjureItem(3147, 17512, 10, CONST_ME_MAGIC_BLUE)
end

spell:name("Lightest Magic Missile")
spell:words("adori dis min vis")
spell:group("support")
spell:vocation("none")
spell:cooldown(2 * 1000)
spell:groupCooldown(2 * 1000)
spell:level(1)
spell:mana(5)
spell:soul(0)

spell:register()

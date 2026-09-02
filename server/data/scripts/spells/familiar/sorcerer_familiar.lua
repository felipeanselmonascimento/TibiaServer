local spell = Spell("instant")
local spellId = 196

function spell.onCastSpell(player, variant)
	-- Between the Lines Quest (SU2025): com o familiar preso no Book World (pagina C
	-- devolvida ao livro do castelo) o feitico fica bloqueado ate o resgate.
	local btl = Storage.Quest.U15_10.BetweenTheLines
	if player:getStorageValue(btl.Pages) >= 5 and player:getStorageValue(btl.Rescued) < 1 then
		player:sendCancelMessage("Your familiar is trapped in the world of the written word. Rescue it first!")
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end
	return player:CreateFamiliarSpell(spellId)
end

spell:group("support")
spell:id(spellId)
spell:name("Summon Sorcerer Familiar")
spell:words("utevo gran res ven")
spell:id(196)
spell:castSound(SOUND_EFFECT_TYPE_SPELL_SUMMON_SORCERER_FAMILIAR)
spell:level(200)
spell:mana(3000)
spell:cooldown(0) -- calculated in CreateFamiliarSpell
spell:groupCooldown(2 * 1000)

spell:isAggressive(false)
spell:vocation("sorcerer;true", "master sorcerer;true")
spell:register()

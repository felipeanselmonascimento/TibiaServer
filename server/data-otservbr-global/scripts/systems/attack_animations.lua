-- Animacoes de auto-attack melee (port do oficial 15.12 "Newhaven Update").
--
-- A cada golpe basico corpo a corpo o servidor manda ao ATACANTE (so a ele) um
-- magic effect 304..309 na posicao do alvo — a arte oficial do golpe da classe da
-- arma (espada/clava/machado/bastao/laminas/punho, ver attack_animations_data.lua,
-- gerado por tools/gen_attack_anim_data.py). O client escolhe a orientacao do
-- golpe (pattern 3x3 do efeito) pela posicao do jogador em relacao ao alvo, por
-- isso o efeito NAO e broadcast: espectador nao tem como saber de onde veio o
-- golpe e desenharia a arte torta. Ligar/desligar e opcao do client ("Show Melee
-- Attack Animation", chave meleeAttacks — o gate e no desenho, la).
--
-- O gancho e o playerOnCombat do CombatHealthFunc: dispara UMA vez por
-- internalUseWeapon/useFist (cleave dispara por alvo, o que e o desejado).
-- Filtros: so ORIGIN_MELEE/ORIGIN_FIST (fora spell, rune, wand, distancia) e
-- nunca COMBAT_HEALING (leech herda o caster). Reflect de dano melee tambem
-- passa aqui com o refletor como "atacante" — raro e inofensivo, aceito.

local attackAnimations = EventCallback("MeleeAttackAnimations")

function attackAnimations.playerOnCombat(player, target, item, damage)
	if damage.origin ~= ORIGIN_MELEE and damage.origin ~= ORIGIN_FIST then
		return
	end
	if not target or target == player then
		return
	end
	if damage.primary.type == COMBAT_HEALING then
		return
	end

	local effect
	if item then
		effect = AttackAnimations.effectByItemId[item:getId()]
		if not effect then
			-- item custom (RubinOT 546xx etc.) nao esta no appearances oficial:
			-- cai na classe do weaponType do items.xml
			local weaponType = item:getType():getWeaponType()
			if weaponType == WEAPON_SWORD then
				effect = AttackAnimations.EFFECTS.SWORD
			elseif weaponType == WEAPON_CLUB then
				effect = AttackAnimations.EFFECTS.CLUB
			elseif weaponType == WEAPON_AXE then
				effect = AttackAnimations.EFFECTS.AXE
			elseif weaponType == WEAPON_FIST then
				effect = AttackAnimations.EFFECTS.PAIRED
			end
		end
	end
	if not effect then
		effect = AttackAnimations.EFFECTS.FIST -- maos nuas
	end

	target:getPosition():sendMagicEffect(effect, player)
end

attackAnimations:register()

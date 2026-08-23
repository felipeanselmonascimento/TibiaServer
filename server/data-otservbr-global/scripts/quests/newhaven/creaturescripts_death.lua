-- Morte na ilha. Registrado no login (creaturescripts_login.lua), nunca global.
--
-- Sem vocacao o jogador nao tem para onde ir: o templo da town so passa a valer
-- depois que ele escolhe uma classe. Ate la, morreu, acorda na praia.

local newhavenDeath = CreatureEvent("NewhavenDeath")

function newhavenDeath.onDeath(creature, corpse, killer, mostDamage, unjustified, mostDamageUnjustified)
	local player = creature and creature:getPlayer()
	if not player then
		return true
	end

	if player:getVocation():getBaseId() == VOCATION.BASE_ID.NONE and not player:getGroup():getAccess() then
		player:teleportTo(Newhaven.beachPosition)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 1)
	end

	return true
end

newhavenDeath:register()

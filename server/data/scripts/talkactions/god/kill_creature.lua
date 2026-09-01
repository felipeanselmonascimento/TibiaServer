-- /kill <nome> — mata (com morte de verdade: onDeath, loot, bestiario) todos os monstros
-- com esse nome a ate 9 SQMs do god, creditando o god como matador. Feito para os E2E de
-- boss (tools/e2e/run_vladrukh_probe.ps1 -Full): sem isso testar essencia/boss/loot leva
-- uma hora de porrada. Criatura invulneravel nao morre (e reportada).
local killCreature = TalkAction("/kill")

function killCreature.onSay(player, words, param)
	logCommand(player, words, param)
	local name = param:trim():lower()
	if name == "" then
		player:sendCancelMessage("Usage: /kill monsterName")
		return true
	end

	local killed, spared = 0, 0
	local spectators = Game.getSpectators(player:getPosition(), false, false, 9, 9, 9, 9)
	for _, creature in ipairs(spectators) do
		local monster = creature:getMonster()
		if monster and monster:getName():lower() == name then
			local before = monster:getHealth()
			doTargetCombatHealth(player:getId(), monster, COMBAT_PHYSICALDAMAGE, -before * 2, -before * 2, CONST_ME_NONE)
			if monster:isRemoved() or monster:getHealth() <= 0 then
				killed = killed + 1
			else
				spared = spared + 1
			end
		end
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("/kill %s: %d killed, %d survived.", name, killed, spared))
	return true
end

killCreature:separator(" ")
killCreature:groupType("god")
killCreature:register()

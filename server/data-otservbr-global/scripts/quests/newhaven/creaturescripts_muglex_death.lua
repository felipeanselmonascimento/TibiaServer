-- Contador da task do Gustavo (Newhaven Quest, "Protect the Village"): 20
-- Muglex Clan Footman + Assassin somados. O evento vai no monster.events dos
-- DOIS arquivos de monstro (padrao do spike task) — sem isso o jogador aceita
-- a task e o contador nunca sai do zero.
--
-- Sem trava de area: quem tem a storage e morador da ilha (so o Gustavo a
-- liga), e morador nao alcanca os muglex da Dawnport aposentada.

local ALVO = 20

local muglexDeath = CreatureEvent("NewhavenMuglexDeath")

function muglexDeath.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(_creature, player)
		if player:getStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTask) ~= 1 then
			return
		end

		local abates = math.max(player:getStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTaskCount), 0)
		if abates >= ALVO then
			return
		end

		abates = abates + 1
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.MuglexTaskCount, abates)
		if abates == ALVO then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have killed 20 muglex goblins. Report back to Gustavo, The Guard for your reward.")
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have killed %d of 20 muglex goblins.", abates))
		end
	end)
	return true
end

muglexDeath:register()

-- TEMPORARIO (probe do Boss Cooldowns): da 1h de cooldown de Drume ao char de
-- teste no login, pelo caminho oficial (setBossCooldown re-manda o 0xBD).
local zz = CreatureEvent("ZZBossCdSeed")

function zz.onLogin(player)
	if player:getName() == "Rook Noob 2" then
		addEvent(function(pid)
			local p = Player(pid)
			if p then
				p:setBossCooldown("Drume", os.time() + 3600)
			end
		end, 3000, player:getId())
	end
	return true
end

zz:register()

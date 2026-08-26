-- TEMPORARIO (probe E2E da aba Raids): dispara uma raid pelo nome.
-- So responde a contas de teste; remover depois do teste.
local raidtest = TalkAction("!raidtest")

function raidtest.onSay(player, words, param)
	-- guarda: so chars das contas de teste (nome termina em numero)
	if not player:getName():match("%d$") then
		return true
	end
	local name = param and param ~= "" and param or "Zulazza the Corruptor"
	local ret = Game.startRaid(name)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "e2e: startRaid '" .. name .. "' ret=" .. tostring(ret))
	return true
end

raidtest:separator(" ")
raidtest:groupType("normal")
raidtest:register()

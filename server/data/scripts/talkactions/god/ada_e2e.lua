-- Gancho de E2E da The Order of the Stag (15.20), na linha do !imbuetest/(/kill):
-- /adastage beaks  -> missao dos bicos "cumprida na marra" (Harpies=1, Beaks=20,
--                     20x night harpy beak na mochila) — esfolar 20 bicos a 25%
--                     de chance nao cabe num probe
-- /adastage reset  -> zera os storages da quest (comeco limpo para o probe)
local adaStage = TalkAction("/adastage")

function adaStage.onSay(player, words, param)
	logCommand(player, words, param)
	local STAG = Storage.Quest.U15_20.TheOrderOfTheStag
	if param == "beaks" then
		if player:getStorageValue(STAG.Harpies) < 1 then
			player:setStorageValue(STAG.Harpies, 1)
		end
		player:setStorageValue(STAG.Beaks, 20)
		player:addItem(52632, 20)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Ada stage: 20 beaks granted.")
	elseif param == "reset" then
		for _, key in pairs(STAG) do
			player:setStorageValue(key, -1)
		end
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Ada stage: quest storages reset.")
	else
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Usage: /adastage beaks | reset")
	end
	return true
end

adaStage:separator(" ")
adaStage:groupType("god")
adaStage:register()

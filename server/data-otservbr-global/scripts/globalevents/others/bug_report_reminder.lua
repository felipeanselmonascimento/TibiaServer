--[[
	Lembrete de reporte de bug (2026-09-14, pedido do Felipe): a cada hora o servidor avisa
	todo mundo online que da' para reportar pelo botao "Reportar bug" do webclient (janela
	que manda o 0xE6; o Player:onReportBug do data/events grava em
	data/reports/bugs/<nome>/report.txt). MESSAGE_EVENT_ADVANCE = texto branco no centro
	da tela + linha no console, o mesmo canal dos avisos de raid.
]]

local REMINDER = "Encontrou um bug? Clique em Reportar bug (menu do jogo; no celular, em Mais) e conte o que aconteceu. Sua posicao vai junto. Obrigado por ajudar a melhorar Elysera!"

local bugReportReminder = GlobalEvent("BugReportReminder")

function bugReportReminder.onThink(interval)
	if Game.getPlayerCount() > 0 then
		Game.broadcastMessage(REMINDER, MESSAGE_EVENT_ADVANCE)
	end
	return true
end

bugReportReminder:interval(60 * 60 * 1000)
bugReportReminder:register()

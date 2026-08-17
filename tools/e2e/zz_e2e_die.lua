-- TEMPORARIO (probe E2E da janela de morte): mata o proprio personagem.
-- So responde a contas de teste; remover depois do teste.
local e2edie = TalkAction("!e2edie")

function e2edie.onSay(player, words, param)
	-- guarda: so chars das contas de teste (nome termina em numero: "Knight 1",
	-- "Rook Noob 2"...)
	if not player:getName():match("%d$") then
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "e2e: dying now")
	-- changeHealth com hp<=0 agenda o onDeath completo (Game::executeDeath)
	player:addHealth(-player:getHealth())
	return true
end

e2edie:groupType("normal")
e2edie:register()

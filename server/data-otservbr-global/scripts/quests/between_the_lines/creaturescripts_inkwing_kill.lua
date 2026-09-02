-- Between the Lines Quest (Summer Update 2025): matar o Inkwing (a ilustracao de dragao
-- que saiu do livro do Phillip) avanca a missao para "reportar ao Phillip".
local BTL = Storage.Quest.U15_10.BetweenTheLines

local inkwingKill = CreatureEvent("BetweenTheLinesInkwingKill")

function inkwingKill.onKill(creature, target)
	local player = creature:getPlayer()
	if not player or not target:isMonster() or target:getName():lower() ~= "inkwing" then
		return true
	end
	-- vale para todo o grupo que participou e esta no estagio da caca
	local corpse = target:getPosition()
	for _, spectator in ipairs(Game.getSpectators(corpse, false, true, 8, 8, 8, 8)) do
		local member = spectator:getPlayer()
		if member and member:getStorageValue(BTL.Inkwing) == 1 then
			member:setStorageValue(BTL.Inkwing, 2)
			member:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The inkwing dissolves into black puddles. Report back to Phillip in Carlin.")
		end
	end
	return true
end

inkwingKill:register()

local login = CreatureEvent("BetweenTheLinesInkwingLogin")

function login.onLogin(player)
	player:registerEvent("BetweenTheLinesInkwingKill")
	return true
end

login:register()

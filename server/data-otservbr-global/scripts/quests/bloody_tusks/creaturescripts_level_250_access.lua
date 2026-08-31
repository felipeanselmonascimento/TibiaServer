-- Bloody Tusks Quest (Summer Update 2025) no Elysera: a quest de ACESSO e concedida
-- pronta ao chegar no level 250 (decisao do Felipe, 2026-08-31 — mecanica de acesso nao
-- compensa num OT). A hunt fica aberta, o personagem ganha o achievement Bat Person e a
-- questline conta como concluida; a montaria Gloom Maw continua sendo recompensa por
-- matar o Vladrukh (Anaztassja no z11, keyword "reward" quando TheFatherOfVampires == 2).
local BT = Storage.Quest.U15_10.BloodyTusks
local ACCESS_LEVEL = 250

local function grantAccess(player)
	-- barco do Harlow para Vengoth (pre-requisito oficial): vale tambem para quem ja tinha o acesso
	if player:getStorageValue(Storage.Quest.U8_4.BloodBrothers.VengothAccess) < 1 then
		player:setStorageValue(Storage.Quest.U8_4.BloodBrothers.VengothAccess, 1)
	end
	if player:getStorageValue(BT.Questline) >= 2 then
		return false
	end
	for _, key in ipairs({ BT.IntoTheGrave, BT.ThroughTheMist, BT.TheWrathOfTheAncestors, BT.DanceOfDeath, BT.Bloodbath, BT.BreakingIn, BT.IntoTheVampiresLair, BT.TheBloodRitual, BT.FacingTheTrueThreat, BT.TheBellyOfTheBeast }) do
		player:setStorageValue(key, 2)
	end
	if player:getStorageValue(BT.TheFatherOfVampires) < 1 then
		player:setStorageValue(BT.TheFatherOfVampires, 1) -- boss liberado; 2 = morto, 3 = montaria entregue
	end
	player:setStorageValue(BT.Questline, 2)
	player:addAchievement("Bat Person")
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The grave was calling you ... and Anaztassja Moroia already answered in your name. The Norcferatu fortress in Vengoth and its dungeons are open to you. Only Vladrukh himself still awaits.")
	return true
end

local advance = CreatureEvent("BloodyTusksAccessAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL and newLevel >= ACCESS_LEVEL then
		grantAccess(player)
	end
	return true
end

advance:register()

local login = CreatureEvent("BloodyTusksAccessLogin")

function login.onLogin(player)
	player:registerEvent("BloodyTusksAccessAdvance")
	if player:getLevel() >= ACCESS_LEVEL then
		grantAccess(player) -- personagens que ja passaram do 250 antes do script existir
	end
	return true
end

login:register()

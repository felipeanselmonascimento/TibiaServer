-- Between the Lines Quest (Summer Update 2025): missao do Quill para knights —
-- 30 Lion Hydras mortas enquanto a missao esta em andamento.
local BTL = Storage.Quest.U15_10.BetweenTheLines
local TARGET = 30

local lionHydraKill = CreatureEvent("BetweenTheLinesLionHydraKill")

function lionHydraKill.onKill(creature, target)
	local player = creature:getPlayer()
	if not player or not target:isMonster() or target:getName():lower() ~= "lion hydra" then
		return true
	end
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.KNIGHT or player:getStorageValue(BTL.QuillMission) ~= 1 then
		return true
	end

	local kills = math.max(player:getStorageValue(BTL.LionHydraKills), 0) + 1
	player:setStorageValue(BTL.LionHydraKills, kills)
	if kills < TARGET then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Lion hydras defeated: %d/%d.", kills, TARGET))
	elseif kills == TARGET then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have defeated enough lion hydras. Report to Quill.")
	end
	return true
end

lionHydraKill:register()

local login = CreatureEvent("BetweenTheLinesLionHydraLogin")

function login.onLogin(player)
	player:registerEvent("BetweenTheLinesLionHydraKill")
	return true
end

login:register()

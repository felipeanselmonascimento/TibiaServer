-- The Order of the Stag (15.20): a praga das Night Harpies. Como no oficial, elas
-- so aparecem DE NOITE, em levas (raid), nos arredores da Stag Bastion — nao ha
-- spawn fixo. A checagem roda a cada 5 min: com a janela ativa (kv global) e noite
-- no relogio de Tibia, cai uma leva; a janela abre por sorteio (~15% por checagem
-- noturna, no minimo 3 h entre raids) e dura 30 min.
-- /adaraid (god) forca a janela e uma leva imediata — e o gancho do E2E.

local SPOTS = {
	Position(33846, 32161, 7),
	Position(33862, 32170, 7),
	Position(33880, 32160, 7),
	Position(33871, 32133, 7),
	Position(33888, 32200, 7),
	Position(33856, 32212, 7),
}

local function harpyKv()
	return kv.scoped("ada-harpy-raid")
end

local function spawnWave()
	local count = 0
	for _, pos in ipairs(SPOTS) do
		local monster = Game.createMonster("Night Harpy", pos, true, true)
		if monster then
			pos:sendMagicEffect(CONST_ME_TELEPORT)
			count = count + 1
		end
	end
	if count > 0 then
		Game.broadcastMessage("Night harpies swarm down on the Isle of Ada!", MESSAGE_EVENT_ADVANCE)
	end
	return count
end

local raid = GlobalEvent("stag.nightHarpyRaid")
function raid.onThink(interval)
	local store = harpyKv()
	local now = os.time()
	local untilTs = store:get("until") or 0
	if now < untilTs then
		if getTibiaTimerDayOrNight() == "night" then
			spawnWave()
		end
		return true
	end
	if getTibiaTimerDayOrNight() ~= "night" then
		return true
	end
	local nextRoll = store:get("cooldown") or 0
	if now < nextRoll then
		return true
	end
	if math.random(100) <= 15 then
		store:set("until", now + 30 * 60)
		store:set("cooldown", now + 3 * 60 * 60)
		spawnWave()
	end
	return true
end
raid:interval(5 * 60 * 1000)
raid:register()

-- gancho de teste/GM: força a janela e uma leva na hora
local force = TalkAction("/adaraid")
function force.onSay(player, words, param)
	local store = harpyKv()
	if param == "off" then
		store:set("until", 0)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Night harpy raid window closed.")
		return true
	end
	store:set("until", os.time() + 30 * 60)
	local count = spawnWave()
	player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Night harpy raid forced (%d harpies in this wave).", count))
	return true
end
force:separator(" ")
force:groupType("god")
force:register()

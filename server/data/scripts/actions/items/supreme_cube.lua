-- Supreme Cube (item da Game Store, categoria RubinOT Special > Items).
-- Use -> teleporta para o templo da cidade natal. Cooldown de 2h (kv, sobrevive a relog)
-- e bloqueio por battle sign, como o The Supreme Cube do Tibia oficial. O cubo NAO some.
-- O refill de exercise weapon fica em exercise_training_weapons.lua (usar a arma NO cubo),
-- porque o appearance 31633 e' `usable` sem `multiuse` — o use do cubo nunca abre mira.

local COOLDOWN_SECONDS = 2 * 60 * 60

local supremeCube = Action()

function supremeCube.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local inPz = player:getTile():hasFlag(TILESTATE_PROTECTIONZONE)
	local inFight = player:isPzLocked() or player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
	if not inPz and inFight then
		player:sendCancelMessage("You can't use this when you're in a fight.")
		fromPosition:sendMagicEffect(CONST_ME_POFF)
		return true
	end

	if player:hasExhaustion("supreme-cube") then
		local totalMinutes = math.ceil(player:getExhaustion("supreme-cube") / 60)
		local hours = math.floor(totalMinutes / 60)
		local minutes = totalMinutes % 60
		if hours > 0 then
			player:sendCancelMessage(string.format("You have to wait %dh %02dmin to use the supreme cube again.", hours, minutes))
		else
			player:sendCancelMessage(string.format("You have to wait %d minute%s to use the supreme cube again.", minutes, minutes == 1 and "" or "s"))
		end
		fromPosition:sendMagicEffect(CONST_ME_POFF)
		return true
	end

	fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(player:getTown():getTemplePosition())
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:setExhaustion("supreme-cube", COOLDOWN_SECONDS)
	return true
end

supremeCube:id(31633)
supremeCube:register()

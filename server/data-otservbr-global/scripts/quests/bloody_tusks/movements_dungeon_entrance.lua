-- Bloody Tusks (Summer Update 2025): entrada das Norcferatu Dungeons.
-- O teleporte oficial (aberto pelo behemoth, "Breaking in") nao veio no cache do mapa;
-- aqui sao dois magic forcefields (item 1949, plantados no otbm) ligados por MoveEvent:
--   descer: 32938,31418,7 (onde se cai do fossile skull do corredor z6) -> 32912,31429,8
--   subir:  32913,31428,8 -> 32938,31419,7
-- Descer exige a questline concluida (= level 250, ver creaturescripts_level_250_access.lua).
local BT = Storage.Quest.U15_10.BloodyTusks

local DOWN_FROM = Position(32938, 31418, 7)
local DOWN_TO = Position(32912, 31429, 8)
local UP_FROM = Position(32913, 31428, 8)
local UP_TO = Position(32938, 31419, 7)

local function jump(creature, from, to)
	from:sendMagicEffect(CONST_ME_TELEPORT)
	creature:teleportTo(to)
	to:sendMagicEffect(CONST_ME_TELEPORT)
end

local down = MoveEvent()

function down.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(BT.Questline) < 2 then
		player:teleportTo(fromPosition)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A ward of orcish blood magic holds you back. Only those Anaztassja Moroia marked may pass.")
		return true
	end
	jump(player, DOWN_FROM, DOWN_TO)
	return true
end

down:type("stepin")
down:position(DOWN_FROM)
down:register()

local up = MoveEvent()

function up.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	jump(player, UP_FROM, UP_TO)
	return true
end

up:type("stepin")
up:position(UP_FROM)
up:register()

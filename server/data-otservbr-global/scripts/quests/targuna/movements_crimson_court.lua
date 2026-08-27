-- Burning Heat: teleportes do Crimson Court. Portado do crystalserver
-- (coordenadas oficiais — batem com o nosso mapa pintado do cache), adaptado ao
-- nosso storage compacto (BurningHeat: 1 aceitou, 2 briefada, 3 Herald morto).
local BURNING_HEAT = Storage.Quest.U15_12.Targuna.BurningHeat

-- portal de energia (casa da Emiliana, andar de cima) -> nivel de cima do CC
local ENERGY_PORTAL = Position(31962, 31897, 5)
local CRIMSON_COURT_ARRIVAL = Position(32414, 32690, 12)

-- portal de volta (CC) -> Targuna
local RETURN_PORTAL = Position(32414, 32691, 12)
local TARGUNA_RETURN_ARRIVAL = Position(31962, 31898, 5)

-- teleporte interno -> area da alavanca (aberto sempre; ver nota mais abaixo)
local INNER_TP_FROM = Position(32424, 32652, 14)
local INNER_TP_TO = Position(32432, 32656, 15)

-- teleporte da sala da alavanca -> sobe um andar (saida)
local LEVER_ROOM_TP_FROM = Position(32431, 32652, 15) -- o forcefield 1949 esta aqui, nao em 32432
local LEVER_ROOM_TP_TO = Position(32426, 32652, 14)

-- saida da sala do boss: antes do 1o kill volta pra alavanca; depois leva pra fora
-- (o caminho de volta a alavanca fica a 2 sqm dali, no INNER_TP_FROM)
local BOSS_ROOM_EXIT_FROM = Position(32489, 32656, 15)
local BOSS_ROOM_EXIT_DONE = Position(32426, 32652, 14)
local LEVER_ROOM_RETURN = Position(32434, 32655, 15)

local function simpleTeleport(fromPos, toPos)
	local mv = MoveEvent()
	function mv.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if not player then
			return true
		end
		player:teleportTo(toPos)
		toPos:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end
	mv:type("stepin")
	mv:position(fromPos)
	mv:register()
end

-- portal de energia (exige a missao aceita)
local energyPortal = MoveEvent()
function energyPortal.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if player:getStorageValue(BURNING_HEAT) < 1 then
		player:teleportTo(fromPosition)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You should speak to Emiliana before stepping through the portal.")
		return true
	end

	player:teleportTo(CRIMSON_COURT_ARRIVAL)
	CRIMSON_COURT_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end
energyPortal:type("stepin")
energyPortal:position(ENERGY_PORTAL)
energyPortal:register()

-- Teleporte interno para a sala da alavanca. O crystalserver fechava esta porta
-- assim que o Herald morria (BurningHeat >= 3), o que tornava o boss UMA VEZ por
-- personagem na pratica: o cooldown de 20 h do BossLever nunca chegava a valer
-- porque ninguem conseguia voltar ate a alavanca. Decisao do Felipe (2026-08-28):
-- boss repetivel — quem manda agora e o cooldown de 20 h do lever
-- (bossDefaultTimeToFightAgain). Sem trava propria aqui; a entrada da area ja e
-- guardada pelo portal de energia da casa da Emiliana (exige BurningHeat >= 1).
simpleTeleport(INNER_TP_FROM, INNER_TP_TO)

simpleTeleport(LEVER_ROOM_TP_FROM, LEVER_ROOM_TP_TO)

-- saida da sala do boss
local bossRoomExit = MoveEvent()
function bossRoomExit.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if player:getStorageValue(BURNING_HEAT) >= 3 then
		player:teleportTo(BOSS_ROOM_EXIT_DONE)
		BOSS_ROOM_EXIT_DONE:sendMagicEffect(CONST_ME_TELEPORT)
	else
		player:teleportTo(LEVER_ROOM_RETURN)
		LEVER_ROOM_RETURN:sendMagicEffect(CONST_ME_TELEPORT)
	end
	return true
end
bossRoomExit:type("stepin")
bossRoomExit:position(BOSS_ROOM_EXIT_FROM)
bossRoomExit:register()

-- portal de volta pra Targuna (sem trava)
simpleTeleport(RETURN_PORTAL, TARGUNA_RETURN_ARRIVAL)

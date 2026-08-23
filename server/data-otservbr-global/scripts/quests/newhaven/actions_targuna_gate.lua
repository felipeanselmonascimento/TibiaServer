-- Portao do pier de Targuna (Newhaven). A arte e o portao custom 51777/51778
-- (unpass/usable, sem par "aberto" e sem registro em LevelDoorTable), entao nao
-- da para usar o fluxo stock de gate of expertise (transform + closing_door):
-- o clique teleporta o jogador para o outro lado, estilo porta de level.
--
-- Regra: entrar no pier (oeste -> leste) exige level 8+, que e o requisito para
-- falar com a NPC do barco de Targuna; voltar (leste -> oeste) e sempre livre.

local REQUIRED_LEVEL = 8
local GATE_X = 32556
local WEST_X = 32555 -- lado da vila
local EAST_X = 32557 -- lado do pier

local targunaGate = Action()

function targunaGate.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local gatePos = item:getPosition()
	local playerPos = player:getPosition()

	local destination
	if playerPos.x < GATE_X then
		-- entrando: vila -> pier
		if player:getLevel() < REQUIRED_LEVEL then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only the worthy may pass.")
			return true
		end
		destination = Position(EAST_X, gatePos.y, gatePos.z)
	else
		-- saindo: pier -> vila, sem exigencia
		destination = Position(WEST_X, gatePos.y, gatePos.z)
	end

	player:teleportTo(destination, true)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	gatePos:sendSingleSoundEffect(SOUND_EFFECT_TYPE_ACTION_OPEN_DOOR)
	return true
end

targunaGate:position(Position(GATE_X, 32497, 7))
targunaGate:position(Position(GATE_X, 32498, 7))
targunaGate:register()

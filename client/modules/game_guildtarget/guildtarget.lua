-- Moldura amarela do !target de guild (estilo RubinOT). O servidor manda o
-- id da criatura pelo extended opcode 111 (talkactions/player/guild_commands.lua,
-- mesmo transporte do huntfinder) e aqui a marca vira um showStaticSquare
-- amarelo por alguns segundos.

local GUILD_TARGET_OPCODE = 111
local MARK_COLOR = "#FFFF00"
local MARK_DURATION = 10000 -- ms

local markedCreature = nil
local hideEvent = nil

local function unmark()
	if hideEvent then
		removeEvent(hideEvent)
		hideEvent = nil
	end

	if markedCreature then
		markedCreature:hideStaticSquare()
		markedCreature = nil
	end
end

local function onGuildTarget(protocol, opcode, buffer)
	local creatureId = tonumber(buffer)
	if not creatureId then
		return
	end

	local creature = g_map.getCreatureById(creatureId)
	if not creature then
		-- o alvo não está visível para este membro da guild
		return
	end

	unmark()

	markedCreature = creature
	creature:showStaticSquare(MARK_COLOR)

	hideEvent = scheduleEvent(unmark, MARK_DURATION)
end

function init()
	ProtocolGame.registerExtendedOpcode(GUILD_TARGET_OPCODE, onGuildTarget)
	connect(g_game, "onGameEnd", unmark)
end

function terminate()
	ProtocolGame.unregisterExtendedOpcode(GUILD_TARGET_OPCODE)
	disconnect(g_game, "onGameEnd", unmark)
	unmark()
end

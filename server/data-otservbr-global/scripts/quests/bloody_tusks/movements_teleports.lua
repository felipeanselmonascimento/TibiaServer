-- Bloody Tusks (Summer Update 2025): destino dos teleportes que vieram no cache do mapa.
-- O cache traz o ITEM (magic forcefield 36973) mas nao o destino, entao cada um ganha um
-- MoveEvent por posicao. No Elysera o acesso as dungeons vem pronto no level 250
-- (creaturescripts_level_250_access.lua, Questline = 2) — quem nao tem, e barrado.
--
--   z7  32912,31431 nicho ao sul da camara (lado do patio)   -> desce para z8
--   z7  32933,31427 / 32933,31428 ponta leste da sala do guardiao -> desce para z8
--   z7  32912,31429 dentro da camara fechada (chega-se pela escada 51313 do z8) -> sai para o patio
--   z10 32882,31439 camara ao sul da sala da Anaztassja      -> corredor da nevoa (z15)
--   z15 32955,31399 parede norte do corredor                 -> volta para o z10
--   z15 32918,31457 saida da arena do Vladrukh               -> sala da alavanca (z11)
local BT = Storage.Quest.U15_10.BloodyTusks

local DUNGEON_ARRIVAL = Position(32912, 31429, 8)
local COURTYARD = Position(32912, 31432, 7)
local MIST_ARENA = Position(32950, 31405, 15)
local BACK_FROM_MIST = Position(32882, 31437, 10)
local LEVER_ROOM = Position(32888, 31423, 11)

local links = {
	{ from = Position(32912, 31431, 7), to = DUNGEON_ARRIVAL, gated = true },
	{ from = Position(32933, 31427, 7), to = DUNGEON_ARRIVAL, gated = true },
	{ from = Position(32933, 31428, 7), to = DUNGEON_ARRIVAL, gated = true },
	{ from = Position(32912, 31429, 7), to = COURTYARD },
	{ from = Position(32882, 31439, 10), to = MIST_ARENA },
	{ from = Position(32955, 31399, 15), to = BACK_FROM_MIST },
	{ from = Position(32918, 31457, 15), to = LEVER_ROOM },
}

local function jump(creature, from, to)
	from:sendMagicEffect(CONST_ME_TELEPORT)
	creature:teleportTo(to)
	to:sendMagicEffect(CONST_ME_TELEPORT)
end

for _, link in ipairs(links) do
	local event = MoveEvent()

	function event.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if not player then
			-- monstro/summon que pisar volta de onde veio: teleporte e so de jogador
			creature:teleportTo(fromPosition)
			return true
		end
		if link.gated and player:getStorageValue(BT.Questline) < 2 then
			player:teleportTo(fromPosition)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A ward of orcish blood magic holds you back. Only those Anaztassja Moroia marked may pass.")
			return true
		end
		jump(player, link.from, link.to)
		return true
	end

	event:type("stepin")
	event:position(link.from)
	event:register()
end

-- Between the Lines Quest (Summer Update 2025): gates de movimento.
--
--   * porta de quest da academia (z10, corredor leste para as Crumbling Caverns) — o
--     Wyrdin "concede acesso" quando manda buscar as paginas (Pages >= 1). A barreira
--     visual e o forcefield 1949 que o mapa base ja tem em (33265,31830,10); o gate cobre
--     as duas colunas andaveis do corredor.
--   * meditacao do monge em Blue Valley (entre as duas estatuas, de coned hat 50274)
--   * embarque do cap. III -> IV (pier do barco, consome o Boat Ticket)
--   * poca de tinta no fim da caverna de Carlin -> nasce o Inkwing
--   * teleportes de saida das 5 celas do familiar (de volta ao castelo de Edron)
local BTL = Storage.Quest.U15_10.BetweenTheLines

-- ---------------------------------------------------------------------------
-- porta da academia (Pages >= 1 passa)
local academyGate = MoveEvent()

function academyGate.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(BTL.Pages) >= 1 then
		return true
	end
	player:teleportTo(fromPosition, true)
	position:sendMagicEffect(CONST_ME_POFF)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A magical seal blocks the passage. Wyrdin of the academy controls the access to these caves.")
	return true
end

academyGate:type("stepin")
academyGate:position(Position(33266, 31830, 10))
academyGate:position(Position(33266, 31831, 10))
academyGate:register()

-- ---------------------------------------------------------------------------
-- meditacao do monge em Blue Valley (Preparation 1 -> 2)
local meditation = MoveEvent()

function meditation.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.MONK or player:getStorageValue(BTL.Preparation) ~= 1 then
		return true
	end
	if player:getSlotItem(CONST_SLOT_HEAD) == nil or player:getSlotItem(CONST_SLOT_HEAD):getId() ~= 50274 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A serene spot between the statues. Something to help you achieve enlightenment while meditating is missing, though.")
		return true
	end
	player:setStorageValue(BTL.Preparation, 2)
	position:sendMagicEffect(CONST_ME_HOLYAREA)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You meditate between the statues, high above the Blue Valley. A deep calm settles over your mind - you are prepared for the world of the written word.")
	return true
end

meditation:type("stepin")
meditation:position(Position(33604, 31454, 4))
meditation:register()

-- ---------------------------------------------------------------------------
-- pier do barco (cap. III -> IV, precisa do Boat Ticket)
local BOAT_DEST = Position(32585, 32558, 11)
local pier = MoveEvent()

function pier.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getItemCount(51568) < 1 then
		player:teleportTo(fromPosition, true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The ferryman of the story only takes passengers with a boat ticket. Maybe you can write one into existence close to the boat.")
		return true
	end
	player:removeItem(51568, 1)
	player:teleportTo(BOAT_DEST)
	BOAT_DEST:sendMagicEffect(CONST_ME_WATERSPLASH)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The boat carries you into the final chapter of the story.")
	return true
end

pier:type("stepin")
for x = 32592, 32596 do
	pier:position(Position(x, 32568, 10))
	-- as tabuas do pier (y=32568) bloqueiam no nosso appearances: o embarque de fato
	-- acontece na fileira de aproximacao
	pier:position(Position(x, 32569, 10))
end
pier:register()

-- ---------------------------------------------------------------------------
-- poca de tinta no fim da caverna de Carlin: o Inkwing salta das paginas
local INKWING_SPAWN = Position(32528, 31778, 9)
local inkPool = MoveEvent()

function inkPool.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(BTL.Inkwing) ~= 1 then
		return true
	end
	-- so um Inkwing por vez na caverna
	local spectators = Game.getSpectators(INKWING_SPAWN, false, false, 12, 12, 12, 12)
	for _, spectator in ipairs(spectators) do
		if spectator:isMonster() and spectator:getName():lower() == "inkwing" then
			return true
		end
	end
	local monster = Game.createMonster("Inkwing", INKWING_SPAWN, true, true)
	if monster then
		INKWING_SPAWN:sendMagicEffect(CONST_ME_MORTAREA)
		monster:say("The ink pool boils and the dragon illustration rises against you!", TALKTYPE_MONSTER_SAY)
	end
	return true
end

inkPool:type("stepin")
for x = 32528, 32531 do
	for y = 31779, 31782 do
		inkPool:position(Position(x, y, 9))
	end
end
inkPool:register()

-- ---------------------------------------------------------------------------
-- saida das celas do familiar (os "sois" vermelhos, itens 50670-73) -> castelo de Edron
local EDRON_LIBRARY = Position(33185, 31796, 7)
local cellExit = MoveEvent()

function cellExit.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	player:teleportTo(EDRON_LIBRARY)
	EDRON_LIBRARY:sendMagicEffect(CONST_ME_OPEN_BOOKMACHINE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The book releases you back into Edron Castle.")
	return true
end

cellExit:type("stepin")
for _, cellX in ipairs({ 32547, 32571, 32595, 32619, 32643 }) do
	for dx = 0, 1 do
		for dy = 0, 1 do
			cellExit:position(Position(cellX + dx, 32631 + dy, 11))
		end
	end
end
cellExit:register()

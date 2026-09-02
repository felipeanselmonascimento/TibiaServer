-- The Order of the Stag (15.20): gates por posicao (mesma receita da BtL/Bloody
-- Tusks — MoveEvent que empurra de volta sem o storage) e gatilhos de quest log.
--
-- ARMADILHA conhecida: teleportar DENTRO do onStepIn de um tile em que se chegou
-- por teleporte se perde — os pushes daqui usam addEvent(100ms).

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local function pushBack(playerId, toPos, message)
	addEvent(function()
		local player = Player(playerId)
		if player then
			player:teleportTo(toPos)
			toPos:sendMagicEffect(CONST_ME_POFF)
			if message then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
			end
		end
	end, 100)
end

local function registerGate(name, positions, check, pushTo, message)
	local gate = MoveEvent(name)
	function gate.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if not player then
			return true
		end
		if not check(player) then
			pushBack(player:getId(), pushTo, message)
		end
		return true
	end
	gate:type("stepin")
	for _, pos in ipairs(positions) do
		gate:position(pos)
	end
	gate:register()
end

-- entrada das minas (noroeste do acampamento): so com a permissao do Demeron
local minesGate = {}
for x = 33849, 33858 do
	for y = 32231, 32232 do
		minesGate[#minesGate + 1] = Position(x, y, 7)
	end
end
registerGate("stag.minesGate", minesGate, function(player)
	return player:getStorageValue(STAG.Mines) >= 1
end, Position(33856, 32238, 7), "The expedition sealed the mines. Second in Command Demeron decides who enters.")

-- salao superior (Eldoran, z3 -> z2): so depois dos 20 bicos do Hartford
local upperGate = {}
for x = 33869, 33871 do
	for y = 32113, 32115 do
		upperGate[#upperGate + 1] = Position(x, y, 3)
	end
end
registerGate("stag.upperHallGate", upperGate, function(player)
	return player:getStorageValue(STAG.Harpies) >= 2
end, Position(33873, 32114, 4), "A guard blocks the way. Guard Captain Hartford grants access to the upper hall.")

-- porao dos tamed frazzlemaw (z6): so com a missao final do Eldoran
local basementGate = {}
for x = 33869, 33871 do
	for y = 32131, 32133 do
		basementGate[#basementGate + 1] = Position(x, y, 6)
	end
end
registerGate("stag.basementGate", basementGate, function(player)
	return player:getStorageValue(STAG.Warlock) >= 1
end, Position(33870, 32135, 6), "The tamed frazzlemaws snap at you. Only Eldoran's word will calm them.")

-- gatilho de quest log: explorar as minas (Mines 1 -> 2)
local minesLog = MoveEvent("stag.minesExplored")
function minesLog.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(STAG.Mines) == 1 then
		player:setStorageValue(STAG.Mines, 2)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have explored the mines of the Isle of Ada. Your quest log has been updated.")
		position:sendMagicEffect(CONST_ME_MAGIC_GREEN)
	end
	return true
end
minesLog:type("stepin")
for x = 33870, 33874 do
	for y = 32191, 32195 do
		minesLog:position(Position(x, y, 7))
	end
end
minesLog:register()

-- teleporte da torre oeste (z4) para a arena do Court Warlock (z14):
-- so com o "wall" da Captain Banner
local towerTeleport = MoveEvent("stag.towerTeleport")
function towerTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(STAG.WallAccess) >= 1 and player:getStorageValue(STAG.Warlock) >= 1 then
		local cooldown = player:getStorageValue(STAG.WarlockCooldown)
		if player:getStorageValue(STAG.Warlock) == 1 and cooldown > os.time() then
			pushBack(player:getId(), Position(33833, 32139, 4), "The old wall resists you. You may try again later.")
			return true
		end
		addEvent(function()
			local p = Player(player:getId())
			if p then
				p:teleportTo(Position(33953, 32084, 14))
				Position(33953, 32084, 14):sendMagicEffect(CONST_ME_TELEPORT)
				StagWarlockFight.onPlayerEnter(p)
			end
		end, 100)
	else
		pushBack(player:getId(), Position(33833, 32139, 4), "The teleporter rejects you. Captain Banner controls the way through the old wall.")
	end
	return true
end
towerTeleport:type("stepin")
towerTeleport:position(Position(33833, 32137, 4))
towerTeleport:register()

-- saida da arena: o teleporte 1949 do canto sudeste devolve a torre oeste
local arenaExit = MoveEvent("stag.arenaExit")
function arenaExit.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	addEvent(function()
		local p = Player(player:getId())
		if p then
			p:teleportTo(Position(33840, 32138, 4))
			Position(33840, 32138, 4):sendMagicEffect(CONST_ME_TELEPORT)
		end
	end, 100)
	return true
end
arenaExit:type("stepin")
arenaExit:position(Position(33952, 32087, 14))
arenaExit:register()

-- "special terrain" da arena: enquanto a luta esta na fase dos Raubritter,
-- cada passo nas faixas esverdeadas queima com death damage (o oficial faz igual;
-- na fase dos Falcon o terreno "some" — aqui, deixa de machucar)
local SPECIAL_IDS = { 14158, 14159, 14160, 14770, 14772, 14777, 14782, 14783, 14784, 14787, 14788 }
local specialTerrain = MoveEvent("stag.specialTerrain")
function specialTerrain.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if position.z ~= 14 or position.x < 33940 or position.x > 33958 or position.y < 32068 or position.y > 32090 then
		return true
	end
	if StagWarlockFight and StagWarlockFight.isSpecialTerrainActive() then
		local damage = math.random(600, 900)
		doTargetCombatHealth(0, player, COMBAT_DEATHDAMAGE, -damage, -damage, CONST_ME_MORTAREA)
	end
	return true
end
specialTerrain:type("stepin")
for _, id in ipairs(SPECIAL_IDS) do
	specialTerrain:id(id)
end
specialTerrain:register()

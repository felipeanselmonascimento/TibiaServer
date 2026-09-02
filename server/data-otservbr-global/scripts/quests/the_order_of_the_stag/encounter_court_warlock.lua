-- The Order of the Stag (15.20): a luta contra o Court Warlock (arena z14 sob a
-- torre oeste, importada do mapa oficial — faixas de "special terrain" e teleporte
-- de saida 1949 em 33952,32087).
--
-- Fluxo (simplificado do oficial, mesmas fases): o teleporte da torre poe o grupo
-- na arena e a primeira chegada dispara o encounter. Fase 1 = ondas dos quatro
-- Raubritter elementais com o terreno especial queimando (death) e embaralhamento
-- periodico dos jogadores; fase 2 = Falcon Paladin/Knight e o terreno "some";
-- fase 3 = o Court Warlock. A morte dele seta Warlock 1 -> 2 (evento
-- stag.courtWarlockDeath no monstro) e expulsa todo mundo depois de 15 s.

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local ARENA_CENTER = Position(33949, 32078, 14)
local ARENA = { fromX = 33941, toX = 33956, fromY = 32070, toY = 32086, z = 14 }
local EXIT_POS = Position(33840, 32138, 4)
local BOSS_POS = Position(33949, 32076, 14)
local COOLDOWN = 20 * 60 * 60
local FIGHT_TIMEOUT = 15 * 60 * 1000

local WAVE_POSITIONS = {
	Position(33944, 32073, 14),
	Position(33954, 32073, 14),
	Position(33944, 32080, 14),
	Position(33954, 32080, 14),
}
local RAUBRITTERS = { "Poisoned Raubritter", "Frozen Raubritter", "Raging Raubritter", "Energised Raubritter" }
local FALCONS = { "Falcon Paladin", "Falcon Knight", "Falcon Paladin", "Falcon Knight" }

local state = {
	active = false,
	phase = 0,
	monsters = {},
	events = {},
}

StagWarlockFight = {}

local function arenaPlayers()
	local players = {}
	for _, spectator in ipairs(Game.getSpectators(ARENA_CENTER, false, true, 11, 11, 11, 11)) do
		local pos = spectator:getPosition()
		if pos.z == ARENA.z and pos.x >= ARENA.fromX and pos.x <= ARENA.toX and pos.y >= ARENA.fromY - 3 and pos.y <= ARENA.toY + 3 then
			players[#players + 1] = spectator
		end
	end
	return players
end

local function spawn(name, pos)
	local monster = Game.createMonster(name, pos, true, true)
	if monster then
		pos:sendMagicEffect(CONST_ME_TELEPORT)
		state.monsters[#state.monsters + 1] = monster:getId()
	end
	return monster
end

local function clearMonsters()
	for _, id in ipairs(state.monsters) do
		local monster = Monster(id)
		if monster then
			monster:remove()
		end
	end
	state.monsters = {}
end

local function stopEvents()
	for _, ev in ipairs(state.events) do
		stopEvent(ev)
	end
	state.events = {}
end

local function reset(kickPlayers)
	stopEvents()
	clearMonsters()
	state.active = false
	state.phase = 0
	if kickPlayers then
		for _, player in ipairs(arenaPlayers()) do
			player:teleportTo(EXIT_POS)
			EXIT_POS:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end
end

local function broadcast(text)
	for _, player in ipairs(arenaPlayers()) do
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	end
end

-- o oficial teleporta todo mundo pela sala em intervalos, empurrando gente para o
-- terreno especial: aqui a cada 45 s da fase 1
local function shufflePlayers()
	if not state.active or state.phase ~= 1 then
		return
	end
	for _, player in ipairs(arenaPlayers()) do
		for _ = 1, 10 do
			local pos = Position(math.random(ARENA.fromX, ARENA.toX), math.random(ARENA.fromY, ARENA.toY), ARENA.z)
			local tile = Tile(pos)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
				player:getPosition():sendMagicEffect(CONST_ME_POFF)
				player:teleportTo(pos)
				pos:sendMagicEffect(CONST_ME_ENERGYAREA)
				break
			end
		end
	end
	state.events[#state.events + 1] = addEvent(shufflePlayers, 45 * 1000)
end

local function spawnWave(names)
	if not state.active then
		return
	end
	for i, name in ipairs(names) do
		spawn(name, WAVE_POSITIONS[((i - 1) % #WAVE_POSITIONS) + 1])
	end
end

local function falconPhase()
	if not state.active then
		return
	end
	state.phase = 2
	broadcast("The cursed terrain fades - and the warlock calls in his falcon puppets!")
	spawnWave(FALCONS)
end

local function bossPhase()
	if not state.active then
		return
	end
	state.phase = 3
	local boss = spawn("Court Warlock", BOSS_POS)
	if boss then
		boss:say("You dare enter MY tower? Then die like the rest of the Stags!", TALKTYPE_MONSTER_YELL)
	end
end

local function start()
	state.active = true
	state.phase = 1
	broadcast("Raubritter spill into the chamber! Beware the cursed terrain - it burns with death magic.")
	spawnWave(RAUBRITTERS)
	state.events[#state.events + 1] = addEvent(spawnWave, 75 * 1000, RAUBRITTERS)
	state.events[#state.events + 1] = addEvent(falconPhase, 150 * 1000)
	state.events[#state.events + 1] = addEvent(bossPhase, 240 * 1000)
	state.events[#state.events + 1] = addEvent(shufflePlayers, 45 * 1000)
	state.events[#state.events + 1] = addEvent(function()
		broadcast("The warlock's magic hurls you out of the chamber!")
		reset(true)
	end, FIGHT_TIMEOUT)
end

function StagWarlockFight.onPlayerEnter(player)
	if player:getStorageValue(STAG.Warlock) == 1 then
		player:setStorageValue(STAG.WarlockCooldown, os.time() + COOLDOWN)
	end
	if not state.active then
		start()
	end
end

function StagWarlockFight.isSpecialTerrainActive()
	return state.active and state.phase == 1
end

function StagWarlockFight.isActive()
	return state.active
end

-- morte do Court Warlock (monster.events do court_warlock.lua)
local bossDeath = CreatureEvent("stag.courtWarlockDeath")
function bossDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	stopEvents()
	for _, player in ipairs(arenaPlayers()) do
		if player:getStorageValue(STAG.Warlock) == 1 then
			player:setStorageValue(STAG.Warlock, 2)
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The Court Warlock is dead! Return to Eldoran the Ambitious. You will be moved out of the chamber shortly.")
	end
	ARENA_CENTER:sendMagicEffect(CONST_ME_FIREWORK_BLUE)
	addEvent(function()
		reset(true)
	end, 15 * 1000)
	return true
end
bossDeath:register()

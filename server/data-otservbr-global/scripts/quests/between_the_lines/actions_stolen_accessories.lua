-- Between the Lines Quest (Summer Update 2025): os acessorios roubados (bosses opcionais).
--
-- Wyrdin conta que a scallop shell e o sand-filled horn foram roubados por ladroes que se
-- esconderam DENTRO de quadros em Liberty Bay, Venore e Yalahar. Os quadros de entrada
-- estao plantados nas paredes oficiais (ids 51599/600, 51603/04, 51607/08); as salas de
-- luta usam tres salas livres da grade de arenas do z15 (a mesma do Vladrukh) — o layout
-- oficial das salas nao e alcancavel pelo cache (interiores nunca vistos pelo crawler).
--
-- Regras (wiki): so depois da quest concluida (Reward >= 1); cooldown 20 h por jogador;
-- exp/loot nos arquivos dos monstros (shell = Tropical Desolator, horn = Wrathful
-- Archivist, very rare).
--
-- Mecanicas (wiki, simplificadas mas fieis ao ritmo):
--   * Tropical Desolator: a cada 10 s nasce uma fruta que conta 5 s e explode —
--     Blastberry (dano earth em area), Painapple (medo) ou Blamana (cura o boss em 7000
--     se ele estiver perto). Invoca Bound Ape/Bound Cave Spider/Bound Iks Aucar.
--   * Blight Mariner: 3 Drowned Deck Hands na entrada; enquanto algum viver, dano no
--     boss vira cura de 5000. A cada ciclo ele recua para o navio (canto NW), chama
--     mais deck hands e nascem Blight Spitters estacionarios.
--   * Wrathful Archivist: imortal ate alguem decifrar um dos tomos azuis que aparecem
--     na sala — ai fica vulneravel por 15 s e os tomos voltam depois.
local BTL = Storage.Quest.U15_10.BetweenTheLines

local COOLDOWN_SECONDS = 20 * 60 * 60
local BLUE_BOOK = 2821

local function makeBossRoom(cfg)
	local zone = Zone("boss." .. cfg.key)
	zone:addArea(cfg.from, cfg.to)

	local encounter = Encounter(cfg.bossName, {
		zone = zone,
		timeToSpawnMonsters = "1s",
	})

	function encounter:onReset()
		encounter:removeMonsters()
		if cfg.onCleanup then
			cfg.onCleanup()
		end
	end

	encounter:addRemoveMonsters():autoAdvance()
	encounter
		:addStage({
			start = function()
				cfg.spawnBoss(encounter, zone)
			end,
		})
		:autoAdvance("600s")
	-- 600 s: acabou o tempo, todos para fora
	encounter:addStage({
		start = function()
			for _, player in ipairs(zone:getPlayers() or {}) do
				player:teleportTo(cfg.cityExit)
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The painting spits you out - its world refuses to be beaten this time.")
			end
			encounter:enterStage(Encounter.unstarted, true)
		end,
	})
	encounter:register()

	-- entrada: clicar no quadro
	local painting = Action()

	function painting.onUse(player, item, fromPosition, target, toPosition, isHotkey)
		if player:getStorageValue(BTL.Reward) < 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "A curious painting. Something seems to move inside it ... but it does not react to you.")
			return true
		end
		local kvp = player:kv():scoped("quest.btl")
		local nextFight = kvp:get(cfg.key .. "-cd") or 0
		if os.time() < nextFight then
			player:sendTextMessage(MESSAGE_FAILURE, "The painting's world needs time to repaint itself for you.")
			return true
		end
		local bossAlive = #(zone:getMonstersByName(cfg.bossName) or {}) > 0
		local occupied = #(zone:getPlayers() or {}) > 0
		if occupied and not bossAlive then
			player:sendTextMessage(MESSAGE_FAILURE, "Someone is already inside the painting.")
			return true
		end
		kvp:set(cfg.key .. "-cd", os.time() + COOLDOWN_SECONDS)
		player:teleportTo(cfg.arenaEntry)
		cfg.arenaEntry:sendMagicEffect(CONST_ME_TELEPORT)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You step into the painting!")
		if not bossAlive then
			encounter:reset()
			encounter:start()
		end
		return true
	end

	for _, pos in ipairs(cfg.paintings) do
		painting:position(pos)
	end
	painting:register()

	-- saida: o teleporte da sala (item 36973, inerte no mapa — o MoveEvent decide)
	local exit = MoveEvent()

	function exit.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if not player then
			return true
		end
		player:teleportTo(cfg.cityExit)
		cfg.cityExit:sendMagicEffect(CONST_ME_TELEPORT)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You climb back out of the painting.")
		return true
	end

	exit:type("stepin")
	exit:position(cfg.exitPos)
	exit:register()

	-- morte do boss: limpa os ajudantes depois do loot
	local death = CreatureEvent(cfg.deathEvent)

	function death.onDeath(creature)
		for _, player in ipairs(zone:getPlayers() or {}) do
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The thief is defeated! Loot the corpse and leave through the swirling exit.")
		end
		addEvent(function()
			encounter:cancelEvents()
			for _, name in ipairs(cfg.helpers or {}) do
				for _, m in ipairs(zone:getMonstersByName(name) or {}) do
					m:getPosition():sendMagicEffect(CONST_ME_POFF)
					m:remove()
				end
			end
			if cfg.onCleanup then
				cfg.onCleanup()
			end
			encounter:enterStage(Encounter.unstarted, true)
		end, 3000)
		return true
	end

	death:register()
	return zone, encounter
end

-- ---------------------------------------------------------------------------
-- TROPICAL DESOLATOR (Liberty Bay) — sala do bolsao oeste do z15
local desolatorZone
local desolatorFruitEvent = nil

local FRUITS = {
	{ item = 3588, effect = CONST_ME_GREEN_RINGS, kind = "blastberry" }, -- blueberries
	{ item = 11459, effect = CONST_ME_PURPLESMOKE, kind = "painapple" }, -- pineapple
	{ item = 3587, effect = CONST_ME_YELLOW_RINGS, kind = "blamana" }, -- banana
}

local function desolatorFruits()
	local bosses = desolatorZone:getMonstersByName("Tropical Desolator") or {}
	local boss = bosses[1]
	if not boss then
		desolatorFruitEvent = nil
		return
	end
	-- uma posicao andavel aleatoria na sala
	local pos
	for _ = 1, 20 do
		local try = Position(math.random(32841, 32853), math.random(31443, 31454), 15)
		local tile = Tile(try)
		if tile and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) then
			pos = try
			break
		end
	end
	if pos then
		local fruit = FRUITS[math.random(#FRUITS)]
		local fruitItem = Game.createItem(fruit.item, 1, pos)
		for tick = 1, 4 do
			addEvent(function()
				pos:sendMagicEffect(fruit.effect)
			end, tick * 1000)
		end
		addEvent(function()
			if fruitItem then
				fruitItem:remove()
			end
			if fruit.kind == "blastberry" then
				pos:sendMagicEffect(CONST_ME_STONES)
				for _, spectator in ipairs(Game.getSpectators(pos, false, true, 2, 2, 2, 2)) do
					doTargetCombatHealth(0, spectator, COMBAT_EARTHDAMAGE, -1100, -1400, CONST_ME_POISONAREA)
				end
			elseif fruit.kind == "painapple" then
				pos:sendMagicEffect(CONST_ME_PURPLESMOKE)
				for _, spectator in ipairs(Game.getSpectators(pos, false, true, 2, 2, 2, 2)) do
					local condition = Condition(CONDITION_FEARED)
					condition:setParameter(CONDITION_PARAM_TICKS, 5000)
					spectator:addCondition(condition)
				end
			else -- blamana
				pos:sendMagicEffect(CONST_ME_MAGIC_GREEN)
				local b = (desolatorZone:getMonstersByName("Tropical Desolator") or {})[1]
				if b and b:getPosition():getDistance(pos) <= 4 then
					b:addHealth(7000)
					b:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				end
			end
		end, 5000)
	end
	desolatorFruitEvent = addEvent(desolatorFruits, 10 * 1000)
end

desolatorZone = select(1, makeBossRoom({
	key = "btl-desolator",
	bossName = "Tropical Desolator",
	deathEvent = "btl.desolator.Death",
	helpers = { "Bound Ape", "Bound Cave Spider", "Bound Iks Aucar" },
	from = Position(32838, 31441, 15),
	to = Position(32856, 31457, 15),
	arenaEntry = Position(32846, 31445, 15),
	exitPos = Position(32843, 31444, 15),
	paintings = { Position(32314, 32855, 6), Position(32314, 32856, 6) },
	cityExit = Position(32315, 32856, 6),
	spawnBoss = function(encounter, zone)
		local boss = Game.createMonster("Tropical Desolator", Position(32849, 31448, 15), true, true)
		if boss then
			boss:registerEvent("btl.desolator.Death")
			boss:say("NAAARRRGH!!!", TALKTYPE_MONSTER_YELL)
			if desolatorFruitEvent then
				stopEvent(desolatorFruitEvent)
			end
			desolatorFruitEvent = addEvent(desolatorFruits, 10 * 1000)
		end
	end,
	onCleanup = function()
		if desolatorFruitEvent then
			stopEvent(desolatorFruitEvent)
			desolatorFruitEvent = nil
		end
	end,
}))

-- ---------------------------------------------------------------------------
-- BLIGHT MARINER (Venore) — sala nordeste da grade do z15
local marinerZone
local marinerCycleEvent = nil
local marinerCycles = 0

local MARINER_SHIP = Position(32948, 31428, 15) -- canto NW da sala
local DECKHAND_SPOTS = {
	Position(32949, 31432, 15),
	Position(32953, 31432, 15),
	Position(32951, 31430, 15),
}
local SPITTER_SPOTS = {
	Position(32947, 31433, 15),
	Position(32955, 31433, 15),
	Position(32948, 31429, 15),
	Position(32954, 31430, 15),
	Position(32947, 31430, 15),
	Position(32953, 31435, 15),
}

local function marinerSpawnDeckHands(count)
	local alive = #(marinerZone:getMonstersByName("Drowned Deck Hand") or {})
	for i = 1, count do
		if alive + i > 6 then
			break
		end
		local pos = DECKHAND_SPOTS[(i - 1) % #DECKHAND_SPOTS + 1]
		local m = Game.createMonster("Drowned Deck Hand", pos, true, true)
		if m then
			pos:sendMagicEffect(CONST_ME_WATERSPLASH)
		end
	end
end

local function marinerCycle()
	local boss = (marinerZone:getMonstersByName("Blight Mariner") or {})[1]
	if not boss then
		marinerCycleEvent = nil
		return
	end
	marinerCycles = marinerCycles + 1
	boss:say("SHIELD YOUR CAPTAIN, LADS!!!", TALKTYPE_MONSTER_YELL)
	boss:teleportTo(MARINER_SHIP)
	MARINER_SHIP:sendMagicEffect(CONST_ME_WATERSPLASH)
	marinerSpawnDeckHands(3)
	-- a cada ciclo, mais spitters estacionarios (ate 6)
	local spitters = #(marinerZone:getMonstersByName("Blight Spitter") or {})
	for i = 1, math.min(marinerCycles, 2) do
		if spitters + i > 6 then
			break
		end
		local pos = SPITTER_SPOTS[(spitters + i - 1) % #SPITTER_SPOTS + 1]
		Game.createMonster("Blight Spitter", pos, true, true)
	end
	marinerCycleEvent = addEvent(marinerCycle, 45 * 1000)
end

-- enquanto houver deck hand vivo, dano no boss vira cura de 5000
local marinerShield = CreatureEvent("btl.mariner.Shield")

function marinerShield.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if primaryDamage > 0 and #(marinerZone:getMonstersByName("Drowned Deck Hand") or {}) > 0 then
		addEvent(function()
			local boss = (marinerZone:getMonstersByName("Blight Mariner") or {})[1]
			if boss then
				boss:addHealth(5000)
				boss:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			end
		end, 50)
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

marinerShield:register()

marinerZone = select(1, makeBossRoom({
	key = "btl-mariner",
	bossName = "Blight Mariner",
	deathEvent = "btl.mariner.Death",
	helpers = { "Drowned Deck Hand", "Blight Spitter" },
	from = Position(32940, 31420, 15),
	to = Position(32962, 31443, 15),
	arenaEntry = Position(32951, 31434, 15),
	exitPos = Position(32956, 31430, 15),
	paintings = { Position(32999, 32033, 4), Position(32999, 32034, 4) },
	cityExit = Position(33001, 32034, 4),
	spawnBoss = function(encounter, zone)
		marinerCycles = 0
		marinerSpawnDeckHands(3)
		addEvent(function()
			local boss = Game.createMonster("Blight Mariner", MARINER_SHIP, true, true)
			if boss then
				boss:registerEvent("btl.mariner.Death")
				boss:registerEvent("btl.mariner.Shield")
				boss:say("I SPIT ON MORTAL LANDSMEN! ALL HANDS!!!", TALKTYPE_MONSTER_YELL)
				if marinerCycleEvent then
					stopEvent(marinerCycleEvent)
				end
				marinerCycleEvent = addEvent(marinerCycle, 45 * 1000)
			end
		end, 12 * 1000)
	end,
	onCleanup = function()
		if marinerCycleEvent then
			stopEvent(marinerCycleEvent)
			marinerCycleEvent = nil
		end
		marinerCycles = 0
	end,
}))

-- ---------------------------------------------------------------------------
-- WRATHFUL ARCHIVIST (Yalahar) — sala sudeste da grade do z15
local archivistZone
local archivistBooks = {}
local archivistEvents = {}

local BOOK_SPOTS = {
	Position(32946, 31461, 15),
	Position(32950, 31468, 15),
	Position(32954, 31463, 15),
}

local function archivistClearBooks()
	for _, it in ipairs(archivistBooks) do
		if it then
			pcall(function()
				it:remove()
			end)
		end
	end
	archivistBooks = {}
end

local function archivistSpawnBooks()
	local boss = (archivistZone:getMonstersByName("Wrathful Archivist") or {})[1]
	if not boss then
		return
	end
	archivistClearBooks()
	for _, pos in ipairs(BOOK_SPOTS) do
		local it = Game.createItem(BLUE_BOOK, 1, pos)
		if it then
			pos:sendMagicEffect(CONST_ME_MAGIC_BLUE)
			table.insert(archivistBooks, it)
		end
	end
	archivistZone:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Blue tomes materialise in the library. Decipher one to stagger the archivist!")
end

local function archivistCleanup()
	archivistClearBooks()
	for _, ev in ipairs(archivistEvents) do
		stopEvent(ev)
	end
	archivistEvents = {}
end

archivistZone = select(1, makeBossRoom({
	key = "btl-archivist",
	bossName = "Wrathful Archivist",
	deathEvent = "btl.archivist.Death",
	helpers = {},
	from = Position(32937, 31453, 15),
	to = Position(32963, 31477, 15),
	arenaEntry = Position(32950, 31465, 15),
	exitPos = Position(32956, 31465, 15),
	paintings = { Position(32821, 31221, 6), Position(32822, 31221, 6) },
	cityExit = Position(32821, 31222, 6),
	spawnBoss = function(encounter, zone)
		local boss = Game.createMonster("Wrathful Archivist", Position(32950, 31460, 15), true, true)
		if boss then
			boss:registerEvent("btl.archivist.Death")
			boss:setInvulnerable()
			boss:say("THIS KNOWLEDGE IS FORBIDDEN!", TALKTYPE_MONSTER_YELL)
			table.insert(archivistEvents, addEvent(archivistSpawnBooks, 15 * 1000))
		end
	end,
	onCleanup = archivistCleanup,
}))

-- decifrar um tomo azul: 15 s de janela de dano
local decipher = Action()

function decipher.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:getId() ~= BLUE_BOOK then
		return false
	end
	local boss = (archivistZone:getMonstersByName("Wrathful Archivist") or {})[1]
	if not boss then
		return false
	end
	archivistClearBooks()
	boss:removeInvulnerable()
	boss:say("WHAT! KEEP YOUR HANDS OFF THIS, MORTAL!", TALKTYPE_MONSTER_YELL)
	archivistZone:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The archivist staggers - strike now!")
	table.insert(archivistEvents, addEvent(function()
		local b = (archivistZone:getMonstersByName("Wrathful Archivist") or {})[1]
		if b then
			b:setInvulnerable()
			b:say("Everything you do will only make me stronger.", TALKTYPE_MONSTER_YELL)
			table.insert(archivistEvents, addEvent(archivistSpawnBooks, 15 * 1000))
		end
	end, 15 * 1000))
	return true
end

for _, pos in ipairs(BOOK_SPOTS) do
	decipher:position(pos)
end
decipher:register()

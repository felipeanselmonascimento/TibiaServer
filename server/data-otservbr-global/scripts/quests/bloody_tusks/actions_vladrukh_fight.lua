-- Bloody Tusks (Summer Update 2025): a luta contra Vladrukh ("The Father of Vampires").
--
-- Mapa: a "sala a oeste" da Anaztassja no z11 (32869-32889 x 31421-31427) vira a sala da
-- alavanca; a arena e a sala redonda com anel de sangue do z15 (32904-32920 x 31455-31471),
-- cujo teleporte 36973 em 32918,31457 e a saida (movements_teleports.lua). A alavanca nao
-- esta no otbm: e criada no boot (GlobalEvent) para nao brigar com o RME.
--
-- Fases (TibiaWiki):
--   1. Vladrukh na arena; aos 10 s nascem 3 Blood Pools (nao somem mais). 2 min 20 s de dano.
--   2. Vladrukh some; entram 4 Vampire Bats (imortais, medo/bebedeira, nao sentem
--      invisivel) + 4 Vampiric Essences. Matar as 4 essencias traz o Vladrukh de volta —
--      curado um pouco por ter ficado fora (aqui: +8% do maximo). Repete ate a morte.
-- Storage: TheFatherOfVampires 1 = liberado (level 250) -> 2 = morto (Anaztassja z11 da a
-- montaria Gloom Maw com "reward" e poe 3).
local BT = Storage.Quest.U15_10.BloodyTusks

local ARENA_CENTER = Position(32912, 31463, 15)
local ARENA_ENTRY = Position(32912, 31469, 15)
local LEVER_POSITION = Position(32869, 31422, 11)
local LEVER_ITEM = 2772
local EXIT = Position(32888, 31423, 11)

local PHASE_ONE_SECONDS = 140 -- 2 min 20 s com o boss na sala
local POOLS_DELAY = "10s"
local RETURN_HEAL = 0.08

local zone = Zone("boss.vladrukh")
local encounter = Encounter("Vladrukh", {
	zone = zone,
	timeToSpawnMonsters = "1s",
})

local savedHealth = nil

local function bossInZone()
	local monsters = zone:getMonstersByName("Vladrukh")
	return monsters and monsters[1] or nil
end

-- health: vida com que ele volta (nil = cheio); a cura de RETURN_HEAL e somada aqui
local function spawnBoss(health)
	local boss = Game.createMonster("Vladrukh", ARENA_CENTER, true, true)
	if not boss then
		return nil
	end
	boss:registerEvent("BossLeverOnDeath")
	boss:registerEvent("bt.vladrukh.Death")
	if health then
		local max = boss:getMaxHealth()
		boss:setHealth(math.min(max, health + math.floor(max * RETURN_HEAL)))
	end
	ARENA_CENTER:sendMagicEffect(CONST_ME_MORTAREA)
	return boss
end

function encounter:onReset()
	savedHealth = nil
	encounter:removeMonsters()
end

-- 1: limpa a sala
encounter:addRemoveMonsters():autoAdvance()

-- 2: o boss entra
encounter
	:addStage({
		start = function()
			spawnBoss(nil)
			zone:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Vladrukh: You dare enter my blood lair? Your veins will feed my empire!")
		end,
	})
	:autoAdvance(POOLS_DELAY)

-- 3: as tres pocas de sangue (ficam ate o fim)
encounter
	:addSpawnMonsters({
		{
			name = "Blood Pool",
			positions = {
				Position(32908, 31459, 15),
				Position(32916, 31459, 15),
				Position(32912, 31467, 15),
			},
		},
	})
	:autoAdvance(tostring(PHASE_ONE_SECONDS - 10) .. "s")

-- 4: Vladrukh some; morcegos imortais + essencias
encounter
	:addStage({
		start = function()
			local boss = bossInZone()
			if boss then
				savedHealth = boss:getHealth()
				boss:getPosition():sendMagicEffect(CONST_ME_POFF)
				boss:remove()
			end
			zone:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Vladrukh dissolves into a swarm of bats! Destroy the vampiric essences to drag him back into the fight!")
		end,
	})
	:autoAdvance("1s")

encounter:addSpawnMonsters({
	{
		name = "Vampire Bat",
		positions = {
			Position(32906, 31461, 15),
			Position(32918, 31461, 15),
			Position(32906, 31466, 15),
			Position(32918, 31466, 15),
		},
		spawn = function(monster)
			monster:setInvulnerable() -- imortais (wiki)
		end,
	},
	{
		name = "Vampiric Essence",
		event = "bt.vladrukh.EssenceDeath",
		positions = {
			Position(32909, 31457, 15),
			Position(32915, 31457, 15),
			Position(32909, 31469, 15),
			Position(32915, 31469, 15),
		},
	},
})

-- 6: as essencias morreram -> os morcegos vao embora e o boss volta (curado)
encounter
	:addStage({
		start = function()
			for _, bat in ipairs(zone:getMonstersByName("Vampire Bat") or {}) do
				bat:getPosition():sendMagicEffect(CONST_ME_POFF)
				bat:remove()
			end
			spawnBoss(savedHealth)
			zone:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Vladrukh: Fools! Every drop of blood you spill only makes me stronger!")
		end,
	})
	:autoAdvance(tostring(PHASE_ONE_SECONDS) .. "s")

-- 7: volta para a fase dos morcegos (estagio 4)
encounter:addStage({
	start = function()
		encounter:enterStage(4)
	end,
})

encounter:register()

local essenceDeath = CreatureEvent("bt.vladrukh.EssenceDeath")

local ESSENCE_STAGE = 5 -- estagio "morcegos + essencias" (ver a ordem dos addStage acima)

function essenceDeath.onDeath()
	-- a contagem so e atualizada DEPOIS do evento; e varias essencias podem morrer no
	-- mesmo tick (area, /kill) — entao confere um instante depois, e so avanca uma vez
	addEvent(function()
		if encounter.currentStage == ESSENCE_STAGE and encounter:countMonsters("vampiric essence") == 0 then
			encounter:nextStage()
		end
	end, 300)
	return true
end

essenceDeath:register()

local bossDeath = CreatureEvent("bt.vladrukh.Death")

function bossDeath.onDeath(creature)
	local players = zone:getPlayers() or {}
	for _, player in ipairs(players) do
		if player:getStorageValue(BT.TheFatherOfVampires) < 2 then
			player:setStorageValue(BT.TheFatherOfVampires, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Vladrukh, the usurper vampire, is no more. Report to Anaztassja Moroia for your reward.")
		end
		player:setStorageValue(BT.Questline, 2)
	end
	-- pocas, morcegos e essencias somem com ele (depois do loot cair)
	addEvent(function()
		encounter:cancelEvents()
		for _, name in ipairs({ "Blood Pool", "Vampire Bat", "Vampiric Essence" }) do
			for _, m in ipairs(zone:getMonstersByName(name) or {}) do
				m:remove()
			end
		end
		encounter:enterStage(Encounter.unstarted, true)
	end, 1000)
	return true
end

bossDeath:register()

local lever = BossLever({
	boss = {
		name = "Vladrukh",
		createFunction = function()
			encounter:reset()
			encounter:start()
			return true
		end,
	},
	requiredLevel = 250,
	minPlayers = 1,
	timeToFightAgain = 20 * 60 * 60, -- cooldown 20 h (bosstiary)
	timeToDefeat = 15 * 60, -- 900 s de luta (maxbattlelength)
	timeAfterKill = 60,
	playerPositions = {
		{ pos = Position(32870, 31422, 11), teleport = ARENA_ENTRY },
		{ pos = Position(32871, 31422, 11), teleport = ARENA_ENTRY },
		{ pos = Position(32872, 31422, 11), teleport = ARENA_ENTRY },
		{ pos = Position(32873, 31422, 11), teleport = ARENA_ENTRY },
		{ pos = Position(32874, 31422, 11), teleport = ARENA_ENTRY },
	},
	specPos = {
		from = Position(32903, 31454, 15),
		to = Position(32921, 31472, 15),
	},
	exit = EXIT,
	onUseExtra = function(player)
		if player:getStorageValue(BT.TheFatherOfVampires) < 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Anaztassja's wards still seal the blood lair for you.")
			return false
		end
		return true
	end,
})

lever:position(LEVER_POSITION)
lever:register()

-- a alavanca e criada no boot (o cache do mapa nao a traz e o otbm pode estar aberto no RME)
local placeLever = GlobalEvent("bt.vladrukh.PlaceLever")

function placeLever.onStartup()
	local tile = Tile(LEVER_POSITION)
	if tile and not tile:getItemById(LEVER_ITEM) and not tile:getItemById(LEVER_ITEM + 1) then
		Game.createItem(LEVER_ITEM, 1, LEVER_POSITION)
	end
	return true
end

placeLever:register()

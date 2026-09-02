-- Between the Lines Quest (Summer Update 2025): a luta contra Sir Leonard.
--
-- O teleporte do cap. IV (o "sol" vermelho em 32630-31,32560-61 z11) leva ao acampamento
-- de guerra dos crusaders (recinto murado ao norte das celas). Sir Leonard nasce la com
-- os 5 Crusader Guardians (summons do proprio arquivo do monstro). Wiki: sem mecanica
-- especial, maxbattlelength 600 s, cooldown 2 h (Bane).
--
-- Morto o boss, os jogadores sao levados a cela do familiar (pagina de baixo, ao sul do
-- marcador selado 51621) — "leave the room to the south". Abrir o selo com o item da
-- vocacao (actions_book_world_tools.lua), falar "saving" com o familiar (npc/*.lua) e
-- sair pelo "sol" da cela (movements_quest_gates.lua).
local BTL = Storage.Quest.U15_10.BetweenTheLines

local CAMP_FROM = Position(32572, 32584, 11)
local CAMP_TO = Position(32593, 32605, 11)
local CAMP_ENTRY = Position(32582, 32599, 11)
local BOSS_SPAWN = Position(32580, 32592, 11)
local CELL_DROP = Position(32550, 32628, 11) -- cela 1, pagina de baixo (os 5 familiares moram la)
local EXIT_ON_TIMEOUT = Position(32585, 32558, 11) -- chegada do barco no cap. IV
local COOLDOWN_SECONDS = 2 * 60 * 60
local FIGHT_SECONDS = 600

local zone = Zone("boss.sirleonard")
zone:addArea(CAMP_FROM, CAMP_TO)

local encounter = Encounter("Sir Leonard", {
	zone = zone,
	timeToSpawnMonsters = "1s",
})

function encounter:onReset()
	encounter:removeMonsters()
end

encounter:addRemoveMonsters():autoAdvance()

encounter
	:addStage({
		start = function()
			-- o evento de morte ja vem do monster.events do sir_leonard.lua
			local boss = Game.createMonster("Sir Leonard", BOSS_SPAWN, true, true)
			if boss then
				BOSS_SPAWN:sendMagicEffect(CONST_ME_ENERGYAREA)
				boss:say("Surrender or die!", TALKTYPE_MONSTER_YELL)
			end
		end,
	})
	:autoAdvance(FIGHT_SECONDS .. "s")

-- tempo esgotado: a historia expulsa os intrusos
encounter:addStage({
	start = function()
		for _, player in ipairs(zone:getPlayers() or {}) do
			player:teleportTo(EXIT_ON_TIMEOUT)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sir Leonard's laughter echoes as the story pushes you out of his camp.")
		end
		encounter:enterStage(Encounter.unstarted, true)
	end,
})

encounter:register()

local bossDeath = CreatureEvent("btl.leonard.Death")

function bossDeath.onDeath(creature)
	local players = zone:getPlayers() or {}
	for _, player in ipairs(players) do
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sir Leonard is defeated! A passage to the prison cells opens to the south - your familiar awaits.")
	end
	addEvent(function()
		encounter:cancelEvents()
		for _, m in ipairs(zone:getMonstersByName("Crusader Guardian") or {}) do
			m:getPosition():sendMagicEffect(CONST_ME_POFF)
			m:remove()
		end
		for _, player in ipairs(zone:getPlayers() or {}) do
			if player:getStorageValue(BTL.Rescued) < 1 then
				player:teleportTo(CELL_DROP)
				CELL_DROP:sendMagicEffect(CONST_ME_TELEPORT)
			else
				player:teleportTo(EXIT_ON_TIMEOUT)
			end
		end
		encounter:enterStage(Encounter.unstarted, true)
	end, 20 * 1000)
	return true
end

bossDeath:register()

-- entrada: o teleporte do cap. IV
local entry = MoveEvent()

function entry.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(BTL.Pages) < 5 and player:getStorageValue(BTL.Rescued) < 1 then
		player:teleportTo(fromPosition, true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The teleport rejects you. This part of the story is not yours to enter yet.")
		return true
	end
	if player:getStorageValue(BTL.QuillMission) < 2 then
		player:teleportTo(fromPosition, true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sir Leonard's seals repel you. Complete Quill's mission for your vocation first.")
		return true
	end
	local kv = player:kv():scoped("quest.btl")
	local nextFight = kv:get("leonard-cd") or 0
	if os.time() < nextFight then
		player:teleportTo(fromPosition, true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have faced Sir Leonard recently. The pages need time to rewrite his chapter.")
		return true
	end
	kv:set("leonard-cd", os.time() + COOLDOWN_SECONDS)
	-- teleportar DENTRO do onStepIn de um teleporte aninhado se perde (o /pos do E2E
	-- reproduzia): agenda para o tick seguinte
	local playerId = player:getId()
	addEvent(function()
		local p = Player(playerId)
		if not p then
			return
		end
		p:teleportTo(CAMP_ENTRY)
		CAMP_ENTRY:sendMagicEffect(CONST_ME_TELEPORT)
		if encounter.currentStage == Encounter.unstarted or #(zone:getMonstersByName("Sir Leonard") or {}) == 0 then
			encounter:reset()
			encounter:start()
		end
	end, 100)
	return true
end

entry:type("stepin")
entry:position(Position(32630, 32560, 11))
entry:position(Position(32631, 32560, 11))
entry:position(Position(32630, 32561, 11))
entry:position(Position(32631, 32561, 11))
entry:register()

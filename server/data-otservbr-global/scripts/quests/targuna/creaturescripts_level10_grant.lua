-- Targuna Quest: as duas primeiras missoes saem de graca no level 10.
--
-- Decisao do Felipe (2026-08-26, mesma linha do brinde do Castle Crasher no
-- eventcallbacks_arrival_hint): em OT ninguem quer refazer "mate o commander"
-- e "mate 20 piratas + junte 10 ovos". Ao ALCANCAR o level 10 (ou no primeiro
-- login de quem ja passou dele) o personagem recebe:
--   * "An Ancient Enemy"      -> estado 4 + 2 platinum coins + 1500 xp (Camilla)
--   * "A Long Lost Treasure"  -> estado 4 + adventurer backpack com corda (bau)
-- e um banner "Quest completed" por missao, com o mesmo nome que o quest log
-- mostra (o sufixo " (completed)" vem do Player.getMissionName).
--
-- A missao 3 ("Burning Heat", Emiliana, lvl 12) NAO entra: ela da a montaria
-- Reliable Ram e continua sendo jogada normalmente.

local GRANT_LEVEL = 10

local QUEST_NAME = "Targuna Quest"
local MISSION_ANCIENT_ENEMY = 1
local MISSION_LONG_LOST = 2

local KV_QUESTS = "targuna-level10-quests-v1"
local KV_REWARDS = "targuna-level10-rewards-v1"

local PLATINUM_ID = 3035
local PLATINUM_COUNT = 2
local ANCIENT_ENEMY_EXP = 1500
local ADVENTURER_BACKPACK_ID = 53074
local ROPE_ID = 3003

local PIRATES_TARGET = 20
local EGGS_TARGET = 10

local function bannerFor(player, missionIndex)
	local id = Game.getQuestIdByName(QUEST_NAME)
	if not id then
		return
	end

	-- getMissionName anexa " (completed)" quando a storage bateu o endValue (e o
	-- que o banner do cliente deles mostra), mas o pergaminho so tem UMA linha
	-- de 196 px para o nome: com o sufixo o texto sai cortado nas duas pontas.
	-- O sufixo fica no quest log, o banner leva o nome limpo.
	local nome = player:getMissionName(id, missionIndex):gsub(" %(completed%)$", "")
	player:sendQuestCompletedBanner(nome)
end

local function setAtLeast(player, storage, value)
	if player:getStorageValue(storage) < value then
		player:setStorageValue(storage, value)
	end
end

-- Marca as duas missoes como concluidas. Abre a questline junto: sem o
-- startStorage a linha inteira fica invisivel no quest log e os checks verdes
-- nao aparecem para quem nunca pisou em Targuna.
local function applyQuests(player)
	local targuna = Storage.Quest.U15_12.Targuna

	setAtLeast(player, targuna.Questline, 1)

	setAtLeast(player, targuna.AncientEnemy, 4)

	setAtLeast(player, targuna.LongLostPirates, PIRATES_TARGET)
	setAtLeast(player, targuna.TargunaEggs, EGGS_TARGET)
	setAtLeast(player, targuna.LongLostTreasure, 4)

	bannerFor(player, MISSION_ANCIENT_ENEMY)
	bannerFor(player, MISSION_LONG_LOST)
end

-- Recompensas das duas missoes. Guarda separada da dos storages: com a mochila
-- cheia a entrega falha, a kv NAO e' gravada e a proxima tentativa (login
-- seguinte) repete — igual ao par de guardas do elysera_initial_quests.
local function applyRewards(player)
	local backpack = player:addItem(ADVENTURER_BACKPACK_ID, 1)
	if not backpack then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Targuna has a reward waiting for you, but your backpack is full. Free some space and log in again.")
		return false
	end
	backpack:addItem(ROPE_ID, 1)

	player:addItem(PLATINUM_ID, PLATINUM_COUNT)
	player:addExperience(ANCIENT_ENEMY_EXP, true)

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Camilla's gift and the long lost treasure of Targuna are yours.")
	return true
end

local function grant(player)
	if player:getLevel() < GRANT_LEVEL then
		return
	end

	local kv = player:kv():scoped("elysera")

	if not kv:get(KV_QUESTS) then
		applyQuests(player)
		kv:set(KV_QUESTS, 1)
		logger.info("[TargunaLevel10Grant] missoes 1 e 2 concedidas para {}", player:getName())
	end

	if not kv:get(KV_REWARDS) then
		if applyRewards(player) then
			kv:set(KV_REWARDS, 1)
		end
	end
end

local grantLogin = CreatureEvent("TargunaLevel10GrantLogin")

function grantLogin.onLogin(player)
	player:registerEvent("TargunaLevel10GrantAdvance")
	grant(player)
	return true
end

grantLogin:register()

local grantAdvance = CreatureEvent("TargunaLevel10GrantAdvance")

function grantAdvance.onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL and newLevel >= GRANT_LEVEL and oldLevel < GRANT_LEVEL then
		grant(player)
	end

	return true
end

grantAdvance:register()

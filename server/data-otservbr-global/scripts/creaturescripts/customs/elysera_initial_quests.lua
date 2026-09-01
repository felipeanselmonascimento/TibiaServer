-- Estado inicial do quest log estilo RubinOT.
-- Mapeado dos prints de um personagem novo do RubinOT (2026-08-15): o char nasce com varias
-- questlines de ACESSO ja iniciadas/concluidas (barcos, Yalahar, Zao, Feyrist, Rashid...).
-- Aplica uma unica vez por personagem (guarda em kv "elysera.initial-quests").
--
-- Linhas do RubinOT SEM equivalente no nosso catalogo (nao aplicaveis por enquanto):
-- Task System, A Pirate's Tail, Dark Trails, Grimvale, Kilmaresh, Primal Ordeal, Soul War,
-- The Craddle of Monsters, The Order of the Lions, Too Hot To Handle, Within The Tides.
-- (Targuna existe desde 2026-08-26 — catalogo 053_targuna — mas nao entra aqui:
-- ela comeca vazia e abre sozinha na 1a saida de PZ em Targuna.)

local KV_KEY = "initial-quests-v1"
local ACHIEV_KV_KEY = "initial-achievements-v1"

-- Achievements que o RubinOT entrega como "Accomplished" para personagem novo
-- (prints de 2026-08-17). Sao os pares das questlines seedadas abaixo:
-- Ape City -> Friend of the Apes; Explorer Society -> Explorer + Sea Scout;
-- Travelling Trader -> Recognised Trader; Bigfoot's Burden -> Gnome Little
-- Helper + Matchmaker; Oramond/Rathleton -> os quatro ranks da cidade.
local initialAchievements = {
	"Explorer",
	"Recognised Trader",
	"Friend of the Apes",
	"Sea Scout",
	"Matchmaker",
	"Gnome Little Helper",
	"Rathleton Squire",
	"Rathleton Commoner",
	"Rathleton Inhabitant",
	"Rathleton Citizen",
}

-- Quests que no RubinOT aparecem 100% concluidas (check verde na lista):
-- percorre o catalogo em runtime e seta cada missao no proprio endValue.
-- (Barbarian Test Quest do RubinOT esta dentro de "The Ice Islands Quest" no nosso catalogo.)
local completedQuests = {
	["The Ape City"] = true,
	["The Explorer Society"] = true,
	["The Ice Islands Quest"] = true,
	["The Shattered Isles"] = true,
}

-- Estados parciais (storage -> valor), espelhando o painel de missoes dos prints.
local storagePlan = {
	-- Bigfoot's Burden: recrutamento feito, warzones 1-3 liberadas, reputacao 30 (rank I)
	{ Storage.Quest.U9_60.BigfootsBurden.QuestLine, 23 },
	{ Storage.Quest.U9_60.BigfootsBurden.QuestLineComplete, 2 },
	{ Storage.Quest.U9_60.BigfootsBurden.Shooting, 5 },
	{ Storage.Quest.U9_60.BigfootsBurden.Rank, 30 },
	{ Storage.Quest.U9_60.BigfootsBurden.Warzone1Access, 2 },
	{ Storage.Quest.U9_60.BigfootsBurden.Warzone2Access, 2 },
	{ Storage.Quest.U9_60.BigfootsBurden.Warzone3Access, 2 },

	-- Cults of Tibia: iniciada; Barkless no estado "find Leiden/Penitent"
	{ Storage.Quest.U11_40.CultsOfTibia.Questline, 1 },
	{ Storage.Quest.U11_40.CultsOfTibia.Minotaurs.JamesfrancisTask, 0 },
	{ Storage.Quest.U11_40.CultsOfTibia.Minotaurs.Mission, 1 },
	{ Storage.Quest.U11_40.CultsOfTibia.Barkless.Mission, 5 },
	{ Storage.Quest.U11_40.CultsOfTibia.Misguided.Mission, 2 },
	{ Storage.Quest.U11_40.CultsOfTibia.Orcs.Mission, 1 },
	{ Storage.Quest.U11_40.CultsOfTibia.Humans.Mission, 1 },

	-- Dangerous Depths / Forgotten Knowledge: so a linha iniciada
	{ Storage.Quest.U11_50.DangerousDepths.Questline, 1 },
	{ Storage.Quest.U11_02.ForgottenKnowledge.Tomes, 1 },

	-- In Service of Yalahar: missoes 1-9 completas, 10 pendente (acesso a cidade liberado)
	{ Storage.Quest.U8_4.InServiceOfYalahar.Questline, 51 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission01, 6 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission02, 8 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission03, 6 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission04, 6 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission05, 8 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission06, 5 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission07, 5 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission08, 4 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission09, 2 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.Mission10, 1 },
	-- ...e o que de fato ABRE a cidade: sem estes dois o quest log mostra a linha
	-- quase inteira mas nenhum capitao aceita a rota. TheWayToYalahar = 3 (missao do
	-- Wyrdin ja entregue) libera o Captain Max em Liberty Bay; TownsCounter = 5 libera
	-- Yalahar nos capitaes normais e no Karith (o greet dele so zera o contador se for -1).
	{ Storage.Quest.U8_4.InServiceOfYalahar.TheWayToYalahar, 3 },
	{ Storage.Quest.U8_4.InServiceOfYalahar.SearoutesAroundYalahar.TownsCounter, 5 },

	-- The Explorer Society: o applyCompletedQuests fecha as missoes, mas o QuestLine e o
	-- startStorageId do catalogo e sairia em 1 (startStorageValue). So que ele tambem e o
	-- CONTADOR que os NPCs leem (vai ate 62): em 1, o Wyrdin nao da a missao de Yalahar
	-- (exige >= 5) e o Angus/Mortimer nao deixam refazer o join (exigem QuestLine < 1).
	{ Storage.Quest.U7_6.ExplorerSociety.QuestLine, 62 },

	-- Rathleton (nosso "Oramond"): so a linha iniciada
	{ Storage.Quest.U10_50.OramondQuest.QuestLine, 1 },

	-- Adventurers Guild: The Lost Brother concluida
	{ Storage.Quest.U9_80.AdventurersGuild.QuestLine, 1 },
	{ Storage.Quest.U10_80.TheLostBrotherQuest, 3 },

	-- The Dream Courts: Haunted House/Seven Keys/Unsafe Release concluidas, principal pendente
	{ Storage.Quest.U12_00.TheDreamCourts.Main.Questline, 1 },
	{ Storage.Quest.U12_00.TheDreamCourts.WardStones.Questline, 1 },
	{ Storage.Quest.U12_00.TheDreamCourts.HauntedHouse.Questline, 6 },
	{ Storage.Quest.U12_00.TheDreamCourts.TheSevenKeys.Questline, 2 },
	{ Storage.Quest.U12_00.TheDreamCourts.UnsafeRelease.Questline, 3 },

	-- The Inquisition: missoes 1-6 completas (2 addons Demon Hunter), 7 pendente
	{ Storage.Quest.U8_2.TheInquisitionQuest.Questline, 2 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission01, 7 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission02, 3 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission03, 6 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission04, 3 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission05, 3 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission06, 3 },
	{ Storage.Quest.U8_2.TheInquisitionQuest.Mission07, 1 },

	-- The New Frontier: missoes 1-10 completas (acesso ao Zao); tomes/apoios ficam de fora
	{ Storage.Quest.U8_54.TheNewFrontier.Questline, 1 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission01, 3 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission02[1], 4 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission03, 3 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission04, 2 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission05[1], 2 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission06, 5 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission07[1], 2 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission08, 2 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission09[1], 3 },
	{ Storage.Quest.U8_54.TheNewFrontier.Mission10[1], 2 },

	-- The Secret Library: todas as frentes iniciadas no primeiro estado
	{ Storage.Quest.U11_80.TheSecretLibrary.Questlog, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.SmallIslands.Questline, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.LiquidDeath.Questline, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.Asuras.Questline, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.FalconBastion.Questline, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.Darashia.Questline, 1 },
	{ Storage.Quest.U11_80.TheSecretLibrary.MoTA.Questline, 1 },

	-- The Travelling Trader: missoes 1-6 completas; falta so declarar com o Rashid
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission01, 2 },
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission02, 5 },
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission03, 3 },
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission04, 3 },
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission05, 3 },
	{ Storage.Quest.U8_1.TheTravellingTrader.Mission06, 2 },

	-- Threatened Dreams: Troubled Animals concluida (acesso a Feyrist)
	{ Storage.Quest.U11_40.ThreatenedDreams.QuestLine, 1 },
	{ Storage.Quest.U11_40.ThreatenedDreams.Mission01[1], 16 },

	-- Wrath of the Emperor: missoes 1-9 completas, 10 pendente
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Questline, 1 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission01, 3 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission02, 3 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission03, 3 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission04, 3 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission05, 3 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission06, 5 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission07, 6 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission08, 2 },
	{ Storage.Quest.U8_6.WrathOfTheEmperor.Mission09, 2 },
}

local function applyCompletedQuests(player)
	for _, quest in pairs(Quests) do
		if completedQuests[quest.name] then
			if quest.startStorageId and quest.startStorageValue then
				player:setStorageValue(quest.startStorageId, math.max(player:getStorageValue(quest.startStorageId), quest.startStorageValue))
			end
			for _, mission in ipairs(quest.missions or {}) do
				player:setStorageValue(mission.storageId, mission.endValue)
			end
		end
	end
end

local initialQuests = CreatureEvent("ElyseraInitialQuests")

function initialQuests.onLogin(player)
	local kv = player:kv():scoped("elysera")

	if not kv:get(KV_KEY) then
		applyCompletedQuests(player)
		for _, entry in ipairs(storagePlan) do
			local storage, value = entry[1], entry[2]
			if player:getStorageValue(storage) < value then
				player:setStorageValue(storage, value)
			end
		end

		kv:set(KV_KEY, 1)
		logger.info("[ElyseraInitialQuests] estado inicial de quests aplicado para " .. player:getName())
	end

	-- guarda separada da de quests: personagens que ja passaram pela seed
	-- antiga tambem ganham os achievements no proximo login
	if not kv:get(ACHIEV_KV_KEY) then
		for _, name in ipairs(initialAchievements) do
			if not player:hasAchievement(name) then
				player:addAchievement(name, false) -- false = sem mensagem no login
			end
		end

		kv:set(ACHIEV_KV_KEY, 1)
		logger.info("[ElyseraInitialQuests] achievements iniciais aplicados para " .. player:getName())
	end

	return true
end

initialQuests:register()

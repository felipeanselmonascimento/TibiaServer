-- Targuna Quest (update 15.12): a quest line da ilha de chegada. Estrutura e
-- requisitos do TibiaWiki (Targuna Quest/Spoiler); os estados espelham o esquema
-- compacto de storage documentado em storages.lua. A linha abre na PRIMEIRA
-- saida de PZ em Targuna (eventcallbacks_arrival_hint.lua, o mesmo gatilho do
-- popup de chegada) — e o cruzamento do startValue dispara o banner
-- "Quest started" do client (sendQuestStartedBanner em libs/functions/quests.lua).
local PIRATES_TARGET = 20
local EGGS_TARGET = 10

local quest = {
	name = "Targuna Quest",
	startStorageId = Storage.Quest.U15_12.Targuna.Questline,
	startStorageValue = 1,
	missions = {
		-- Lizzie (vila) -> Lizard Commander no Hidden Lizard Temple ->
		-- reportar a Lizzie -> presente da Camilla (2 platinum + 1500 xp)
		[1] = {
			name = "An Ancient Enemy",
			storageId = Storage.Quest.U15_12.Targuna.AncientEnemy,
			missionId = 11004,
			startValue = 1,
			endValue = 4,
			states = {
				[1] = "The researcher Lizzie discovered an ancient lizard clan hiding inside the temple ruins of \z
					Targuna. Enter the Hidden Lizard Temple north of the village and defeat the Lizard Commander.",
				[2] = "You have defeated the Lizard Commander. Report your success to Lizzie.",
				[3] = "Lizzie thanked you for putting an end to the lizard clan. Visit mayor Camilla at her \z
					office - she has a gift for you.",
				[4] = "You saved Targuna from the ancient lizard clan and Camilla rewarded you for it.",
			},
		},
		-- Sterling (pier, lvl 10) -> piratas + ovos em Aragonia (Morla) ->
		-- Old Treasure Map -> X marcado -> bau (adventurer backpack)
		[2] = {
			name = "A Long Lost Treasure",
			storageId = Storage.Quest.U15_12.Targuna.LongLostTreasure,
			missionId = 11005,
			startValue = 1,
			endValue = 4,
			states = {
				[1] = function(player)
					local pirates = math.min(math.max(player:getStorageValue(Storage.Quest.U15_12.Targuna.LongLostPirates), 0), PIRATES_TARGET)
					local eggs = math.min(math.max(player:getStorageValue(Storage.Quest.U15_12.Targuna.TargunaEggs), 0), EGGS_TARGET)
					return string.format(
						"Sterling asked you to deal with the pirates that crash landed on Aragonia and to rescue \z
						Morla's tortoise eggs. His turtle Matilda carries you there from the pier. You have slain \z
						%d of %d pirates and rescued %d of %d eggs.",
						pirates,
						PIRATES_TARGET,
						eggs,
						EGGS_TARGET
					)
				end,
				[2] = "Morla thanked you with an old treasure map she found in the sand. Bring it to Sterling - \z
					he might be able to decrypt it.",
				[3] = "Sterling marked the spot on your map: the X lies on Targuna itself. Grab a shovel and dig \z
					up the treasure before someone else does.",
				[4] = "You dug up the long lost treasure and found an adventurer backpack inside the chest.",
			},
		},
		-- Emiliana (casa, lvl 12) -> portal do Crimson Court -> Herald of Fire
		-- -> Bunch of Turnips + 5000 xp -> carneiro (mount Reliable Ram)
		[3] = {
			name = "Burning Heat",
			storageId = Storage.Quest.U15_12.Targuna.BurningHeat,
			missionId = 11006,
			startValue = 1,
			endValue = 5,
			states = {
				[1] = "Emiliana needs help with the danger lurking inside her wicked portal. Go upstairs in her \z
					house and walk through the portal into the Crimson Court - she will brief you inside.",
				[2] = "Somewhere below the upper level of the Crimson Court resides the Herald of Fire. Find him \z
					and defeat him to end his reign of terror once and for all.",
				[3] = "You have defeated the Herald of Fire! Use the portal to the south and report back to Emiliana.",
				[4] = "Emiliana gifted you a bunch of turnips for your help. Maybe the lonely ram on Targuna \z
					wouldn't mind taking a bite or two ...",
				[5] = "You fed the lonely ram of Targuna and it joined you as a loyal mount. What a reliable friend!",
			},
		},
	},
}

return quest

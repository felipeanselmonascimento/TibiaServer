-- Newhaven (update 15.12): a quest da ilha de iniciante. O wiki publica so o
-- infobox (log=yes, level 2, recompensas Guardian Ring + 1.600 XP + Scarf ou
-- Platinum Coin); a estrutura da quest line — nome "Newhaven" e as missoes
-- Welcome to Newhaven / Lost Wisdom (com a descricao dela) — veio do quest log
-- do RubinOT (print de 2026-08-23). Protect the Village e a task do Gustavo
-- documentada na pagina do Guardian Ring.
local quest = {
	name = "Newhaven",
	startStorageId = Storage.Quest.U15_12.Newhaven.Citizen,
	startStorageValue = 1,
	missions = {
		-- Comeca ao "passar o teleport" da chegada (na nossa ilha, a praia do
		-- naufragio — o mesmo instante em que a quest line abre) e fecha
		-- quando o jogador embarca com a Anna (Citizen 1 -> 2, anna.lua).
		[1] = {
			name = "Welcome to Newhaven",
			storageId = Storage.Quest.U15_12.Newhaven.Citizen,
			missionId = 11003,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Shipwrecked, you have washed ashore on Newhaven. Choose a vocation at the altar, gear up \z
					at the village and grow to level 8 - then Anna's ferry can take you to the mainland.",
				[2] = "You have left Newhaven and begun your journey on the mainland. There is no way back.",
			},
		},
		[2] = {
			name = "Lost Wisdom",
			storageId = Storage.Quest.U15_12.Newhaven.MissingBook,
			missionId = 11001,
			startValue = 1,
			endValue = 2,
			states = {
				-- descricao 1:1 do quest log do RubinOT
				[1] = "The spelltrainer Viola asked you to find her lost book. She said it could be inside the \z
					Mines on the north-east side of Newhaven.",
				[2] = "You returned the book of wisdom to Viola. Now she can finally get back to reading more about magic.",
			},
		},
		[3] = {
			name = "Protect the Village",
			storageId = Storage.Quest.U15_12.Newhaven.MuglexTask,
			missionId = 11002,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Gustavo, The Guard asked you to kill 20 Muglex Clan Footmen and Assassins in the hunting \z
					grounds north of the village gate. Report back to him when you are done.",
				[2] = "You defeated 20 muglex goblins and Gustavo rewarded you. The village sleeps better because of you.",
			},
		},
	},
}

return quest

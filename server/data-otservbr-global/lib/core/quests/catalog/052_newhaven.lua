-- Newhaven Quest (update 15.12): a quest da ilha de iniciante. O wiki publica
-- so o infobox (log=yes, level 2, recompensas Guardian Ring + 1.600 XP + Scarf
-- ou Platinum Coin) — os textos dos estados sao nossos.
local quest = {
	name = "Newhaven Quest",
	startStorageId = Storage.Quest.U15_12.Newhaven.Citizen,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Missing Book",
			storageId = Storage.Quest.U15_12.Newhaven.MissingBook,
			missionId = 11001,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Viola has lost one of her favourite books. It is said to lie in a chest in the north-eastern \z
					part of the island, where the corruption is strongest. Bring it back to her.",
				[2] = "You returned the book of wisdom to Viola. Now she can finally get back to reading more about magic.",
			},
		},
		[2] = {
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

-- Between the Lines Quest (Summer Update 2025). Missoes e textos seguem o fluxo oficial
-- (TibiaWiki, Between the Lines Quest/Spoiler): Inkwing em Carlin -> paginas de Edron ->
-- preparacao por vocacao -> Book World (caps. I-IV) -> Sir Leonard -> resgate do familiar.
local BTL = Storage.Quest.U15_10.BetweenTheLines

local quest = {
	name = "Between the Lines Quest",
	startStorageId = BTL.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Pen and Sword",
			storageId = BTL.Inkwing,
			missionId = 11020,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "A monster jumped out of a children's book in Phillip's school in Carlin! It left traces of ink - follow them in the surroundings of the city and put an end to it.",
				[2] = "You have defeated the inkwing. Report back to Phillip in Carlin.",
				[3] = "Phillip asked you to travel to the Ivory Towers in Edron and talk to Wyrdin, who might know more about books coming to life.",
			},
		},
		[2] = {
			name = "The Torn Pages",
			storageId = BTL.Pages,
			missionId = 11021,
			startValue = 1,
			endValue = 5,
			states = {
				[1] = "Wyrdin granted you access to the caves beneath the academy. Find the three torn out illuminated book pages hidden there and bring them to him.",
				[2] = "Wyrdin broke the spell on two pages. Put them back into the books in the academy towers - one in the central tower, one in the southernmost tower.",
				[3] = "Both academy pages are back in place. Report to Wyrdin - he is researching how to break the spell on the third page.",
				[4] = "Wyrdin neutralised the third page. Put it back into the book in Daniel Steelsoul's library at Edron Castle.",
				[5] = "Inky claws dragged your familiar spirit into the book! Report to Wyrdin at once.",
			},
		},
		[3] = {
			name = "Well Prepared",
			storageId = BTL.Preparation,
			missionId = 11022,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "To enter the world of the written word you need what your vocation requires: an ink-coated sword (knight), the sacred writings of Getema (paladin), a phoenix feather quill (sorcerer), red and blue pigment (druid) or meditation in Blue Valley (monk). Then report to Wyrdin.",
				[2] = "You meditated between the statues of Blue Valley and achieved the necessary insight. Report to Wyrdin.",
			},
		},
		[4] = {
			name = "Between the Lines",
			storageId = BTL.QuillMission,
			missionId = 11023,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Quill gave you a task to prepare for facing Sir Leonard: lion hydras for knights, target practice for paladins, a deer fur brush for druids, arcane candles for sorcerers, and Death's insight for monks. The story itself will show you the way.",
				[2] = "You are well prepared. Descend through the chapters of the book and face Sir Leonard, the leader of the crusaders.",
			},
		},
		[5] = {
			name = "Familiar Saving",
			storageId = BTL.Rescued,
			missionId = 11024,
			startValue = 1,
			endValue = 1,
			states = {
				[1] = "You have freed your familiar from Sir Leonard's prison! Report to Wyrdin in Edron for your reward.",
			},
		},
		[6] = {
			name = "Stolen Accessories",
			storageId = BTL.Reward,
			missionId = 11025,
			startValue = 1,
			endValue = 1,
			states = {
				[1] = "Wyrdin rewarded you with the Illuminator outfit. Two accessories are still missing: a scallop shell and a sand-filled horn, stolen by thieves hiding inside paintings in Liberty Bay, Venore and Yalahar.",
			},
		},
	},
}

return quest

-- The Order of the Stag Quest (Winter Update 2025, 15.20). Missoes e textos seguem
-- o fluxo oficial (TibiaWiki, The Order of the Stag Quest/Spoiler): writ sob a
-- catedral de Bounac -> travessia para a Isle of Ada -> minas -> bicos de night
-- harpy -> limpeza do castelo -> Court Warlock. Opcionais: Supplies for the
-- Steadfast (Harlan) e Emmanuelle's Boat Repair (Demeron).
local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local quest = {
	name = "The Order of the Stag Quest",
	startStorageId = STAG.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Etzel Writ",
			storageId = STAG.Writ,
			missionId = 11026,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Kesar the Younger asked you to retrieve an old family writ from a sealed chamber below the cathedral of Bounac. Your frozen starlight should reveal the way down from the sacred halls above it.",
				[2] = "You retrieved the frost-covered writ of the Etzel family. Bring it to Kesar the Younger.",
				[3] = "Kesar told you to show the writ to Captain Banner on the Isle of Ada. A small fishing boat waits on the shore south of the castle of Bounac.",
			},
		},
		[2] = {
			name = "Finding the Heir of Eldoran",
			storageId = STAG.Mines,
			missionId = 11027,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Second in Command Demeron opened the mines to the north west of the expedition camp. Fight your way through them and further into the isle.",
				[2] = "You have explored the mines of the Isle of Ada. Make your way up to the castle of the Order of the Stag.",
			},
		},
		[3] = {
			name = "Night Harpy Beaks",
			storageId = STAG.Harpies,
			missionId = 11028,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Guard Captain Hartford asked for proof of help against the night harpy scourge: skin twenty beaks from night harpies killed at night, using an obsidian knife, and bring them to him.",
				[2] = "Hartford granted you access to the upper hall of the Stag Bastion, where Eldoran the Ambitious resides.",
			},
		},
		[4] = {
			name = "Cleaning up the Castle",
			storageId = STAG.Cleanup,
			missionId = 11029,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Eldoran the Ambitious asked you to commit the three fallen knights in the castle yard to the flames. Use each corpse next to the burning piles.",
				[2] = "The fallen knights of the Stag rest at last. Ask Eldoran for his mission.",
			},
		},
		[5] = {
			name = "The Court Warlock",
			storageId = STAG.Warlock,
			missionId = 11030,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Eldoran wants his treacherous court warlock dead. Cross the basement of the tamed frazzlemaws and the Blood Gorge, climb the west tower and ask Captain Banner about the wall.",
				[2] = "The Court Warlock is dead. Report to Eldoran the Ambitious.",
				[3] = "Eldoran rewarded you with the broken sword of Eldoran Etzel. Kesar the Younger in Bounac will want to hear all of it.",
			},
		},
		[6] = {
			name = "Supplies for the Steadfast",
			storageId = STAG.Harlan,
			missionId = 11031,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Lieutenant Harlan asked for 20 pieces of tender venison to keep the mine camp supplied. The deer and stags of the isle carry it.",
				[2] = "The camp of the steadfast is well supplied, thanks to you.",
			},
		},
		[7] = {
			name = "Emmanuelle's Boat Repair",
			storageId = STAG.BoatRepair,
			missionId = 11032,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Second in Command Demeron needs spare parts to repair the Emmanuelle: 30 salvaged iron parts, 20 salvaged bronze parts and 10 salvaged silver parts. The Raubritter hoard that kind of scrap.",
				[2] = "You delivered the spare parts and received the mariner's compass from the Antoinette.",
			},
		},
	},
}

return quest

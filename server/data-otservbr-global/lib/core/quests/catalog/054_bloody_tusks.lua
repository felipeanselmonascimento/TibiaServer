-- Bloody Tusks Quest (Summer Update 2025). Missoes e textos seguem o quest log oficial
-- (TibiaWiki, Bloody Tusks Quest/Spoiler). No Elysera a parte de ACESSO e concedida pronta no
-- level 250 (scripts/quests/bloody_tusks/creaturescripts_level_250_access.lua): as dez
-- primeiras missoes ja nascem concluidas e so "The Father of Vampires" (Vladrukh -> montaria
-- Gloom Maw com a Anaztassja) fica aberta. Storages: 1 = em andamento, 2 = feita.
local BT = Storage.Quest.U15_10.BloodyTusks

local quest = {
	name = "Bloody Tusks Quest",
	startStorageId = BT.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Into the Grave",
			storageId = BT.IntoTheGrave,
			missionId = 11007,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "An ominous bat in Edron told you the grave is calling you. Go up the hill north of Telas, levitate down to the ominous grave and use it.",
				[2] = "Anaztassja Moroia told you about Vladrukh, an orc turned vampire who is raising an army of orcish half-breeds on Vengoth. She granted you her magic to pierce the wards of his lair.",
			},
		},
		[2] = {
			name = "Through the Mist",
			storageId = BT.ThroughTheMist,
			missionId = 11008,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Travel to Vengoth and walk north towards the Norcferatu fortress. Anaztassja awaits you past the mist, east of the stairs.",
				[2] = "Anaztassja wants you to find the ancestral cave and communicate with the orcish ancestor spirits so that the wards can be breached.",
			},
		},
		[3] = {
			name = "The Wrath of the Ancestors",
			storageId = BT.TheWrathOfTheAncestors,
			missionId = 11009,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Find the ancestral cave inside the fortress and talk to an orcish ancestor spirit.",
				[2] = "The ancestor spirits demand that you appease them to gain their support.",
			},
		},
		[4] = {
			name = "Dance of Death",
			storageId = BT.DanceOfDeath,
			missionId = 11010,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Perform the Ritual Dance of the Red Moon: stand on an ominous mark and turn around until the spirits are appeased.",
				[2] = "You have appeased the orcish ancestors. Report back to Anaztassja.",
			},
		},
		[5] = {
			name = "Bloodbath",
			storageId = BT.Bloodbath,
			missionId = 11011,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "To fool the wards of the deeper dungeons you must undergo the baptism of blood. Slip past the blind monstrosity and endure Vladrukh's bloodbath.",
				[2] = "You gained the sacrament of blood and now carry the Norcferatu mark. Report back to Anaztassja.",
			},
		},
		[6] = {
			name = "Breaking in",
			storageId = BT.BreakingIn,
			missionId = 11012,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Lure the behemoth of the ancestors to the gate with Norcferatu talismans so that it breaks the blood guardian's ward.",
				[2] = "The gate is unguarded. Hurry down into Vladrukh's dungeons.",
			},
		},
		[7] = {
			name = "Into the Vampire's Lair",
			storageId = BT.IntoTheVampiresLair,
			missionId = 11013,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Find Anaztassja in the dungeons beneath the fortress.",
				[2] = "Anaztassja will break the final seals. Enter the teleport and protect her while she concentrates on the incantation.",
			},
		},
		[8] = {
			name = "The Blood Ritual",
			storageId = BT.TheBloodRitual,
			missionId = 11014,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Protect Anaztassja from the Norcferatu minions and abominations pouring out of the mist. Kill the Norcferatu Monstrosity.",
				[2] = "The final seals are broken. Report back to Anaztassja.",
			},
		},
		[9] = {
			name = "Facing the True Threat",
			storageId = BT.FacingTheTrueThreat,
			missionId = 11015,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Find Anaztassja deeper in the dungeons.",
				[2] = "The Norcferatu shaman has become a monstrosity of mutated flesh. You will have to kill him from the inside.",
			},
		},
		[10] = {
			name = "The Belly of the Beast",
			storageId = BT.TheBellyOfTheBeast,
			missionId = 11016,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Step on the blood pool, survive the digestive fluid and the vampiric flesh, and destroy the shaman's vile heart.",
				[2] = "The shaman is dead and the wards are shattered. Report back to Anaztassja.",
			},
		},
		[11] = {
			name = "The Father of Vampires",
			storageId = BT.TheFatherOfVampires,
			missionId = 11017,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Enter Vladrukh's blood lair and destroy the usurper vampire once and for all. Hit quick and hard - don't give him time to regenerate.",
				[2] = "You have defeated Vladrukh! Report to Anaztassja for your reward.",
				[3] = "Anaztassja rewarded you with a Gloom Maw mount. The Norcferatu fortress and its dungeons are open to you.",
			},
		},
	},
}

return quest

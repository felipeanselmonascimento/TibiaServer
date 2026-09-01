-- Bloody Tusks Quest (Summer Update 2025): a vampira que conduz a quest.
-- Um unico NPC em quatro posicoes; o andar em que ele esta escolhe o estagio:
--   z8  sala do tumulo em Edron  (call / entity)
--   z6  fortaleza Norcferatu     (business: espiritos -> batismo -> talismas)
--   z10 dungeons                 (step: Blood Ritual)
--   z11 dungeons                 (shaman / vladrukh / recompensa)
-- Falas da TibiaWiki. No Elysera o acesso vem pronto no level 250 (ver
-- scripts/quests/bloody_tusks/creaturescripts_level_250_access.lua); o que sobra de
-- mecanica e o Vladrukh, que entrega a montaria Gloom Maw por aqui (keyword reward).
local internalNpcName = "Anaztassja Moroia"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 312,
}

npcConfig.flags = {
	floorchange = false,
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

local BT = Storage.Quest.U15_10.BloodyTusks
local GLOOM_MAW_MOUNT = 236 -- mounts.xml: Gloom Maw (clientid 1866)

local function stageOf(npc)
	return npc:getPosition().z
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end

	local z = stageOf(npc)
	if z == 8 then
		if player:getStorageValue(BT.IntoTheGrave) < 1 then
			npcHandler:resetNpc(creature)
			return false
		elseif player:getStorageValue(BT.IntoTheGrave) == 1 then
			npcHandler:setMessage(MESSAGE_GREET, "Ah, so at last you decided to answer my {call}.")
		else
			npcHandler:setMessage(MESSAGE_GREET, "Vengoth awaits, puppy. I shall meet you at the orcish fortress with further instructions.")
		end
	elseif z == 6 then
		if player:getStorageValue(BT.ThroughTheMist) < 1 then
			npcHandler:resetNpc(creature)
			return false
		end
		npcHandler:setMessage(MESSAGE_GREET, "There you are. Your obvious choice how to infiltrate the fortress is telling! However, there is {business} at hand.")
	elseif z == 10 then
		if player:getStorageValue(BT.BreakingIn) < 2 and player:getStorageValue(BT.IntoTheVampiresLair) < 1 then
			npcHandler:resetNpc(creature)
			return false
		end
		npcHandler:setMessage(MESSAGE_GREET, "Here we are. Our progress is astonishing. Yet the next {step} will be crucial!")
	else
		if player:getStorageValue(BT.TheBloodRitual) < 2 then
			npcHandler:resetNpc(creature)
			return false
		elseif player:getStorageValue(BT.TheFatherOfVampires) == 2 then
			npcHandler:setMessage(MESSAGE_GREET, "Vladrukh is no more. You have proven surprisingly useful, mortal. Ask me for your {reward}.")
		elseif player:getStorageValue(BT.TheFatherOfVampires) >= 3 then
			npcHandler:setMessage(MESSAGE_GREET, "Our business is concluded, puppy. Do not linger in the dark.")
		elseif player:getStorageValue(BT.TheBellyOfTheBeast) == 2 then
			npcHandler:setMessage(MESSAGE_GREET, "The shaman is dead, the wards shattered, now you can proceed to kill {Vladrukh}!")
		else
			npcHandler:setMessage(MESSAGE_GREET, "You will first have to kill the Norcferatu {shaman}, only then you can proceed to kill Vladrukh!")
		end
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local player = Player(creature)
	if not player then
		return false
	end

	local playerId = creature:getId()
	local z = stageOf(npc)

	if z == 8 then
		if MsgContains(message, "call") and player:getStorageValue(BT.IntoTheGrave) == 1 then
			npcHandler:say("The world is facing a new threat of .. rather peculiar origin. The vile orc Vladrukh and his brethren managed to obtain some preserved blood of an ancient {entity}.", npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif MsgContains(message, "entity") and npcHandler:getTopic(playerId) == 1 then
			npcHandler:say({
				"They used the blood to turn themselves into vampires. From the initial five, only two survived the process. ...",
				"The tribe's shaman, Gloutorok, was turned into an abominable creature, cursed with eternal hunger. ...",
				"The chieftain, Vladrukh, however, did indeed usurp vampiric powers. ...",
				"Yet, due to the method of his turning, or his orcish biology, he retained his ... virility. ...",
				"He has fathered a new generation of orcs, not fully orcs, not fully vampires either. ...",
				"They are strong, resilient, full of orcish rage, yet free from the usual vampiric weaknesses. Especially, they can withstand that accursed sunlight. ...",
				"Over time, he raised an entire army of these half-breeds, turning his whole clan into such abominations. ...",
				"Now, he even invites other despicable orcs to join him, to become vampires themselves and sire more warriors for the empire he dreams to build. ...",
				"My ... master is not pleased by this prospect and cannot allow it to happen. Of course, it's beneath him to deal with orcish rabble personally. ...",
				"But as luck would have it, there are always aspiring heroes and world-savers like you to do the dirty work. ...",
				"So be good little puppies and get rid of that despicable orc. ...",
				"He hides in his lair on Vengoth ... ah, that insolence alone should earn him a painful death. He believes himself safe behind primitive wards, powered by orcish magic. ...",
				"The fool is mistaken! Orcish magic is no match for someone who has studied the arcane arts for centuries ... like me. ...",
				"And lucky for you, as your temporary ally, I will grant you my magic to pierce his protection and enter his vile lair. ...",
				"There, I shall meet you again with further instructions. Now be gone and do as your better commands you, puppy. ...",
				"Do what you're best at ... some slaughtering, some looting, and all that brutish nonsense you mortals are so fond of. ...",
				"And hurry, for you mortals, the clock is always ticking. I'd hate for my puppy to die of old age before the job is done.",
			}, npc, creature, 100)
			player:setStorageValue(BT.IntoTheGrave, 2)
			player:setStorageValue(BT.ThroughTheMist, 1)
			npcHandler:setTopic(playerId, 0)
		end
	elseif z == 6 then
		if MsgContains(message, "business") then
			if player:getStorageValue(BT.ThroughTheMist) == 1 then
				npcHandler:say({
					"The fortress is protected by several powerful wards, some are even dating back to a time where the Norcferatu were common orcs. ...",
					"And that's our inroad to break them. The ancestor spirits of the Norcferatu will not be happy of what has become of their tribe. By gaining their support, we will be able to breach the protective magic. ...",
					"Find the ancestral cave and find a way to communicate the ancestor spirits! I will put a spell on you that will enable you to see them and interact with them. ...",
					"Then convince them to assist us in stopping Vladrukh.",
				}, npc, creature, 100)
				player:setStorageValue(BT.ThroughTheMist, 2)
				player:setStorageValue(BT.TheWrathOfTheAncestors, 1)
			elseif player:getStorageValue(BT.DanceOfDeath) == 2 and player:getStorageValue(BT.Bloodbath) < 1 then
				npcHandler:say({
					"You have indeed appeased the spirits of the orcish ancestors. ...",
					"The deeper dungeons of blood tusk keep are warded against unwanted intruders. Only those marked as Vladrukhs kin are allowed to enter. To fool the wards you will have to undergo the baptism of blood. ...",
					"Find Vladruks bloodbath and endure the gruesome bath for long enough, to receive the mark of the vampire. ...",
					"Be warned though, a blind monstrosity will guard the bath. You will either have to be extremely quick or better trick the monster somehow, to enter the chamber.",
				}, npc, creature, 100)
				player:setStorageValue(BT.Bloodbath, 1)
			elseif player:getStorageValue(BT.Bloodbath) == 2 and player:getStorageValue(BT.BreakingIn) < 1 then
				npcHandler:say({
					"Ah, good! I can smell the vile orcish blood on you. That primitive, wild smell suits you oddly well. Alas, we have to prepare our next step. ...",
					"You now carry the Norcferatu' mark and the wards are weakened, yet there is still one problem ahead. ...",
					"The shaman summoned some abomination from a realm of blood and gore, to serve as Vladruks guardian. But I devised a plan, how to disable it for a while in a quick, yet somewhat messy way. ...",
					"Acquire some orcish talismans. When you throw them at the ancient summoning portal that the orcish ancestors used in the past, they will summon forth a behemoth that is under their control. ...",
					"Yet they only control its movements but can not see through its eyes. They will sense the magic of orcish talismans though and will be able to follow their trail. ...",
					"Use this to lure the behemoth towards the gate and watch mayhem to break loose. ...",
					"Once done though, you'll have to act quickly and use the unguarded gate to slip to Vladrukhs dungeons. ...",
					"Easy enough, I'd say. So venture forth, brave heroes.",
				}, npc, creature, 100)
				player:setStorageValue(BT.BreakingIn, 1)
			elseif player:getStorageValue(BT.TheWrathOfTheAncestors) >= 1 and player:getStorageValue(BT.DanceOfDeath) < 2 then
				npcHandler:say("The ancestor spirits await you in their cave, puppy. Convince them to assist us.", npc, creature)
			elseif player:getStorageValue(BT.Bloodbath) == 1 then
				npcHandler:say("Find Vladruks bloodbath and endure it, then return to me.", npc, creature)
			elseif player:getStorageValue(BT.BreakingIn) >= 1 then
				npcHandler:say("Lure the behemoth to the gate with the orcish talismans and slip into Vladrukhs dungeons. I shall wait for you there.", npc, creature)
			end
		end
	elseif z == 10 then
		if MsgContains(message, "step") then
			if player:getStorageValue(BT.IntoTheVampiresLair) < 2 then
				npcHandler:say({
					"I will break the final seals that protect the heads of this despicable, orcish cabal. I need you to protect me while I concentrate on the incantation. ...",
					"They will for sure send their minions to destroy us and have them protected with magic of their own. But I have prepared weaponry and powerful magic to help you protecting me. ...",
					"Get the weapons from the chests and step on the magic symbols I prepared to receive the power of the spells that I prepared. ...",
					"Look out for the leaders amongst their ranks. If you kill them you can use my enchantments to empower my spells even more. Use that power to smite our enemies. ...",
					"Ah, and occasionally I might be able to summon a bat to assist you a little.",
				}, npc, creature, 100)
				player:setStorageValue(BT.IntoTheVampiresLair, 2)
				if player:getStorageValue(BT.TheBloodRitual) < 1 then
					player:setStorageValue(BT.TheBloodRitual, 1)
				end
			elseif player:getStorageValue(BT.TheBloodRitual) >= 2 then
				npcHandler:say("The seals are broken, puppy. Vladrukh's shaman and the usurper himself await you below.", npc, creature)
			else
				npcHandler:say("Enter the teleport and protect me while I break the seals, puppy.", npc, creature)
			end
		end
	else
		if MsgContains(message, "shaman") and player:getStorageValue(BT.TheBloodRitual) == 2 and player:getStorageValue(BT.TheBellyOfTheBeast) < 2 then
			npcHandler:say({
				"The shaman is now a monstrosity of mutated flesh. You will have to kill him from the inside! ...",
				"Yes, that means you must be swallowed by him and somehow reach his vile heart and destroy it.",
			}, npc, creature, 100)
			player:setStorageValue(BT.FacingTheTrueThreat, 2)
			if player:getStorageValue(BT.TheBellyOfTheBeast) < 1 then
				player:setStorageValue(BT.TheBellyOfTheBeast, 1)
			end
		elseif MsgContains(message, "vladrukh") and player:getStorageValue(BT.TheBellyOfTheBeast) == 2 and player:getStorageValue(BT.TheFatherOfVampires) < 2 then
			npcHandler:say({
				"Now the time has come, to face Vladrukh. You have proven surprisingly effective. I commend you for your efforts. Now it's time to face the usurper vampire and destroy him once and for all! ...",
				"Enter Vladrukhs blood lair and find a way to defeat him. Be warned that you have to hit quick and hard. Don't give him the time to regenerate or all is lost. Good luck, mortal.",
			}, npc, creature, 100)
			player:setStorageValue(BT.TheFatherOfVampires, 1)
		elseif MsgContains(message, "reward") and player:getStorageValue(BT.TheFatherOfVampires) == 2 then
			npcHandler:say("Take this beast as a token of my ... appreciation. It obeys, as you did. Now be gone, puppy, and remember who let you live.", npc, creature)
			player:addMount(GLOOM_MAW_MOUNT)
			player:setStorageValue(BT.TheFatherOfVampires, 3)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_FAREWELL, "Do hurry, puppy. The clock is always ticking for your kind.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "How rude. Mortals.")

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)

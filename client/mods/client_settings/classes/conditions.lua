local var_0_0 = {
	{
		visibleHud = true,
		visibleBar = true,
		name = "poisoned",
		path = "/images/arcs/conditions/player-state-flags-00",
		icon = Icons[PlayerStates.Poison].path,
		id = Icons[PlayerStates.Poison].id,
		tooltipBar = tr("You are poisoned"),
		tooltip = tr("This condition of the earth damage type can be caused by spells or\ncertain monsters. The total damage dealt by poisons can vary\ngreatly, but any poisoning can be easily removed by using the\n\"Cure Poison\" spell or the \"Cure Poison Rune\".")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-01",
		name = "burning",
		icon = Icons[PlayerStates.Burn].path,
		id = Icons[PlayerStates.Burn].id,
		tooltipBar = tr("You are burning"),
		tooltip = tr("This is a harmful effect of the fire damage type that causes your\ncharacter to lose hit points over an extended period of time. Until it\nends, a searing flame will appear on your character at regular\nintervals. The damage dealt by the fire depends on its source.\nDruids have the magical ability to cure any burning.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-02",
		name = "electrified",
		icon = Icons[PlayerStates.Energy].path,
		id = Icons[PlayerStates.Energy].id,
		tooltipBar = tr("You are electrified"),
		tooltip = tr("Electrified is a condition of the energy damage type that causes\nprolonged hit point loss, similar to the burning condition caused by\nfire. A flash of electrical energy will appear on your character at\nregular intervals, dealing damage each time it occurs. As with\nburning, only druids have the power to end this unpleasant\ncondition using the \"Cure Electrification\" spell.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-15",
		name = "bleeding",
		icon = Icons[PlayerStates.Bleeding].path,
		id = Icons[PlayerStates.Bleeding].id,
		tooltipBar = tr("You are bleeding"),
		tooltip = tr("Sometimes, creatures inflict heavy wounds on your character that\nbleed for a certain period of time. While losing blood, your\ncharacter becomes increasingly weak and loses health points over\ntime. Those who know the \"Cure Bleeding\" spell are fortunate, as\nthey can instantly force the gaping wound to close.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-27",
		name = "agony",
		icon = Icons[PlayerStates.Agony].path,
		id = Icons[PlayerStates.Agony].id,
		tooltipBar = tr("You are in agony"),
		tooltip = tr("If a character is afflicted with agony, they will continuously take\ndamage over time. There is no way to cure, block or resist this\neffect - the only option is to endure it until it fades.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-28",
		name = "powerless",
		icon = Icons[PlayerStates.Powerless].path,
		id = Icons[PlayerStates.Powerless].id,
		tooltipBar = tr("You are Powerless"),
		tooltip = tr("If a character is affected by Powerless, they are unable to cast\nattack spells or use offensive runes.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-19",
		name = "rooted",
		icon = Icons[PlayerStates.Rooted].path,
		id = Icons[PlayerStates.Rooted].id,
		tooltipBar = tr("You are rooted"),
		tooltip = tr("If a monster casts this powerful spell on your character, your\ncharacter will be unable to move for a few seconds. This effect\ncannot be removed.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-20",
		name = "feared",
		icon = Icons[PlayerStates.Feared].path,
		id = Icons[PlayerStates.Feared].id,
		tooltipBar = tr("You are feared"),
		tooltip = tr("Feared is a condition that certain monsters can cast on you. If you\nare feared, you temporarily lose control of your character. During\nthis time, your character will run away from the creature that\ncaused the fear. In addition, you cannot cast spells or use any\nitems.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-03",
		name = "drunk",
		icon = Icons[PlayerStates.Drunk].path,
		id = Icons[PlayerStates.Drunk].id,
		tooltipBar = tr("You are drunk"),
		tooltip = tr("Taverns in Elysera are popular gathering places where many\nadventurers enjoy relaxing after their wearisome travels with a\npint of cool beer. However, Elysera's beer is quite strong, so don't be\nsurprised if your character has trouble walking in a straight line for\na while.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-26",
		name = "magic shield",
		icon = Icons[PlayerStates.NewMagicShield].path,
		id = Icons[PlayerStates.NewMagicShield].id,
		tooltipBar = tr("You are protected by a magic shield"),
		tooltip = tr("Another positive spell effect, magic shields protect characters from\nlosing hit points while active by reducing their mana instead.\nHowever, if a character's mana is reduced to zero, any further\ndamage will be deducted from their hit points as usual.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-05",
		name = "slowed",
		icon = Icons[PlayerStates.Paralyze].path,
		id = Icons[PlayerStates.Paralyze].id,
		tooltipBar = tr("You are paralysed"),
		tooltip = tr("Some creatures or spells may slow your character down. Until the\neffect ends or is dispelled by healing magic, your character will\nmove much more slowly than usual. However, all other actions -\nsuch as casting spells - can still be performed normally.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-06",
		name = "haste",
		icon = Icons[PlayerStates.Haste].path,
		id = Icons[PlayerStates.Haste].id,
		tooltipBar = tr("You are hasted"),
		tooltip = tr("This condition is the direct opposite of the \"Slow\" effect. While it is\nactive, your character will move significantly faster, although other\neffects - such as hit point regeneration or attack rate - will remain\nunaffected. Needless to say, this is a desirable condition.\nCharacters can be hasted by spells or special magical items.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-07",
		name = "logout block",
		icon = Icons[PlayerStates.Swords].path,
		id = Icons[PlayerStates.Swords].id,
		tooltipBar = tr("You may not logout during a fight"),
		tooltip = tr("Characters affected by a logout block cannot log out safely. It\noccurs when engaging in or being affected by combat actions like\nattacking, casting offensive spells, or taking damage. The block\nlasts 60 seconds from the last violent act. Killing another player\nextends the block to 15 minutes. Wait until the icon disappears\nbefore logging out to avoid leaving your character vulnerable.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-08",
		name = "drowning",
		icon = Icons[PlayerStates.Drowning].path,
		id = Icons[PlayerStates.Drowning].id,
		tooltipBar = tr("You are drowning"),
		tooltip = tr("Elysera features a special underwater area. Since no one can survive\nwithout fresh air, characters will take damage if they walk\nunderwater without the proper equipment. The only way to survive\nis to leave the water quickly or equip a life-saving diving helmet.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-09",
		name = "freezing",
		icon = Icons[PlayerStates.Freezing].path,
		id = Icons[PlayerStates.Freezing].id,
		tooltipBar = tr("You are freezing"),
		tooltip = tr("This condition of the ice damage type is caused by the freezing\nbreath of certain monsters. It causes your character to lose hit\npoints at regular intervals over an extended period. There is no\nmedicine to cure it, but if you're near a priest, you can ask them to\nheal you.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-10",
		name = "dazzled",
		icon = Icons[PlayerStates.Dazzled].path,
		id = Icons[PlayerStates.Dazzled].id,
		tooltipBar = tr("You are dazzled"),
		tooltip = tr("If your character is marked as dazzled, a holy light has just struck\nwith pitiless force. Similar to being electrified, your character will\nlose a decreasing amount of hit points a few times. This condition,\ncaused by the holy damage type, has no remedy - your only\noptions are to wait it out or seek healing from a nearby priest.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-11",
		name = "cursed",
		icon = Icons[PlayerStates.Cursed].path,
		id = Icons[PlayerStates.Cursed].id,
		tooltipBar = tr("You are cursed"),
		tooltip = tr("Have your health potions and healing spells ready whenever a\ncreature curses you. If your character is affected by this special\ncondition of the death damage type, a black cloud will literally\nhang over their head. For a considerable time, they will lose an\nincreasing amount of hit points at regular intervals. Only paladins,\nas masters of holy magic, are able to cure a character of a curse.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-29",
		name = "monk's virtue",
		icon = Icons[PlayerStates.Mentored].path,
		id = Icons[PlayerStates.Mentored].id,
		tooltipBar = tr("You are empowered by Monk's Virtue"),
		tooltip = tr("Monk's Virtue grants a shared buff to both the caster and the\ntarget. The effect adapts to the target's vocation, enhancing their\nprimary role - such as melee strength, ranged damage, elemental\nmagic or healing. Only one character can be mentored at a time.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-12",
		name = "strengthened",
		icon = Icons[PlayerStates.PartyBuff].path,
		id = Icons[PlayerStates.PartyBuff].id,
		tooltipBar = tr("You are strengthened"),
		tooltip = tr("This condition is caused by various spells. Whenever such a spell is\ncast, one or more of the character's skills are temporarily\nincreased. This condition is commonly found in parties where\ncharacters, depending on their vocation, can raise the magic level,\nhit point regeneration, weapon skills or shielding of party\nmembers.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-13",
		name = "protection zone block",
		icon = Icons[PlayerStates.PzBlock].path,
		id = Icons[PlayerStates.PzBlock].id,
		tooltipBar = tr("You may not logout or enter a protection zone"),
		tooltip = tr("A protection zone block is always accompanied by a logout block.\nIf your character attacks another character first, they will not only\nbe unable to log out but also unable to enter any protection zones.\nHowever, there is no protection zone block when you attack a\nmember of your own party.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-14",
		name = "in protection zone",
		icon = Icons[PlayerStates.Pz].path,
		id = Icons[PlayerStates.Pz].id,
		tooltipBar = tr("You are within a protection zone"),
		tooltip = tr("Whenever characters are standing in a protection zone, they\ncannot perform any aggressive actions. At the same time, they are\nsafe there, as creatures and other characters cannot attack them.")
	},
	{
		icon = "/images/game/states/28",
		visibleHud = false,
		id = "condition_restingarea",
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-client-00",
		name = "resting area",
		tooltipBar = tr(""),
		tooltip = tr("Certain protection areas, such as houses, temples, or depots, are\nalso considered resting areas. When a character is in a resting\narea, one of these small symbols will be active. Just like in a\nprotection zone, characters cannot perform any aggressive\nactions. In addition, they are safe from attacks by creatures or\nother characters.\n\nCharacters who have reached at least daily reward streak 2 will\nbenefit from a resting bonus, such as mana or hit point\nregeneration, while in a resting area.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-16",
		name = "lesser hex",
		icon = Icons[PlayerStates.SufferringLesserHex].path,
		id = Icons[PlayerStates.SufferringLesserHex].id,
		tooltipBar = tr("You are sufferring lesser hex"),
		tooltip = tr("A character affected by a lesser hex receives reduced healing. This\nmakes it harder to recover hit points from spells, potions, or other\nsources.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-17",
		name = "intenser hex",
		icon = Icons[PlayerStates.SufferringIntenserHex].path,
		id = Icons[PlayerStates.SufferringIntenserHex].id,
		tooltipBar = tr("You are sufferring intenser hex"),
		tooltip = tr("An intense hex reduces the healing a character receives and also\nlowers the damage they deal. This weakens both survivability and\ncombat performance.")
	},
	{
		visibleHud = true,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-18",
		name = "greater hex",
		icon = Icons[PlayerStates.SufferringGreaterHex].path,
		id = Icons[PlayerStates.SufferringGreaterHex].id,
		tooltipBar = tr("You are sufferring greater hex"),
		tooltip = tr("A greater hex significantly weakens a character by reducing their\nmaximum hit points, in addition to lowering healing received and\ndamage dealt, as with the lesser and intense hexes.")
	},
	{
		icon = "/images/game/states/cursev",
		visibleHud = false,
		id = "condition_curse",
		name = "goshnar's taint",
		path = "/images/arcs/conditions/player-state-flags-25",
		visibleBar = true,
		tooltipBar = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you\n 0.5%% chance that a new creature spawns near you if you hit another creature\n- received damage increased by 15%% \n - 10%% chance that a creature will fully heal itself instead of dying\n- loss of 10%% of your hit points and your mana every 10 seconds"),
		tooltip = tr("Depending on how many bosses a character has defeated in\nGoshnar's Lair, they will suffer from one to five penalties:\n* There is a chance that a monster will teleport near you.\n* There is a small chance that a new creature will spawn near you\nwhen you hit another creature.\n* You receive increased damage.\n* There is a moderate chance that a creature will fully heal itself\ninstead of dying.\n* You lose 10%% of your hit points and mana every 5 seconds.")
	},
	{
		icon = "/images/game/states/39",
		visibleHud = false,
		id = "condition_taints",
		name = "bakragore's taint",
		path = "/images/arcs/conditions/player-state-flags-rotten-blood-08",
		visibleBar = true,
		tooltipBar = tr(""),
		tooltip = tr("Depending on how many taints a character has in Bakragore's lairs,\nthey will suffer from up to four penalties:\n* Certain melee creatures may switch places with nearby\ncharacters.\n* Upon death, a monster may spawn a stronger foe from its\ncorpse.\n* Monsters gain additional abilities.\n* Characters take increased damage from all sources.\n\nA fifth taint can be gained by defeating Bakragore, granting\nenhanced experience and loot without penalties and enabling\nessence drops from his progeny.\n\nTaint level is based on the party member with the fewest taints. To\ngain a taint, a character must match this minimum, not yet have\nthe boss's taint and deal damage during the fight. Each taint also\nimproves loot and experience.")
	},
	{
		icon = "/images/game/states/skullyellow",
		visibleHud = true,
		id = "skullyellow",
		name = "yellow skull",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-00",
		visibleBar = true,
		tooltipBar = tr("You have a yellow skull"),
		tooltip = tr("This skull is somewhat special because it is not visible to all\nplayers on the screen. You will only see it if your character was\nattacked or damaged by another character while your own\ncharacter was marked with a skull. This indicates your right to\ndefend yourself, even while being marked.\nKilling a character with a yellow skull does not count as a\n\"unjustified\" kill, just like any other kill of a marked character.\nSimilar to a white skull, a yellow skull remains active as long as the\nlogout block is in effect. If the character continues to perform\noffensive actions while marked with a yellow skull, the duration of\nthe skull, the logout block and the connected protection zone block\nwill be extended.")
	},
	{
		visibleHud = true,
		id = "skullgreen",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-01",
		name = "party mode",
		visibleBar = true,
		icon = SkullIcons[SkullGreen].path,
		tooltipBar = tr("You are a member of a party"),
		tooltip = tr("While in a party, your character cannot accidentally harm party\nmembers with any attacks, such as area spells. Party members can\nalso benefit from shared experience and access to certain party-\nexclusive spells.")
	},
	{
		visibleHud = true,
		id = "skullwhite",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-02",
		name = "white skull",
		visibleBar = true,
		icon = SkullIcons[SkullWhite].path,
		tooltipBar = tr("You have attacked an unmarked player"),
		tooltip = tr("A character marked with a white skull has recently attacked or\nkilled an unmarked character. This mark is visible to all players\nand remains active as long as the logout block is in effect. If the\ncharacter continues to perform offensive actions while marked, the\nduration of the white skull, the logout block and the protection\nzone block will be extended.")
	},
	{
		visibleHud = true,
		id = "skullred",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-03",
		name = "red skull",
		visibleBar = true,
		icon = SkullIcons[SkullRed].path,
		tooltipBar = tr("You have killed too many unmarked players"),
		tooltip = tr("A red skull marks a character who has killed or assisted in killing\ntoo many unmarked players. While marked, the character will drop\nall items upon death, even with blessings or an Amulet of Loss. The\nred skull lasts 30 days and resets if further unjustified kills occur\nduring this time.")
	},
	{
		icon = "/images/game/skulls/skull_black",
		visibleHud = true,
		id = "skullblack",
		name = "black skull",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-04",
		visibleBar = true,
		tooltipBar = tr(""),
		tooltip = tr("A character with a black skull has committed too many unjustified\nkills while already marked with a red skull. While marked, the\ncharacter drops all items upon death, cannot attack unmarked\ncharacters and cannot use the expert mode Red Fist. They receive\nfull damage in PvP and will revive with only 40 hit points and 0\nmana. The black skull lasts 45 days and is reset if the character\ncontinues to gain unjustified points during this time.")
	},
	{
		visibleHud = true,
		id = "skullorange",
		name = "orange skull",
		path = "/images/arcs/conditions/player-state-playerkiller-flags-05",
		visibleBar = true,
		icon = SkullIcons[SkullOrange].path,
		tooltipBar = tr("You may suffer revenge from your former victim"),
		tooltip = tr("An orange skull is only visible to the character who was killed\nunjustified and to the killer. It appears when your character has\nbeen killed unjustified by another player and lasts for 7 days. If\nyou kill a character marked with an orange skull, the kill does not\ncount as unjustified. However, attacking them still results in a\nyellow skull and a protection zone block. The orange skull\ndisappears either after 7 days or once you have taken revenge for\neach unjustified kill received within that time.")
	},
	{
		icon = "/images/game/emblems/emblem_green",
		visibleHud = false,
		id = "emblem",
		visibleBar = true,
		name = "in guild war",
		path = "/images/arcs/conditions/player-state-guildwar-flag",
		tooltipBar = tr("You are in a guild war"),
		tooltip = tr("If your character is part of an active guild war, they will receive a\nprotection zone block when attacking enemies. Kills against the\nsame enemy count up to five times within 24 hours. Characters not\ninvolved in the war cannot heal or buff your character if they were\nrecently damaged by a member of the opposing guild.")
	},
	{
		visibleHud = false,
		visibleBar = true,
		path = "/images/arcs/conditions/player-state-flags-client-02",
		name = "hungry",
		icon = Icons[PlayerStates.Hungry].path,
		id = Icons[PlayerStates.Hungry].id,
		tooltipBar = tr("You are hungry"),
		tooltip = tr("Characters who are hungry do not regenerate mana or health. To\nfill up your character's stomach, look for something edible, such as\nan apple, bread, or ham. There are plenty of things in Elysera that\nyour character can eat. Check out stores, search bushes, bake your\nown bread or cake, or defeat creatures to find some delicacies.")
	}
}

if not SpecialConditionHUD then
	SpecialConditionHUD = {
		tooltipBar = "",
		icon = "",
		tooltip = "",
		id = "0",
		internalId = 0,
		name = "",
		path = ""
	}
end

function SpecialConditionHUD.new(arg_1_0, arg_1_1)
	local var_1_0 = setmetatable({}, {
		__index = arg_1_0
	})

	var_1_0.internalId = arg_1_1.internalId
	var_1_0.icon = arg_1_1.icon
	var_1_0.path = arg_1_1.path
	var_1_0.name = string.capitalize(arg_1_1.name)
	var_1_0.id = arg_1_1.id
	var_1_0.tooltip = arg_1_1.tooltip
	var_1_0.visibleHud = arg_1_1.visibleHud
	var_1_0.visibleBar = arg_1_1.visibleBar
	var_1_0.tooltipBar = arg_1_1.tooltipBar

	return var_1_0
end

function SpecialConditionHUD.getInternalId(arg_2_0)
	return arg_2_0.internalId
end

function SpecialConditionHUD.getIcon(arg_3_0)
	return arg_3_0.icon
end

function SpecialConditionHUD.getPath(arg_4_0)
	return arg_4_0.path
end

function SpecialConditionHUD.getName(arg_5_0)
	return arg_5_0.name
end

function SpecialConditionHUD.getId(arg_6_0)
	return arg_6_0.id
end

function SpecialConditionHUD.getTooltip(arg_7_0)
	return arg_7_0.tooltip
end

function SpecialConditionHUD.getTooltipBar(arg_8_0)
	return arg_8_0.tooltipBar
end

function SpecialConditionHUD.setTooltipBar(arg_9_0, arg_9_1)
	arg_9_0.tooltipBar = arg_9_1
end

function SpecialConditionHUD.setIcon(arg_10_0, arg_10_1)
	arg_10_0.icon = arg_10_1
end

function SpecialConditionHUD.setPath(arg_11_0, arg_11_1)
	arg_11_0.path = arg_11_1
end

function SpecialConditionHUD.setName(arg_12_0, arg_12_1)
	arg_12_0.name = arg_12_1
end

function SpecialConditionHUD.setId(arg_13_0, arg_13_1)
	arg_13_0.id = arg_13_1
end

function SpecialConditionHUD.setTooltip(arg_14_0, arg_14_1)
	arg_14_0.tooltip = arg_14_1
end

function SpecialConditionHUD.isVisibleHud(arg_15_0)
	return arg_15_0.visibleHud
end

function SpecialConditionHUD.setVisibleHud(arg_16_0, arg_16_1)
	arg_16_0.visibleHud = arg_16_1
end

function SpecialConditionHUD.isVisibleBar(arg_17_0)
	return arg_17_0.visibleBar
end

function SpecialConditionHUD.setVisibleBar(arg_18_0, arg_18_1)
	arg_18_0.visibleBar = arg_18_1
end

function SpecialConditionHUD.getIndex(arg_19_0)
	return ConditionsHUD:getIndexById(arg_19_0:getId())
end

if not ConditionsHUD then
	ConditionsHUD = {
		message = "",
		state = 0,
		zone = 0,
		specialConditionsOrder = {},
		defaultHuds = {},
		hud = {},
		inventoryBar = {},
		topbarWidgets = {},
		widgets = {},
		actives = {},
		settings = {}
	}
	ConditionsHUD.__index = ConditionsHUD
end

function ConditionsHUD.load(arg_20_0)
	ConditionsHUD.settings = {
		ordenered = {},
		visibleHud = {},
		visibleBar = {}
	}

	local var_20_0 = "/settings.json"

	if g_resources.fileExists(var_20_0) then
		local var_20_1, var_20_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_20_0))
		end)

		if not var_20_1 then
			return false
		end

		ConditionsHUD.settings = var_20_2

		if not ConditionsHUD.settings.visibleHud then
			ConditionsHUD.settings.visibleHud = {}
		end

		if not ConditionsHUD.settings.visibleBar then
			ConditionsHUD.settings.visibleBar = {}
		end

		if not ConditionsHUD.settings.ordenered then
			ConditionsHUD.settings.ordenered = {}
		end
	end
end

function ConditionsHUD.save(arg_22_0)
	local var_22_0 = {
		ordenered = {}
	}

	for iter_22_0, iter_22_1 in ipairs(ConditionsHUD.specialConditionsOrder) do
		if iter_22_1 then
			var_22_0.ordenered[iter_22_0] = iter_22_1:getId()
		end
	end

	var_22_0.visibleHud = {}
	var_22_0.visibleBar = {}

	for iter_22_2, iter_22_3 in pairs(ConditionsHUD.widgets) do
		local var_22_1 = ConditionsHUD:getSpecialConditionById(iter_22_2)

		if var_22_1 then
			var_22_0.visibleHud[iter_22_2] = var_22_1:isVisibleHud()
			var_22_0.visibleBar[iter_22_2] = var_22_1:isVisibleBar()
		end
	end

	local var_22_2 = "/settings.json"
	local var_22_3, var_22_4 = pcall(function()
		return json.encode(var_22_0)
	end)

	if not var_22_3 then
		return g_logger.error("Error while saving profile characterdata sidebars. Data won't be saved. Details: " .. var_22_4)
	end

	if var_22_4:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_22_2, var_22_4)
end

function ConditionsHUD.configure(arg_24_0)
	ConditionsHUD.specialConditionsOrder = {}
	ConditionsHUD.actives = {}
	ConditionsHUD.selectedWidget = nil

	g_client.clearHudConfigs()

	for iter_24_0 = 1, #var_0_0 do
		local var_24_0 = var_0_0[iter_24_0]
		local var_24_1 = {
			internalId = iter_24_0,
			icon = var_24_0.icon,
			path = var_24_0.path,
			name = var_24_0.name,
			id = var_24_0.id,
			tooltip = var_24_0.tooltip,
			tooltipBar = var_24_0.tooltipBar,
			visibleHud = var_24_0.visibleHud,
			visibleBar = var_24_0.visibleBar
		}
		local var_24_2 = SpecialConditionHUD:new(var_24_1)

		ConditionsHUD.hud[var_24_2:getId()] = var_24_2
		ConditionsHUD.specialConditionsOrder[iter_24_0] = var_24_2
	end

	ConditionsHUD:load()

	local var_24_3 = GameOptions:getLoadedWindow("hud")

	if not var_24_3 then
		return
	end

	local var_24_4 = var_24_3:recursiveGetChildById("conditionsList")

	var_24_4:destroyChildren()

	for iter_24_1, iter_24_2 in ipairs(ConditionsHUD.specialConditionsOrder) do
		if iter_24_2 then
			local var_24_5 = g_ui.createWidget("ConditionLabelSettings", var_24_4)

			var_24_5:setId(iter_24_2:getId())
			var_24_5.label:setText(iter_24_2:getName())
			var_24_5:setTooltip(iter_24_2:getTooltip())
			var_24_5.icon:setImageSource(iter_24_2:getIcon())

			function var_24_5.showInHudCheckBox.onCheckChange(arg_25_0, arg_25_1)
				ConditionsHUD:changeVisibilityInHud(iter_24_2:getId(), arg_25_1)
			end

			var_24_5.showInHudCheckBox:setChecked(ConditionsHUD.settings.visibleHud[iter_24_2:getId()] == nil and iter_24_2:isVisibleHud() or ConditionsHUD.settings.visibleHud[iter_24_2:getId()])

			function var_24_5.showInBarCheckBox.onCheckChange(arg_26_0, arg_26_1)
				ConditionsHUD:changeVisibilityInBar(iter_24_2:getId(), arg_26_1)
			end

			var_24_5.showInBarCheckBox:setChecked(ConditionsHUD.settings.visibleBar[iter_24_2:getId()] == nil and iter_24_2:isVisibleBar() or ConditionsHUD.settings.visibleBar[iter_24_2:getId()])

			var_24_5.bgcolor = iter_24_1 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd"

			var_24_5:setBackgroundColor(var_24_5.bgcolor)

			ConditionsHUD.widgets[iter_24_2:getId()] = var_24_5

			if iter_24_1 == 1 then
				ConditionsHUD:onFocusChanged(ConditionsHUD.selectedWidget, true)

				ConditionsHUD.selectedWidget = var_24_5
			end

			function var_24_5.onClick()
				ConditionsHUD:onFocusChanged(var_24_5, var_24_5:isFocused())
			end

			g_client.addHudConfig(iter_24_2:getId(), iter_24_2:getPath())
		end
	end
end

function ConditionsHUD.startInventoryPanel(arg_28_0, arg_28_1)
	for iter_28_0, iter_28_1 in ipairs(ConditionsHUD.specialConditionsOrder) do
		local var_28_0 = g_ui.createWidget("ConditionWidget", arg_28_1)

		var_28_0:setId(iter_28_1:getId())
		var_28_0:setTooltip(iter_28_1:getTooltipBar())
		var_28_0:setImageSource(iter_28_1:getIcon())
		var_28_0:setVisible(false)

		ConditionsHUD.inventoryBar[iter_28_1:getId()] = var_28_0
	end
end

function ConditionsHUD.startTopPanel(arg_29_0, arg_29_1)
	ConditionsHUD.topbarWidgets = {}

	arg_29_1:destroyChildren()

	for iter_29_0, iter_29_1 in ipairs(ConditionsHUD.specialConditionsOrder) do
		local var_29_0 = g_ui.createWidget("ConditionWidget", arg_29_1)

		var_29_0:setId(iter_29_1:getId())
		var_29_0:setTooltip(iter_29_1:getTooltipBar())
		var_29_0:setImageSource(iter_29_1:getIcon())
		var_29_0:setVisible(ConditionsHUD.actives[iter_29_1:getId()] and iter_29_1:isVisibleBar())

		ConditionsHUD.topbarWidgets[iter_29_1:getId()] = var_29_0
	end
end

function ConditionsHUD.reset(arg_30_0)
	ConditionsHUD.specialConditionsOrder = {}

	local var_30_0 = g_game.getLocalPlayer()

	for iter_30_0, iter_30_1 in ipairs(ConditionsHUD.actives) do
		if var_30_0 then
			var_30_0:removeHUDCondition(iter_30_1:getId())
		end
	end

	ConditionsHUD.actives = {}

	g_client.clearHudConfigs()

	ConditionsHUD.hud = {}
	ConditionsHUD.selectedWidget = nil

	for iter_30_2 = 1, #var_0_0 do
		local var_30_1 = var_0_0[iter_30_2]
		local var_30_2 = {
			internalId = iter_30_2,
			icon = var_30_1.icon,
			path = var_30_1.path,
			name = var_30_1.name,
			id = var_30_1.id,
			tooltipBar = var_30_1.tooltipBar,
			tooltip = var_30_1.tooltip,
			visibleHud = var_30_1.visibleHud,
			visibleBar = var_30_1.visibleBar
		}
		local var_30_3 = SpecialConditionHUD:new(var_30_2)

		ConditionsHUD.hud[var_30_3:getId()] = var_30_3
		ConditionsHUD.specialConditionsOrder[iter_30_2] = var_30_3
	end

	ConditionsHUD:updateOrder(true)
end

function ConditionsHUD.changeVisibilityInHud(arg_31_0, arg_31_1, arg_31_2)
	local var_31_0 = ConditionsHUD:getSpecialConditionById(arg_31_1)

	if not var_31_0 then
		return
	end

	var_31_0:setVisibleHud(arg_31_2)

	if arg_31_2 and ConditionsHUD.actives[var_31_0:getId()] then
		local var_31_1 = g_game.getLocalPlayer()

		if var_31_1 then
			if arg_31_1 == Icons[PlayerStates.Swords].id then
				local var_31_2 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.Pz].id)
				local var_31_3 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.PzBlock].id)

				if ConditionsHUD.actives[var_31_2:getId()] or ConditionsHUD.actives[var_31_3:getId()] then
					ConditionsHUD:removeSwordBattle(true, false)

					return
				end
			end

			var_31_1:addHUDCondition(var_31_0:getId())
		end
	else
		local var_31_4 = g_game.getLocalPlayer()

		if var_31_4 then
			var_31_4:removeHUDCondition(var_31_0:getId())
		end
	end
end

function ConditionsHUD.changeVisibilityInBar(arg_32_0, arg_32_1, arg_32_2)
	local var_32_0 = ConditionsHUD:getSpecialConditionById(arg_32_1)

	if not var_32_0 then
		return
	end

	var_32_0:setVisibleBar(arg_32_2)

	local var_32_1 = false

	if arg_32_2 and ConditionsHUD.actives[var_32_0:getId()] then
		if arg_32_1 == Icons[PlayerStates.Swords].id then
			local var_32_2 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.Pz].id)
			local var_32_3 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.PzBlock].id)

			if ConditionsHUD.actives[var_32_2:getId()] or ConditionsHUD.actives[var_32_3:getId()] then
				ConditionsHUD:removeSwordBattle(false, true)

				return
			end
		end

		local var_32_4 = ConditionsHUD.inventoryBar[var_32_0:getId()]

		if var_32_4 then
			var_32_4:setVisible(true)
		end

		local var_32_5 = ConditionsHUD.topbarWidgets[var_32_0:getId()]

		if var_32_5 then
			var_32_5:setVisible(true)
		end

		if var_32_0:getId() == Icons[PlayerStates.PzBlock].id or var_32_0:getId() == Icons[PlayerStates.Pz].id then
			var_32_1 = true
		end
	else
		local var_32_6 = ConditionsHUD.inventoryBar[var_32_0:getId()]

		if var_32_6 then
			var_32_6:setVisible(false)
		end

		local var_32_7 = ConditionsHUD.topbarWidgets[var_32_0:getId()]

		if var_32_7 then
			var_32_7:setVisible(false)
		end
	end

	if arg_32_2 and var_32_1 then
		ConditionsHUD:removeSwordBattle(false, true)
	end
end

function ConditionsHUD.getSpecialConditionById(arg_33_0, arg_33_1)
	local var_33_0 = ""
	local var_33_1 = ""
	local var_33_2 = arg_33_1:match("^condition_curse([iv]*)$")

	if var_33_2 then
		arg_33_1 = "condition_curse"

		local var_33_3 = {
			i = "/images/arcs/conditions/player-state-flags-21",
			ii = "/images/arcs/conditions/player-state-flags-22",
			v = "/images/arcs/conditions/player-state-flags-25",
			iv = "/images/arcs/conditions/player-state-flags-24",
			iii = "/images/arcs/conditions/player-state-flags-23"
		}
		local var_33_4 = {
			i = Icons[PlayerStates.CurseI].tooltip,
			ii = Icons[PlayerStates.CurseII].tooltip,
			iii = Icons[PlayerStates.CurseIII].tooltip,
			iv = Icons[PlayerStates.CurseIV].tooltip,
			v = Icons[PlayerStates.CurseV].tooltip
		}

		var_33_0 = var_33_3[var_33_2]
		var_33_1 = var_33_4[var_33_2]
	end

	local var_33_5 = arg_33_1:match("^condition_taints(.+)$")

	if var_33_5 then
		arg_33_1 = "condition_taints"

		local var_33_6 = {
			i = "/images/arcs/conditions/player-state-flags-rotten-blood-00",
			ii = "/images/arcs/conditions/player-state-flags-rotten-blood-01",
			ix = "/images/arcs/conditions/player-state-flags-rotten-blood-08",
			viii = "/images/arcs/conditions/player-state-flags-rotten-blood-07",
			v = "/images/arcs/conditions/player-state-flags-rotten-blood-04",
			vii = "/images/arcs/conditions/player-state-flags-rotten-blood-06",
			iv = "/images/arcs/conditions/player-state-flags-rotten-blood-03",
			vi = "/images/arcs/conditions/player-state-flags-rotten-blood-05",
			iii = "/images/arcs/conditions/player-state-flags-rotten-blood-02"
		}
		local var_33_7 = {
			i = TaintsDescriptions[1],
			ii = TaintsDescriptions[2],
			iii = TaintsDescriptions[3],
			iv = TaintsDescriptions[4],
			v = TaintsDescriptions[5],
			vi = TaintsDescriptions[6],
			vii = TaintsDescriptions[7],
			viii = TaintsDescriptions[8],
			ix = TaintsDescriptions[9]
		}

		var_33_0 = var_33_6[var_33_5]
		var_33_1 = var_33_7[var_33_5]
	end

	if arg_33_1 == Icons[PlayerStates.ManaShield].id then
		arg_33_1 = Icons[PlayerStates.NewMagicShield].id
	end

	for iter_33_0, iter_33_1 in pairs(ConditionsHUD.hud) do
		if iter_33_0 == arg_33_1 then
			if var_33_0 ~= "" then
				iter_33_1:setPath(var_33_0)
				g_client.updateHudPath(iter_33_1:getId(), var_33_0)

				local var_33_8 = ConditionsHUD.inventoryBar[iter_33_1:getId()]

				if var_33_8 then
					var_33_8:setImageSource(var_33_0)
				end

				local var_33_9 = ConditionsHUD.topbarWidgets[iter_33_1:getId()]

				if var_33_9 then
					var_33_9:setImageSource(var_33_0)
				end
			end

			if var_33_1 ~= "" then
				iter_33_1:setTooltipBar(var_33_1)
			end

			return iter_33_1
		end
	end
end

function ConditionsHUD.setShowInHudEnabled(arg_34_0, arg_34_1)
	local var_34_0 = g_game.getLocalPlayer()
	local var_34_1 = false

	for iter_34_0, iter_34_1 in pairs(ConditionsHUD.hud) do
		local var_34_2 = ConditionsHUD.widgets[iter_34_1:getId()]

		if var_34_2 then
			var_34_2.showInHudCheckBox:setEnabled(arg_34_1)

			if not arg_34_1 then
				if var_34_0 then
					var_34_0:removeHUDCondition(iter_34_1:getId())
				end
			elseif ConditionsHUD.actives[iter_34_1:getId()] and iter_34_1:isVisibleHud() and var_34_0 then
				var_34_0:addHUDCondition(iter_34_1:getId())

				if iter_34_1:getId() == Icons[PlayerStates.PzBlock].id or iter_34_1:getId() == Icons[PlayerStates.Pz].id then
					var_34_1 = true
				end
			end
		end
	end

	if arg_34_1 and var_34_1 then
		ConditionsHUD:removeSwordBattle(true, false)
	end
end

function ConditionsHUD.setShowInBarEnabled(arg_35_0, arg_35_1)
	for iter_35_0, iter_35_1 in pairs(ConditionsHUD.hud) do
		local var_35_0 = ConditionsHUD.widgets[iter_35_1:getId()]

		if var_35_0 then
			var_35_0.showInBarCheckBox:setEnabled(arg_35_1)
		end
	end

	if not arg_35_1 then
		for iter_35_2, iter_35_3 in pairs(ConditionsHUD.inventoryBar) do
			iter_35_3:setVisible(false)
		end

		for iter_35_4, iter_35_5 in pairs(ConditionsHUD.topbarWidgets) do
			iter_35_5:setVisible(false)
		end
	end

	if arg_35_1 then
		local var_35_1 = false

		for iter_35_6, iter_35_7 in pairs(ConditionsHUD.specialConditionsOrder) do
			local var_35_2 = ConditionsHUD.topbarWidgets[iter_35_7:getId()]

			if var_35_2 and ConditionsHUD.actives[iter_35_7:getId()] then
				var_35_2:setVisible(iter_35_7:isVisibleBar())

				if iter_35_7:getId() == Icons[PlayerStates.PzBlock].id or iter_35_7:getId() == Icons[PlayerStates.Pz].id then
					var_35_1 = true
				end
			end
		end

		for iter_35_8, iter_35_9 in pairs(ConditionsHUD.specialConditionsOrder) do
			local var_35_3 = ConditionsHUD.inventoryBar[iter_35_9:getId()]

			if var_35_3 and ConditionsHUD.actives[iter_35_9:getId()] then
				var_35_3:setVisible(iter_35_9:isVisibleBar())

				if iter_35_9:getId() == Icons[PlayerStates.PzBlock].id or iter_35_9:getId() == Icons[PlayerStates.Pz].id then
					var_35_1 = true
				end
			end
		end

		if var_35_1 then
			ConditionsHUD:removeSwordBattle(false, true)
		end
	end
end

function ConditionsHUD.updateOrder(arg_36_0, arg_36_1)
	g_client.clearHudConfigs()

	for iter_36_0, iter_36_1 in ipairs(ConditionsHUD.specialConditionsOrder) do
		local var_36_0 = ConditionsHUD.widgets[iter_36_1:getId()]

		if var_36_0 then
			var_36_0:getParent():moveChildToIndex(var_36_0, iter_36_1:getIndex())

			var_36_0.bgcolor = iter_36_0 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd"

			var_36_0:setBackgroundColor(var_36_0.bgcolor)

			if arg_36_1 then
				var_36_0.showInHudCheckBox:setChecked(iter_36_1.visibleHud)
				var_36_0.showInBarCheckBox:setChecked(iter_36_1.visibleBar)
			end

			if ConditionsHUD.selectedWidget == var_36_0 then
				ConditionsHUD:onFocusChanged(var_36_0, true)
			end

			g_client.addHudConfig(iter_36_1:getId(), iter_36_1:getPath())
		end

		local var_36_1 = ConditionsHUD.inventoryBar[iter_36_1:getId()]

		if var_36_1 then
			var_36_1:getParent():moveChildToIndex(var_36_1, iter_36_1:getIndex())
		end

		local var_36_2 = ConditionsHUD.topbarWidgets[iter_36_1:getId()]

		if var_36_2 then
			var_36_2:getParent():moveChildToIndex(var_36_2, iter_36_1:getIndex())
		end
	end
end

function ConditionsHUD.notifierStatesChange(arg_37_0, arg_37_1, arg_37_2, arg_37_3, arg_37_4, arg_37_5)
	-- O onStatesChange do nosso engine emite 3 args (player, states, old): as listas
	-- de "entrou" e "saiu" do engine deles chegam nil aqui, e trata-las como vazias
	-- (o que estava aqui antes) fazia com que NENHUM icone de condicao acendesse ou
	-- apagasse -- entrar em PZ nao mudava nada na caixa. As duas listas saem do diff
	-- das mascaras, que e' a mesma informacao.
	if not arg_37_4 and not arg_37_5 then
		local current = statesToList(arg_37_2)
		local previous = statesToList(arg_37_3)
		local before = {}

		for _, state in ipairs(previous) do
			before[state] = true
		end

		arg_37_4 = {}
		arg_37_5 = {}

		for _, state in ipairs(current) do
			if before[state] then
				before[state] = nil
			else
				table.insert(arg_37_4, state)
			end
		end

		for state in pairs(before) do
			table.insert(arg_37_5, state)
		end
	end

	arg_37_4 = arg_37_4 or {}
	arg_37_5 = arg_37_5 or {}

	for iter_37_0, iter_37_1 in pairs(arg_37_5) do
		local var_37_0 = ConditionsHUD:getSpecialConditionById(Icons[iter_37_1].id)

		if var_37_0 then
			arg_37_1:removeHUDCondition(var_37_0:getId())

			ConditionsHUD.actives[var_37_0:getId()] = nil

			local var_37_1 = ConditionsHUD.inventoryBar[var_37_0:getId()]

			if var_37_1 then
				var_37_1:setVisible(false)
			end

			local var_37_2 = ConditionsHUD.topbarWidgets[var_37_0:getId()]

			if var_37_2 then
				var_37_2:setVisible(false)
			end
		end
	end

	local var_37_3 = false

	for iter_37_2, iter_37_3 in pairs(arg_37_4) do
		if iter_37_3 == PlayerStates.Paralyze then
			arg_37_1:setPreWalkLockedDelay(g_clock.millis() + 2000)
		end

		local var_37_4 = ConditionsHUD:getSpecialConditionById(Icons[iter_37_3].id)

		if var_37_4 then
			if var_37_4:getId() == Icons[PlayerStates.PzBlock].id or var_37_4:getId() == Icons[PlayerStates.Pz].id then
				var_37_3 = true
			end

			if not ConditionsHUD.actives[var_37_4:getId()] then
				ConditionsHUD.actives[var_37_4:getId()] = true

				if var_37_4:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
					arg_37_1:addHUDCondition(var_37_4:getId())
				end

				if var_37_4:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
					local var_37_5 = ConditionsHUD.inventoryBar[var_37_4:getId()]

					if var_37_5 then
						var_37_5:setVisible(true)
						var_37_5:setTooltip(var_37_4:getTooltipBar())
					end

					local var_37_6 = ConditionsHUD.topbarWidgets[var_37_4:getId()]

					if var_37_6 then
						var_37_6:setVisible(true)
						var_37_6:setTooltip(var_37_4:getTooltipBar())
					end
				end
			end
		end
	end

	if var_37_3 then
		ConditionsHUD:removeSwordBattle(true, true)
	end
end

function ConditionsHUD.notifierHungryChange(arg_38_0, arg_38_1, arg_38_2)
	local var_38_0 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.Hungry].id)

	if not var_38_0 then
		return
	end

	local var_38_1 = ConditionsHUD.inventoryBar[var_38_0:getId()]
	local var_38_2 = ConditionsHUD.topbarWidgets[var_38_0:getId()]

	if arg_38_2 then
		arg_38_1:removeHUDCondition(var_38_0:getId())

		ConditionsHUD.actives[var_38_0:getId()] = nil

		var_38_1:setVisible(false)

		if var_38_2 then
			var_38_2:setVisible(false)
		end
	else
		ConditionsHUD.actives[var_38_0:getId()] = true

		if var_38_0:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
			arg_38_1:addHUDCondition(var_38_0:getId())
		end

		if var_38_0:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
			var_38_1:setVisible(true)
			var_38_1:setTooltip(var_38_0:getTooltipBar())

			if var_38_2 then
				var_38_2:setVisible(true)
				var_38_2:setTooltip(var_38_0:getTooltipBar())
			end
		end
	end
end

function ConditionsHUD.notifierRestingAreaState(arg_39_0, arg_39_1, arg_39_2, arg_39_3)
	ConditionsHUD.zone = arg_39_1
	ConditionsHUD.state = arg_39_2
	ConditionsHUD.message = arg_39_3

	local var_39_0 = g_game.getLocalPlayer()

	if not var_39_0 then
		return
	end

	local var_39_1 = ConditionsHUD:getSpecialConditionById("condition_restingarea")

	if not var_39_1 then
		return
	end

	local var_39_2 = ConditionsHUD.inventoryBar[var_39_1:getId()]
	local var_39_3 = ConditionsHUD.topbarWidgets[var_39_1:getId()]

	if arg_39_1 == 0 then
		var_39_0:removeHUDCondition(var_39_1:getId())

		ConditionsHUD.actives[var_39_1:getId()] = nil

		var_39_2:setVisible(false)

		if var_39_3 then
			var_39_3:setVisible(false)
		end
	else
		ConditionsHUD.actives[var_39_1:getId()] = true

		if arg_39_2 == 2 then
			var_39_1:setPath("/images/arcs/conditions/player-state-flags-client-00")
			var_39_2:setImageSource("/images/game/states/28")

			if var_39_3 then
				var_39_3:setImageSource("/images/game/states/28")
			end
		else
			var_39_1:setPath("/images/arcs/conditions/player-state-flags-client-01")

			if var_39_3 then
				var_39_3:setImageSource("/images/game/states/29")
			end

			var_39_2:setImageSource("/images/game/states/29")
		end

		g_client.updateHudPath(var_39_1:getId(), var_39_1:getPath())
		var_39_1:setTooltipBar(arg_39_3 or tr("You are in a resting area"))

		if var_39_1:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
			var_39_0:addHUDCondition(var_39_1:getId())
		end

		if var_39_1:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
			var_39_2:setVisible(true)
			var_39_2:setTooltip(var_39_1:getTooltipBar())

			if var_39_3 then
				var_39_3:setVisible(true)
				var_39_3:setTooltip(var_39_1:getTooltipBar())
			end
		end
	end
end

function ConditionsHUD.notifierTaintsChange(arg_40_0, arg_40_1, arg_40_2, arg_40_3)
	local var_40_0 = {
		"condition_taintsi",
		"condition_taintsii",
		"condition_taintsiii",
		"condition_taintsiv",
		"condition_taintsv",
		"condition_taintsvi",
		"condition_taintsvii",
		"condition_taintsviii",
		"condition_taintsix"
	}
	local var_40_1 = ConditionsHUD:getSpecialConditionById(var_40_0[arg_40_2] or "condition_taints")

	if not var_40_1 then
		return
	end

	local var_40_2 = ConditionsHUD.inventoryBar[var_40_1:getId()]
	local var_40_3 = ConditionsHUD.topbarWidgets[var_40_1:getId()]

	if arg_40_2 ~= 0 then
		ConditionsHUD.actives[var_40_1:getId()] = true

		if var_40_1:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
			arg_40_1:addHUDCondition(var_40_1:getId())
		end

		if var_40_1:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
			var_40_2:setVisible(true)
			var_40_2:setTooltip(var_40_1:getTooltipBar())
			var_40_2:setTooltipFont("Verdana Bold-11px-wheel")

			if var_40_3 then
				var_40_3:setVisible(true)
				var_40_3:setTooltip(var_40_1:getTooltipBar())
				var_40_3:setTooltipFont("Verdana Bold-11px-wheel")
			end
		end
	else
		arg_40_1:removeHUDCondition(var_40_1:getId())

		ConditionsHUD.actives[var_40_1:getId()] = nil

		var_40_2:setVisible(false)

		if var_40_3 then
			var_40_3:setVisible(false)
		end
	end
end

function ConditionsHUD.notifierSkullChange(arg_41_0, arg_41_1, arg_41_2)
	local var_41_0 = {
		[SkullGreen] = "skullgreen",
		[SkullWhite] = "skullwhite",
		[SkullRed] = "skullred",
		[SkullBlack] = "skullblack",
		[SkullOrange] = "skullorange",
		[SkullYellow] = "skullyellow"
	}

	for iter_41_0, iter_41_1 in pairs(var_41_0) do
		local var_41_1 = ConditionsHUD:getSpecialConditionById(iter_41_1)

		if var_41_1 then
			local var_41_2 = ConditionsHUD.inventoryBar[iter_41_1]
			local var_41_3 = ConditionsHUD.topbarWidgets[iter_41_1]

			if var_41_2 then
				var_41_2:setVisible(false)
			end

			if var_41_3 then
				var_41_3:setVisible(false)
			end

			arg_41_1:removeHUDCondition(var_41_1:getId())

			ConditionsHUD.actives[var_41_1:getId()] = nil
		end
	end

	if arg_41_2 == SkullNone then
		return
	end

	local var_41_4 = ConditionsHUD:getSpecialConditionById(var_41_0[arg_41_2])

	if not var_41_4 then
		return
	end

	local var_41_5 = ConditionsHUD.inventoryBar[var_41_4:getId()]
	local var_41_6 = ConditionsHUD.topbarWidgets[var_41_4:getId()]

	if ConditionsHUD.actives[var_41_4:getId()] then
		arg_41_1:removeHUDCondition(var_41_4:getId())

		ConditionsHUD.actives[var_41_4:getId()] = nil

		var_41_5:setVisible(false)

		if var_41_6 then
			var_41_6:setVisible(false)
		end
	else
		ConditionsHUD.actives[var_41_4:getId()] = true

		if var_41_4:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
			arg_41_1:addHUDCondition(var_41_4:getId())
		end

		if var_41_4:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
			var_41_5:setVisible(true)
			var_41_5:setTooltip(var_41_4:getTooltipBar())
			var_41_5:setImageSource(var_41_4:getIcon())

			if var_41_6 then
				var_41_6:setVisible(true)
				var_41_6:setTooltip(var_41_4:getTooltipBar())
				var_41_6:setImageSource(var_41_4:getIcon())
			end
		end
	end
end

function ConditionsHUD.notifierEmblemChange(arg_42_0, arg_42_1, arg_42_2)
	local var_42_0 = g_game.getLocalPlayer()

	if not var_42_0 then
		return
	end

	if arg_42_1 ~= var_42_0 then
		return
	end

	local var_42_1 = ConditionsHUD:getSpecialConditionById("emblem")

	if not var_42_1 then
		return
	end

	local var_42_2 = ConditionsHUD.inventoryBar[var_42_1:getId()]
	local var_42_3 = ConditionsHUD.topbarWidgets[var_42_1:getId()]

	if arg_42_2 ~= 1 then
		var_42_0:removeHUDCondition(var_42_1:getId())

		ConditionsHUD.actives[var_42_1:getId()] = nil

		var_42_2:setVisible(false)

		if var_42_3 then
			var_42_3:setVisible(false)
		end
	else
		ConditionsHUD.actives[var_42_1:getId()] = true

		if var_42_1:isVisibleHud() and m_settings.getOption("showInHudCheckBox") then
			var_42_0:addHUDCondition(var_42_1:getId())
		end

		if var_42_1:isVisibleBar() and m_settings.getOption("showInBarCheckBox") then
			var_42_2:setVisible(true)
			var_42_2:setTooltip(var_42_1:getTooltipBar())

			if var_42_3 then
				var_42_3:setVisible(true)
				var_42_3:setTooltip(var_42_1:getTooltipBar())
			end
		end
	end
end

function ConditionsHUD.moveItem(arg_43_0, arg_43_1, arg_43_2, arg_43_3)
	local var_43_0 = arg_43_2 + arg_43_3

	if var_43_0 < 1 or var_43_0 > #ConditionsHUD.specialConditionsOrder then
		return
	end

	ConditionsHUD.specialConditionsOrder[arg_43_2], ConditionsHUD.specialConditionsOrder[var_43_0] = ConditionsHUD.specialConditionsOrder[var_43_0], ConditionsHUD.specialConditionsOrder[arg_43_2]
end

function ConditionsHUD.onFocusChanged(arg_44_0, arg_44_1, arg_44_2)
	if ConditionsHUD.selectedWidget then
		ConditionsHUD.selectedWidget:setBackgroundColor(ConditionsHUD.selectedWidget.bgcolor)
	end

	if arg_44_1 then
		ConditionsHUD.selectedWidget = arg_44_1

		ConditionsHUD.selectedWidget:setBackgroundColor("$var-textlist-selected")

		local var_44_0 = GameOptions:getLoadedWindow("hud")

		if not var_44_0 then
			return
		end

		local var_44_1 = var_44_0:recursiveGetChildById("upButton")
		local var_44_2 = var_44_0:recursiveGetChildById("downButton")
		local var_44_3 = ConditionsHUD:getIndexById(arg_44_1:getId())

		if not var_44_3 then
			return
		end

		var_44_1:setEnabled(var_44_3 > 1)
		var_44_2:setEnabled(var_44_3 < #ConditionsHUD.specialConditionsOrder)

		function var_44_2.onClick()
			ConditionsHUD:moveItem(ConditionsHUD.specialConditionsOrder, var_44_3, 1)
			ConditionsHUD:updateOrder()
		end

		function var_44_1.onClick()
			ConditionsHUD:moveItem(ConditionsHUD.specialConditionsOrder, var_44_3, -1)
			ConditionsHUD:updateOrder()
		end
	end
end

function ConditionsHUD.getIndexById(arg_47_0, arg_47_1)
	local var_47_0 = ConditionsHUD:getSpecialConditionById(arg_47_1)

	for iter_47_0, iter_47_1 in ipairs(ConditionsHUD.specialConditionsOrder) do
		if iter_47_1:getId() == var_47_0:getId() then
			return iter_47_0
		end
	end

	return nil
end

function ConditionsHUD.onGameStart(arg_48_0)
	ConditionsHUD.actives = {}

	addEvent(function()
		local var_49_0 = g_game.getLocalPlayer()

		if not var_49_0 then
			return
		end

		ConditionsHUD:notifierStatesChange(var_49_0, var_49_0:getStates(), 0, var_49_0:getStatesList(), {})
		ConditionsHUD:notifierTaintsChange(var_49_0, var_49_0:getTaints(), 0)
		ConditionsHUD:notifierSkullChange(var_49_0, var_49_0:getSkull())
		ConditionsHUD:notifierRestingAreaState(ConditionsHUD.zone, ConditionsHUD.state, ConditionsHUD.message)
		ConditionsHUD:notifierHungryChange(var_49_0, var_49_0:getRegenerationTime() > 0)
		ConditionsHUD:notifierEmblemChange(var_49_0, var_49_0:getEmblem())
	end)
end

function ConditionsHUD.onGameEnd(arg_50_0)
	local var_50_0 = g_game.getLocalPlayer()

	if not var_50_0 then
		return
	end

	ConditionsHUD.actives = {}

	ConditionsHUD:notifierStatesChange(var_50_0, 0, 0, {}, var_50_0:getStatesList())
	ConditionsHUD:save()
end

function ConditionsHUD.removeSwordBattle(arg_51_0, arg_51_1, arg_51_2)
	local var_51_0 = ConditionsHUD:getSpecialConditionById(Icons[PlayerStates.Swords].id)

	if var_51_0 and arg_51_1 then
		local var_51_1 = g_game.getLocalPlayer()

		if var_51_1 then
			var_51_1:removeHUDCondition(var_51_0:getId())
		end
	end

	if not arg_51_2 then
		return
	end

	local var_51_2 = ConditionsHUD.inventoryBar[Icons[PlayerStates.Swords].id]

	if var_51_2 then
		var_51_2:setVisible(false)
	end

	local var_51_3 = ConditionsHUD.topbarWidgets[Icons[PlayerStates.Swords].id]

	if var_51_3 then
		var_51_3:setVisible(false)
	end
end

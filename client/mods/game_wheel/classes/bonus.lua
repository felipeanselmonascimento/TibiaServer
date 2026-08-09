WheelPointTooltip = "From level 51 onwards, you receive one promotion point with each level, of which you currently have %s.\n\nFor each fully enhanced mod, you will receive another promotion point. This currently gives you %s out of a maximum of 69 points.\n\nCertain rare items and special game accomplishments, and rewards in the Hunting Task Shop can also earn you bonus promotion points, of wich you currently have %s."
ConvictionTooltip = "The Conviction Perk is unlocked when the maximum number of\npromotion points for this slice has been assigned.\n\nMost Conviction Perks can be found more than once within the\nWheel of Destiny. When they are unlocked, thier effect adds up."
WheelDedicationHeight = {
	{
		45,
		60,
		60,
		74
	},
	{
		45,
		45,
		60,
		74
	},
	{
		45,
		60,
		60,
		74
	},
	{
		45,
		60,
		74,
		74
	},
	{
		45,
		60,
		60,
		74
	}
}
WheelConsts = {
	skill = 1,
	lifeleech = 0.75,
	manaleech = 0.25,
	mitigation = 0.075,
	lifemana = {
		life = {
			3,
			2,
			1,
			1,
			2
		},
		mana = {
			1,
			3,
			6,
			6,
			2
		}
	},
	special_1 = {
		{
			"Battle Instinct",
			"Gain +6 shielding and +1 sword/axe/club fighting when 5\ncreatures are on adjacent squares.\nFor each additional creature, up to a maximum of 8, you get +6\nshielding and +1 sword/axe/club fighting more."
		},
		{
			"Positional Tactics",
			"Gain +3 distance fighting while no monster is within 1 squares.\nOtherwise gain +3 holy magic level and +3 healing magic level."
		},
		{
			"Runic Mastery",
			"If you use a rune, you have a 25% chance of increasing your magic\nlevel by 10%, or by 20% if you use a rune that can be created by\nyour vocation."
		},
		{
			"Healing Link",
			"If you heal someone with Nature's Embrace or Heal Friend, you\nalso heal yourself for 25% of the applied healing."
		},
		{
			"Guiding Presence",
			"Gain an aura that shares your mantra with members of your group."
		}
	},
	special_2 = {
		{
			"Battle Healing",
			"Healing Spells have 10% increased healing. This bonus is doubled\nwhen wearing a shield."
		},
		{
			"Ballistic Mastery",
			"The critical extra damage for attacks with a crossbow is increased by 10%.\nWhile wielding a bow your attacks and spells have +4% physical and holy pierce."
		},
		{
			"Focus Mastery",
			"Increases the damage of your next damage spell by 35% within 12\nseconds after casting a focus spell.\nReduces the primary cooldown by 2 seconds."
		},
		{
			"Runic Mastery",
			"If you use a rune, you have a 25% chance of increasing your magic\nlevel by 10%, or by 20% if you use a rune that can be created by\nyour vocation."
		},
		{
			"Sanctuary",
			"Your damage and healing with attacks, spells and runes is\nincreased by 10% when hitting adjacent targets.\nAdditionaly consuming Harmony creates a field lasting 5 seconds,\nincreasing your damage and healing done by 2% for each Harmony\nconsumed."
		}
	},
	health = {
		3,
		2,
		1,
		1,
		2
	},
	mana = {
		1,
		3,
		6,
		6,
		2
	},
	spell_1 = {
		6,
		21
	},
	spell_2 = {
		8,
		24
	},
	capacity = {
		5,
		4,
		2,
		2,
		5
	},
	spell_3 = {
		11,
		26
	},
	spell_4 = {
		13,
		29
	},
	spell_5 = {
		16,
		31
	}
}
WheelBonus = {
	[0] = {
		maxPoints = 200,
		conviction = "special_1",
		dedication = "lifemana",
		domain = 1
	},
	{
		maxPoints = 150,
		conviction = "manaleech",
		dedication = "mitigation",
		domain = 1
	},
	{
		maxPoints = 100,
		modType = 1,
		conviction = "vessel",
		dedication = "health",
		domain = 1
	},
	{
		maxPoints = 100,
		conviction = "skill",
		dedication = "mana",
		domain = 2
	},
	{
		maxPoints = 150,
		modType = 2,
		conviction = "vessel",
		dedication = "health",
		domain = 2
	},
	{
		maxPoints = 200,
		conviction = "spell_1",
		dedication = "lifemana",
		domain = 2
	},
	{
		maxPoints = 150,
		modType = 2,
		conviction = "vessel",
		dedication = "mitigation",
		domain = 1
	},
	{
		maxPoints = 100,
		conviction = "spell_2",
		dedication = "health",
		domain = 1
	},
	{
		maxPoints = 75,
		conviction = "lifeleech",
		dedication = "mana",
		domain = 1
	},
	{
		maxPoints = 75,
		modType = 0,
		conviction = "vessel",
		dedication = "capacity",
		domain = 2
	},
	{
		maxPoints = 100,
		conviction = "spell_3",
		dedication = "mana",
		domain = 2
	},
	{
		maxPoints = 150,
		conviction = "manaleech",
		dedication = "health",
		domain = 2
	},
	{
		maxPoints = 100,
		conviction = "spell_4",
		dedication = "health",
		domain = 1
	},
	{
		maxPoints = 75,
		conviction = "skill",
		dedication = "mana",
		domain = 1
	},
	{
		maxPoints = 50,
		modType = 0,
		conviction = "vessel",
		dedication = "capacity",
		domain = 1
	},
	{
		maxPoints = 50,
		conviction = "spell_5",
		dedication = "mitigation",
		domain = 2
	},
	{
		maxPoints = 75,
		conviction = "lifeleech",
		dedication = "capacity",
		domain = 2
	},
	{
		maxPoints = 100,
		modType = 1,
		conviction = "vessel",
		dedication = "mana",
		domain = 2
	},
	{
		maxPoints = 100,
		modType = 1,
		conviction = "vessel",
		dedication = "mitigation",
		domain = 3
	},
	{
		maxPoints = 75,
		conviction = "manaleech",
		dedication = "health",
		domain = 3
	},
	{
		maxPoints = 50,
		conviction = "spell_1",
		dedication = "mana",
		domain = 3
	},
	{
		maxPoints = 50,
		modType = 0,
		conviction = "vessel",
		dedication = "health",
		domain = 4
	},
	{
		maxPoints = 75,
		conviction = "skill",
		dedication = "mitigation",
		domain = 4
	},
	{
		maxPoints = 100,
		conviction = "spell_2",
		dedication = "capacity",
		domain = 4
	},
	{
		maxPoints = 150,
		conviction = "lifeleech",
		dedication = "capacity",
		domain = 3
	},
	{
		maxPoints = 100,
		conviction = "spell_3",
		dedication = "mitigation",
		domain = 3
	},
	{
		maxPoints = 75,
		modType = 0,
		conviction = "vessel",
		dedication = "health",
		domain = 3
	},
	{
		maxPoints = 75,
		conviction = "manaleech",
		dedication = "mitigation",
		domain = 4
	},
	{
		maxPoints = 100,
		conviction = "spell_4",
		dedication = "capacity",
		domain = 4
	},
	{
		maxPoints = 150,
		modType = 2,
		conviction = "vessel",
		dedication = "mana",
		domain = 4
	},
	{
		maxPoints = 200,
		conviction = "spell_5",
		dedication = "lifemana",
		domain = 3
	},
	{
		maxPoints = 150,
		modType = 2,
		conviction = "vessel",
		dedication = "capacity",
		domain = 3
	},
	{
		maxPoints = 100,
		conviction = "skill",
		dedication = "mitigation",
		domain = 3
	},
	{
		maxPoints = 100,
		modType = 1,
		conviction = "vessel",
		dedication = "capacity",
		domain = 4
	},
	{
		maxPoints = 150,
		conviction = "lifeleech",
		dedication = "mana",
		domain = 4
	},
	{
		maxPoints = 200,
		conviction = "special_2",
		dedication = "lifemana",
		domain = 4
	}
}
WheelDomainOrder = {
	[0] = {
		15,
		14,
		9,
		13,
		8,
		3,
		7,
		2,
		1
	},
	{
		16,
		10,
		17,
		4,
		11,
		18,
		5,
		12,
		6
	},
	{
		21,
		20,
		27,
		19,
		26,
		33,
		25,
		32,
		31
	},
	{
		22,
		23,
		28,
		24,
		29,
		34,
		30,
		35,
		36
	}
}

local function var_0_0(arg_1_0)
	return WheelOfDestiny.isLitFull(arg_1_0[1]) or WheelOfDestiny.isLitFull(arg_1_0[2])
end

local function var_0_1(arg_2_0)
	return WheelOfDestiny.isLitFull(arg_2_0[1]) and WheelOfDestiny.isLitFull(arg_2_0[2])
end

function getDedicationBonus(arg_3_0)
	local var_3_0 = WheelBonus[arg_3_0 - 1]
	local var_3_1 = WheelOfDestiny.vocationId
	local var_3_2 = WheelOfDestiny.pointInvested[arg_3_0]

	if not var_3_1 or var_3_1 == 0 then
		return
	end

	local var_3_3 = WheelConsts[var_3_0.dedication]
	local var_3_4 = 0

	if type(var_3_3) == "table" then
		var_3_4 = var_3_3[var_3_1] or 0
	end

	if var_3_0.dedication == "capacity" then
		return string.format("+%d Capacity", var_3_2 * var_3_4)
	elseif var_3_0.dedication == "mana" then
		return string.format("+%d Mana", var_3_2 * var_3_4)
	elseif var_3_0.dedication == "health" then
		return string.format("+%d Hit Points", var_3_2 * var_3_4)
	elseif var_3_0.dedication == "mitigation" then
		return string.format("%.2f%% Mitigation Multiplier", var_3_2 * var_3_3)
	elseif var_3_0.dedication == "lifemana" then
		return string.format("+%d Hit Points\n+%d Mana", var_3_2 * var_3_3.life[var_3_1], var_3_2 * var_3_3.mana[var_3_1])
	end

	return ""
end

function getDedicationTooltip(arg_4_0)
	local var_4_0 = WheelBonus[arg_4_0 - 1]
	local var_4_1 = WheelOfDestiny.vocationId
	local var_4_2 = WheelOfDestiny.pointInvested[arg_4_0]

	if not var_4_1 or var_4_1 == 0 then
		return ""
	end

	local var_4_3 = WheelConsts[var_4_0.dedication]
	local var_4_4 = 0

	if type(var_4_3) == "table" then
		var_4_4 = var_4_3[var_4_1] or 0
	end

	if var_4_0.dedication == "capacity" then
		return string.format("Per promotion point:\n+%d Capacity", var_4_4)
	elseif var_4_0.dedication == "mana" then
		return string.format("Per promotion point:\n+%d Mana", var_4_4)
	elseif var_4_0.dedication == "health" then
		return string.format("Per promotion point:\n+%d Hit Points", var_4_4)
	elseif var_4_0.dedication == "mitigation" then
		return string.format("Increases your mitigation multiplicatively.\n\n%.2f%% Mitigation Multiplier", var_4_3)
	elseif var_4_0.dedication == "lifemana" then
		return string.format("Per promotion point:\n+%d Hit Points\n+%d Mana", var_4_3.life[var_4_1], var_4_3.mana[var_4_1])
	end

	return ""
end

function getConvictionBonusTooltip(arg_5_0)
	local var_5_0 = WheelBonus[arg_5_0 - 1]
	local var_5_1 = WheelOfDestiny.vocationId
	local var_5_2 = WheelOfDestiny.pointInvested[arg_5_0]
	local var_5_3 = WheelConsts[var_5_0.conviction]

	if var_5_0.conviction == "vessel" then
		local var_5_4 = var_5_0.domain

		if var_5_4 == 1 then
			return "Each level of Vessel Resonance unlocks equivalent Gem Mods in its\ndomain. If the Vessel Resonance matches the gem quality, a\ndamage and healing bonus is granted."
		elseif var_5_4 == 2 then
			return "Each level of Vessel Resonance unlocks equivalent Gem Mods in its\ndomain. If the Vessel Resonance matches the gem quality, a\ndamage and healing bonus is granted."
		elseif var_5_4 == 3 then
			return "Each level of Vessel Resonance unlocks equivalent Gem Mods in its\ndomain. If the Vessel Resonance matches the gem quality, a\ndamage and healing bonus is granted."
		elseif var_5_4 == 4 then
			return "Each level of Vessel Resonance unlocks equivalent Gem Mods in its\ndomain. If the Vessel Resonance matches the gem quality, a\ndamage and healing bonus is granted."
		end
	elseif var_5_0.conviction == "special_1" then
		if var_5_1 == KNIGHT then
			return "Gain +6 shielding and +1 sword/axe/club fighting when 5\ncreatures are on adjacent squares.\nFor each additional creature, up to a maximum of 8, you get +6\nshielding and +1 sword/axe/club fighting more."
		elseif var_5_1 == PALADIN then
			return "Gain +3 distance fighting while no monster is within 1 squares.\nOtherwise gain +3 holy magic level and +3 healing magic level."
		elseif var_5_1 == SORCERER then
			return "If you use a rune, you have a 25% chance of increasing your magic\nlevel by 10%, or by 20% if you use a rune that can be created by\nyour vocation."
		elseif var_5_1 == DRUID then
			return "If you heal someone with Nature's Embrace or Heal Friend, you\nalso heal yourself for 25% of the applied healing."
		elseif var_5_1 == MONK then
			return "Gain an aura that shares your\nmantra with members of your group."
		end
	elseif var_5_0.conviction == "special_2" then
		if var_5_1 == KNIGHT then
			return "Healing Spells have 10% increased healing. This bonus is doubled\nwhen wearing a shield."
		elseif var_5_1 == PALADIN then
			return "The critical extra damage for attacks with a crossbow is increased\nby 10%. While wielding a bow your attacks and spells have +4%\nphysical and holy pierce."
		elseif var_5_1 == SORCERER then
			return "Increases the damage of your next damage spell by 35% within 12\nseconds after casting a focus spell.\nReduces the primary cooldown by 2 seconds."
		elseif var_5_1 == DRUID then
			return "If you use a rune, you have a 25% chance of increasing your magic\nlevel by 10%, or by 20% if you use a rune that can be created by\nyour vocation."
		elseif var_5_1 == MONK then
			return "Your damage and healing with attacks, spells and runes is\nincreased by 10% when hitting adjacent targets.\nAdditionaly consuming Harmony creates a field lasting 5 seconds,\nincreasing your damage and healing done by 2% for each Harmony\nconsumed."
		end
	elseif var_5_0.conviction == "spell_1" then
		if var_5_1 == KNIGHT then
			return ""
		elseif var_5_1 == PALADIN then
			local var_5_5 = {}

			if not var_0_0(var_5_3) then
				setStringColor(var_5_5, "\xB2", "white")
			else
				setStringColor(var_5_5, "\xB9", "white")
			end

			setStringColor(var_5_5, " Adds 10% life leech to this spell\n", "#707070")

			if not var_0_1(var_5_3) then
				setStringColor(var_5_5, "\xB3", "white")
			else
				setStringColor(var_5_5, "\xBA", "white")
			end

			setStringColor(var_5_5, " Adds 10% critical hit chance for this spell.", "#707070")

			return var_5_5
		end
	end

	return ""
end

function getConvictionBonus(arg_6_0, arg_6_1)
	local var_6_0 = WheelBonus[arg_6_0 - 1]
	local var_6_1 = WheelOfDestiny.vocationId
	local var_6_2 = WheelOfDestiny.pointInvested[arg_6_0]
	local var_6_3 = WheelConsts[var_6_0.conviction]

	if var_6_0.conviction == "vessel" then
		local var_6_4 = var_6_0.domain

		if var_6_4 == 1 then
			if not arg_6_1 then
				return "Vessel Resonance Top Left\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches t..."
			else
				return "Vessel Resonance Top Left\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches\nthe gem quality, a damage\nand healing bonus is granted."
			end
		elseif var_6_4 == 2 then
			if not arg_6_1 then
				return "Vessel Resonance Top Right\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches t..."
			else
				return "Vessel Resonance Top Right\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches\nthe gem quality, a damage\nand healing bonus is granted."
			end
		elseif var_6_4 == 3 then
			if not arg_6_1 then
				return "Vessel Resonance Bottom Left\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches t..."
			else
				return "Vessel Resonance Bottom Left\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches\nthe gem quality, a damage\nand healing bonus is granted."
			end
		elseif var_6_4 == 4 then
			if not arg_6_1 then
				return "VR Bottom Right\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches t..."
			else
				return "VR Bottom Right\nEach level of Vessel\nResonance unlocks equivalent\nGem Mods in its domain. If the\nVessel Resonance matches\nthe gem quality, a damage\nand healing bonus is granted."
			end
		end
	elseif var_6_0.conviction == "skill" then
		if var_6_1 == KNIGHT then
			return string.format("+%d Weapon Skill Boost\nApplies to sword, axe and club\nfighting", var_6_3)
		elseif var_6_1 == PALADIN then
			return string.format("+%d Distance Skill Boost", var_6_3)
		elseif var_6_1 == SORCERER or var_6_1 == DRUID then
			return string.format("+%d Magic Skill Boost", var_6_3)
		elseif var_6_1 == MONK then
			return string.format("+%d Fist Fighting Skill Boost", var_6_3)
		end
	elseif var_6_0.conviction == "lifeleech" then
		return string.format("+%.2f%% Life Leech", var_6_3)
	elseif var_6_0.conviction == "manaleech" then
		return string.format("+%.2f%% Mana Leech", var_6_3)
	elseif var_6_0.conviction == "spell_1" then
		if var_6_1 == KNIGHT then
			local var_6_5 = {}

			setStringColor(var_6_5, "Augmented Front Sweep\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_5, "\xB2", "white")
			else
				setStringColor(var_6_5, "\xB9", "white")
			end

			setStringColor(var_6_5, ": +40% Base Damage\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_5, "\xB3", "white")
			else
				setStringColor(var_6_5, "\xBA", "white")
			end

			setStringColor(var_6_5, ": Expanded Shape", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_5
		elseif var_6_1 == PALADIN then
			local var_6_6 = {}

			setStringColor(var_6_6, "Augmented Ethereal Barrage\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_6, "\xB2", "white")
			else
				setStringColor(var_6_6, "\xB9", "white")
			end

			setStringColor(var_6_6, ": Adds 10% life leech to\nthis spell\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_6, "\xB3", "white")
			else
				setStringColor(var_6_6, "\xBA", "white")
			end

			setStringColor(var_6_6, ": Adds 10% critical hit\nchance for this spell.", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_6
		elseif var_6_1 == SORCERER then
			local var_6_7 = {}

			setStringColor(var_6_7, "Augmented Focus Spells\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_7, "\xB2", "white")
			else
				setStringColor(var_6_7, "\xB9", "white")
			end

			setStringColor(var_6_7, ": +5% Base Damage for Hell's\nCore and Rage of the Skies\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_7, "\xB3", "white")
			else
				setStringColor(var_6_7, "\xBA", "white")
			end

			setStringColor(var_6_7, ": -4s Cooldown; Focus\nsecondary group cooldow...", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_7
		elseif var_6_1 == DRUID then
			local var_6_8 = {}

			setStringColor(var_6_8, "Augmented Forked Spells\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_8, "\xB2", "white")
			else
				setStringColor(var_6_8, "\xB9", "white")
			end

			setStringColor(var_6_8, ": -2s Cooldown for Forked\nThorns and Forked Glacier\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_8, "\xB3", "white")
			else
				setStringColor(var_6_8, "\xBA", "white")
			end

			setStringColor(var_6_8, ": Jumps to +1 additional\ntarget for Forked Thorns\nand Forked Glacier", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_8
		elseif var_6_1 == MONK then
			local var_6_9 = {}

			setStringColor(var_6_9, "Aug. Chained Penance\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_9, "\xB2", "white")
			else
				setStringColor(var_6_9, "\xB9", "white")
			end

			setStringColor(var_6_9, ": Jumps to +1 additional\ntarget\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_9, "\xB3", "white")
			else
				setStringColor(var_6_9, "\xBA", "white")
			end

			setStringColor(var_6_9, ": +18% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_9
		end
	elseif var_6_0.conviction == "spell_2" then
		if var_6_1 == KNIGHT then
			local var_6_10 = {}

			setStringColor(var_6_10, "Aug. Shield Slam\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_10, "\xB2", "white")
			else
				setStringColor(var_6_10, "\xB9", "white")
			end

			setStringColor(var_6_10, ": Adds 15% life leech to this\nspell\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_10, "\xB3", "white")
			else
				setStringColor(var_6_10, "\xBA", "white")
			end

			setStringColor(var_6_10, ": -25% damage from the next\nhostile auto attack", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_10
		elseif var_6_1 == PALADIN then
			local var_6_11 = {}

			setStringColor(var_6_11, "Aug. Strong Ethereal Spear\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_11, "\xB2", "white")
			else
				setStringColor(var_6_11, "\xB9", "white")
			end

			setStringColor(var_6_11, ": -2s Cooldown\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_11, "\xB3", "white")
			else
				setStringColor(var_6_11, "\xBA", "white")
			end

			setStringColor(var_6_11, ": +380% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_11
		elseif var_6_1 == SORCERER then
			local var_6_12 = {}

			setStringColor(var_6_12, "Augmented Special Spells\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_12, "\xB2", "white")
			else
				setStringColor(var_6_12, "\xB9", "white")
			end

			setStringColor(var_6_12, ": -4s Cooldown for Lightning,\nStrong Energy Strike and\nStrong Flame Strike\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_12, "\xB3", "white")
			else
				setStringColor(var_6_12, "\xBA", "white")
			end

			setStringColor(var_6_12, ": +50% Base Damage for\nLightning, Strong Energy\nStrike and Strong Flame Strike", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_12
		elseif var_6_1 == DRUID then
			local var_6_13 = {}

			setStringColor(var_6_13, "Augmented Mass Healing\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_13, "\xB2", "white")
			else
				setStringColor(var_6_13, "\xB9", "white")
			end

			setStringColor(var_6_13, ": +4% Base Healing\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_13, "\xB3", "white")
			else
				setStringColor(var_6_13, "\xBA", "white")
			end

			setStringColor(var_6_13, ": Affected area enlarged", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_13
		elseif var_6_1 == MONK then
			local var_6_14 = {}

			setStringColor(var_6_14, "Augmented Mass Spirit Mend\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_14, "\xB2", "white")
			else
				setStringColor(var_6_14, "\xB9", "white")
			end

			setStringColor(var_6_14, ": +8% Base Healing\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_14, "\xB3", "white")
			else
				setStringColor(var_6_14, "\xBA", "white")
			end

			setStringColor(var_6_14, ": -4s Cooldown", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_14
		end
	elseif var_6_0.conviction == "spell_3" then
		if var_6_1 == KNIGHT then
			local var_6_15 = {}

			setStringColor(var_6_15, "Augmented Groundshaker\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_15, "\xB2", "white")
			else
				setStringColor(var_6_15, "\xB9", "white")
			end

			setStringColor(var_6_15, ": -2s Cooldown\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_15, "\xB3", "white")
			else
				setStringColor(var_6_15, "\xBA", "white")
			end

			setStringColor(var_6_15, ": +12.5% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_15
		elseif var_6_1 == PALADIN then
			local var_6_16 = {}

			setStringColor(var_6_16, "Augmented Divine Dazzle\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_16, "\xB2", "white")
			else
				setStringColor(var_6_16, "\xB9", "white")
			end

			setStringColor(var_6_16, ": Jumps to +2 additional\ntargets\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_16, "\xB3", "white")
			else
				setStringColor(var_6_16, "\xBA", "white")
			end

			setStringColor(var_6_16, ": Duration increased; -8s\nCooldown", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_16
		elseif var_6_1 == SORCERER then
			local var_6_17 = {}

			setStringColor(var_6_17, "Augmented Death Echo\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_17, "\xB2", "white")
			else
				setStringColor(var_6_17, "\xB9", "white")
			end

			setStringColor(var_6_17, ": -2s Cooldown\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_17, "\xB3", "white")
			else
				setStringColor(var_6_17, "\xBA", "white")
			end

			setStringColor(var_6_17, ": +12% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_17
		elseif var_6_1 == DRUID then
			local var_6_18 = {}

			setStringColor(var_6_18, "Augmented Heal Friend\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_18, "\xB2", "white")
			else
				setStringColor(var_6_18, "\xB9", "white")
			end

			setStringColor(var_6_18, ": +4% Base Healing\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_18, "\xB3", "white")
			else
				setStringColor(var_6_18, "\xBA", "white")
			end

			setStringColor(var_6_18, ": +6% Base Healing", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_18
		elseif var_6_1 == MONK then
			local var_6_19 = {}

			setStringColor(var_6_19, "Augmented Mystic Repulse\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_19, "\xB2", "white")
			else
				setStringColor(var_6_19, "\xB9", "white")
			end

			setStringColor(var_6_19, ": -6s Cooldown\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_19, "\xB3", "white")
			else
				setStringColor(var_6_19, "\xBA", "white")
			end

			setStringColor(var_6_19, ": +60% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_19
		end
	elseif var_6_0.conviction == "spell_4" then
		if var_6_1 == KNIGHT then
			local var_6_20 = {}

			setStringColor(var_6_20, "Aug. Intense Wound Cleansing\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_20, "\xB2", "white")
			else
				setStringColor(var_6_20, "\xB9", "white")
			end

			setStringColor(var_6_20, ": +125% Base Healing\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_20, "\xB3", "white")
			else
				setStringColor(var_6_20, "\xBA", "white")
			end

			setStringColor(var_6_20, ": -60s Cooldown", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_20
		elseif var_6_1 == PALADIN then
			local var_6_21 = {}

			setStringColor(var_6_21, "Augmented Divine Barrage\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_21, "\xB2", "white")
			else
				setStringColor(var_6_21, "\xB9", "white")
			end

			setStringColor(var_6_21, ": +8% Base Damage\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_21, "\xB3", "white")
			else
				setStringColor(var_6_21, "\xBA", "white")
			end

			setStringColor(var_6_21, ": +12% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_21
		elseif var_6_1 == SORCERER then
			local var_6_22 = {}

			setStringColor(var_6_22, "Augmented Energy Wave\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_22, "\xB2", "white")
			else
				setStringColor(var_6_22, "\xB9", "white")
			end

			setStringColor(var_6_22, ": Affected area enlarged\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_22, "\xB3", "white")
			else
				setStringColor(var_6_22, "\xBA", "white")
			end

			setStringColor(var_6_22, ": +10% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_22
		elseif var_6_1 == DRUID then
			local var_6_23 = {}

			setStringColor(var_6_23, "Augmented Terra Wave\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_23, "\xB2", "white")
			else
				setStringColor(var_6_23, "\xB9", "white")
			end

			setStringColor(var_6_23, ": +6.5% Base Damage\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_23, "\xB3", "white")
			else
				setStringColor(var_6_23, "\xBA", "white")
			end

			setStringColor(var_6_23, ": Adds 10% life leech to this\nspell", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_23
		elseif var_6_1 == MONK then
			local var_6_24 = {}

			setStringColor(var_6_24, "Augmented Flurry of Blows\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_24, "\xB2", "white")
			else
				setStringColor(var_6_24, "\xB9", "white")
			end

			setStringColor(var_6_24, ": Range increased by 1\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_24, "\xB3", "white")
			else
				setStringColor(var_6_24, "\xBA", "white")
			end

			setStringColor(var_6_24, ": +15% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_24
		end
	elseif var_6_0.conviction == "spell_5" then
		if var_6_1 == KNIGHT then
			local var_6_25 = {}

			setStringColor(var_6_25, "Augmented Fierce Berserk\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_25, "\xB2", "white")
			else
				setStringColor(var_6_25, "\xB9", "white")
			end

			setStringColor(var_6_25, ": -30 Mana Cost\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_25, "\xB3", "white")
			else
				setStringColor(var_6_25, "\xBA", "white")
			end

			setStringColor(var_6_25, ": +10% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_25
		elseif var_6_1 == PALADIN then
			local var_6_26 = {}

			setStringColor(var_6_26, "Augmented Divine Caldera\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_26, "\xB2", "white")
			else
				setStringColor(var_6_26, "\xB9", "white")
			end

			setStringColor(var_6_26, ": -20 Mana Cost\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_26, "\xB3", "white")
			else
				setStringColor(var_6_26, "\xBA", "white")
			end

			setStringColor(var_6_26, ": +10% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_26
		elseif var_6_1 == SORCERER then
			local var_6_27 = {}

			setStringColor(var_6_27, "Augmented Great Fire Wave\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_27, "\xB2", "white")
			else
				setStringColor(var_6_27, "\xB9", "white")
			end

			setStringColor(var_6_27, ": Adds 15% critical extra\ndamage for this spell.\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_27, "\xB3", "white")
			else
				setStringColor(var_6_27, "\xBA", "white")
			end

			setStringColor(var_6_27, ": +5% Base Damage", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_27
		elseif var_6_1 == DRUID then
			local var_6_28 = {}

			setStringColor(var_6_28, "Augmented Strong Ice Wave\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_28, "\xB2", "white")
			else
				setStringColor(var_6_28, "\xB9", "white")
			end

			setStringColor(var_6_28, ": +6% Base Damage\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_28, "\xB3", "white")
			else
				setStringColor(var_6_28, "\xBA", "white")
			end

			setStringColor(var_6_28, ": Expanded Shape", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_28
		elseif var_6_1 == MONK then
			local var_6_29 = {}

			setStringColor(var_6_29, "Aug. Thousand Fist Blows\n", var_6_2 >= var_6_0.maxPoints and "#C0C0C0" or "#707070")

			if not var_0_0(var_6_3) then
				setStringColor(var_6_29, "\xB2", "white")
			else
				setStringColor(var_6_29, "\xB9", "white")
			end

			setStringColor(var_6_29, ": Adds 40% critical extra\ndamage for this spell.\n", var_0_0(var_6_3) and "#C0C0C0" or "#707070")

			if not var_0_1(var_6_3) then
				setStringColor(var_6_29, "\xB3", "white")
			else
				setStringColor(var_6_29, "\xBA", "white")
			end

			setStringColor(var_6_29, ": -6s Cooldown", var_0_1(var_6_3) and "#C0C0C0" or "#707070")

			return var_6_29
		end
	elseif var_6_0.conviction == "special_1" then
		if var_6_1 == KNIGHT then
			if not arg_6_1 then
				return "Battle Instinct\nGain +6 shielding and +1\nsword/axe/club fighting when\n5 creatures are on adjacent\nsquares..."
			else
				return "Battle Instinct\nGain +6 shielding and +1\nsword/axe/club fighting when\n5 creatures are on adjacent\nsquares.\nFor each additional creature,\nup to a maximum of 8, you get\n+6 shielding and +1 sword/\naxe/club fighting more."
			end
		elseif var_6_1 == PALADIN then
			if not arg_6_1 then
				return "Positional Tactics\nGain +3 distance fighting\nwhile no monster is within 1\nsquares. Otherwise gain +3\nholy magic level and +3 hea..."
			else
				return "Positional Tactics\nGain +3 distance fighting\nwhile no monster is within 1\nsquares. Otherwise gain +3\nholy magic level and +3\nhealing magic level."
			end
		elseif var_6_1 == SORCERER then
			if not arg_6_1 then
				return "Runic Mastery\nIf you use a rune, you have a\n25% chance of increasing\nyour magic level by 10%, or\nby 20% if you use a rune th..."
			else
				return "Runic Mastery\nIf you use a rune, you have a\n25% chance of increasing\nyour magic level by 10%, or\nby 20% if you use a rune that\ncan be created by your\nvocation."
			end
		elseif var_6_1 == DRUID then
			if not arg_6_1 then
				return "Healing Link\nIf you heal someone with\nNature's Embrace or Heal\nFriend, you also heal yourself\nfor 25% of the applied heali..."
			else
				return "Healing Link\nIf you heal someone with\nNature's Embrace or Heal\nFriend, you also heal yourself\nfor 25% of the applied\nhealing."
			end
		elseif var_6_1 == MONK then
			if not arg_6_1 then
				return "Guiding Presence\nGain an aura that shares your\nmantra with members of your\ngroup."
			else
				return "Guiding Presence\nGain an aura that shares your\nmantra with members of your\ngroup."
			end
		end
	elseif var_6_0.conviction == "special_2" then
		if var_6_1 == KNIGHT then
			if not arg_6_1 then
				return "Battle Healing\nHealing Spells have 10%\nincreased healing. This bonus\nis doubled when wearing a\nshield."
			else
				return "Battle Healing\nHealing Spells have 10%\nincreased healing. This bonus\nis doubled when wearing a\nshield."
			end
		elseif var_6_1 == PALADIN then
			if not arg_6_1 then
				return "Ballistic Mastery\nThe critical extra damage for\nattacks with a crossbow is\nincreased by 10%.\nWhile wielding a bow your a..."
			else
				return "Ballistic Mastery\nThe critical extra damage for\nattacks with a crossbow is\nincreased by 10%.\nWhile wielding a bow your attacks and\nspells have +4% physical and holy pierce."
			end
		elseif var_6_1 == SORCERER then
			return "Focus Mastery\nIncreases the damage of your\nnext damage spell by 35%\nwithin 12 seconds after\ncasting a focus spell.\nReduces the primary cooldown by 2\nseconds."
		elseif var_6_1 == DRUID then
			if not arg_6_1 then
				return "Runic Mastery\nIf you use a rune, you have a\n25% chance of increasing\nyour magic level by 10%, or\nby 20% if you use a rune th..."
			else
				return "Runic Mastery\nIf you use a rune, you have a\n25% chance of increasing\nyour magic level by 10%, or\nby 20% if you use a rune that\ncan be created by your\nvocation."
			end
		elseif var_6_1 == MONK then
			if not arg_6_1 then
				return "Sanctuary\nYour damage and healing with\nattacks, spells and runes is\nincreased by 10% when hitting\nadjacent targets..."
			else
				return "Sanctuary\nYour damage and healing with\nattacks, spells and runes is\nincreased by 10% when hitting\nadjacent targets.\nAdditionaly consuming Harmony\ncreates a field lasting 5\nseconds, increasing your\ndamage and healing done by 2%\nfor each Harmony consumed."
			end
		end
	end

	return ""
end

function getConvictionPerks()
	local var_7_0 = {}
	local var_7_1 = WheelOfDestiny.vocationId
	local var_7_2 = {
		spell_1 = 8,
		special_3 = 3,
		spell_5 = 12,
		spell_4 = 11,
		special_1 = 1,
		special_2 = 2,
		spell_2 = 9,
		special_4 = 4,
		skill = 5,
		spell_3 = 10,
		lifeleech = 6,
		manaleech = 7,
		["vessel.1"] = 13,
		["vessel.2"] = 14,
		["vessel.3"] = 15,
		["vessel.4"] = 16
	}

	for iter_7_0, iter_7_1 in pairs(WheelBonus) do
		local var_7_3 = iter_7_0 + 1

		if not WheelOfDestiny.isLit(var_7_3) then
			-- block empty
		else
			local var_7_4 = var_7_2[iter_7_1.conviction] or table.size(var_7_2) + 1
			local var_7_5 = WheelConsts[iter_7_1.conviction]

			if (WheelOfDestiny.pointInvested[var_7_3] or 0) ~= iter_7_1.maxPoints then
				-- block empty
			elseif iter_7_1.conviction == "special_1" then
				var_7_0[var_7_4] = {
					perk = var_7_5[var_7_1][1],
					tooltip = var_7_5[var_7_1][2]
				}
			elseif iter_7_1.conviction == "special_2" then
				var_7_0[var_7_4] = {
					perk = var_7_5[var_7_1][1],
					tooltip = var_7_5[var_7_1][2]
				}
			elseif iter_7_1.conviction == "special_3" then
				if var_7_1 == MONK then
					var_7_0[var_7_4] = {
						perk = var_7_5[var_7_1][1],
						tooltip = var_7_5[var_7_1][2]
					}
				end
			elseif iter_7_1.conviction == "special_4" then
				if var_7_1 == MONK then
					var_7_0[var_7_4] = {
						perk = var_7_5[var_7_1][1],
						tooltip = var_7_5[var_7_1][2]
					}
				end
			elseif iter_7_1.conviction == "manaleech" then
				if not var_7_0[var_7_4] then
					var_7_0[var_7_4] = {
						stringPoint = "",
						perk = "Mana Leech",
						points = 0
					}
				end

				var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
				var_7_0[var_7_4].stringPoint = string.format("+%.2f%%", var_7_0[var_7_4].points)
			elseif iter_7_1.conviction == "lifeleech" then
				if not var_7_0[var_7_4] then
					var_7_0[var_7_4] = {
						stringPoint = "",
						perk = "Life Leech",
						points = 0
					}
				end

				var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
				var_7_0[var_7_4].stringPoint = string.format("+%.2f%%", var_7_0[var_7_4].points)
			elseif iter_7_1.conviction == "vessel" then
				var_7_4 = "vessel." .. iter_7_1.domain
				var_7_4 = var_7_2[var_7_4]

				if iter_7_1.domain == 1 then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "I",
							perk = "VR Top Left",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					elseif var_7_0[var_7_4].points == 2 then
						var_7_0[var_7_4].stringPoint = "II"
					else
						var_7_0[var_7_4].stringPoint = "III"
					end
				elseif iter_7_1.domain == 2 then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "I",
							perk = "VR Top Right",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					elseif var_7_0[var_7_4].points == 2 then
						var_7_0[var_7_4].stringPoint = "II"
					else
						var_7_0[var_7_4].stringPoint = "III"
					end
				elseif iter_7_1.domain == 3 then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "I",
							perk = "VR Bottom Left",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					elseif var_7_0[var_7_4].points == 2 then
						var_7_0[var_7_4].stringPoint = "II"
					else
						var_7_0[var_7_4].stringPoint = "III"
					end
				else
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "I",
							perk = "VR Bottom Right",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					elseif var_7_0[var_7_4].points == 2 then
						var_7_0[var_7_4].stringPoint = "II"
					else
						var_7_0[var_7_4].stringPoint = "III"
					end
				end

				var_7_0[var_7_4].tooltip = "Each level of Vessel Resonance unlocks equivalent Gem Mods in its\ndomain. If the Vessel Resonance matches the gem quality, a\ndamage and healing bonus is granted."
			elseif iter_7_1.conviction == "skill" then
				if not var_7_0[var_7_4] then
					var_7_0[var_7_4] = {
						stringPoint = "",
						perk = "",
						points = 0
					}
				end

				if var_7_1 == KNIGHT then
					var_7_0[var_7_4].perk = "Weapon Skill Boost"
					var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
					var_7_0[var_7_4].stringPoint = string.format("+%d", var_7_0[var_7_4].points)
					var_7_0[var_7_4].tooltip = "Applies to sword, axe and club fighting"
				elseif var_7_1 == PALADIN then
					var_7_0[var_7_4].perk = "Distance Skill Boost"
					var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
					var_7_0[var_7_4].stringPoint = string.format("+%d", var_7_0[var_7_4].points)
				elseif var_7_1 == SORCERER or var_7_1 == DRUID then
					var_7_0[var_7_4].perk = "Magic Skill Boost"
					var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
					var_7_0[var_7_4].stringPoint = string.format("+%.2f%%", var_7_0[var_7_4].points)
				elseif var_7_1 == MONK then
					var_7_0[var_7_4].perk = "Fist Fighting Skill Boost"
					var_7_0[var_7_4].points = var_7_0[var_7_4].points + var_7_5
					var_7_0[var_7_4].stringPoint = string.format("+%d", var_7_0[var_7_4].points)
				end
			elseif iter_7_1.conviction == "spell_1" then
				if var_7_1 == KNIGHT then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Front Sweep",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_6 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_6, "\xB2", "white")
					else
						setStringColor(var_7_6, "\xB9", "white")
					end

					setStringColor(var_7_6, "+40% Base Damage\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_6, "\xB3", "white")
					else
						setStringColor(var_7_6, "\xBA", "white")
					end

					setStringColor(var_7_6, "Expanded Shape", "#3f3f3f")

					var_7_0[var_7_4].tooltip = var_7_6
				elseif var_7_1 == PALADIN then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Ethereal Barrage",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_7 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_7, "\xB2", "white")
					else
						setStringColor(var_7_7, "\xB9", "white")
					end

					setStringColor(var_7_7, "Adds 10% life leech to this spell\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_7, "\xB3", "white")
					else
						setStringColor(var_7_7, "\xBA", "white")
					end

					setStringColor(var_7_7, "Adds 10% critical hit chance for this spell.", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_7
				elseif var_7_1 == SORCERER then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Focus Spells",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_8 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_8, "\xB2", "white")
					else
						setStringColor(var_7_8, "\xB9", "white")
					end

					setStringColor(var_7_8, "+5% Base Damage for Hell's Core and Rage of the Skies\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_8, "\xB3", "white")
					else
						setStringColor(var_7_8, "\xBA", "white")
					end

					setStringColor(var_7_8, "-4s Cooldown; Focus secondary group cooldown -4s for Hell's\nCore and Rage of the Skies", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_8
				elseif var_7_1 == DRUID then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Forked Spells",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_9 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_9, "\xB2", "white")
					else
						setStringColor(var_7_9, "\xB9", "white")
					end

					setStringColor(var_7_9, "-2s Cooldown for Forked Thorns and Forked Glacier\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_9, "\xB3", "white")
					else
						setStringColor(var_7_9, "\xBA", "white")
					end

					setStringColor(var_7_9, "Jumps to +1 additional target for Forked Thorns and Forked\nGlacier", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_9
				elseif var_7_1 == MONK then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Chained Penance",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_10 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_10, "\xB2", "white")
					else
						setStringColor(var_7_10, "\xB9", "white")
					end

					setStringColor(var_7_10, "Jumps to +1 additional target\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_10, "\xB3", "white")
					else
						setStringColor(var_7_10, "\xBA", "white")
					end

					setStringColor(var_7_10, "+18% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_10
				end
			elseif iter_7_1.conviction == "spell_2" then
				if var_7_1 == KNIGHT then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Shield Slam",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_11 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_11, "\xB2", "white")
					else
						setStringColor(var_7_11, "\xB9", "white")
					end

					setStringColor(var_7_11, "Adds 15% life leech to this spell\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_11, "\xB3", "white")
					else
						setStringColor(var_7_11, "\xBA", "white")
					end

					setStringColor(var_7_11, "-25% damage from the next hostile auto attack", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_11
				elseif var_7_1 == PALADIN then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Strong Ethereal Spear",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_12 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_12, "\xB2", "white")
					else
						setStringColor(var_7_12, "\xB9", "white")
					end

					setStringColor(var_7_12, "-2s Cooldown\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_12, "\xB3", "white")
					else
						setStringColor(var_7_12, "\xBA", "white")
					end

					setStringColor(var_7_12, "+380% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_12
				elseif var_7_1 == SORCERER then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Special Spells",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_13 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_13, "\xB2", "white")
					else
						setStringColor(var_7_13, "\xB9", "white")
					end

					setStringColor(var_7_13, "-4s Cooldown for Lightning, Strong Energy Strike and Strong\nFlame Strike\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_13, "\xB3", "white")
					else
						setStringColor(var_7_13, "\xBA", "white")
					end

					setStringColor(var_7_13, "+50% Base Damage for Lightning, Strong Energy Strike and\nStrong Flame Strike", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_13
				elseif var_7_1 == DRUID then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Mass Healing",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_14 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_14, "\xB2", "white")
					else
						setStringColor(var_7_14, "\xB9", "white")
					end

					setStringColor(var_7_14, "+4% Base Healing\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_14, "\xB3", "white")
					else
						setStringColor(var_7_14, "\xBA", "white")
					end

					setStringColor(var_7_14, "Affected area enlarged", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_14
				elseif var_7_1 == MONK then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Mass Spirit Mend",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_15 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_15, "\xB2", "white")
					else
						setStringColor(var_7_15, "\xB9", "white")
					end

					setStringColor(var_7_15, "+8% Base Healing\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_15, "\xB3", "white")
					else
						setStringColor(var_7_15, "\xBA", "white")
					end

					setStringColor(var_7_15, "-4s Cooldown", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_15
				end
			elseif iter_7_1.conviction == "spell_3" then
				if var_7_1 == KNIGHT then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Groundshaker",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_16 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_16, "\xB2", "white")
					else
						setStringColor(var_7_16, "\xB9", "white")
					end

					setStringColor(var_7_16, "-2s Cooldown\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_16, "\xB3", "white")
					else
						setStringColor(var_7_16, "\xBA", "white")
					end

					setStringColor(var_7_16, "+12.5% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_16
				elseif var_7_1 == PALADIN then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Divine Dazzle",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_17 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_17, "\xB2", "white")
					else
						setStringColor(var_7_17, "\xB9", "white")
					end

					setStringColor(var_7_17, "Jumps to +2 additional targets\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_17, "\xB3", "white")
					else
						setStringColor(var_7_17, "\xBA", "white")
					end

					setStringColor(var_7_17, "Duration increased; -8s Cooldown", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_17
				elseif var_7_1 == SORCERER then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Death Echo",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_18 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_18, "\xB2", "white")
					else
						setStringColor(var_7_18, "\xB9", "white")
					end

					setStringColor(var_7_18, "-2s Cooldown\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_18, "\xB3", "white")
					else
						setStringColor(var_7_18, "\xBA", "white")
					end

					setStringColor(var_7_18, "+12% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_18
				elseif var_7_1 == DRUID then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Heal Friend",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_19 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_19, "\xB2", "white")
					else
						setStringColor(var_7_19, "\xB9", "white")
					end

					setStringColor(var_7_19, "+4% Base Healing\n", "#3F3F3F")
					setStringColor(var_7_19, "+6% Base Healing", var_0_1(var_7_5) and "#C0C0C0" or "#707070")

					var_7_0[var_7_4].tooltip = var_7_19
				elseif var_7_1 == MONK then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Mystic Repulse",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_20 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_20, "\xB2", "white")
					else
						setStringColor(var_7_20, "\xB9", "white")
					end

					setStringColor(var_7_20, "-6s Cooldown\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_20, "\xB3", "white")
					else
						setStringColor(var_7_20, "\xBA", "white")
					end

					setStringColor(var_7_20, "+60% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_20
				end
			elseif iter_7_1.conviction == "spell_4" then
				if var_7_1 == KNIGHT then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Intense Wound C...",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_21 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_21, "\xB2", "white")
					else
						setStringColor(var_7_21, "\xB9", "white")
					end

					setStringColor(var_7_21, "+10% Base Healing\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_21, "\xB3", "white")
					else
						setStringColor(var_7_21, "\xBA", "white")
					end

					setStringColor(var_7_21, "-60s Cooldown", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_21
				elseif var_7_1 == PALADIN then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Divine Barrage",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_22 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_22, "\xB2", "white")
					else
						setStringColor(var_7_22, "\xB9", "white")
					end

					setStringColor(var_7_22, "+8% Base Damage\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_22, "\xB3", "white")
					else
						setStringColor(var_7_22, "\xBA", "white")
					end

					setStringColor(var_7_22, "+12% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_22
				elseif var_7_1 == SORCERER then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Energy Wave",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_23 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_23, "\xB2", "white")
					else
						setStringColor(var_7_23, "\xB9", "white")
					end

					setStringColor(var_7_23, "Affected area enlarged\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_23, "\xB3", "white")
					else
						setStringColor(var_7_23, "\xBA", "white")
					end

					setStringColor(var_7_23, "+10% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_23
				elseif var_7_1 == DRUID then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Terra Wave",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_24 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_24, "\xB2", "white")
					else
						setStringColor(var_7_24, "\xB9", "white")
					end

					setStringColor(var_7_24, "+6.5% Base Damage\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_24, "\xB3", "white")
					else
						setStringColor(var_7_24, "\xBA", "white")
					end

					setStringColor(var_7_24, "Adds 10% life leech to this spell", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_24
				elseif var_7_1 == MONK then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Flurry of Blows",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_25 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_25, "\xB2", "white")
					else
						setStringColor(var_7_25, "\xB9", "white")
					end

					setStringColor(var_7_25, "Range increased by 1", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_25, "\xB3", "white")
					else
						setStringColor(var_7_25, "\xBA", "white")
					end

					setStringColor(var_7_25, "+15% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_25
				end
			elseif iter_7_1.conviction == "spell_5" then
				if var_7_1 == KNIGHT then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Fierce Berserk",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_26 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_26, "\xB2", "white")
					else
						setStringColor(var_7_26, "\xB9", "white")
					end

					setStringColor(var_7_26, "-30 Mana Cost\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_26, "\xB3", "white")
					else
						setStringColor(var_7_26, "\xBA", "white")
					end

					setStringColor(var_7_26, "+10% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_26
				elseif var_7_1 == PALADIN then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Divine Caldera",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_27 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_27, "\xB2", "white")
					else
						setStringColor(var_7_27, "\xB9", "white")
					end

					setStringColor(var_7_27, "-20 Mana Cost\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_27, "\xB3", "white")
					else
						setStringColor(var_7_27, "\xBA", "white")
					end

					setStringColor(var_7_27, "+10% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_27
				elseif var_7_1 == SORCERER then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Great Fire Wave",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_28 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_28, "\xB2", "white")
					else
						setStringColor(var_7_28, "\xB9", "white")
					end

					setStringColor(var_7_28, "Adds 15% critical extra damage for this spell.\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_28, "\xB3", "white")
					else
						setStringColor(var_7_28, "\xBA", "white")
					end

					setStringColor(var_7_28, "+5% Base Damage", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_28
				elseif var_7_1 == DRUID then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Strong Ice Wave",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_29 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_29, "\xB2", "white")
					else
						setStringColor(var_7_29, "\xB9", "white")
					end

					setStringColor(var_7_29, "+6% Base Damage\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_29, "\xB3", "white")
					else
						setStringColor(var_7_29, "\xBA", "white")
					end

					setStringColor(var_7_29, "Expanded Shape", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_29
				elseif var_7_1 == MONK then
					if not var_7_0[var_7_4] then
						var_7_0[var_7_4] = {
							stringPoint = "",
							perk = "Aug. Thousand Fist Blows",
							points = 0
						}
					end

					var_7_0[var_7_4].points = var_7_0[var_7_4].points + 1

					if var_7_0[var_7_4].points == 1 then
						var_7_0[var_7_4].stringPoint = "I"
					else
						var_7_0[var_7_4].stringPoint = "II"
					end

					local var_7_30 = {}

					if not var_0_0(var_7_5) then
						setStringColor(var_7_30, "\xB2", "white")
					else
						setStringColor(var_7_30, "\xB9", "white")
					end

					setStringColor(var_7_30, "Adds 40% critical extra damage for this spell.\n", "#3F3F3F")

					if not var_0_1(var_7_5) then
						setStringColor(var_7_30, "\xB3", "white")
					else
						setStringColor(var_7_30, "\xBA", "white")
					end

					setStringColor(var_7_30, "-6s Cooldown", "#3F3F3F")

					var_7_0[var_7_4].tooltip = var_7_30
				end
			end
		end
	end

	return var_7_0
end

function getPassiveInfo(arg_8_0)
	local var_8_0 = WheelOfDestiny.extraPassivePoints[arg_8_0] or 0
	local var_8_1 = WheelOfDestiny.passivePoints[arg_8_0] + var_8_0
	local var_8_2 = {}

	local function var_8_3(arg_9_0)
		if var_8_1 >= 1000 and arg_9_0 == 3 then
			return true
		elseif var_8_1 >= 500 and var_8_1 < 1000 and arg_9_0 == 2 then
			return true
		elseif var_8_1 >= 250 and var_8_1 < 500 and arg_9_0 == 1 then
			return true
		else
			return false
		end
	end

	local var_8_4 = ""
	local var_8_5 = ""
	local var_8_6 = WheelOfDestiny.vocationId

	if arg_8_0 == 1 then
		setStringColor(var_8_2, "If an attack (except with agony damage) were to kill you but the\noverkill damage amounts to less than ", "#3F3F3F")
		setStringColor(var_8_2, "20%", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "25%", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "30% ", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "of your\nmaximum hit points, you will heal yourself for ", "#3F3F3F")
		setStringColor(var_8_2, "20%", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "25%", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "30% ", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, " of\nyour maximum hit points. Only after that is the damage applied.\nIn addition, all your spell cooldowns are reduced by 60 seconds, and ", "#3F3F3F")
		setStringColor(var_8_2, "20%", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "25%", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "30% ", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "of your maximum mana is restored.\n\nCooldown: ", "#3F3F3F")
		setStringColor(var_8_2, "30h", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "20h", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "10h ", var_8_3(3) and "#ffffff" or "#3F3F3F")

		var_8_4 = "Gift of Life\nAllows you to survive an\notherwise fatal blow."
		var_8_5 = var_8_2
	elseif arg_8_0 == 2 then
		if var_8_6 == KNIGHT then
			var_8_4 = "Executioner's Throw\nThrowing attack that deals\nmassive damage to enemies\nwith low hit points."

			setStringColor(var_8_2, "This spell throws your weapon on your target and jumps on ", "#3F3F3F")
			setStringColor(var_8_2, "2", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "3", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "4\n ", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "nearby enemies. Deals ", "#3F3F3F")
			setStringColor(var_8_2, "100%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "125%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "150%  ", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "additional damage to\ntargets with less than 30% of their hit points.\nCooldown: ", "#3F3F3F")
			setStringColor(var_8_2, "18", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "14", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "10", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " seconds", "#3F3F3F")

			var_8_5 = var_8_2
		elseif var_8_6 == PALADIN then
			setStringColor(var_8_2, "This spell plants a marker at the feet of your target that explodes\nafter 3 seconds, dealing holy damage. +16% Base Damage with\nhigher spell stages.\n\nCooldown: ", "#3F3F3F")
			setStringColor(var_8_2, "26", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "20", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "14", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " seconds", "#3F3F3F")

			var_8_4 = "Divine Grenade\nDeploy a powerful delayed\neffect that deals holy damage."
			var_8_5 = var_8_2
		elseif var_8_6 == SORCERER then
			setStringColor(var_8_2, "Your beams now also hit tiles adjacent to the main beam, dealing ", "#3F3F3F")
			setStringColor(var_8_2, "25%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "40%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "70%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " of the initial damage.\n\nIn addition, for each target hit by a beam spell, the cooldown of all\nother spells is reduced by 1 sec (up to a maximum of 3 sec) and\nthe damage of beam spells is increased by ", "#3F3F3F")
			setStringColor(var_8_2, "10%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "12%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "14%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " (up to\na maximum of ", "#3F3F3F")
			setStringColor(var_8_2, "30%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "36%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "42%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, ").", "#3F3F3F")

			var_8_4 = "Beam Mastery\nBoosts all of your beam spells."
			var_8_5 = var_8_2
		elseif var_8_6 == DRUID then
			setStringColor(var_8_2, "Your healing spells can achieve critical hits.\nAdditionally, your healing is increased by ", "#3F3F3F")
			setStringColor(var_8_2, "5%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "7.5%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "10%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " against targets below\n60% hit points. This effect is doubled against targets below 30%\nhit points.", "#3F3F3F")

			var_8_4 = "Blessing of the Grove\nAllows your healing spells to achieve\ncritical hits and increases your healing\nif the target's missing hit points is\nbelow certain thresholds."
			var_8_5 = var_8_2
		elseif var_8_6 == MONK then
			setStringColor(var_8_2, "This spell consumes your Harmony. Releases a massive attack\nchaining to ", "#3F3F3F")
			setStringColor(var_8_2, "7", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " additional enemies. When used with full Harmony,\n", "#3F3F3F")
			setStringColor(var_8_2, "repeats after 1 second for ", "#3F3F3F")
			setStringColor(var_8_2, "37.5%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "50%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "62.5%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " of its original\ndamage. Cooldown: ", "#3F3F3F")
			setStringColor(var_8_2, "24", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "20", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "16", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " seconds.", "#3F3F3F")

			var_8_4 = "Spiritual Outburst\nA powerful spell that consumes\nHarmony to release a massive\nchain attack."
			var_8_5 = var_8_2
		end
	elseif arg_8_0 == 3 then
		if var_8_6 == KNIGHT then
			setStringColor(var_8_2, "Take less damage the lower your life is (1% reduced damage\ntaken per ", "#3F3F3F")
			setStringColor(var_8_2, "14%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "12%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "10% ", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "missing hp). This bonus is doubled while wielding a shield.\nDeal more damage the lower your targets life is (1% increased\ndamage per ", "#3F3F3F")
			setStringColor(var_8_2, "14%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "12%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "10% ", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "missing hp). This bonus is doubled while\nwielding a two-handed weapon.", "#3F3F3F")

			var_8_4 = "Combat Mastery\nImprove your combat\nprowess based on the\nequipment you use."
			var_8_5 = var_8_2
		elseif var_8_6 == PALADIN then
			setStringColor(var_8_2, "This support spell creates a field of holy energy around your feet\nfor 5 seconds. As long as you stand in this field, your dealt damage\nincreases by ", "#3F3F3F")
			setStringColor(var_8_2, "8%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "10%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "12%.\n\n", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "Cooldown: ", "#3F3F3F")
			setStringColor(var_8_2, "32", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "28", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "24", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "seconds", "#3F3F3F")

			var_8_4 = "Divine Empowerment\nThis support spell creates a\nfield that increases your dealt\ndamage."
			var_8_5 = var_8_2
		elseif var_8_6 == SORCERER then
			setStringColor(var_8_2, "Grants ", "#3F3F3F")
			setStringColor(var_8_2, "2%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "3%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "4%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " more fire damage for Master of Flames, ", "#3F3F3F")
			setStringColor(var_8_2, "2%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "3%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "4%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " more critical hit\nchance for Master of Thunder and ", "#3F3F3F")
			setStringColor(var_8_2, "15%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "25.5%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "30%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " more critical damage for Master of Decay.", "#3F3F3F")

			var_8_4 = "Lord of Destruction\nImprove damage, critical hit chance\nand critical damage for spells with the\ndamage type of your elemental stance."
			var_8_5 = var_8_2
		elseif var_8_6 == DRUID then
			setStringColor(var_8_2, "Decide wisely whether you want to cast ice or earth damage in a\nsmall area around you, as these two ring spells share the same\ncooldown. Both spells deal ", "#3F3F3F")
			setStringColor(var_8_2, "20%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "40%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "60%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " additional damage to\ntargets with more than 60% of their hit points.\nCooldown: ", "#3F3F3F")
			setStringColor(var_8_2, "22", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "18", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "14", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " seconds", "#3F3F3F")

			var_8_4 = "Twin Bursts\nPowerful ring spell that deals\nice or earth damage that is\nenhanced against targets with\nhigh hit points."
			var_8_5 = var_8_2
		elseif var_8_6 == MONK then
			setStringColor(var_8_2, "Increases the Harmony base bonus by ", "#3F3F3F")
			setStringColor(var_8_2, "1%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "2%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "3%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " and your\nautoattacks deal additional damage equal to ", "#3F3F3F")
			setStringColor(var_8_2, "100%", var_8_3(1) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "200%", var_8_3(2) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, "/", "#3F3F3F")
			setStringColor(var_8_2, "300%", var_8_3(3) and "#ffffff" or "#3F3F3F")
			setStringColor(var_8_2, " of\nyour mantra.", "#3F3F3F")

			var_8_4 = "Ascetic\nImprove all spenders and allows\nmantra to improve the damage\nof your attacks."
			var_8_5 = var_8_2
		end
	elseif arg_8_0 == 4 then
		setStringColor(var_8_2, "This spell transforms yourself into a powerful avatar for 15 \nseconds.\nWhile in this form, you benefit from ", "#3F3F3F")
		setStringColor(var_8_2, "5%", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "10%", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "15%", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, " damage \nreduction and all your attacks are critical hits with ", "#3F3F3F")
		setStringColor(var_8_2, "5%", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "10%", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "15%\n", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "critical extra damage.\nCooldown: ", "#3F3F3F")
		setStringColor(var_8_2, "120", var_8_3(1) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "90", var_8_3(2) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, "/", "#3F3F3F")
		setStringColor(var_8_2, "60", var_8_3(3) and "#ffffff" or "#3F3F3F")
		setStringColor(var_8_2, " minutes", "#3F3F3F")

		if var_8_6 == KNIGHT then
			var_8_4 = "Avatar of Steel\nTransforms you into a\npowerful form that reduces\ndamage taken and increases\ndamage dealt."
			var_8_5 = var_8_2
		elseif var_8_6 == PALADIN then
			var_8_4 = "Avatar of Light\nTransforms you into a\npowerful form that reduces\ndamage taken and increases\ndamage dealt."
			var_8_5 = var_8_2
		elseif var_8_6 == SORCERER then
			var_8_4 = "Avatar of Storm\nTransforms you into a\npowerful form that reduces\ndamage taken and increases\ndamage dealt."
			var_8_5 = var_8_2
		elseif var_8_6 == DRUID then
			var_8_4 = "Avatar of Nature\nTransforms you into a\npowerful form that reduces\ndamage taken and increases\ndamage dealt."
			var_8_5 = var_8_2
		elseif var_8_6 == MONK then
			var_8_4 = "Avatar of Balance\nTransforms you into a\npowerful form that reduces\ndamage taken and increases\ndamage dealt."
			var_8_5 = var_8_2
		end
	end

	return var_8_4, var_8_5
end

function getBonusValueUpgrade(arg_10_0, arg_10_1, arg_10_2, arg_10_3)
	local var_10_0 = GemAtelier.getGemDataById(arg_10_1)

	if not var_10_0 then
		return 0
	end

	local var_10_1 = 0

	if var_10_0.lesserBonus == arg_10_0 then
		var_10_1 = 0
	elseif var_10_0.regularBonus == arg_10_0 then
		var_10_1 = 1
	elseif var_10_0.supremeBonus == arg_10_0 then
		var_10_1 = 2
	end

	local var_10_2 = GemAtelier.getEffectiveLevel(var_10_0, arg_10_0, arg_10_2, var_10_1)
	local var_10_3 = Workshop.getDataByBonus(arg_10_0, arg_10_2)

	return (Workshop.getBonusValue(var_10_3, var_10_2, arg_10_3))
end

function getValueByVocation(arg_11_0, arg_11_1)
	local var_11_0 = bonusStep[WheelOfDestiny.vocationId]
	local var_11_1 = 0

	if arg_11_0 == "mana" then
		var_11_1 = arg_11_1 * var_11_0.mana
	elseif arg_11_0 == "life" then
		var_11_1 = arg_11_1 * var_11_0.life
	elseif arg_11_0 == "capacity" then
		var_11_1 = arg_11_1 * var_11_0.capacity
	end

	return var_11_1
end

function getVesselBonus()
	local var_12_0 = {}
	local var_12_1 = {}

	local function var_12_2(arg_13_0)
		for iter_13_0, iter_13_1 in ipairs(var_12_0) do
			if iter_13_1.text == arg_13_0 then
				return iter_13_1, iter_13_0
			end
		end

		return nil
	end

	local function var_12_3(arg_14_0)
		for iter_14_0, iter_14_1 in ipairs(var_12_1) do
			if iter_14_1.text == arg_14_0 then
				return iter_14_1, iter_14_0
			end
		end

		return nil
	end

	for iter_12_0, iter_12_1 in pairs(WheelOfDestiny.equipedGemBonuses) do
		if iter_12_1.bonusID == -1 then
			-- block empty
		else
			local var_12_4 = iter_12_1.supreme and SupremeGemDescription[iter_12_1.bonusID] or RegularGemDescription[iter_12_1.bonusID]
			local var_12_5
			local var_12_6
			local var_12_7 = var_12_4.text:find("\n")

			if var_12_7 then
				var_12_5 = var_12_4.text:sub(1, var_12_7 - 1)
				var_12_6 = var_12_4.text:sub(var_12_7 + 1)
			else
				var_12_5 = var_12_4.text
			end

			if not iter_12_1.supreme then
				if var_12_5 then
					if var_12_5:find("Mitigation") then
						local var_12_8 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, true)
						local var_12_9 = var_12_2("Mitigation Mult.")

						if var_12_9 then
							var_12_9.value = var_12_9.value + tonumber(var_12_8)
						else
							var_12_0[#var_12_0 + 1] = {
								text = "Mitigation Mult.",
								bonusType = var_12_4.type1,
								value = var_12_8,
								tooltip = var_12_4.tooltip
							}
						end

						goto label_12_0
					end

					local var_12_10 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, true)
					local var_12_11 = var_12_5:match("@%s*(.+)")

					if var_12_4.type1 == "defense" then
						var_12_10 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, true)
						var_12_11 = var_12_5:gsub("^%+%s*%% ", "")
					end

					local var_12_12 = var_12_2(var_12_11)

					if var_12_4.type1 == "defense" then
						var_12_12 = var_12_3(var_12_11)
					end

					if var_12_12 then
						var_12_12.value = var_12_12.value + tonumber(var_12_10)
					elseif var_12_4.type1 == "defense" then
						var_12_1[#var_12_1 + 1] = {
							bonusType = var_12_4.type1,
							text = var_12_11,
							value = var_12_10
						}
					else
						var_12_0[#var_12_0 + 1] = {
							bonusType = var_12_4.type1,
							text = var_12_11,
							value = "+" .. var_12_10
						}
					end
				end

				if var_12_6 then
					local var_12_13 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, false)
					local var_12_14 = var_12_6:match("@%s*(.+)")

					if var_12_4.type2 == "defense" then
						if var_12_4.bonus2 and var_12_4.bonus2 == -1 then
							var_12_13, var_12_14 = var_12_6:match("([-]?%d+%.?%d*)%% (.+)")
						else
							var_12_13 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, false)
							var_12_14 = var_12_6:gsub("^%+%s*%% ", "")
						end
					end

					local var_12_15 = var_12_2(var_12_14)

					if var_12_4.type2 == "defense" then
						var_12_15 = var_12_3(var_12_14)
					end

					if var_12_15 then
						var_12_15.value = var_12_15.value + tonumber(var_12_13)
					elseif var_12_4.type2 == "defense" then
						var_12_1[#var_12_1 + 1] = {
							bonusType = var_12_4.type2,
							text = var_12_14,
							value = var_12_13
						}
					else
						var_12_0[#var_12_0 + 1] = {
							bonusType = var_12_4.type2,
							text = var_12_14,
							value = "+" .. var_12_13
						}
					end
				end
			elseif var_12_4.text:find("RM") then
				local var_12_16 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, true)
				local var_12_17 = var_12_2(short_text(var_12_4.text, 17))

				if var_12_17 then
					var_12_17.value = var_12_17.value + tonumber(var_12_16)
				else
					var_12_0[#var_12_0 + 1] = {
						bonusType = "revelation",
						text = short_text(var_12_4.text, 17),
						value = var_12_16,
						tooltip = var_12_4.tooltip
					}
				end
			elseif not var_12_4.text:find("\n") then
				local var_12_18, var_12_19 = var_12_5:match("([-]?%d+%.?%d*)%% (.+)")
				local var_12_20 = var_12_2(var_12_19)

				if var_12_20 then
					var_12_20.value = var_12_20.value + tonumber(var_12_18)
				else
					var_12_0[#var_12_0 + 1] = {
						bonusType = "special",
						text = var_12_19,
						value = var_12_18
					}
				end
			elseif var_12_4.text:find("Aug.") then
				local var_12_21 = var_12_5
				local var_12_22 = getBonusValueUpgrade(iter_12_1.bonusID, iter_12_1.gemID, iter_12_1.supreme, true)
				local var_12_23 = var_12_4.tooltip
				local var_12_24 = var_12_21:gsub("Aug. ", "")

				if vocation == 5 and var_12_24 == "Greater Flurry of Blows" then
					var_12_23 = string.format("+%d%% Base Damage", var_12_22)
				end

				local var_12_25 = var_12_2(var_12_24)

				if var_12_25 then
					var_12_25.value = var_12_25.value + tonumber(var_12_22)

					if string.find(var_12_23, "%%") then
						var_12_25.tooltip = tr(var_12_23, var_12_25.value)
					end
				else
					if string.find(var_12_23, "%%") then
						var_12_23 = tr(var_12_23, var_12_22)
					end

					var_12_0[#var_12_0 + 1] = {
						bonusType = "augment",
						text = short_text(var_12_24, 15),
						value = var_12_22,
						tooltip = var_12_23
					}
				end
			end
		end

		::label_12_0::
	end

	if #var_12_1 > 0 then
		var_12_0[#var_12_0 + 1] = {
			text = "Resistances:",
			bonusType = "defense",
			value = -1
		}
	end

	for iter_12_2, iter_12_3 in pairs(var_12_1) do
		if iter_12_3.value == 0 then
			-- block empty
		else
			local var_12_26 = tonumber(iter_12_3.value) > 0 and "+" .. iter_12_3.value or iter_12_3.value

			var_12_0[#var_12_0 + 1] = {
				bonusType = iter_12_3.bonusType,
				text = "  " .. iter_12_3.text:gsub(" Resistance", ""),
				value = var_12_26 .. "%"
			}
		end
	end

	local var_12_27 = GemAtelier:getDamageAndHealing()

	if var_12_27 > 0 then
		table.insert(var_12_0, 1, {
			text = "Damage and Healing",
			bonusType = "damagehealing",
			tooltip = "If the Vessel Resonance matches the gem quality in this domain, a\nbonus of +1 to all damage and healing is granted. This bonus is\nincreased by 1 for greater gems.\n\nRegardless of the match, gems will always grant mod bonuses\nbased on the Vessel Resonance.\n? Lesser gems match Dormant Vessels (VR I)\n? Regular gems match Awakened Vessels (VR II)\n? Greater gems match Radiant Vessels (VR III)",
			value = "+" .. var_12_27
		})
	end

	return var_12_0
end

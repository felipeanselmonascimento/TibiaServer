SPELL_PREVIEW_GROUND_ID = 8284
SPELL_PREVIEW_TARGET_ID = 5787
SPELL_PREVIEW_LOOP_DELAY = 2000
SPELL_PREVIEW_EFFECT_DURATION = 1000
CombatMenuFields = {
	{
		widget = "manaInfo",
		func = getSpellMana
	},
	{
		widget = "spellGroupInfo",
		func = getSpellGroup
	},
	{
		widget = "basePowerInfo",
		func = getSpellBasePower
	},
	{
		widget = "scalesWithInfo",
		func = getSpellScaling
	},
	{
		widget = "cdInfo",
		func = getSpellCooldown
	},
	{
		widget = "groupCdInfo",
		func = getSpellGroupCooldown
	},
	{
		widget = "magicTypeInfo",
		func = getSpellMagicType
	},
	{
		widget = "rangeInfo",
		func = getSpellRange
	}
}
AutoAimDefaultSpells = {
	["294"] = true,
	["289"] = true,
	["287"] = true,
	["280"] = true,
	["271"] = true,
	["260"] = true,
	["240"] = true,
	["178"] = true,
	["173"] = true,
	["121"] = true,
	["120"] = true,
	["59"] = true,
	["43"] = true,
	["23"] = true,
	["22"] = true,
	["19"] = true,
	["13"] = true
}
FilterListDefault = {
	supportFilter = true,
	healingFilter = true,
	attackFilter = true,
	allVocationsFilter = true,
	monkFilter = true,
	sorcererFilter = true,
	paladinFilter = true,
	knightFilter = true,
	druidFilter = true,
	learntSpellFilter = false,
	charLevelFilter = false,
	charVocationFilter = true,
	instantFilter = true,
	runeSpellsFilter = true,
	freeFilter = true,
	premmyFilter = true,
	allSpellsFilter = true
}

local var_0_0 = {
	SPELLGROUP_SUPPORT = "Support",
	SPELLGROUP_HEALING = "Healing",
	SPELLGROUP_NONE = "None",
	SPELLGROUP_ATTACK = "Attack"
}
local var_0_1 = {
	DAMAGE_NONE = "None",
	DAMAGE_HOLY_DOT = "Holy",
	DAMAGE_HOLY = "Holy",
	DAMAGE_ICE = "Ice",
	DAMAGE_DEATH = "Death",
	DAMAGE_FIRE_DOT = "Fire",
	DAMAGE_HEALING = "Healing",
	DAMAGE_FIRE = "Fire",
	DAMAGE_EARTH_DOT = "Earth",
	DAMAGE_EARTH = "Earth",
	DAMAGE_ENERGY = "Energy",
	DAMAGE_PHYSICAL = "Physical",
	DAMAGE_HIT = "Physical"
}

function getDefaultFilter()
	local var_1_0 = {}

	for iter_1_0, iter_1_1 in pairs(FilterListDefault) do
		var_1_0[iter_1_0] = iter_1_1
	end

	return var_1_0
end

function getRestrictedLevel(arg_2_0)
	if arg_2_0.level and arg_2_0.level > 0 then
		return string.format("Level %d", arg_2_0.level)
	end

	return "No Restriction"
end

local var_0_2 = {
	{
		index = 0,
		name = "Knight"
	},
	{
		index = 9,
		name = "Paladin"
	},
	{
		index = 18,
		name = "Sorcerer"
	},
	{
		index = 27,
		name = "Druid"
	},
	{
		index = 36,
		name = "Monk"
	}
}

function getVocationIconData(arg_3_0)
	local var_3_0 = {}

	for iter_3_0, iter_3_1 in ipairs(var_0_2) do
		if table.contains(arg_3_0, iter_3_1.name) then
			var_3_0[#var_3_0 + 1] = {
				index = iter_3_1.index,
				name = iter_3_1.name
			}
		end
	end

	return var_3_0
end

function getSpellMana(arg_4_0)
	if not arg_4_0 or not arg_4_0.castCostMana then
		return "-"
	end

	return string.format("%d", arg_4_0.castCostMana)
end

function getSpellGroup(arg_5_0)
	if not arg_5_0 or not arg_5_0.group then
		return "-"
	end

	for iter_5_0, iter_5_1 in pairs(arg_5_0.group) do
		return string.format("%s", var_0_0[iter_5_0] or iter_5_0)
	end

	return "-"
end

function getSpellBasePower(arg_6_0)
	if not arg_6_0 or not arg_6_0.mean then
		return "-"
	end

	return string.format("%d", arg_6_0.mean)
end

function getSpellScaling(arg_7_0)
	if not arg_7_0 or not arg_7_0.scaling then
		return "-"
	end

	return table.concat(arg_7_0.scaling, ", ")
end

function getSpellCooldown(arg_8_0)
	if not arg_8_0 or not arg_8_0.cooldownSelf then
		return "-"
	end

	local var_8_0 = math.floor(arg_8_0.cooldownSelf)
	local var_8_1 = math.floor(var_8_0 / 60)
	local var_8_2 = var_8_0 % 60

	if var_8_1 > 0 then
		return string.format("%dmin %ds", var_8_1, var_8_2)
	else
		return string.format("%ds", var_8_2)
	end
end

function getSpellGroupCooldown(arg_9_0)
	if not arg_9_0 or not arg_9_0.cooldownPrimaryGroup then
		return "-"
	end

	local var_9_0 = math.floor(arg_9_0.cooldownPrimaryGroup)
	local var_9_1 = math.floor(var_9_0 / 60)
	local var_9_2 = var_9_0 % 60

	if var_9_1 > 0 then
		return string.format("%dmin %ds", var_9_1, var_9_2)
	else
		return string.format("%ds", var_9_2)
	end
end

function getSpellMagicType(arg_10_0)
	if not arg_10_0 or not arg_10_0.damagetype then
		return "-"
	end

	return var_0_1[arg_10_0.damagetype] or "-"
end

function getSpellRange(arg_11_0)
	if not arg_11_0 or not arg_11_0.range or arg_11_0.range == 0 then
		return "-"
	end

	return string.format("%d sqm", arg_11_0.range)
end

function getSpellSource(arg_12_0)
	if not arg_12_0 then
		return "-"
	end

	if arg_12_0.goldPrice and arg_12_0.goldPrice > 0 then
		return "Spell Trainer For " .. arg_12_0.goldPrice
	end

	if arg_12_0.source and arg_12_0.source ~= "" then
		return arg_12_0.source:gsub("(%a)([%w_']*)", function(arg_13_0, arg_13_1)
			return arg_13_0:upper() .. arg_13_1:lower()
		end):gsub("_", " ")
	end

	return "-"
end

function getSpellLearnIn(arg_14_0)
	if not arg_14_0 or not arg_14_0.cities or type(arg_14_0.cities) ~= "table" or #arg_14_0.cities == 0 then
		return "-"
	end

	return table.concat(arg_14_0.cities, ", ")
end

function getSpellDescription(arg_15_0)
	if not arg_15_0 or not arg_15_0.description then
		return "-"
	end

	return tostring(arg_15_0.description)
end

function getSpellRuneParams(arg_16_0)
	if not arg_16_0 or not arg_16_0.runeParams or type(arg_16_0.runeParams) ~= "table" or not arg_16_0.runeParams.amount then
		return "-"
	end

	return tostring(arg_16_0.runeParams.amount)
end

function getSpellManaAndSoul(arg_17_0)
	if not arg_17_0 then
		return "-"
	end

	local var_17_0 = arg_17_0.castCostMana or 0
	local var_17_1 = arg_17_0.castCostSoulPoints or 0

	if var_17_0 == 0 and var_17_1 == 0 then
		return "-"
	end

	return string.format("%d / %d", var_17_0, var_17_1)
end

function getSpellLevel(arg_18_0)
	if not arg_18_0 or not arg_18_0.level then
		return "-"
	end

	return tostring(arg_18_0.level)
end

function passesLevelFilter(arg_19_0, arg_19_1)
	if MagicalArchive.temporaryFilter.charLevelFilter then
		return arg_19_0 <= arg_19_1
	end

	return true
end

local var_0_3 = {
	Healing = "healingFilter",
	Support = "supportFilter",
	Attack = "attackFilter"
}

function passesSpellGroupFilter(arg_20_0)
	if table.empty(arg_20_0) then
		return true
	end

	local var_20_0 = MagicalArchive.temporaryFilter

	if var_20_0.allSpellsFilter then
		return true
	end

	local var_20_1 = "None"

	for iter_20_0, iter_20_1 in pairs(arg_20_0) do
		var_20_1 = var_0_0[iter_20_0] or iter_20_0

		break
	end

	local var_20_2 = var_0_3[var_20_1]

	return var_20_2 and var_20_0[var_20_2] or false
end

local var_0_4 = {
	Sorcerer = {
		1,
		5
	},
	Druid = {
		2,
		6
	},
	Paladin = {
		3,
		7
	},
	Knight = {
		4,
		8
	},
	Monk = {
		9,
		10
	}
}
local var_0_5 = {
	"sorcererFilter",
	"druidFilter",
	"paladinFilter",
	"knightFilter",
	"sorcererFilter",
	"druidFilter",
	"paladinFilter",
	"knightFilter",
	"monkFilter",
	"monkFilter"
}
local var_0_6 = {
	Sorcerer = {
		[1] = true,
		[5] = true
	},
	Druid = {
		[2] = true,
		[6] = true
	},
	Paladin = {
		[3] = true,
		[7] = true
	},
	Knight = {
		[4] = true,
		[8] = true
	},
	Monk = {
		[9] = true,
		[10] = true
	}
}

function passesVocationFilter(arg_21_0, arg_21_1)
	local var_21_0 = MagicalArchive.temporaryFilter

	arg_21_0 = arg_21_0 or {}

	if var_21_0.charVocationFilter then
		if not var_21_0[var_0_5[arg_21_1]] then
			return false
		end

		for iter_21_0, iter_21_1 in ipairs(arg_21_0) do
			local var_21_1 = var_0_6[iter_21_1]

			if var_21_1 and var_21_1[arg_21_1] then
				return true
			end
		end

		return false
	else
		for iter_21_2, iter_21_3 in ipairs(arg_21_0) do
			local var_21_2 = var_0_4[iter_21_3]

			if var_21_2 then
				for iter_21_4, iter_21_5 in ipairs(var_21_2) do
					if var_21_0[var_0_5[iter_21_5]] then
						return true
					end
				end
			end
		end

		return false
	end
end

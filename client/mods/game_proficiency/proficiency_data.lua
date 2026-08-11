if not ProficiencyData then
	ProficiencyData = {}
	ProficiencyData.__index = ProficiencyData
	ProficiencyData.content = {}
end

function ProficiencyData.loadProficiencyJson(arg_1_0)
	arg_1_0.content = {}

	local var_1_0 = "/json/proficiencies.json"

	if not g_resources.fileExists(var_1_0) then
		g_logger.error("Hunt config file not found: " .. var_1_0)

		return
	end

	local var_1_1, var_1_2 = pcall(function()
		return json.decode(g_resources.readFileContents(var_1_0))
	end)

	if not var_1_1 then
		return g_logger.error("Error while reading characterdata file. Details: " .. var_1_2)
	end

	for iter_1_0, iter_1_1 in pairs(var_1_2) do
		local var_1_3 = iter_1_1.ProficiencyId

		arg_1_0.content[var_1_3] = iter_1_1
	end

	WeaponProficiency:createItemCache()
end

function ProficiencyData.isValidProfiencyId(arg_3_0, arg_3_1)
	return arg_3_0.content[arg_3_1] ~= nil
end

function ProficiencyData.getContentById(arg_4_0, arg_4_1)
	local var_4_0 = arg_4_0.content[arg_4_1]

	return var_4_0 and var_4_0 or nil
end

function ProficiencyData.getPerkLaneCount(arg_5_0, arg_5_1)
	local var_5_0 = arg_5_0.content[arg_5_1]

	if not var_5_0 then
		return 0
	end

	return table.size(var_5_0.Levels)
end

function ProficiencyData.formatFloatValue(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	local function var_6_0(arg_7_0)
		for iter_7_0, iter_7_1 in ipairs(PercentageTypes) do
			if iter_7_1 == arg_7_0 then
				return true
			end
		end

		return false
	end

	if arg_6_3 == PERK_ARMOR_PENETRATION or arg_6_3 == PERK_ELEMENTAL_PIERCE then
		arg_6_2 = true
	end

	local var_6_1 = math.floor(arg_6_1) == arg_6_1

	if not var_6_1 or var_6_1 and var_6_0(arg_6_3) then
		local var_6_2 = arg_6_1 * 100

		if arg_6_2 then
			local var_6_3 = math.floor(var_6_2)
			local var_6_4 = math.floor(var_6_2 * 10 + 0.5) / 10

			if var_6_2 == var_6_3 then
				return tostring(var_6_3)
			elseif var_6_2 == var_6_4 then
				return string.format("%.1f", var_6_2)
			else
				return string.format("%.2f", var_6_2)
			end
		else
			return string.format("%.2f", var_6_2)
		end
	else
		return tostring(arg_6_1)
	end
end

function ProficiencyData.getImageSourceAndClip(arg_8_0, arg_8_1)
	local var_8_0 = arg_8_1.Type
	local var_8_1 = PerkVisualData[var_8_0]
	local var_8_2 = var_8_1 and var_8_1.source or "icons-0"
	local var_8_3 = string.format("/images/game/proficiency/%s", var_8_2)

	if not var_8_1 then
		return var_8_3, "0 0"
	end

	if var_8_0 == PERK_SPELL_AUGMENT then
		local var_8_4 = SpellAugmentIcons[arg_8_1.SpellId]

		return var_8_3, var_8_4.imageOffset
	end

	if var_8_0 == PERK_BESTIARY_DAMAGE then
		local var_8_5 = BestiaryCategories[arg_8_1.BestiaryName]

		return var_8_3, var_8_5.imageOffset or "0 0"
	end

	if var_8_0 == PERK_MAGIC_BONUS then
		local var_8_6 = MagicBoostMask[arg_8_1.DamageType]

		return var_8_3, var_8_6 and var_8_6.imageOffset or "0 0"
	end

	if ElementalCritical_t[var_8_0] then
		local var_8_7 = ElementalMask[arg_8_1.ElementId]

		return var_8_3, var_8_7.imageOffset or "0 0"
	end

	if FlatDamageBonus_t[var_8_0] then
		local var_8_8 = SkillTypes[arg_8_1.SkillId]

		return var_8_3, var_8_8 and var_8_8.imageOffset or "0 0"
	end

	return var_8_3, var_8_1.offset or "0 0"
end

function ProficiencyData.getBonusNameAndTooltip(arg_9_0, arg_9_1)
	local var_9_0 = arg_9_1.Type
	local var_9_1 = PerkTextData[var_9_0]
	local var_9_2 = arg_9_0:formatFloatValue(arg_9_1.Value, false, var_9_0)
	local var_9_3 = var_9_1 and var_9_1.name or "Empty"

	if not var_9_1 then
		return var_9_3, "Empty"
	end

	if var_9_0 == PERK_SPELL_AUGMENT then
		local var_9_4 = SpellAugmentIcons[arg_9_1.SpellId]
		local var_9_5 = AugmentPerkIcons[arg_9_1.AugmentType]

		var_9_2 = arg_9_0:formatFloatValue(arg_9_1.Value, true, var_9_0)

		if arg_9_1.AugmentType == AUGMENT_COOLDOWN then
			var_9_2 = var_9_2 / 100
		end

		local var_9_6 = string.format(var_9_5.desc, var_9_2, var_9_4.name)

		return var_9_3, var_9_6
	end

	if var_9_0 == PERK_BESTIARY_DAMAGE then
		local var_9_7 = string.format(var_9_1.desc, var_9_2, arg_9_1.BestiaryName)

		return var_9_3, var_9_7
	end

	if var_9_0 == PERK_MAGIC_BONUS then
		local var_9_8 = MagicBoostMask[arg_9_1.DamageType]
		local var_9_9 = string.format(var_9_1.desc, var_9_2, var_9_8.name)

		return var_9_3, var_9_9
	end

	if var_9_0 == PERK_PERFECT_SHOT then
		local var_9_10 = string.format(var_9_1.desc, var_9_2, arg_9_1.Range)

		return var_9_3, var_9_10
	end

	if ElementalCritical_t[var_9_0] then
		local var_9_11 = ElementalMask[arg_9_1.ElementId]
		local var_9_12 = string.format(var_9_1.desc, var_9_2, var_9_11.name)

		return var_9_3, var_9_12
	end

	if FlatDamageBonus_t[var_9_0] then
		local var_9_13 = SkillTypes[arg_9_1.SkillId]
		local var_9_14 = string.format(var_9_1.desc, var_9_2, var_9_13.name)

		return var_9_3, var_9_14
	end

	return var_9_3, string.format(var_9_1.desc, var_9_2)
end

function ProficiencyData.getAugmentIconClip(arg_10_0, arg_10_1)
	local var_10_0 = AugmentPerkIcons[arg_10_1.AugmentType]

	if not var_10_0 then
		g_logger.warning(string.format("Missing augmentId %d data", arg_10_1.AugmentType))

		return "0 0"
	end

	return var_10_0.imageOffset
end

function ProficiencyData.getCurrentCeilExperience(arg_11_0, arg_11_1, arg_11_2)
	local var_11_0
	local var_11_1 = arg_11_0:getWeaponProfessionType(arg_11_2)
	local var_11_2
	local var_11_3 = arg_11_0:getPerkLaneCount(arg_11_2:getProficiencyId()) + 2

	for iter_11_0, iter_11_1 in ipairs(ExperienceTable) do
		if var_11_3 < iter_11_0 then
			break
		end

		local var_11_4 = iter_11_1[var_11_1]

		if var_11_4 then
			if arg_11_1 < var_11_4 and (not var_11_0 or var_11_4 < var_11_0) then
				var_11_0 = var_11_4
			end

			var_11_2 = var_11_4
		end
	end

	return var_11_0 or var_11_2
end

function ProficiencyData.getMaxExperience(arg_12_0, arg_12_1, arg_12_2)
	local var_12_0 = arg_12_0:getWeaponProfessionType(arg_12_2)

	return ExperienceTable[arg_12_1 + 2][var_12_0] or 0
end

function ProficiencyData.getLevelPercent(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	local var_13_0 = arg_13_0:getWeaponProfessionType(arg_13_3)
	local var_13_1 = math.max(arg_13_2 - 1, 0)
	local var_13_2 = var_13_1 == 0 and 0 or ExperienceTable[var_13_1][var_13_0]
	local var_13_3 = ExperienceTable[arg_13_2][var_13_0] or var_13_2 + 1
	local var_13_4 = math.max(0, math.min(1, (arg_13_1 - var_13_2) / (var_13_3 - var_13_2)))

	return math.floor(var_13_4 * 100)
end

function ProficiencyData.getTotalPercent(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	local var_14_0 = arg_14_0:getWeaponProfessionType(arg_14_3)
	local var_14_1 = ExperienceTable[arg_14_2 + 2][var_14_0] or 1
	local var_14_2 = math.max(0, math.min(1, arg_14_1 / var_14_1))

	return math.floor(var_14_2 * 100)
end

function ProficiencyData.getMaxExperienceByLevel(arg_15_0, arg_15_1, arg_15_2)
	local var_15_0 = arg_15_0:getWeaponProfessionType(arg_15_2)

	return ExperienceTable[arg_15_1][var_15_0] or 0
end

function ProficiencyData.getCurrentLevelByExp(arg_16_0, arg_16_1, arg_16_2, arg_16_3)
	local var_16_0 = arg_16_0:getWeaponProfessionType(arg_16_1)
	local var_16_1 = 0

	for iter_16_0, iter_16_1 in pairs(ExperienceTable) do
		local var_16_2 = iter_16_1[var_16_0]

		if var_16_2 and var_16_2 <= arg_16_2 and var_16_1 < iter_16_0 then
			var_16_1 = iter_16_0
		end
	end

	local var_16_3 = math.min(7, var_16_1)

	if arg_16_3 then
		var_16_3 = var_16_1
	end

	return var_16_3
end

function ProficiencyData.getWeaponProfessionType(arg_17_0, arg_17_1)
	-- a restricao de vocacao mora nas flags de topo da appearance, nao no
	-- marketData (cujo restrictVocation vem zerado em todas as armas)
	local var_17_1 = arg_17_1:getRestrictVocation()

	if type(var_17_1) == "table" then
		for iter_17_0, iter_17_1 in pairs(var_17_1) do
			if iter_17_1 == 1 then
				return "knight"
			end
		end
	end

	if arg_17_1:getWeaponType() == WEAPON_CROSSBOW then
		return "crossbow"
	end

	return "regular"
end

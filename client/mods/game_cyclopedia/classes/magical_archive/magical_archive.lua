MagicalArchive = {
	dofile("magical_const"),
	spellList = {},
	learnedSpells = {},
	temporaryFilter = {},
	autoAimStorageData = AutoAimDefaultSpells
}
MagicalArchive.__index = MagicalArchive
_G.MagicalArchive = MagicalArchive

local var_0_0 = {
	runeMenu = "runeStats",
	additionalMenu = "additionalStats",
	combatMenu = "spellDataPanel"
}

function MagicalArchive.loadSpellsFromJson()
	local var_1_0 = "/mods/game_cyclopedia/classes/magical_archive/spells.json"
	local var_1_1 = {}

	if g_resources.fileExists(var_1_0) then
		local var_1_2, var_1_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_1_0))
		end)

		if var_1_2 then
			var_1_1 = var_1_3
		else
			g_logger.error("Error loading spells.json: " .. var_1_3)

			return
		end
	else
		g_logger.error("spells.json not found: " .. var_1_0)

		return
	end

	local var_1_4 = "/mods/game_cyclopedia/classes/magical_archive/spells-preview.json"
	local var_1_5 = {}

	if g_resources.fileExists(var_1_4) then
		local var_1_6, var_1_7 = pcall(function()
			return json.decode(g_resources.readFileContents(var_1_4))
		end)

		if var_1_6 then
			var_1_5 = var_1_7
		else
			g_logger.error("Error loading spells-preview.json: " .. var_1_7)

			return
		end
	else
		g_logger.error("spells-preview.json not found: " .. var_1_4)

		return
	end

	MagicalArchive.previewData = var_1_5

	local var_1_8 = Spells.getSpellList()
	local var_1_9 = {}

	for iter_1_0, iter_1_1 in ipairs(var_1_8) do
		if iter_1_1.icon and SpellIcons[iter_1_1.icon] then
			local var_1_10 = SpellIcons[iter_1_1.icon][2]

			if var_1_10 then
				var_1_9[var_1_10] = iter_1_1
			end
		end

		if iter_1_1.id and not var_1_9[iter_1_1.id] then
			var_1_9[iter_1_1.id] = iter_1_1
		end
	end

	local var_1_11 = {}

	for iter_1_2, iter_1_3 in ipairs(var_1_1) do
		local var_1_12 = iter_1_3.spellid or 0
		local var_1_13 = var_1_5[tostring(var_1_12)] or {}
		local var_1_14 = iter_1_3.allowedVocations

		if not var_1_14 or type(var_1_14) ~= "table" then
			var_1_14 = {}
		end

		local var_1_15 = var_1_9[var_1_12]

		var_1_11[#var_1_11 + 1] = {
			id = var_1_12,
			name = iter_1_3.name or "Unknown",
			words = iter_1_3.formulaWithoutParams or "",
			icon = var_1_15 and var_1_15.icon or iter_1_3.iconIndex or "unknown",
			group = {
				[iter_1_3.spellGroupPrimary or "SPELLGROUP_NONE"] = true
			},
			vocations = var_1_14,
			level = iter_1_3.minimumCasterLevel or 0,
			premium = iter_1_3.premium or false,
			aggressive = iter_1_3.aggressive or false,
			castCostMana = iter_1_3.castCostMana or 0,
			castCostSoulPoints = iter_1_3.castCostSoulPoints or 0,
			cooldownSelf = iter_1_3.cooldownSelf or 0,
			cooldownPrimaryGroup = iter_1_3.cooldownPrimaryGroup or 0,
			cooldownSecondaryGroup = iter_1_3.cooldownSecondaryGroup or 0,
			description = iter_1_3.description or "No description available.",
			cities = iter_1_3.cities or {},
			goldPrice = iter_1_3.goldPrice or 0,
			source = iter_1_3.source or "Unknown",
			scaling = iter_1_3.scaling or {},
			runeParams = iter_1_3.runeParams or {},
			mean = iter_1_3.mean or 0,
			damagetype = iter_1_3.damagetype or "Unknown",
			range = var_1_13.range or 0,
			timestamps = var_1_13.timestamps or {},
			initActions = var_1_13.initActions or {},
			type = iter_1_3.isRune and "Conjure" or "Spell",
			directional = iter_1_3.aggressive,
			autoaim = var_1_15 and var_1_15.directional or false
		}
	end

	return var_1_11
end

function MagicalArchive.init()
	MagicalArchive.spellList = MagicalArchive.loadSpellsFromJson()
	MagicalArchive.learnedSpells = modules.game_spells.getSpellListData()
	MagicalArchive.combatMenu = VisibleCyclopediaPanel:recursiveGetChildById("combatMenu")
	MagicalArchive.additionalMenu = VisibleCyclopediaPanel:recursiveGetChildById("additionalMenu")
	MagicalArchive.runeMenu = VisibleCyclopediaPanel:recursiveGetChildById("runeMenu")
	MagicalArchive.summaryButtons = UIRadioGroup.create()

	MagicalArchive.summaryButtons:addWidget(MagicalArchive.combatMenu)
	MagicalArchive.summaryButtons:addWidget(MagicalArchive.additionalMenu)
	MagicalArchive.summaryButtons:addWidget(MagicalArchive.runeMenu)

	MagicalArchive.summaryButtons.onSelectionChange = MagicalArchive.onSummaryChange
	MagicalArchive.temporaryFilter = getDefaultFilter()

	VisibleCyclopediaPanel:recursiveGetChildById("searchText"):clearText(true)
end

function MagicalArchive.spellIsLocked(arg_5_0, arg_5_1)
	if arg_5_1 < arg_5_0.level then
		return true
	end

	if arg_5_0.maglevel and arg_5_1 < arg_5_0.maglevel then
		return true
	end

	if arg_5_0.vocations and not table.contains(arg_5_0.vocations, translateVocation(g_game.getLocalPlayer():getVocation())) then
		return true
	end

	if not MagicalArchive.learnedSpells[tostring(arg_5_0.id)] then
		return true
	end

	return false
end

function MagicalArchive.showSpellList()
	if VisibleCyclopediaPanel:getId() ~= "MagicalArchiveDataPanel" then
		return true
	end

	MagicalArchive.init()
	table.sort(MagicalArchive.spellList, function(arg_7_0, arg_7_1)
		return arg_7_0.name < arg_7_1.name
	end)
	MagicalArchive.setupSpellList()
end

function MagicalArchive.setupSpellList(arg_8_0)
	local var_8_0 = g_game.getLocalPlayer()
	local var_8_1 = var_8_0:getLevel()
	local var_8_2 = translateVocation(var_8_0:getVocation())
	local var_8_3 = VisibleCyclopediaPanel:recursiveGetChildById("listPanel")

	var_8_3:destroyChildren()

	local var_8_4 = arg_8_0 and #arg_8_0 > 0
	local var_8_5 = SpelllistSettings.Default.verySmallIconFolder

	for iter_8_0, iter_8_1 in pairs(MagicalArchive.spellList) do
		if var_8_4 and not matchText(arg_8_0, iter_8_1.name) and not matchText(arg_8_0, iter_8_1.words) then
			-- block empty
		elseif not passesVocationFilter(iter_8_1.vocations, var_8_2) then
			-- block empty
		elseif not passesLevelFilter(iter_8_1.level, var_8_1) then
			-- block empty
		elseif not passesSpellGroupFilter(iter_8_1.group) then
			-- block empty
		else
			local var_8_6 = g_ui.createWidget("SmallSpellList", var_8_3)
			local var_8_7 = var_8_6:getChildById("spellIcon")
			local var_8_8 = var_8_6:getChildById("name")
			local var_8_9 = var_8_6:getChildById("gray")
			local var_8_10 = SpellIcons[iter_8_1.icon] and SpellIcons[iter_8_1.icon][1] or 0
			local var_8_11 = Spells.getImageClipVerySmall(var_8_10, "Default")

			var_8_7:setImageSource(var_8_5)
			var_8_7:setImageClip(var_8_11)

			local var_8_12 = iter_8_1.name

			var_8_8:setText(short_text(var_8_12, 15))

			if #var_8_12 > 15 then
				var_8_8:setTooltip(var_8_12)
			end

			var_8_9:setVisible(MagicalArchive.spellIsLocked(iter_8_1, var_8_1))

			var_8_6.spellData = iter_8_1
		end
	end

	cyclopediaWindow.aimTargetBox:setVisible(false)

	function var_8_3.onChildFocusChange(arg_9_0, arg_9_1, arg_9_2)
		MagicalArchive.onSelectSpell(arg_9_1, arg_9_2)
	end

	local var_8_13 = var_8_3:getFirstChild()

	if not var_8_13 then
		VisibleCyclopediaPanel:recursiveGetChildById("dataContent"):setVisible(false)

		return true
	end

	var_8_3:focusChild(var_8_13, KeyboardFocusReason, true)
end

function MagicalArchive.onSelectSpell(arg_10_0, arg_10_1)
	if VisibleCyclopediaPanel:getId() ~= "MagicalArchiveDataPanel" then
		return true
	end

	if arg_10_1 then
		local var_10_0 = arg_10_1:getChildById("name")

		if var_10_0 then
			var_10_0:setColor("#c0c0c0")
		end
	end

	if not arg_10_0 then
		return true
	end

	local var_10_1 = VisibleCyclopediaPanel:recursiveGetChildById("dataContent")

	if not var_10_1 then
		return true
	end

	var_10_1:setVisible(true)

	local var_10_2 = arg_10_0:getChildById("name")

	if var_10_2 then
		var_10_2:setColor("#f4f4f4")
	end

	local var_10_3 = arg_10_0.spellData

	if not var_10_3 then
		return true
	end

	local var_10_4 = SpellIcons[var_10_3.icon] and SpellIcons[var_10_3.icon][1] or 0
	local var_10_5 = SpelllistSettings.Default.iconsFolder
	local var_10_6 = Spells.getImageClipNormal(var_10_4, "Default")

	var_10_1:recursiveGetChildById("spellName"):setText(var_10_3.name or "")
	var_10_1:recursiveGetChildById("spellType"):setText(var_10_3.words or "")

	local var_10_7 = var_10_1:recursiveGetChildById("spellIcon")

	var_10_7:setImageSource(var_10_5)
	var_10_7:setImageClip(var_10_6)
	var_10_1:recursiveGetChildById("spellMagicLevel"):setText(getRestrictedLevel(var_10_3))

	local var_10_8 = var_10_1:recursiveGetChildById("vocationPanel")

	var_10_8:destroyChildren()

	for iter_10_0, iter_10_1 in ipairs(getVocationIconData(var_10_3.vocations or {})) do
		local var_10_9 = g_ui.createWidget("VocationIcon", var_10_8)

		var_10_9:setImageClip(string.format("%02d 0 9 9", iter_10_1.index))
		var_10_9:setTooltip(iter_10_1.name)
	end

	local var_10_10 = var_10_3.type == "Conjure"

	if MagicalArchive.runeMenu then
		MagicalArchive.runeMenu:setVisible(var_10_10)
	end

	MagicalArchive.summaryButtons:selectWidget(MagicalArchive.combatMenu, false, true)
	cyclopediaWindow.aimTargetBox:setVisible(var_10_3.autoaim and true or false)
	cyclopediaWindow.aimTargetBox:setChecked(MagicalArchive.autoAimStorageData[tostring(var_10_3.id)], true)
	MagicalArchive.playSpellPreview(var_10_3)
end

function MagicalArchive.onSummaryChange(arg_11_0, arg_11_1, arg_11_2)
	if not arg_11_1 then
		MagicalArchive.summaryButtons:selectWidget(MagicalArchive.combatMenu)

		return true
	end

	if arg_11_2 then
		local var_11_0 = var_0_0[arg_11_2:getId()]

		if var_11_0 then
			local var_11_1 = VisibleCyclopediaPanel:recursiveGetChildById(var_11_0)

			if var_11_1 then
				var_11_1:setVisible(false)
			end
		end
	end

	local var_11_2 = var_0_0[arg_11_1:getId()]

	if not var_11_2 then
		return true
	end

	local var_11_3 = VisibleCyclopediaPanel:recursiveGetChildById(var_11_2)

	if var_11_3 then
		var_11_3:setVisible(true)
	else
		return true
	end

	local var_11_4 = VisibleCyclopediaPanel:recursiveGetChildById("listPanel")

	if not var_11_4 then
		return true
	end

	local var_11_5 = var_11_4:getFocusedChild()

	if not var_11_5 then
		return true
	end

	local var_11_6 = arg_11_1:getId()
	local var_11_7 = var_11_5.spellData

	if var_11_6 == "combatMenu" then
		MagicalArchive.populateCombatMenu(var_11_3, var_11_7)
	elseif var_11_6 == "additionalMenu" then
		MagicalArchive.populateAdditionalMenu(var_11_3, var_11_7)
	elseif var_11_6 == "runeMenu" then
		if var_11_7.type == "Conjure" then
			MagicalArchive.populateRuneMenu(var_11_3, var_11_7)
		else
			MagicalArchive.runeMenu:setVisible(false)
			MagicalArchive.summaryButtons:selectWidget(MagicalArchive.combatMenu, false, true)
			MagicalArchive.populateCombatMenu(var_11_3, var_11_7)
		end
	end
end

function MagicalArchive.onFilterPanel(arg_12_0)
	local var_12_0 = VisibleCyclopediaPanel:recursiveGetChildById("filterPanel")
	local var_12_1 = VisibleCyclopediaPanel:recursiveGetChildById("spellListPanel")

	var_12_0:setVisible(not arg_12_0)
	var_12_1:setVisible(arg_12_0)

	if not arg_12_0 then
		for iter_12_0, iter_12_1 in pairs(MagicalArchive.temporaryFilter) do
			local var_12_2 = VisibleCyclopediaPanel:recursiveGetChildById(iter_12_0)

			if var_12_2 then
				var_12_2:setChecked(iter_12_1, true)
			end
		end
	end
end

function MagicalArchive.onSearchTextChange(arg_13_0)
	local var_13_0 = arg_13_0:getText()

	MagicalArchive.setupSpellList(var_13_0)
end

function MagicalArchive.onFilterChange(arg_14_0)
	local var_14_0 = arg_14_0:getId()
	local var_14_1 = arg_14_0:isChecked()
	local var_14_2 = MagicalArchive.temporaryFilter

	var_14_2[var_14_0] = var_14_1

	local var_14_3 = {
		"attackFilter",
		"healingFilter",
		"supportFilter"
	}

	if var_14_0 == "allSpellsFilter" then
		for iter_14_0, iter_14_1 in ipairs(var_14_3) do
			var_14_2[iter_14_1] = var_14_1
		end
	elseif table.contains(var_14_3, var_14_0) then
		var_14_2.allSpellsFilter = true

		for iter_14_2, iter_14_3 in ipairs(var_14_3) do
			if not var_14_2[iter_14_3] then
				var_14_2.allSpellsFilter = false

				break
			end
		end
	end

	local var_14_4 = {
		"sorcererFilter",
		"druidFilter",
		"paladinFilter",
		"knightFilter",
		"monkFilter"
	}

	if var_14_0 == "allVocationsFilter" then
		for iter_14_4, iter_14_5 in ipairs(var_14_4) do
			var_14_2[iter_14_5] = var_14_1
		end
	elseif table.contains(var_14_4, var_14_0) then
		var_14_2.allVocationsFilter = true

		for iter_14_6, iter_14_7 in ipairs(var_14_4) do
			if not var_14_2[iter_14_7] then
				var_14_2.allVocationsFilter = false

				break
			end
		end
	end

	for iter_14_8, iter_14_9 in pairs(var_14_2) do
		local var_14_5 = VisibleCyclopediaPanel:recursiveGetChildById(iter_14_8)

		if var_14_5 then
			var_14_5:setChecked(iter_14_9, true)
		end
	end

	MagicalArchive.setupSpellList()
end

local var_0_1 = {
	cdInfo = true,
	groupCdInfo = true,
	spellGroupInfo = true
}

function MagicalArchive.populateCombatMenu(arg_15_0, arg_15_1)
	local var_15_0 = arg_15_1.type == "Conjure"

	for iter_15_0, iter_15_1 in ipairs(CombatMenuFields) do
		local var_15_1 = arg_15_0:recursiveGetChildById(iter_15_1.widget)

		if var_15_1 then
			if not var_15_0 or var_0_1[iter_15_1.widget] then
				local var_15_2 = iter_15_1.func(arg_15_1)

				var_15_1:setText(var_15_2 or "-")

				if not var_15_0 and iter_15_1.widget == "scalesWithInfo" then
					var_15_1:setTooltip(var_15_2 or "-")
				end
			else
				var_15_1:setText("-")
			end
		end
	end
end

local var_0_2 = {
	{
		widget = "sourceInfo",
		func = getSpellSource
	},
	{
		widget = "learnInfo",
		func = getSpellLearnIn
	},
	{
		useAboutPanel = true,
		widget = "aboutInfo",
		func = getSpellDescription
	}
}

function MagicalArchive.populateAdditionalMenu(arg_16_0, arg_16_1)
	local var_16_0 = arg_16_0:recursiveGetChildById("aboutInfoPanel")

	for iter_16_0, iter_16_1 in ipairs(var_0_2) do
		local var_16_1

		if iter_16_1.useAboutPanel then
			var_16_1 = var_16_0 and var_16_0:getChildById("aboutInfo")
		else
			var_16_1 = arg_16_0:recursiveGetChildById(iter_16_1.widget)
		end

		if var_16_1 then
			var_16_1:setText(iter_16_1.func(arg_16_1) or "-")
		end
	end
end

local var_0_3 = {
	{
		widget = "amountInfo",
		func = getSpellRuneParams
	},
	{
		widget = "manaInfo",
		func = getSpellManaAndSoul
	},
	{
		widget = "restrictionInfo",
		func = getSpellLevel
	},
	{
		widget = "spellGroupInfo",
		func = getSpellGroup
	},
	{
		widget = "cdInfo",
		func = getSpellCooldown
	},
	{
		widget = "groupCdInfo",
		func = getSpellGroupCooldown
	}
}

function MagicalArchive.populateRuneMenu(arg_17_0, arg_17_1)
	for iter_17_0, iter_17_1 in ipairs(var_0_3) do
		local var_17_0 = arg_17_0:recursiveGetChildById(iter_17_1.widget)

		if var_17_0 then
			var_17_0:setText(iter_17_1.func(arg_17_1) or "-")
		end
	end

	local var_17_1 = arg_17_0:recursiveGetChildById("vocationsInfo")

	if var_17_1 then
		var_17_1:destroyChildren()

		for iter_17_2, iter_17_3 in ipairs(getVocationIconData(arg_17_1.vocations or {})) do
			local var_17_2 = g_ui.createWidget("VocationIcon", var_17_1)

			var_17_2:setImageClip(string.format("%02d 0 9 9", iter_17_3.index))
			var_17_2:setTooltip(iter_17_3.name)
		end
	end
end

function MagicalArchive.onAimTargetChange(arg_18_0)
	local var_18_0 = VisibleCyclopediaPanel:recursiveGetChildById("listPanel")

	if not var_18_0 then
		return true
	end

	local var_18_1 = var_18_0:getFocusedChild()

	if not var_18_1 then
		return true
	end

	MagicalArchive.autoAimStorageData[tostring(var_18_1.spellData.id)] = arg_18_0:isChecked()

	g_game.sendUpdateAutoAimList(var_18_1.spellData.id, arg_18_0:isChecked())
end

function MagicalArchive.loadJson()
	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_19_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/aimattargetconfigurationstorage.json"

	if g_resources.fileExists(var_19_0) then
		local var_19_1, var_19_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_19_0))
		end)

		if not var_19_1 then
			return g_logger.error("Error while reading auto aim file. Details: " .. var_19_2)
		end

		MagicalArchive.autoAimStorageData = var_19_2
	end

	g_game.doThing(false)
	g_game.sendAutoAimList(MagicalArchive.autoAimStorageData)
	g_game.doThing(true)
end

function MagicalArchive.saveJson()
	local var_21_0 = "/characterdata/" .. LoadedPlayer:getId() .. "/aimattargetconfigurationstorage.json"
	local var_21_1, var_21_2 = pcall(function()
		return json.encode(MagicalArchive.autoAimStorageData, 2)
	end)

	if not var_21_1 then
		return g_logger.error("Error while saving auto aim data. Data won't be saved. Details: " .. var_21_2)
	end

	if var_21_2:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_21_0, var_21_2)
end

function MagicalArchive.getSpellPreviewWidget()
	if not VisibleCyclopediaPanel then
		return nil
	end

	local var_23_0 = VisibleCyclopediaPanel:recursiveGetChildById("animationPanel")

	if not var_23_0 then
		return nil
	end

	return var_23_0:recursiveGetChildById("spellPreviewWidget")
end

function MagicalArchive.playSpellPreview(arg_24_0)
	MagicalArchive.stopPreview()

	local var_24_0 = MagicalArchive.getSpellPreviewWidget()

	if not var_24_0 then
		return
	end

	var_24_0:clearAll()
	var_24_0:setVisible(false)

	local var_24_1 = arg_24_0.timestamps or {}
	local var_24_2 = arg_24_0.initActions or {}

	if #var_24_1 == 0 and #var_24_2 == 0 then
		return
	end

	var_24_0:setVisible(true)

	local var_24_3 = 0
	local var_24_4 = 0
	local var_24_5 = 0
	local var_24_6 = 0
	local var_24_7 = 0
	local var_24_8 = 0
	local var_24_9 = 0
	local var_24_10 = 0
	local var_24_11 = false
	local var_24_12 = math.min
	local var_24_13 = math.max

	for iter_24_0, iter_24_1 in ipairs(var_24_1) do
		local var_24_14 = iter_24_1.timestamp or 0

		if var_24_10 < var_24_14 then
			var_24_10 = var_24_14
		end

		for iter_24_2, iter_24_3 in ipairs(iter_24_1.actions) do
			local var_24_15 = iter_24_3.x or 0
			local var_24_16 = iter_24_3.y or 0

			var_24_3 = var_24_12(var_24_3, var_24_15)
			var_24_4 = var_24_12(var_24_4, var_24_16)
			var_24_5 = var_24_13(var_24_5, var_24_15)
			var_24_6 = var_24_13(var_24_6, var_24_16)
			var_24_7 = var_24_7 + var_24_15
			var_24_8 = var_24_8 + var_24_16
			var_24_9 = var_24_9 + 1

			if not var_24_11 and iter_24_3.action == "objecttype" then
				var_24_11 = true
			end
		end
	end

	for iter_24_4, iter_24_5 in ipairs(var_24_2) do
		local var_24_17 = iter_24_5.x or 0
		local var_24_18 = iter_24_5.y or 0

		var_24_3 = var_24_12(var_24_3, var_24_17)
		var_24_4 = var_24_12(var_24_4, var_24_18)
		var_24_5 = var_24_13(var_24_5, var_24_17)
		var_24_6 = var_24_13(var_24_6, var_24_18)
		var_24_7 = var_24_7 + var_24_17
		var_24_8 = var_24_8 + var_24_18
		var_24_9 = var_24_9 + 1
	end

	var_24_0:setGridBounds(var_24_3 - 1, var_24_4 - 1, var_24_5 + 1, var_24_6 + 1)

	local var_24_19 = g_game.getLocalPlayer()

	if var_24_19 then
		var_24_0:setPlayerOutfit(var_24_19:getOutfit())
	end

	if var_24_9 > 0 then
		local var_24_20 = var_24_7 / var_24_9
		local var_24_21 = var_24_8 / var_24_9
		local var_24_22 = math.abs

		if var_24_22(var_24_20) >= var_24_22(var_24_21) then
			if var_24_20 > 0 then
				var_24_0:setPlayerDirection(1)
			elseif var_24_20 < 0 then
				var_24_0:setPlayerDirection(3)
			else
				var_24_0:setPlayerDirection(2)
			end
		elseif var_24_21 > 0 then
			var_24_0:setPlayerDirection(2)
		else
			var_24_0:setPlayerDirection(0)
		end
	end

	for iter_24_6, iter_24_7 in ipairs(var_24_2) do
		if iter_24_7.action == "target" then
			var_24_0:setTargetPosition(iter_24_7.x, iter_24_7.y)
		end
	end

	MagicalArchive.cachedPreviewWidget = var_24_0

	local var_24_23 = {}

	MagicalArchive.previewEvents = var_24_23

	for iter_24_8, iter_24_9 in ipairs(var_24_1) do
		local var_24_24 = iter_24_9.timestamp or 0
		local var_24_25 = iter_24_9.actions

		var_24_23[#var_24_23 + 1] = scheduleEvent(function()
			local var_25_0 = MagicalArchive.cachedPreviewWidget

			if not var_25_0 then
				return
			end

			for iter_25_0, iter_25_1 in ipairs(var_24_25) do
				local var_25_1 = iter_25_1.action

				if var_25_1 == "fieldEffect" then
					var_25_0:addEffect(iter_25_1.x, iter_25_1.y, iter_25_1.effectID)
				elseif var_25_1 == "missile" then
					var_25_0:addMissile(iter_25_1.missileID, 0, 0, iter_25_1.x, iter_25_1.y)
				elseif var_25_1 == "objecttype" then
					var_25_0:addObject(iter_25_1.x, iter_25_1.y, iter_25_1.objecttypeID)
				elseif var_25_1 == "clearField" then
					var_25_0:removeObject(iter_25_1.x, iter_25_1.y, iter_25_1.objecttypeID)
				end
			end
		end, var_24_24)
	end

	local var_24_26 = var_24_11 and 3000 or SPELL_PREVIEW_EFFECT_DURATION

	MagicalArchive.previewLoopEvent = scheduleEvent(function()
		MagicalArchive.playSpellPreview(arg_24_0)
	end, var_24_10 + var_24_26 + SPELL_PREVIEW_LOOP_DELAY)
end

function MagicalArchive.stopPreview()
	if MagicalArchive.previewEvents then
		for iter_27_0, iter_27_1 in ipairs(MagicalArchive.previewEvents) do
			removeEvent(iter_27_1)
		end

		MagicalArchive.previewEvents = nil
	end

	removeEvent(MagicalArchive.previewLoopEvent)

	MagicalArchive.previewLoopEvent = nil
	MagicalArchive.cachedPreviewWidget = nil
end

Workshop = {}
Workshop.__index = Workshop
fragmentList = {}
currentWorkshopPage = 1

function Workshop.getFragmentList()
	return fragmentList
end

function Workshop.setCurrentPage(arg_2_0)
	currentWorkshopPage = arg_2_0
end

function Workshop.getDataByBonus(arg_3_0, arg_3_1)
	for iter_3_0, iter_3_1 in pairs(fragmentList) do
		if arg_3_1 and iter_3_1.supreme and arg_3_0 == iter_3_1.modID or not arg_3_1 and not iter_3_1.supreme and arg_3_0 == iter_3_1.modID then
			return iter_3_1
		end
	end

	return nil
end

function Workshop.createFragments()
	local var_4_0 = g_game.getLocalPlayer()

	if not var_4_0 then
		return true
	end

	local var_4_1 = translateVocation(var_4_0:getVocation())

	fragmentList = {}

	for iter_4_0 = 0, #FlatSupremeMods do
		local var_4_2 = FlatSupremeMods[iter_4_0]

		if not var_4_2 or iter_4_0 == 4 and var_4_1 > 6 then
			-- block empty
		else
			var_4_2.modID = iter_4_0
			var_4_2.supreme = true

			table.insert(fragmentList, var_4_2)
		end
	end

	local var_4_3 = VocationSupremeMods[var_4_1]
	local var_4_4 = ({
		[8] = {
			toID = 24,
			fromID = 6
		},
		[7] = {
			toID = 41,
			fromID = 23
		},
		[5] = {
			toID = 58,
			fromID = 42
		},
		[6] = {
			toID = 75,
			fromID = 59
		},
		[9] = {
			toID = 93,
			fromID = 76
		}
	})[var_4_1]

	if var_4_4 then
		for iter_4_1 = var_4_4.fromID, var_4_4.toID do
			local var_4_5 = var_4_3[iter_4_1]

			if var_4_5 then
				var_4_5.modID = iter_4_1
				var_4_5.supreme = true

				table.insert(fragmentList, var_4_5)
			end
		end
	end

	for iter_4_2 = 0, #BasicMods do
		local var_4_6 = BasicMods[iter_4_2]

		if var_4_6 then
			var_4_6.modID = iter_4_2
			var_4_6.supreme = false

			table.insert(fragmentList, var_4_6)
		end
	end
end

function Workshop.showFragmentList(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4)
	if not fragmentWindow then
		return true
	end

	local var_5_0 = fragmentWindow:recursiveGetChildById("fragmentContent")

	if not var_5_0 then
		return true
	end

	local var_5_1

	if arg_5_2 then
		var_5_1 = var_5_0:getFocusedChild()
	end

	local var_5_2 = fragmentList
	local var_5_3, var_5_4 = Workshop.getEquippedGemBonus()
	local var_5_5 = fragmentWindow:recursiveGetChildById("affinitiesBox")
	local var_5_6 = math.ceil(#var_5_2 / 30)
	local var_5_7 = #var_5_2

	if arg_5_0 then
		fragmentWindow:recursiveGetChildById("searchText"):clearText(true)
		var_5_5:setCurrentOption("All", false)
	end

	if var_5_5:getCurrentOption().text ~= "All" then
		var_5_2 = Workshop.getSortList(var_5_5:getCurrentOption(), var_5_3, var_5_4, arg_5_3)
		var_5_6 = math.ceil(#var_5_2 / 30)
		var_5_7 = #var_5_2

		if var_5_6 < currentWorkshopPage then
			currentWorkshopPage = var_5_6
		end
	elseif arg_5_3 and not string.empty(arg_5_3) then
		var_5_2 = Workshop.searchModifications(arg_5_3)
		var_5_6 = math.ceil(#var_5_2 / 30)
		var_5_7 = #var_5_2

		if var_5_6 < currentWorkshopPage then
			currentWorkshopPage = var_5_6
		end
	end

	if not arg_5_0 and not arg_5_4 then
		currentWorkshopPage = arg_5_1 and math.min(var_5_6, currentWorkshopPage + 1) or math.max(1, currentWorkshopPage - 1)
	end

	local var_5_8 = (currentWorkshopPage - 1) * 30 + 1
	local var_5_9 = math.min(var_5_8 + 29, #var_5_2)

	local function var_5_10(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
		local var_6_0 = arg_6_0:recursiveGetChildById("basicMod")
		local var_6_1 = arg_6_0:recursiveGetChildById("supremeMod")
		local var_6_2 = arg_6_0:recursiveGetChildById("amountLabel")
		local var_6_3 = arg_6_0:recursiveGetChildById("fragmentType")
		local var_6_4 = arg_6_0:recursiveGetChildById("socketed")

		arg_6_0.cache = arg_6_1

		var_6_4:setVisible(false)
		arg_6_0:setVisible(true)
		var_6_2:setVisible(false)
		var_6_2:setText("x 0")
		var_6_3:setImageClip("0 0 50 50")

		if arg_6_1.supreme then
			var_6_0:setVisible(false)
			var_6_1:setVisible(true)
			var_6_1:setImageClip(arg_6_1.modID * 35 .. " 0 35 35")
			var_6_1:setTooltip(Workshop.getBonusDescription(arg_6_1))

			local var_6_5 = WheelOfDestiny.supremeModsUpgrade[arg_6_1.modID]

			if var_6_5 then
				var_6_3:setImageClip(var_6_5 * 50 .. " 0 50 50")
			end

			if arg_6_2[tostring(arg_6_1.modID)] then
				var_6_4:setVisible(true)
			end
		else
			var_6_0:setVisible(true)
			var_6_1:setVisible(false)
			var_6_0:setImageClip(arg_6_1.modID * 30 .. " 0 30 30")
			var_6_0:setTooltip(Workshop.getBonusDescription(arg_6_1))

			local var_6_6 = WheelOfDestiny.basicModsUpgrade[arg_6_1.modID]

			if var_6_6 then
				var_6_3:setImageClip(var_6_6 * 50 .. " 0 50 50")
			end

			if arg_6_2[tostring(arg_6_1.modID)] then
				var_6_4:setVisible(true)
			end
		end

		if arg_6_3 > 0 then
			var_6_2:setText(tr("x %s", arg_6_3))
			var_6_2:setVisible(true)
			var_6_2:setTooltip(tr(var_6_2:getTooltip(), arg_6_3))
		end
	end

	for iter_5_0, iter_5_1 in ipairs(var_5_0:getChildren()) do
		iter_5_1:setVisible(false)

		local var_5_11 = var_5_8 + (iter_5_0 - 1)

		if var_5_11 <= var_5_9 then
			local var_5_12 = var_5_2[var_5_11]

			if var_5_12 then
				local var_5_13 = var_5_12.supreme
				local var_5_14 = var_5_13 and (WheelOfDestiny.supremeModCount[tostring(var_5_12.modID)] or 0) or WheelOfDestiny.basicModCount[tostring(var_5_12.modID)] or 0

				var_5_10(iter_5_1, var_5_12, var_5_13 and var_5_4 or var_5_3, var_5_14)
			end
		end
	end

	local var_5_15 = fragmentWindow:recursiveGetChildById("pagesLabel")

	if var_5_15 then
		var_5_15:setText(tr("Page %s / %s (%s Mods)", currentWorkshopPage, math.max(1, var_5_6), var_5_7))
	end

	local var_5_16 = fragmentWindow:recursiveGetChildById("rightArrow")
	local var_5_17 = fragmentWindow:recursiveGetChildById("leftArrow")
	local var_5_18 = fragmentWindow:recursiveGetChildById("modGrade")
	local var_5_19 = fragmentWindow:recursiveGetChildById("noModGrade")

	var_5_18:setVisible(#var_5_2 > 0)
	var_5_19:setVisible(#var_5_2 == 0)

	if var_5_16 and var_5_17 then
		if currentWorkshopPage == var_5_6 and var_5_6 == 1 or #var_5_2 == 0 then
			var_5_16:setEnabled(false)
			var_5_17:setEnabled(false)
		elseif currentWorkshopPage <= 1 then
			var_5_16:setEnabled(false)
			var_5_17:setEnabled(true)
		elseif currentWorkshopPage > 1 and var_5_6 > currentWorkshopPage then
			var_5_16:setEnabled(true)
			var_5_17:setEnabled(true)
		elseif currentWorkshopPage == var_5_6 then
			var_5_16:setEnabled(true)
			var_5_17:setEnabled(false)
		end
	end

	var_5_0.onChildFocusChange = Workshop.onSelectChild

	if arg_5_4 then
		var_5_0:focusChild(var_5_0:getChildByIndex(arg_5_4))
	elseif arg_5_2 then
		Workshop.onSelectChild(nil, var_5_1)
		var_5_0:focusChild(var_5_1)
	else
		var_5_0:focusChild(nil)
		var_5_0:focusChild(var_5_0:getFirstChild())
	end
end

function Workshop.onSelectChild(arg_7_0, arg_7_1)
	if not arg_7_1 then
		return true
	end

	local var_7_0 = arg_7_1.cache.supreme
	local var_7_1 = WheelOfDestiny.supremeModsUpgrade[arg_7_1.cache.modID] or 0
	local var_7_2 = WheelOfDestiny.basicModsUpgrade[arg_7_1.cache.modID] or 0
	local var_7_3 = var_7_0 and var_7_1 or var_7_2
	local var_7_4 = arg_7_1.cache.modID
	local var_7_5 = var_7_0 and 35 or 30
	local var_7_6 = "$var-text-cip-color"
	local var_7_7 = "$var-cip-inactive-color"
	local var_7_8 = fragmentWindow:recursiveGetChildById("modDesc")

	for iter_7_0 = 0, 3 do
		local var_7_9 = fragmentWindow:recursiveGetChildById("basicMod" .. iter_7_0)
		local var_7_10 = fragmentWindow:recursiveGetChildById("supremeMod" .. iter_7_0)
		local var_7_11 = fragmentWindow:recursiveGetChildById("grade" .. iter_7_0)
		local var_7_12 = fragmentWindow:recursiveGetChildById("bonus" .. iter_7_0)
		local var_7_13 = fragmentWindow:recursiveGetChildById("fragmentType" .. iter_7_0)
		local var_7_14 = fragmentWindow:recursiveGetChildById("modBgAnim" .. iter_7_0)
		local var_7_15 = fragmentWindow:recursiveGetChildById("lineAnim" .. iter_7_0)
		local var_7_16 = iter_7_0 <= var_7_3

		if var_7_0 then
			var_7_9:setVisible(false)
			var_7_10:setVisible(true)
			var_7_10:setImageClip(var_7_4 * var_7_5 .. " 0 " .. var_7_5 .. " " .. var_7_5)
			var_7_10:setImageShader(var_7_16 and "" or "image_black_white")
		else
			var_7_10:setVisible(false)
			var_7_9:setVisible(true)
			var_7_9:setImageClip(var_7_4 * var_7_5 .. " 0 " .. var_7_5 .. " " .. var_7_5)
			var_7_9:setImageShader(var_7_16 and "" or "image_black_white")
		end

		var_7_13:setImageShader(var_7_16 and "" or "image_black_white")
		var_7_11:setColor(var_7_16 and var_7_6 or var_7_7)
		var_7_12:setColor(var_7_16 and var_7_6 or var_7_7)
		var_7_14:setVisible(var_7_16)

		if var_7_15 then
			var_7_15:setVisible(var_7_16)
		end

		var_7_12:setText(Workshop.getSideBonusDescription(arg_7_1.cache, iter_7_0))
	end

	local var_7_17 = fragmentWindow:recursiveGetChildById("fragmentCost")
	local var_7_18 = fragmentWindow:recursiveGetChildById("fragmentIcon")
	local var_7_19 = fragmentWindow:recursiveGetChildById("gold")
	local var_7_20 = fragmentWindow:recursiveGetChildById("enhanceButton")

	if var_7_3 >= 3 then
		var_7_18:getParent():setVisible(false)
		var_7_19:getParent():setVisible(false)
		var_7_20:setVisible(false)

		return true
	end

	local var_7_21 = g_game.getLocalPlayer()
	local var_7_22 = var_7_0 and greaterResources[var_7_1].price or lesserResources[var_7_2].price
	local var_7_23 = var_7_0 and greaterResources[var_7_1].fragment or lesserResources[var_7_2].fragment
	local var_7_24 = var_7_0 and var_7_21:getResourceValue(ResourceGreaterFragment) or var_7_21:getResourceValue(ResourceLesserFragment)
	local var_7_25 = var_7_0 and "0 12 12 12" or "0 0 12 12"
	local var_7_26 = var_7_0 and "Greater Fragments" or "Lesser Fragments"

	var_7_19:setText(convertLongGold(var_7_22, true))
	var_7_19:setTooltip(comma_value(var_7_22))
	var_7_17:setText(var_7_23)
	var_7_18:setImageClip(var_7_25)
	var_7_18:setTooltip(var_7_26)
	var_7_18:getParent():setVisible(true)
	var_7_19:getParent():setVisible(true)
	var_7_19:setOn(true)
	var_7_20:setVisible(true)
	var_7_17:setOn(true)

	local var_7_27 = ""

	if var_7_22 > var_7_21:getResourceValue(ResourceBank) + var_7_21:getResourceValue(ResourceInventary) then
		var_7_27 = tr("You need at least %s gold to enhance mods of this quality.", comma_value(var_7_22))

		var_7_19:setOn(false)
	end

	if var_7_24 < var_7_23 then
		if not string.empty(var_7_27) then
			var_7_27 = tr("%s\nYou need at least %s greater fragments to enhance mods of this quality.", var_7_27, var_7_23)
		else
			var_7_27 = tr("You need at least %s greater fragments to enhance mods of this quality.", var_7_23)
		end

		var_7_17:setOn(false)
	end

	var_7_20:setTooltip(var_7_27)
	var_7_20:setOn(string.empty(var_7_27))
	var_7_8:setText(arg_7_1.cache.desc or "")
end

function Workshop.onUpgradeModification(arg_8_0)
	local var_8_0 = fragmentWindow:recursiveGetChildById("fragmentContent")

	if not var_8_0 or not arg_8_0:isOn() then
		return true
	end

	local var_8_1 = var_8_0:getFocusedChild()

	if not var_8_1 then
		return true
	end

	g_game.sendGemAtelierAction(4, var_8_1.cache.modID, 0, not var_8_1.cache.supreme)
end

function Workshop.getBonusDescription(arg_9_0, arg_9_1)
	local var_9_0 = ""

	if arg_9_0.desc and arg_9_0.showDesc then
		var_9_0 = tr("%s\n", arg_9_0.desc)
	end

	local var_9_1 = arg_9_0.supreme and WheelOfDestiny.supremeModsUpgrade[arg_9_0.modID] or WheelOfDestiny.basicModsUpgrade[arg_9_0.modID]

	if arg_9_1 then
		var_9_1 = arg_9_1
	end

	local var_9_2 = bonusStep[WheelOfDestiny.vocationId]

	local function var_9_3(arg_10_0, arg_10_1)
		if arg_9_0.type and arg_9_0.type == "cooldown" then
			if not var_9_1 or var_9_1 == 0 then
				return 0
			end

			local var_10_0 = arg_9_0.baseII + arg_9_0.baseII * (var_9_1 - 1)

			return var_9_1 == 3 and math.round(var_10_0) or var_10_0
		elseif not arg_10_1 then
			return Workshop.getUpgradeBonus(arg_10_0, arg_9_0.modID, arg_9_0.supreme, arg_9_1)
		elseif arg_10_1 == "mana" then
			return Workshop.getUpgradeBonus(arg_9_0.baseStepI * var_9_2.mana, arg_9_0.modID, arg_9_0.supreme, arg_9_1)
		elseif arg_10_1 == "health" then
			return Workshop.getUpgradeBonus(arg_9_0.baseStepI * var_9_2.life, arg_9_0.modID, arg_9_0.supreme, arg_9_1)
		elseif arg_10_1 == "capacity" then
			return Workshop.getUpgradeBonus(arg_9_0.baseStepI * var_9_2.capacity, arg_9_0.modID, arg_9_0.supreme, arg_9_1)
		else
			return Workshop.getUpgradeBonus(arg_10_0, arg_9_0.modID, arg_9_0.supreme, arg_9_1)
		end
	end

	local var_9_4 = var_9_3(arg_9_0.baseI, arg_9_0.stepTypeI)
	local var_9_5 = arg_9_0.baseII and var_9_3(arg_9_0.baseII, arg_9_0.stepTypeII)

	local function var_9_6(arg_11_0, arg_11_1)
		if arg_9_0.type == "cooldown" then
			if var_9_1 == 0 then
				return (arg_9_0.tooltip:gsub("\n.*", ""))
			end

			return tr(arg_9_0.tooltip, arg_11_1)
		end

		if arg_11_1 then
			return tr(arg_9_0.tooltip, arg_11_0, arg_11_1)
		end

		return tr(arg_9_0.tooltip, arg_11_0)
	end

	return var_9_0 .. var_9_6(var_9_4, var_9_5)
end

function Workshop.getSideBonusDescription(arg_12_0, arg_12_1)
	local var_12_0 = ""
	local var_12_1 = bonusStep[WheelOfDestiny.vocationId]

	local function var_12_2(arg_13_0, arg_13_1)
		local var_13_0 = arg_13_0 + arg_13_0 * (arg_13_1 - 1)

		if arg_13_1 == 3 then
			var_13_0 = math.round(var_13_0)
		end

		return var_13_0
	end

	local function var_12_3(arg_14_0, arg_14_1)
		if arg_12_0.type and arg_12_0.type == "cooldown" then
			if arg_12_1 == 0 then
				return 0
			end

			local var_14_0 = arg_12_0.baseII + arg_12_0.baseII * (arg_12_1 - 1)

			if arg_12_1 == 3 then
				var_14_0 = math.round(var_14_0)
			end

			return var_14_0
		elseif not arg_14_1 then
			return Workshop.getUpgradeBonus(arg_14_0, arg_12_0.modID, arg_12_0.supreme, arg_12_1)
		elseif arg_14_1 == "mana" then
			return Workshop.getUpgradeBonus(arg_12_0.baseStepI * var_12_1.mana, arg_12_0.modID, arg_12_0.supreme, arg_12_1)
		elseif arg_14_1 == "health" then
			return Workshop.getUpgradeBonus(arg_12_0.baseStepI * var_12_1.life, arg_12_0.modID, arg_12_0.supreme, arg_12_1)
		elseif arg_14_1 == "capacity" then
			return Workshop.getUpgradeBonus(arg_12_0.baseStepI * var_12_1.capacity, arg_12_0.modID, arg_12_0.supreme, arg_12_1)
		else
			return Workshop.getUpgradeBonus(arg_14_0, arg_12_0.modID, arg_12_0.supreme, arg_12_1)
		end
	end

	local var_12_4 = var_12_3(arg_12_0.baseI, arg_12_0.stepTypeI)
	local var_12_5 = arg_12_0.baseII and var_12_3(arg_12_0.baseII, arg_12_0.stepTypeII)

	local function var_12_6(arg_15_0, arg_15_1)
		if arg_12_0.type == "cooldown" then
			if arg_12_1 == 0 then
				return (arg_12_0.tooltip:gsub("\n.*", ""))
			end

			return tr(arg_12_0.tooltip, arg_15_1)
		end

		if arg_15_1 then
			return tr(arg_12_0.tooltip, arg_15_0, arg_15_1)
		end

		return tr(arg_12_0.tooltip, arg_15_0)
	end

	return var_12_0 .. var_12_6(var_12_4, var_12_5)
end

function Workshop.getBonusValue(arg_16_0, arg_16_1, arg_16_2)
	if not arg_16_0 then
		return 0
	end

	local var_16_0 = bonusStep[WheelOfDestiny.vocationId]

	local function var_16_1(arg_17_0, arg_17_1)
		if arg_16_0.type and arg_16_0.type == "cooldown" then
			if not arg_16_1 or arg_16_1 == 0 then
				return 0
			end

			local var_17_0 = arg_16_0.baseII + arg_16_0.baseII * (arg_16_1 - 1)

			return arg_16_1 == 3 and math.round(var_17_0) or var_17_0
		elseif not arg_17_1 then
			return Workshop.getUpgradeBonus(arg_17_0, arg_16_0.modID, arg_16_0.supreme, arg_16_1)
		elseif arg_17_1 == "mana" then
			return Workshop.getUpgradeBonus(arg_16_0.baseStepI * var_16_0.mana, arg_16_0.modID, arg_16_0.supreme, arg_16_1)
		elseif arg_17_1 == "health" then
			return Workshop.getUpgradeBonus(arg_16_0.baseStepI * var_16_0.life, arg_16_0.modID, arg_16_0.supreme, arg_16_1)
		elseif arg_17_1 == "capacity" then
			return Workshop.getUpgradeBonus(arg_16_0.baseStepI * var_16_0.capacity, arg_16_0.modID, arg_16_0.supreme, arg_16_1)
		else
			return Workshop.getUpgradeBonus(arg_17_0, arg_16_0.modID, arg_16_0.supreme, arg_16_1)
		end
	end

	local var_16_2 = var_16_1(arg_16_0.baseI, arg_16_0.stepTypeI)
	local var_16_3 = arg_16_0.baseII and var_16_1(arg_16_0.baseII, arg_16_0.stepTypeII)

	return arg_16_2 and var_16_2 or var_16_3
end

function Workshop.getGemInformationByBonus(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	local var_18_0 = GemAtelier.getGemDataById(arg_18_2)

	if not var_18_0 then
		return 0
	end

	local var_18_1 = GemAtelier.getEffectiveLevel(var_18_0, arg_18_0, arg_18_1, arg_18_3)
	local var_18_2 = Workshop.getDataByBonus(arg_18_0, arg_18_1)

	if not var_18_2 then
		return "(Unkown)", 0
	end

	local var_18_3 = Workshop.getBonusDescription(var_18_2, var_18_1)

	if var_18_3:find("Aug.") then
		var_18_3 = var_18_3:gsub("Aug.", "Augmented")
	end

	local var_18_4 = {
		[0] = "(I)",
		"(II)",
		"(III)",
		"(IV)"
	}

	return var_18_3 .. " " .. var_18_4[var_18_1], var_18_1
end

function Workshop.getUpgradeBonus(arg_19_0, arg_19_1, arg_19_2, arg_19_3)
	local var_19_0 = arg_19_3 and arg_19_3 or arg_19_2 and WheelOfDestiny.supremeModsUpgrade[arg_19_1] or WheelOfDestiny.basicModsUpgrade[arg_19_1]

	if not var_19_0 then
		return arg_19_0
	end

	if var_19_0 == 3 then
		arg_19_0 = arg_19_0 + arg_19_0 * 50 / 100
	else
		arg_19_0 = arg_19_0 + arg_19_0 * (10 * var_19_0) / 100
	end

	arg_19_0 = roundToTwoDecimalPlaces(arg_19_0)

	return arg_19_0
end

function Workshop.getEquippedGemBonus()
	local var_20_0 = {}
	local var_20_1 = {}

	local function var_20_2(arg_21_0, arg_21_1, arg_21_2)
		if arg_21_0 ~= -1 then
			arg_21_1[tostring(arg_21_0)] = arg_21_2
		end
	end

	for iter_20_0, iter_20_1 in pairs(WheelOfDestiny.equipedGems) do
		local var_20_3 = GemAtelier.getGemDataById(iter_20_1)

		if var_20_3 then
			var_20_2(var_20_3.lesserBonus, var_20_0, var_20_3.gemID)
			var_20_2(var_20_3.regularBonus, var_20_0, var_20_3.gemID)
			var_20_2(var_20_3.supremeBonus, var_20_1, var_20_3.gemID)
		end
	end

	return var_20_0, var_20_1
end

function Workshop.getSortList(arg_22_0, arg_22_1, arg_22_2, arg_22_3)
	local var_22_0 = {}
	local var_22_1 = arg_22_0.text
	local var_22_2 = {
		["Grade IV"] = 3,
		["Grade III"] = 2,
		["Grade II"] = 1
	}

	for iter_22_0, iter_22_1 in pairs(fragmentList) do
		if arg_22_3 and not matchText(arg_22_3, iter_22_1.tooltip) then
			-- block empty
		else
			local var_22_3 = tostring(iter_22_1.modID)
			local var_22_4

			if iter_22_1.supreme then
				var_22_4 = WheelOfDestiny.supremeModsUpgrade[iter_22_1.modID]
			else
				var_22_4 = WheelOfDestiny.basicModsUpgrade[iter_22_1.modID]
			end

			if var_22_1 == "Basic Mods" and not iter_22_1.supreme then
				table.insert(var_22_0, iter_22_1)
			elseif var_22_1 == "Supreme Mods" and iter_22_1.supreme then
				table.insert(var_22_0, iter_22_1)
			elseif var_22_1 == "In-Vessel Mods" then
				if iter_22_1.supreme and arg_22_2[var_22_3] or not iter_22_1.supreme and arg_22_1[var_22_3] then
					table.insert(var_22_0, iter_22_1)
				end
			elseif var_22_1 == "Grade I" then
				if not var_22_4 or var_22_4 < 1 then
					table.insert(var_22_0, iter_22_1)
				end
			elseif var_22_2[var_22_1] then
				local var_22_5 = var_22_2[var_22_1]

				if var_22_4 and var_22_4 == var_22_5 then
					table.insert(var_22_0, iter_22_1)
				end
			end
		end
	end

	return var_22_0
end

function Workshop.searchModifications(arg_23_0)
	local var_23_0 = {}

	for iter_23_0, iter_23_1 in pairs(fragmentList) do
		if matchText(arg_23_0, iter_23_1.tooltip) then
			table.insert(var_23_0, iter_23_1)
		end
	end

	return var_23_0
end

function Workshop.onSearchChange(arg_24_0)
	local var_24_0 = arg_24_0:getText()

	if string.empty(var_24_0) then
		Workshop.showFragmentList(true, false, false)

		return true
	end

	if #var_24_0 > 50 then
		return true
	end

	Workshop.showFragmentList(false, false, false, var_24_0)
end

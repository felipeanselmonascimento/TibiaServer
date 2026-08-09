GemAtelier = {}
GemAtelier.__index = GemAtelier

local var_0_0 = false
local var_0_1 = 1
local var_0_2 = 1
local var_0_3 = 1
local var_0_4
local var_0_5
local var_0_6
local var_0_7 = {}
local var_0_8 = {}
local var_0_9 = ""
local var_0_10 = {}
local var_0_11 = {}

function GemAtelier.resetFields()
	var_0_0 = false
	var_0_1 = 1
	var_0_2 = 1
	var_0_4 = nil
	var_0_5 = nil
	var_0_7 = {}
	var_0_9 = ""
	var_0_8 = {}
	var_0_3 = 1

	gemAtelierWindow:recursiveGetChildById("filterPanel").searchText:clearText()
	gemAtelierWindow:recursiveGetChildById("affinitiesBox"):setCurrentIndex(1, true)
	gemAtelierWindow:recursiveGetChildById("qualitiesBox"):setCurrentIndex(1, true)
	gemAtelierWindow:recursiveGetChildById("lockedOnly"):setChecked(false, true)

	if var_0_6 then
		var_0_6:setVisible(false)

		var_0_6 = nil
	end

	var_0_10 = {}
	var_0_11 = {}

	for iter_1_0, iter_1_1 in pairs(Workshop.getFragmentList()) do
		if iter_1_1.supreme then
			var_0_11[iter_1_1.modID] = iter_1_1
		else
			var_0_10[iter_1_1.modID] = iter_1_1
		end
	end
end

function GemAtelier.redirectToGem(arg_2_0)
	if not WheelOfDestiny or not gemAtelierWindow then
		return true
	end

	GemAtelier.resetFields()
	GemAtelier.setupVesselPanel()

	local var_2_0 = gemAtelierWindow:recursiveGetChildById("gemContent")

	if not var_2_0 then
		return true
	end

	var_2_0:destroyChildren()

	if arg_2_0 then
		local var_2_1 = gemAtelierWindow:recursiveGetChildById("affinitiesBox")
		local var_2_2 = gemAtelierWindow:recursiveGetChildById("qualitiesBox")

		var_2_1:setCurrentIndex(arg_2_0.gemDomain + 2, true)
		var_2_2:setCurrentIndex(arg_2_0.gemType + 2, true)

		var_0_1 = arg_2_0.gemType + 2
		var_0_2 = arg_2_0.gemDomain + 2

		local var_2_3 = gemAtelierWindow:recursiveGetChildById("selectVessel" .. arg_2_0.gemDomain)

		var_2_3:setVisible(true)

		if var_0_6 then
			var_0_6:setVisible(false)
		end

		var_0_6 = var_2_3
	end

	var_0_8 = {}
	var_0_7 = {}

	local var_2_4 = 1
	local var_2_5 = 1

	for iter_2_0, iter_2_1 in pairs(WheelOfDestiny.atelierGems) do
		if var_0_1 > 1 and iter_2_1.gemType ~= var_0_1 - 2 or var_0_2 > 1 and iter_2_1.gemDomain ~= var_0_2 - 2 then
			-- block empty
		else
			if arg_2_0.gemID == iter_2_1.gemID then
				var_0_3 = math.ceil(var_2_4 / 15)

				local var_2_6 = math.max(1, var_2_4 - 15)
			end

			var_2_4 = var_2_4 + 1

			table.insert(var_0_8, iter_2_1)
		end
	end

	local var_2_7 = 0
	local var_2_8 = (var_0_3 - 1) * 15 + 1
	local var_2_9

	for iter_2_2, iter_2_3 in pairs(var_0_8) do
		if var_2_7 == 15 then
			break
		end

		if iter_2_2 < var_2_8 then
			-- block empty
		else
			local var_2_10 = g_ui.createWidget("GemPanel", var_2_0)

			GemAtelier.setupGemWidget(var_2_10, iter_2_3)

			var_0_7[#var_0_7 + 1] = iter_2_3

			var_2_10:setActionId(#var_0_7)

			var_2_7 = var_2_7 + 1

			if iter_2_3.gemID == arg_2_0.gemID then
				var_2_9 = var_2_10
			end
		end
	end

	GemAtelier.showGemRevelation()
	GemAtelier.configurePages()

	function var_2_0.onChildFocusChange(arg_3_0, arg_3_1)
		GemAtelier.onSelectGem(arg_3_1, true)
	end

	var_2_0:focusChild(var_2_9, ActiveFocusReason, true)
end

function GemAtelier.showGems(arg_4_0, arg_4_1)
	if not WheelOfDestiny or not gemAtelierWindow then
		return true
	end

	GemAtelier.setupVesselPanel()

	local var_4_0 = gemAtelierWindow:recursiveGetChildById("gemContent")

	if not var_4_0 then
		return true
	end

	var_0_8 = {}
	var_0_7 = {}

	for iter_4_0, iter_4_1 in pairs(WheelOfDestiny.atelierGems) do
		if var_0_0 and not iter_4_1.locked or var_0_1 > 1 and iter_4_1.gemType ~= var_0_1 - 2 or var_0_2 > 1 and iter_4_1.gemDomain ~= var_0_2 - 2 or #var_0_9 > 0 and not GemAtelier.matchGemText(iter_4_1) then
			-- block empty
		else
			table.insert(var_0_8, iter_4_1)
		end
	end

	var_4_0:destroyChildren()

	function var_4_0.onChildFocusChange(arg_5_0, arg_5_1)
		GemAtelier.onSelectGem(arg_5_1, true)
	end

	local var_4_1 = 0
	local var_4_2 = (var_0_3 - 1) * 15 + 1

	for iter_4_2, iter_4_3 in pairs(var_0_8) do
		if var_4_1 == 15 then
			break
		end

		if iter_4_2 < var_4_2 then
			-- block empty
		else
			local var_4_3 = g_ui.createWidget("GemPanel", var_4_0)

			GemAtelier.setupGemWidget(var_4_3, iter_4_3)

			var_0_7[#var_0_7 + 1] = iter_4_3

			var_4_3:setActionId(#var_0_7)

			var_4_1 = var_4_1 + 1
		end
	end

	GemAtelier.showGemRevelation()
	GemAtelier.configurePages()

	local var_4_4 = gemAtelierWindow:recursiveGetChildById("clickedPanel")
	local var_4_5 = var_4_0:getChildren()

	if #var_4_5 == 0 then
		var_4_4.clickedContent:setVisible(false)
		var_4_4.cleanContent:setVisible(true)
	else
		var_4_0:focusChild(nil)
		var_4_4.cleanContent:setVisible(false)

		if arg_4_0 then
			var_4_0:focusChild(var_4_0:getFirstChild())
		elseif arg_4_1 then
			var_4_0:focusChild(var_4_5[arg_4_1])
		elseif var_0_5 and var_0_5:isVisible() then
			var_4_0:focusChild(var_4_5[var_0_5:getActionId()])
		end
	end
end

function GemAtelier.matchGemText(arg_6_0)
	local var_6_0 = {
		RegularGemDescription[arg_6_0.lesserBonus].text,
		var_0_10[arg_6_0.lesserBonus].tooltip
	}

	if arg_6_0.gemType > 0 then
		table.insert(var_6_0, RegularGemDescription[arg_6_0.regularBonus].text)
		table.insert(var_6_0, var_0_10[arg_6_0.regularBonus].tooltip)
	end

	if arg_6_0.gemType > 1 then
		table.insert(var_6_0, SupremeGemDescription[arg_6_0.supremeBonus].text)
		table.insert(var_6_0, var_0_11[arg_6_0.supremeBonus].tooltip)
	end

	for iter_6_0, iter_6_1 in pairs(var_6_0) do
		if matchText(var_0_9, iter_6_1) then
			return true
		end
	end

	return false
end

function GemAtelier.setupGemWidget(arg_7_0, arg_7_1)
	local var_7_0 = arg_7_1.gemType * 32
	local var_7_1 = arg_7_1.gemDomain * 96
	local var_7_2 = (WheelOfDestiny.vocationId - 1) * 384 + var_7_1 + var_7_0
	local var_7_3 = GemVocations[WheelOfDestiny.vocationId][arg_7_1.gemType]

	if not var_7_3 then
		return
	end

	arg_7_0.locker:setChecked(arg_7_1.locked)

	arg_7_0.locker.onClick = GemAtelier.onLockGem

	arg_7_0.gemRevelationItem:setImageClip(var_7_2 .. " 0 32 32")
	arg_7_0.gemRevelationItem:setTooltip(var_7_3.name:gsub(" %(x 0%)", ""))

	if GemAtelier.isGemEquipped(arg_7_1.gemID) then
		arg_7_0.gemDomainImage:setVisible(true)
		arg_7_0.gemDomainImage:setImageClip(arg_7_1.gemDomain * 26 .. " 0 26 26")
	end

	local var_7_4 = arg_7_0:recursiveGetChildById("modType" .. arg_7_1.gemType)

	var_7_4:setVisible(true)
	GemAtelier.setupGemSlot(var_7_4.fragmentType0.gemMod0, arg_7_1.lesserBonus, WheelOfDestiny.basicModsUpgrade, false, arg_7_1, 0)
	GemAtelier.setGemUpgradeImage(var_7_4.fragmentType0, arg_7_1.lesserBonus, WheelOfDestiny.basicModsUpgrade, nil)

	if arg_7_1.gemType > 0 then
		GemAtelier.setupGemSlot(var_7_4.fragmentType1.gemMod1, arg_7_1.regularBonus, WheelOfDestiny.basicModsUpgrade, false, arg_7_1, 1)
		GemAtelier.setGemUpgradeImage(var_7_4.fragmentType1, arg_7_1.regularBonus, WheelOfDestiny.basicModsUpgrade, WheelOfDestiny.basicModsUpgrade[arg_7_1.lesserBonus] or 0, true)
	end

	if arg_7_1.gemType > 1 then
		GemAtelier.setupGemSlot(var_7_4.fragmentType2.gemMod2, arg_7_1.supremeBonus, WheelOfDestiny.supremeModsUpgrade, true, arg_7_1, 2)

		local var_7_5 = math.min(WheelOfDestiny.basicModsUpgrade[arg_7_1.lesserBonus] or 0, WheelOfDestiny.basicModsUpgrade[arg_7_1.regularBonus] or 0)

		GemAtelier.setGemUpgradeImage(var_7_4.fragmentType2, arg_7_1.supremeBonus, WheelOfDestiny.supremeModsUpgrade, var_7_5)
	end
end

function GemAtelier.setupGemSlot(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4, arg_8_5)
	arg_8_0:setImageClip(arg_8_1 * (arg_8_3 and 35 or 30) .. " 0 " .. (arg_8_3 and 35 or 30) .. " " .. (arg_8_3 and 35 or 30))
	GemAtelier.createGemInformation(arg_8_0, arg_8_1, arg_8_3, true, arg_8_4, arg_8_5)
end

function GemAtelier.setGemUpgradeImage(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4)
	local var_9_0 = arg_9_2[arg_9_1] or 0

	if arg_9_3 then
		if arg_9_3 < var_9_0 then
			arg_9_0.potential:setVisible(true)
			arg_9_0.potential:setImageClip(var_9_0 * 50 .. " 0 50 50")
			arg_9_0:setImageClip(arg_9_3 * 50 .. " 0 50 50")
		else
			arg_9_0:setImageClip(var_9_0 * 50 .. " 0 50 50")
		end
	else
		arg_9_0:setImageClip(var_9_0 * 50 .. " 0 50 50")
	end
end

function GemAtelier.showGemRevelation()
	local var_10_0 = GemVocations[WheelOfDestiny.vocationId]

	if not var_10_0 then
		return true
	end

	local var_10_1 = g_game:getLocalPlayer()
	local var_10_2 = gemAtelierWindow.gemRevelation
	local var_10_3 = var_10_1:getResourceValue(ResourceBank) + var_10_1:getResourceValue(ResourceInventary)
	local var_10_4 = {
		[0] = var_10_1:getResourceValue(ResourceLesserGem),
		var_10_1:getResourceValue(ResourceRegularGem),
		(var_10_1:getResourceValue(ResourceGreaterGem))
	}

	for iter_10_0 = 0, 2 do
		local var_10_5 = var_10_2:recursiveGetChildById("gemRevelationItem" .. iter_10_0)
		local var_10_6 = var_10_2:recursiveGetChildById("gemInfo" .. iter_10_0)
		local var_10_7 = var_10_2:recursiveGetChildById("gemRevealCost" .. iter_10_0)
		local var_10_8 = var_10_2:recursiveGetChildById("revealButton" .. iter_10_0)

		var_10_5:setItemId(var_10_0[iter_10_0].id)
		var_10_6:setText(var_10_0[iter_10_0].name:gsub("%d", var_10_4[iter_10_0]))
		var_10_6:setMarginTop(60)

		if not var_10_6:isTextWraped() then
			var_10_6:setMarginTop(67)
		end

		local var_10_9 = {}
		local var_10_10 = var_10_3 >= GemRevealPrice[iter_10_0] and "#c0c0c0" or "#d33c3c"

		setStringColor(var_10_9, comma_value(GemRevealPrice[iter_10_0] / 1000) .. " k", var_10_10)
		var_10_7.gold:setColoredText(var_10_9)

		local var_10_11 = ""

		var_10_8:setOn(true)
		var_10_8:setTooltip("")

		if var_10_3 < GemRevealPrice[iter_10_0] then
			var_10_11 = tr(GemStaticTooltips[0], comma_value(GemRevealPrice[iter_10_0]))
		end

		if var_10_4[iter_10_0] < 1 then
			var_10_11 = tr("%s" .. GemStaticTooltips[1], #var_10_11 > 0 and var_10_11 .. "\n" or "", comma_value(GemRevealPrice[iter_10_0]))
		end

		if WheelOfDestiny.changeState ~= 1 then
			var_10_11 = tr("%s%s", #var_10_11 > 0 and var_10_11 .. "\n" or "", GemStaticTooltips[2])
		end

		if #WheelOfDestiny.atelierGems >= 225 then
			var_10_11 = tr("%s%s", #var_10_11 > 0 and var_10_11 .. "\n" or "", GemStaticTooltips[3])
		end

		if #var_10_11 > 0 then
			var_10_8:setTooltip(var_10_11)
			var_10_8:setOn(false)
		end
	end
end

function GemAtelier.configurePages()
	if not gemAtelierWindow then
		return true
	end

	local var_11_0 = gemAtelierWindow:recursiveGetChildById("filterPanel")
	local var_11_1 = #var_0_8
	local var_11_2 = math.max(1, math.ceil(var_11_1 / 15))

	var_11_0.pagesPanel.pagesLabel:setText(tr("Page %s / %s (%s Gems)", var_0_3, var_11_2, var_11_1))

	if var_0_3 == 1 and var_11_2 == 1 then
		var_11_0.pagesPanel.leftArrow:setOn(false)
		var_11_0.pagesPanel.rightArrow:setOn(false)
	end

	if var_0_3 == 1 and var_11_2 > 1 then
		var_11_0.pagesPanel.leftArrow:setOn(false)
		var_11_0.pagesPanel.rightArrow:setOn(true)
	end

	if var_0_3 > 1 and var_11_2 > var_0_3 then
		var_11_0.pagesPanel.leftArrow:setOn(true)
		var_11_0.pagesPanel.rightArrow:setOn(true)
	end

	if var_0_3 > 1 and var_0_3 == var_11_2 then
		var_11_0.pagesPanel.leftArrow:setOn(true)
		var_11_0.pagesPanel.rightArrow:setOn(false)
	end
end

function GemAtelier.managePage(arg_12_0, arg_12_1)
	if not arg_12_0:isOn() then
		return true
	end

	local var_12_0 = #WheelOfDestiny.atelierGems
	local var_12_1 = math.max(1, math.ceil(var_12_0 / 15))

	if arg_12_1 then
		var_0_3 = math.min(var_0_3 + 1, math.ceil(var_12_1))
	else
		var_0_3 = math.max(1, var_0_3 - 1)
	end

	GemAtelier.showGems(true)
end

function shortenAfterCooldown(arg_13_0)
	local var_13_0 = arg_13_0:find("Cooldown")

	if var_13_0 then
		local var_13_1 = var_13_0 + #"Cooldown" - 1

		if arg_13_0:sub(var_13_1 + 1):match("%S") then
			return arg_13_0:sub(1, var_13_1) .. "…"
		else
			return arg_13_0
		end
	else
		return arg_13_0
	end
end

function GemAtelier.getEffectiveLevel(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	local var_14_0 = WheelOfDestiny.basicModsUpgrade
	local var_14_1 = WheelOfDestiny.supremeModsUpgrade
	local var_14_2 = arg_14_2 and (var_14_1[arg_14_1] or 0) or var_14_0[arg_14_1] or 0

	if arg_14_3 == 0 then
		return var_14_2
	elseif arg_14_3 == 1 then
		local var_14_3 = var_14_0[arg_14_0.lesserBonus] or 0

		return math.min(var_14_2, var_14_3)
	elseif arg_14_3 == 2 then
		local var_14_4 = var_14_0[arg_14_0.lesserBonus] or 0
		local var_14_5 = var_14_0[arg_14_0.regularBonus] or 0
		local var_14_6 = math.min(var_14_4, var_14_5)

		return math.min(var_14_2, var_14_6)
	end
end

function GemAtelier.createGemInformation(arg_15_0, arg_15_1, arg_15_2, arg_15_3, arg_15_4, arg_15_5)
	local var_15_0

	if arg_15_2 then
		var_15_0 = var_0_11[arg_15_1]
	else
		var_15_0 = var_0_10[arg_15_1]
	end

	if not var_15_0 then
		return true
	end

	local function var_15_1(arg_16_0)
		local var_16_0 = arg_16_0:find("Cooldown")

		if var_16_0 then
			local var_16_1 = var_16_0 + #"Cooldown" - 1

			if arg_16_0:sub(var_16_1 + 1):match("%S") then
				return arg_16_0:sub(1, var_16_1) .. "...", true
			else
				return arg_16_0, false
			end
		else
			return arg_16_0, false
		end
	end

	local var_15_2 = false
	local var_15_3 = GemAtelier.getEffectiveLevel(arg_15_4, arg_15_1, arg_15_2, arg_15_5)
	local var_15_4 = Workshop.getBonusDescription(var_15_0, var_15_3)

	if arg_15_3 then
		arg_15_0:setTooltip(var_15_4)
	else
		local var_15_5 = var_15_4
		local var_15_6, var_15_7 = var_15_1(var_15_4)

		arg_15_0:setTooltip(var_15_7 and var_15_5 or "")
		arg_15_0:setText(var_15_6)
	end
end

function GemAtelier.onSelectGem(arg_17_0, arg_17_1)
	if not arg_17_0 then
		return true
	end

	if #var_0_7 == 0 then
		return true
	end

	if var_0_5 then
		var_0_5:setBorderWidth(0)
		var_0_5:setBorderColor("alpha")
	end

	var_0_5 = arg_17_0

	var_0_5:setBorderWidth(2)
	var_0_5:setBorderColor("white")

	local var_17_0 = gemAtelierWindow:recursiveGetChildById("clickedPanel")

	if var_17_0.cleanContent:isVisible() then
		var_17_0.cleanContent:setVisible(false)
	end

	var_17_0.clickedContent:setVisible(true)

	local var_17_1 = var_0_7[var_0_5:getActionId()]
	local var_17_2 = var_17_1.gemType * 64
	local var_17_3 = var_17_1.gemDomain * 192
	local var_17_4 = (WheelOfDestiny.vocationId - 1) * 64
	local var_17_5 = var_17_3 + var_17_2
	local var_17_6 = GemVocations[WheelOfDestiny.vocationId][var_17_1.gemType].name

	var_17_0.clickedContent.gemDetails.gemName:setText(string.gsub(var_17_6, " %(x 0%)", ""))
	var_17_0.clickedContent.gemDetails.gemDetailItem:setImageClip(var_17_5 .. " " .. var_17_4 .. " 64 64")
	var_17_0.clickedContent.gemDetails.domain:setImageClip(var_17_1.gemDomain * 26 .. " 0 26 26")

	local var_17_7 = var_17_0.clickedContent.gemMods

	for iter_17_0 = 0, 2 do
		var_17_7:recursiveGetChildById("fragmentType" .. iter_17_0):setVisible(false)
		var_17_7:recursiveGetChildById("gemModItem" .. iter_17_0):setVisible(false)
		var_17_7:recursiveGetChildById("modLabel" .. iter_17_0):setVisible(false)
	end

	var_17_7.fragmentType0.gemModItem0:setImageClip(var_17_1.lesserBonus * 30 .. " 0 30 30")
	GemAtelier.setupModAvailable(var_17_7, 0, 1, var_17_1)
	GemAtelier.createGemInformation(var_17_7.modLabel0, var_17_1.lesserBonus, false, false, var_17_1, 0)

	if var_17_1.gemType > 0 then
		var_17_7.fragmentType1.gemModItem1:setImageClip(var_17_1.regularBonus * 30 .. " 0 30 30")
		GemAtelier.setupModAvailable(var_17_7, 1, 2, var_17_1)
		GemAtelier.createGemInformation(var_17_7.modLabel1, var_17_1.regularBonus, false, false, var_17_1, 1)
	end

	if var_17_1.gemType > 1 then
		var_17_7.fragmentType2.gemModItem2:setImageClip(var_17_1.supremeBonus * 35 .. " 0 35 35")
		GemAtelier.setupModAvailable(var_17_7, 2, 3, var_17_1)
		GemAtelier.createGemInformation(var_17_7.modLabel2, var_17_1.supremeBonus, true, false, var_17_1, 2)
	end

	local var_17_8 = g_game.getLocalPlayer()
	local var_17_9 = var_17_8:getResourceValue(ResourceBank) + var_17_8:getResourceValue(ResourceInventary)
	local var_17_10 = GemAtelier.getGemCountByDomain(var_17_1.gemDomain)
	local var_17_11 = {}

	if var_17_9 < GemSwitchPrice[var_17_1.gemType] then
		setStringColor(var_17_11, GemSwitchPrice[var_17_1.gemType] / 1000 .. "k", "#d33c3c")
	else
		setStringColor(var_17_11, GemSwitchPrice[var_17_1.gemType] / 1000 .. "k", "#c0c0c0")
	end

	var_17_0.clickedContent.switchCost.gold:setColoredText(var_17_11)
	var_17_0.clickedContent.switchCost:setTooltip(comma_value(GemSwitchPrice[var_17_1.gemType]))

	if GemAtelier.isGemEquipped(var_17_1.gemID) then
		var_17_0.clickedContent.placeVessel:setVisible(false)
		var_17_0.clickedContent.removeVessel:setVisible(true)
	else
		var_17_0.clickedContent.placeVessel:setVisible(true)
		var_17_0.clickedContent.removeVessel:setVisible(false)
	end

	local var_17_12 = ""
	local var_17_13 = ""

	var_17_0.clickedContent.switch:setOn(WheelOfDestiny.changeState == 1)
	var_17_0.clickedContent.destroy:setOn(WheelOfDestiny.changeState == 1)

	if var_17_10 < 2 then
		var_17_12 = tr("%s%sYou cannot switch the last gem of the domain.", var_17_12, #var_17_12 > 0 and "\n" or "")
		var_17_13 = tr("%s%sYou cannot destroy the last gem of the domain.", var_17_13, #var_17_13 > 0 and "\n" or "")
	end

	if var_17_9 < GemSwitchPrice[var_17_1.gemType] then
		var_17_12 = tr("%s%sYou need at least %s gold to change the domain of this gem.", var_17_12, #var_17_12 > 0 and "\n" or "", comma_value(GemSwitchPrice[var_17_1.gemType]))
	end

	if var_17_1.locked then
		var_17_12 = tr("%s%sBefore you can change the domain of this gem, you must unlock it.", var_17_12, #var_17_12 > 0 and "\n" or "")
		var_17_13 = tr("%s%sBefore you can destroy the gem, you must unlock it.", var_17_13, #var_17_13 > 0 and "\n" or "")
	end

	if GemAtelier.isGemEquipped(var_17_1.gemID) then
		var_17_12 = tr("%s%sYou must remove the gem from its vessel before you can switch its domain.", var_17_12, #var_17_12 > 0 and "\n" or "")
		var_17_13 = tr("%s%sThe gem must be removed from its vessel before it can be destroyed.", var_17_13, #var_17_13 > 0 and "\n" or "")
	end

	var_17_0.clickedContent.switch:setTooltip(var_17_12)
	var_17_0.clickedContent.destroy:setTooltip(var_17_13)

	if #var_17_12 > 0 then
		var_17_0.clickedContent.switch:setOn(false)
	end

	if #var_17_13 > 0 then
		var_17_0.clickedContent.destroy:setOn(false)
	end
end

function GemAtelier.isVesselAvailable(arg_18_0, arg_18_1)
	local var_18_0 = 0
	local var_18_1 = VesselIndex[arg_18_0]

	if not var_18_1 then
		return false
	end

	for iter_18_0, iter_18_1 in pairs(var_18_1) do
		local var_18_2 = WheelBonus[iter_18_1]

		if WheelOfDestiny.pointInvested[iter_18_1 + 1] >= var_18_2.maxPoints then
			var_18_0 = var_18_0 + 1
		end
	end

	return arg_18_1 <= var_18_0
end

function GemAtelier.getFilledVesselCount(arg_19_0)
	local var_19_0 = 0
	local var_19_1 = VesselIndex[arg_19_0]

	for iter_19_0, iter_19_1 in pairs(var_19_1) do
		local var_19_2 = WheelBonus[iter_19_1]
		local var_19_3 = WheelOfDestiny.pointInvested[iter_19_1 + 1]

		if var_19_2 and var_19_3 and var_19_3 >= var_19_2.maxPoints then
			var_19_0 = var_19_0 + 1
		end
	end

	return var_19_0
end

function GemAtelier.setupModAvailable(arg_20_0, arg_20_1, arg_20_2, arg_20_3)
	if not arg_20_0 then
		return true
	end

	local var_20_0 = arg_20_3.gemDomain
	local var_20_1 = arg_20_0:recursiveGetChildById("fragmentType" .. arg_20_1)
	local var_20_2 = arg_20_0:recursiveGetChildById("gemModItem" .. arg_20_1)
	local var_20_3 = arg_20_0:recursiveGetChildById("modLabel" .. arg_20_1)
	local var_20_4 = var_20_1:recursiveGetChildById("potential")

	var_20_1:setVisible(true)
	var_20_2:setVisible(true)
	var_20_3:setVisible(true)

	if GemAtelier.isVesselAvailable(var_20_0, arg_20_2) then
		var_20_1:setImageShader("")
		var_20_2:setImageShader("")
		var_20_3:setColor("$var-text-cip-color")
	else
		var_20_1:setImageShader("image_black_white")
		var_20_2:setImageShader("image_black_white")
		var_20_3:setColor("$var-cip-inactive-color")
	end

	var_20_4:setVisible(false)

	local var_20_5 = arg_20_1 == 0 and arg_20_3.lesserBonus or arg_20_1 == 1 and arg_20_3.regularBonus or arg_20_1 == 2 and arg_20_3.supremeBonus
	local var_20_6 = WheelOfDestiny.basicModsUpgrade[var_20_5] or 0

	if arg_20_2 == 3 then
		var_20_6 = WheelOfDestiny.supremeModsUpgrade[var_20_5] or 0
	end

	if arg_20_1 == 0 then
		var_20_1:setImageClip(var_20_6 * 50 .. " 0 50 50")

		var_20_1.currentTier = var_20_6
	elseif arg_20_1 == 1 then
		local var_20_7 = WheelOfDestiny.basicModsUpgrade[arg_20_3.lesserBonus] or 0

		if var_20_7 < var_20_6 then
			var_20_1:setImageClip(var_20_7 * 50 .. " 0 50 50")
			var_20_4:setVisible(true)
			var_20_4:setImageClip(var_20_6 * 50 .. " 0 50 50")

			var_20_1.currentTier = var_20_7
		else
			var_20_1:setImageClip(var_20_6 * 50 .. " 0 50 50")

			var_20_1.currentTier = var_20_6
		end
	elseif arg_20_1 == 2 then
		local var_20_8 = WheelOfDestiny.basicModsUpgrade[arg_20_3.lesserBonus] or 0
		local var_20_9 = WheelOfDestiny.basicModsUpgrade[arg_20_3.regularBonus] or 0
		local var_20_10 = math.min(var_20_8, var_20_9)

		if var_20_10 < var_20_6 then
			var_20_1:setImageClip(var_20_10 * 50 .. " 0 50 50")
			var_20_4:setVisible(true)
			var_20_4:setImageClip(var_20_6 * 50 .. " 0 50 50")

			var_20_1.currentTier = var_20_10
		else
			var_20_1:setImageClip(var_20_6 * 50 .. " 0 50 50")

			var_20_1.currentTier = var_20_6
		end
	end

	var_20_1.modID = var_20_5
	var_20_1.isSupreme = arg_20_2 == 3
end

function GemAtelier.manageVessel(arg_21_0)
	if not var_0_5 then
		return true
	end

	local var_21_0 = var_0_7[var_0_5:getActionId()]
	local var_21_1 = {}

	for iter_21_0, iter_21_1 in pairs(WheelOfDestiny.equipedGems) do
		if GemAtelier.getGemDomainById(iter_21_1) ~= var_21_0.gemDomain then
			table.insert(var_21_1, iter_21_1)
		end
	end

	if not arg_21_0 then
		table.insert(var_21_1, var_21_0.gemID)
	end

	WheelOfDestiny.equipedGems = var_21_1

	GemAtelier.showGems(false, var_0_5:getActionId())
end

function GemAtelier.isGemEquipped(arg_22_0)
	for iter_22_0, iter_22_1 in pairs(WheelOfDestiny.equipedGems) do
		if iter_22_1 == arg_22_0 then
			return true
		end
	end

	return false
end

function GemAtelier.getGemDomainById(arg_23_0)
	for iter_23_0, iter_23_1 in pairs(WheelOfDestiny.atelierGems) do
		if iter_23_1.gemID == arg_23_0 then
			return iter_23_1.gemDomain
		end
	end

	return -1
end

function GemAtelier.getGemCountByDomain(arg_24_0)
	local var_24_0 = 0

	for iter_24_0, iter_24_1 in pairs(WheelOfDestiny.atelierGems) do
		if iter_24_1.gemDomain == arg_24_0 then
			var_24_0 = var_24_0 + 1
		end
	end

	return var_24_0
end

function GemAtelier.getGemDataById(arg_25_0)
	for iter_25_0, iter_25_1 in pairs(WheelOfDestiny.atelierGems) do
		if iter_25_1.gemID == arg_25_0 then
			return iter_25_1
		end
	end

	return nil
end

function GemAtelier.getEquipedGem(arg_26_0)
	for iter_26_0, iter_26_1 in pairs(WheelOfDestiny.atelierGems) do
		if iter_26_1.gemDomain == arg_26_0 and GemAtelier.isGemEquipped(iter_26_1.gemID) then
			return iter_26_1
		end
	end

	return nil
end

function GemAtelier.onRevealGem(arg_27_0, arg_27_1)
	if not arg_27_0:isOn() then
		return true
	end

	g_game.sendGemAtelierAction(1, arg_27_1)
end

function GemAtelier.onSwitchDomain(arg_28_0)
	if not arg_28_0:isOn() or not var_0_5 then
		return true
	end

	g_game.sendGemAtelierAction(2, 0, var_0_7[var_0_5:getActionId()].gemID)
end

function GemAtelier.onDestroyGem(arg_29_0)
	if not arg_29_0 or not arg_29_0:isOn() or not var_0_5 or var_0_4 ~= nil then
		return true
	end

	wheelWindow:hide()

	local var_29_0
	local var_29_1

	local function var_29_2()
		disconnect(LocalPlayer, {
			onPositionChange = var_29_1
		})

		if var_0_4 then
			var_0_4:destroy()

			var_0_4 = nil
		end

		wheelWindow:show(true)
		g_client.setInputLockWidget(wheelWindow)
	end

	local function var_29_3()
		var_29_2()
		g_game.sendGemAtelierAction(0, 0, var_0_7[var_0_5:getActionId()].gemID)
	end

	function var_29_1()
		var_29_2()
	end

	connect(LocalPlayer, {
		onPositionChange = var_29_1
	})

	var_0_4 = displayGeneralBox("Destroy Gem", "Are you sure you want to destroy this gem?", {
		{
			text = tr("Yes"),
			callback = var_29_3
		},
		{
			text = tr("No"),
			callback = var_29_1
		}
	}, var_29_3, var_29_1)

	g_client.setInputLockWidget(var_0_4)
end

function GemAtelier.onLockGem(arg_33_0)
	if not var_0_5 then
		return true
	end

	local var_33_0 = arg_33_0:getParent()

	if var_0_5 ~= var_33_0 then
		GemAtelier.onSelectGem(var_33_0)
	end

	local var_33_1 = arg_33_0:isChecked()
	local var_33_2 = var_0_7[var_0_5:getActionId()].gemID

	arg_33_0:setChecked(not var_33_1)
	g_game.sendGemAtelierAction(3, 0, var_33_2)
end

function GemAtelier.showLockedOnly(arg_34_0)
	if not gemAtelierWindow then
		return true
	end

	var_0_0 = arg_34_0:isChecked()
	var_0_3 = 1

	GemAtelier.showGems()
	GemAtelier.configurePages()

	local var_34_0 = gemAtelierWindow:recursiveGetChildById("gemContent")

	if not var_34_0 then
		return true
	end

	if #var_34_0:getChildren() > 0 then
		GemAtelier.onSelectGem(var_34_0:getChildren()[1])
	end
end

function GemAtelier.onSortQuality(arg_35_0)
	if not gemAtelierWindow then
		return true
	end

	var_0_1 = arg_35_0
	var_0_3 = 1

	GemAtelier.showGems()
	GemAtelier.configurePages()

	local var_35_0 = gemAtelierWindow:recursiveGetChildById("gemContent")

	if not var_35_0 then
		return true
	end

	if #var_35_0:getChildren() > 0 then
		GemAtelier.onSelectGem(var_35_0:getChildren()[1])
	end
end

function GemAtelier.onSortAffinity(arg_36_0)
	if not gemAtelierWindow then
		return true
	end

	var_0_2 = arg_36_0
	var_0_3 = 1

	GemAtelier.showGems()
	GemAtelier.configurePages()

	local var_36_0 = gemAtelierWindow:recursiveGetChildById("gemContent")

	if not var_36_0 then
		return true
	end

	if #var_36_0:getChildren() > 0 then
		GemAtelier.onSelectGem(var_36_0:getChildren()[1])
	end
end

function GemAtelier.onSearchChange(arg_37_0)
	local var_37_0 = arg_37_0:getText()

	if #var_37_0 == 0 then
		var_0_9 = ""

		GemAtelier.showGems(true)

		return true
	end

	var_0_9 = var_37_0

	GemAtelier.showGems(true)
end

function GemAtelier.setupVesselPanel()
	if not gemAtelierWindow then
		return true
	end

	local var_38_0 = gemAtelierWindow:recursiveGetChildById("vesselsContent")

	for iter_38_0 = 0, 3 do
		local var_38_1 = var_38_0:recursiveGetChildById("vesselBg" .. iter_38_0)
		local var_38_2 = var_38_0:recursiveGetChildById("vessel" .. iter_38_0)
		local var_38_3 = var_38_0:recursiveGetChildById("gemItem" .. iter_38_0)

		var_38_1:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_socket_inactive")
		var_38_2:setVisible(false)
		var_38_3:setImageClip("0 0 32 32")
		var_38_3:setActionId(0)
		var_38_3:setVisible(false)

		local var_38_4 = GemAtelier.getFilledVesselCount(iter_38_0)

		if var_38_4 ~= 0 then
			local var_38_5 = 442 + 102 * iter_38_0
			local var_38_6 = 34 * math.max(0, var_38_4 - 1)

			var_38_2:setImageClip(var_38_5 + var_38_6 .. " 0 34 34")
			var_38_2:setVisible(true)
			var_38_1:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_socket_active")
		end
	end

	for iter_38_1, iter_38_2 in pairs(WheelOfDestiny.equipedGems) do
		local var_38_7 = GemAtelier.getGemDataById(iter_38_2)

		if var_38_7 then
			local var_38_8 = var_38_0:recursiveGetChildById("vesselBg" .. var_38_7.gemDomain)
			local var_38_9 = var_38_0:recursiveGetChildById("vessel" .. var_38_7.gemDomain)
			local var_38_10 = var_38_0:recursiveGetChildById("gemItem" .. var_38_7.gemDomain)

			if GemAtelier.isVesselAvailable(var_38_7.gemDomain, 1) then
				var_38_8:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_socket_active")
				var_38_9:setVisible(true)
			end

			local var_38_11 = var_38_7.gemType * 32
			local var_38_12 = var_38_7.gemDomain * 96
			local var_38_13 = (WheelOfDestiny.vocationId - 1) * 384 + var_38_12 + var_38_11

			var_38_10:setImageClip(var_38_13 .. " 0 32 32")
			var_38_10:setActionId(var_38_7.gemID)
			var_38_10:setVisible(true)

			local var_38_14 = 442
			local var_38_15 = GemAtelier.getFilledVesselCount(var_38_7.gemDomain)

			if var_38_15 == var_38_7.gemType + 1 then
				var_38_14 = 34
			end

			local var_38_16 = var_38_14 + 102 * var_38_7.gemDomain
			local var_38_17 = 34 * math.max(0, var_38_15 - 1)

			var_38_9:setImageClip(var_38_16 + var_38_17 .. " 0 34 34")
		end
	end
end

function GemAtelier.onClickVessel(arg_39_0, arg_39_1)
	local var_39_0 = gemAtelierWindow:recursiveGetChildById("selectVessel" .. arg_39_1)

	if var_39_0:isVisible() then
		return true
	end

	local var_39_1 = gemAtelierWindow:recursiveGetChildById("gemItem" .. arg_39_1)
	local var_39_2 = GemAtelier.getGemDataById(var_39_1:getActionId())

	if var_39_2 then
		var_39_0:setVisible(true)
	end

	if var_0_6 then
		var_0_6:setVisible(false)
	end

	var_0_6 = var_39_0

	local var_39_3 = gemAtelierWindow:recursiveGetChildById("affinitiesBox")
	local var_39_4 = gemAtelierWindow:recursiveGetChildById("qualitiesBox")

	if var_39_2 then
		GemAtelier.redirectToGem(var_39_2)
	else
		var_0_0 = false

		gemAtelierWindow:recursiveGetChildById("lockedOnly"):setChecked(false)
		gemAtelierWindow:recursiveGetChildById("filterPanel").searchText:clearText()
		var_39_3:setCurrentIndex(arg_39_1 + 2)
		var_39_4:setCurrentIndex(1)
	end
end

function GemAtelier.onUnlockGem(arg_40_0)
	return
end

function GemAtelier.onModRedirect(arg_41_0)
	local var_41_0 = arg_41_0.modID
	local var_41_1 = arg_41_0.isSupreme
	local var_41_2 = 30
	local var_41_3
	local var_41_4 = 0

	for iter_41_0, iter_41_1 in pairs(Workshop.getFragmentList()) do
		if var_41_1 and iter_41_1.supreme and iter_41_1.modID == var_41_0 or not var_41_1 and not iter_41_1.supreme and iter_41_1.modID == var_41_0 then
			var_41_3 = math.ceil(iter_41_0 / var_41_2)
			var_41_4 = (iter_41_0 - 1) % var_41_2 + 1

			break
		end
	end

	if not var_41_3 then
		return true
	end

	Workshop.setCurrentPage(var_41_3)
	Workshop.showFragmentList(true, false, false, "", var_41_4)
	gemAtelierWindow:hide()
	fragmentWindow:show(true)
	gemMenuButton:setChecked(false)
	fragmentMenuButton:setChecked(true)
end

function GemAtelier.onHoverGem(arg_42_0, arg_42_1)
	local var_42_0 = arg_42_0:recursiveGetChildById("hover")

	if not var_42_0 then
		return true
	end

	var_42_0:setVisible(arg_42_1)
	var_42_0:setImageClip(arg_42_0.currentTier and 200 + arg_42_0.currentTier * 50 .. " 0 50 50" or "0 0 50 50")

	if arg_42_1 then
		g_mouse.pushCursor("pointer")
	else
		g_mouse.popCursor("pointer")
	end
end

function GemAtelier.getDamageAndHealing(arg_43_0)
	local var_43_0 = 0

	for iter_43_0 = 0, 3 do
		local var_43_1 = arg_43_0.getEquipedGem(iter_43_0)

		if var_43_1 and arg_43_0.getFilledVesselCount(iter_43_0) >= var_43_1.gemType + 1 then
			var_43_0 = var_43_0 + (var_43_1.gemType == 2 and 2 or 1)
		end
	end

	return var_43_0
end

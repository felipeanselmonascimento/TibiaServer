WheelOfDestiny = {}
WheelOfDestiny.__index = WheelOfDestiny
WheelOfDestiny.pointInvested = {}
WheelOfDestiny.clickIndex = {}
WheelOfDestiny.equipedGems = {}
WheelOfDestiny.atelierGems = {}
WheelOfDestiny.basicModsUpgrade = {}
WheelOfDestiny.supremeModsUpgrade = {}
WheelOfDestiny.vocationId = 0
WheelOfDestiny.changeState = 0
WheelOfDestiny.lastSelectedGemVessel = nil
WheelOfDestiny.extraGemPoints = 0
WheelOfDestiny.fromAchievementType = 0
WheelOfDestiny.boughtPoints = 0
WheelOfDestiny.passivePoints = {}
WheelOfDestiny.extraPassivePoints = {}
WheelOfDestiny.basicModCount = {}
WheelOfDestiny.supremeModCount = {}
WheelOfDestiny.vesselEnabled = {}
WheelOfDestiny.equipedGemBonuses = {}
WheelOfDestiny.externalPreset = {}
WheelOfDestiny.internalPreset = {}
WheelOfDestiny.currentPreset = {}
WheelOfDestiny.mouseIndex = 0

local var_0_0
local var_0_1
local var_0_2 = {
	[0] = "",
	"K0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
	"P0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
	"S0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
	"D0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
	"M0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"
}

function WheelOfDestiny.getSliceIndex(arg_1_0)
	local var_1_0 = centerReferencePoint:getX()
	local var_1_1 = centerReferencePoint:getY()
	local var_1_2 = WheelSettings.topLeft

	if var_1_0 >= arg_1_0.x then
		if var_1_1 < arg_1_0.y then
			var_1_2 = WheelSettings.bottomLeft
		else
			var_1_2 = WheelSettings.topLeft
		end
	elseif var_1_1 < arg_1_0.y then
		var_1_2 = WheelSettings.bottomRight
	else
		var_1_2 = WheelSettings.topRight
	end

	local var_1_3 = Circle.new(var_1_0, var_1_1, BIG_LARGE_CIRCLE)
	local var_1_4 = Circle.new(var_1_0, var_1_1, LARGE_CIRCLE)
	local var_1_5 = Circle.new(var_1_0, var_1_1, BIG_MEDIUM_CIRCLE)
	local var_1_6 = Circle.new(var_1_0, var_1_1, MEDIUM_CIRCLE)
	local var_1_7 = Circle.new(var_1_0, var_1_1, SMALL_CIRCLE)

	for iter_1_0, iter_1_1 in pairs(var_1_2) do
		if WheelButtons[iter_1_1] then
			local var_1_8 = WheelButtons[iter_1_1].radius
			local var_1_9 = Circle.new(var_1_0, var_1_1, var_1_8)

			if var_1_8 == BIG_LARGE_CIRCLE and (var_1_4:inArea(arg_1_0) or var_1_5:inArea(arg_1_0) or var_1_6:inArea(arg_1_0) or var_1_7:inArea(arg_1_0)) then
				goto label_1_0
			elseif var_1_8 == BIG_LARGE_CIRCLE then
				var_1_9 = var_1_3
			elseif var_1_8 == LARGE_CIRCLE and (var_1_5:inArea(arg_1_0) or var_1_6:inArea(arg_1_0) or var_1_7:inArea(arg_1_0)) then
				goto label_1_0
			elseif var_1_8 == LARGE_CIRCLE then
				var_1_9 = var_1_4
			elseif var_1_8 == BIG_MEDIUM_CIRCLE and (var_1_6:inArea(arg_1_0) or var_1_7:inArea(arg_1_0)) then
				goto label_1_0
			elseif var_1_8 == BIG_MEDIUM_CIRCLE then
				var_1_9 = var_1_5
			elseif var_1_8 == MEDIUM_CIRCLE and var_1_7:inArea(arg_1_0) then
				goto label_1_0
			elseif var_1_8 == MEDIUM_CIRCLE then
				var_1_9 = var_1_6
			elseif var_1_8 == SMALL_CIRCLE then
				var_1_9 = var_1_7
			end

			if var_1_9:inArea(arg_1_0) and var_1_9:isPointInSlice(arg_1_0, WheelButtons[iter_1_1].slice, WheelButtons[iter_1_1].totalSlice) then
				return iter_1_1
			end
		end

		::label_1_0::
	end

	return 0
end

function WheelOfDestiny.canAddPoints(arg_2_0, arg_2_1)
	if WheelOfDestiny.vocationId == 0 then
		return false
	end

	if arg_2_1 == nil then
		arg_2_1 = false
	end

	local var_2_0 = WheelBonus[arg_2_0 - 1]

	if not arg_2_1 and WheelOfDestiny.pointInvested[arg_2_0] >= var_2_0.maxPoints then
		return false
	end

	if not WheelOfDestiny.points then
		WheelOfDestiny.points = 0
	end

	local var_2_1 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	if not arg_2_1 and var_2_1 - WheelOfDestiny.usedPoints <= 0 then
		return false
	end

	if var_2_0.maxPoints == 50 then
		return true
	end

	local var_2_2 = WheelNodes[arg_2_0]

	if #var_2_2.connecteds == 0 then
		return true
	end

	for iter_2_0, iter_2_1 in pairs(var_2_2.connecteds) do
		local var_2_3 = WheelBonus[iter_2_1 - 1]

		if WheelOfDestiny.pointInvested[iter_2_1] >= var_2_3.maxPoints then
			return true
		end
	end

	return false
end

function WheelOfDestiny.canRemovePoints(arg_3_0)
	if not WheelOfDestiny.isLit(arg_3_0) then
		return false
	end

	if WheelOfDestiny.changeState ~= 1 then
		return false
	end

	if WheelButtons[arg_3_0].radius == BIG_LARGE_CIRCLE then
		return true
	end

	local var_3_0 = WheelNodes[arg_3_0]

	if not var_3_0.connections or #var_3_0.connections == 0 then
		return true
	end

	local var_3_1 = WheelNodes[arg_3_0].connections

	for iter_3_0, iter_3_1 in pairs(var_3_1) do
		if WheelOfDestiny.isLit(iter_3_1) and not canReachRootNodeFromNode(iter_3_1, arg_3_0) then
			return false
		end
	end

	return true
end

function WheelOfDestiny.isLit(arg_4_0)
	return WheelOfDestiny.pointInvested[arg_4_0] > 0
end

function WheelOfDestiny.isLitFull(arg_5_0)
	return WheelOfDestiny.pointInvested[arg_5_0] == WheelBonus[arg_5_0 - 1].maxPoints
end

function WheelOfDestiny.insertUnlockedThe(arg_6_0)
	local var_6_0 = WheelNodes[arg_6_0]

	if #var_6_0.connections == 0 then
		return false
	end

	local var_6_1 = WheelBonus[arg_6_0 - 1]

	if WheelOfDestiny.pointInvested[arg_6_0] < var_6_1.maxPoints then
		return false
	end

	for iter_6_0, iter_6_1 in pairs(var_6_0.connections) do
		local var_6_2 = wheelPanel:recursiveGetChildById("fullColorWheel_" .. iter_6_1)

		var_6_2:setVisible(true)
		var_6_2:setOpacity(0.2)
	end
end

function WheelOfDestiny.removeUnlockedThe(arg_7_0)
	local var_7_0 = WheelNodes[arg_7_0]

	if #var_7_0.connections == 0 then
		return false
	end

	for iter_7_0, iter_7_1 in pairs(var_7_0.connections) do
		local var_7_1 = {}

		for iter_7_2, iter_7_3 in ipairs(WheelNodes[iter_7_1].connecteds) do
			if iter_7_3 ~= arg_7_0 and WheelOfDestiny.isLit(iter_7_3) then
				var_7_1[#var_7_1 + 1] = iter_7_1
			end
		end

		if not table.isIn(var_7_1, iter_7_1) then
			local var_7_2 = wheelPanel:recursiveGetChildById("fullColorWheel_" .. iter_7_1)

			var_7_2:setVisible(false)
			var_7_2:setOpacity(0.2)
		end
	end
end

function WheelOfDestiny.onWheelClick(arg_8_0)
	local var_8_0 = WheelOfDestiny.getSliceIndex(arg_8_0)

	if var_8_0 == 0 then
		return
	end

	WheelOfDestiny.resetPassiveFocus()

	local var_8_1 = WheelOfDestiny.pointInvested[var_8_0]

	if not var_8_1 then
		return
	end

	if WheelOfDestiny.lastSelectedGemVessel then
		WheelOfDestiny.lastSelectedGemVessel:setVisible(false)
	end

	if wheelOfDestinyWindow.selection.gemContent:isVisible() then
		wheelOfDestinyWindow.selection.gemContent:setVisible(false)
		wheelOfDestinyWindow.selection.tabContent:setVisible(true)
	end

	if not wheelWindow:recursiveGetChildById("tabContent"):isVisible() then
		wheelWindow:recursiveGetChildById("tabContent"):setVisible(true)
	end

	WheelOfDestiny.clickIndex = var_8_0

	wheelPanel.borderSelectedWheel:setVisible(true)
	wheelPanel.borderSelectedWheel:setImageSource(WheelButtons[var_8_0].borderImageBase)

	local var_8_2 = WheelBonus[var_8_0 - 1]

	wheelOfDestinyWindow.selection.tabContent.information1:setTooltip(ConvictionTooltip)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(var_8_1, 0, var_8_2.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(var_8_1 .. " / " .. var_8_2.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationTitle:setText("Dedication Perk")
	wheelOfDestinyWindow.selection.tabContent.convictionTitle:setText("Conviction Perk")
	wheelOfDestinyWindow.selection.tabContent.convictionTitle:setTextAlign(AlignCenter)
	WheelOfDestiny.configureDedication(var_8_0)
	WheelOfDestiny.configureConviction(var_8_0)
	WheelOfDestiny.checkManagerPointsButtons(var_8_0)
end

function WheelOfDestiny.onRemoveClick()
	if WheelOfDestiny.lastSelectedGemVessel then
		WheelOfDestiny.lastSelectedGemVessel:setVisible(false)
	end

	if wheelOfDestinyWindow.selection.gemContent:isVisible() then
		wheelOfDestinyWindow.selection.gemContent:setVisible(false)
		wheelOfDestinyWindow.selection.tabContent:setVisible(true)
	end

	WheelOfDestiny.clickIndex = 0

	wheelPanel.borderSelectedWheel:setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("addMax"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("addOne"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("rmvMax"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("rmvOne"):setVisible(false)
end

function WheelOfDestiny.checkManagerPointsButtons(arg_10_0)
	wheelOfDestinyWindow:recursiveGetChildById("addMax"):setVisible(true)
	wheelOfDestinyWindow:recursiveGetChildById("addOne"):setVisible(true)
	wheelOfDestinyWindow:recursiveGetChildById("rmvMax"):setVisible(true)
	wheelOfDestinyWindow:recursiveGetChildById("rmvOne"):setVisible(true)

	if WheelOfDestiny.canAddPoints(arg_10_0) then
		wheelOfDestinyWindow:recursiveGetChildById("addMax"):setEnabled(true)
		wheelOfDestinyWindow:recursiveGetChildById("addOne"):setEnabled(true)
	else
		wheelOfDestinyWindow:recursiveGetChildById("addMax"):setEnabled(false)
		wheelOfDestinyWindow:recursiveGetChildById("addOne"):setEnabled(false)
	end

	if WheelOfDestiny.canRemovePoints(arg_10_0) then
		wheelOfDestinyWindow:recursiveGetChildById("rmvMax"):setEnabled(true)
		wheelOfDestinyWindow:recursiveGetChildById("rmvOne"):setEnabled(true)
	else
		wheelOfDestinyWindow:recursiveGetChildById("rmvMax"):setEnabled(false)
		wheelOfDestinyWindow:recursiveGetChildById("rmvOne"):setEnabled(false)
	end
end

function WheelOfDestiny.onMouseRelease(arg_11_0, arg_11_1, arg_11_2)
	if arg_11_2 ~= MouseRightButton then
		return
	end

	local var_11_0 = WheelOfDestiny.getSliceIndex(arg_11_1)

	if var_11_0 == 0 then
		return
	end

	local var_11_1 = 0

	if g_keyboard.getModifiers() == KeyboardAltModifier then
		var_11_1 = 1
	elseif g_keyboard.getModifiers() == KeyboardShiftModifier then
		var_11_1 = 50
	elseif g_keyboard.getModifiers() == KeyboardCtrlModifier then
		var_11_1 = 100
	end

	local var_11_2 = WheelBonus[var_11_0 - 1]
	local var_11_3 = WheelOfDestiny.pointInvested[var_11_0]

	if WheelOfDestiny.pointInvested[var_11_0] > var_11_2.maxPoints then
		if not WheelOfDestiny.canRemovePoints(var_11_0) then
			return
		end

		onRmvMax(var_11_0)
		WheelOfDestiny.checkManagerPointsButtons(var_11_0)
		WheelOfDestiny.onWheelClick(arg_11_1)
	else
		if not WheelOfDestiny.canAddPoints(var_11_0) then
			if WheelOfDestiny.canRemovePoints(var_11_0) then
				onRmvMax(var_11_0)
				WheelOfDestiny.checkManagerPointsButtons(var_11_0)
				WheelOfDestiny.onWheelClick(arg_11_1)
			end

			return
		end

		if var_11_1 ~= 0 then
			onAddCustom(var_11_0, var_11_1)
		else
			onAddMax(var_11_0)
		end

		WheelOfDestiny.checkManagerPointsButtons(var_11_0)
	end

	WheelOfDestiny.onWheelClick(arg_11_1)

	return true
end

function WheelOfDestiny.onMouseMove(arg_12_0, arg_12_1, arg_12_2)
	local var_12_0 = WheelOfDestiny.getSliceIndex(arg_12_1)

	if var_12_0 == 0 then
		wheelPanel.focusSelectedWheel:setVisible(false)

		return
	end

	if WheelOfDestiny.mouseIndex == var_12_0 then
		return
	end

	WheelOfDestiny.mouseIndex = var_12_0

	local var_12_1 = WheelBonus[var_12_0 - 1]
	local var_12_2 = WheelOfDestiny.pointInvested[var_12_0]

	if not var_12_2 then
		wheelPanel.focusSelectedWheel:setVisible(false)

		return
	end

	local var_12_3 = wheelOfDestinyWindow.info.tabContent.information.tabContent.dedicationPB2

	var_12_3:setValue(var_12_2, 0, var_12_1.maxPoints)
	var_12_3:setText(var_12_2 .. " / " .. var_12_1.maxPoints)
	var_12_3:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
	var_12_3:setPercent(var_12_2 * 100 / var_12_1.maxPoints)
	wheelOfDestinyWindow.info.tabContent.information.tabContent.dedication2:setText(getDedicationBonus(var_12_0))

	if WheelOfDestiny.pointInvested[var_12_0] > 0 then
		wheelOfDestinyWindow.info.tabContent.information.tabContent.dedication2:setColor("$var-text-cip-color")
	else
		wheelOfDestinyWindow.info.tabContent.information.tabContent.dedication2:setColor("$var-cip-inactive-color")
	end

	local var_12_4 = getConvictionBonus(var_12_0, true)

	if type(var_12_4) == "string" then
		wheelOfDestinyWindow.info.tabContent.information.tabContent.conviction2:setText(var_12_4)

		if WheelOfDestiny.pointInvested[var_12_0] >= var_12_1.maxPoints then
			wheelOfDestinyWindow.info.tabContent.information.tabContent.conviction2:setColor("$var-text-cip-color")
		else
			wheelOfDestinyWindow.info.tabContent.information.tabContent.conviction2:setColor("$var-cip-inactive-color")
		end
	elseif type(var_12_4) == "table" then
		wheelOfDestinyWindow.info.tabContent.information.tabContent.conviction2:setColoredText(var_12_4)
	end

	wheelPanel.focusSelectedWheel:setVisible(true)
	wheelPanel.focusSelectedWheel:setOpacity(0.3)
	wheelPanel.focusSelectedWheel:setImageSource(WheelButtons[var_12_0].focusImageBase)
end

function WheelOfDestiny.insertPoint(arg_13_0, arg_13_1)
	local var_13_0 = WheelBonus[arg_13_0 - 1]

	if arg_13_1 > 0 then
		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_13_0):setVisible(true)
		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_13_0):setOpacity(0.2)
		wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setVisible(true)

		local var_13_1 = WheelButtons[arg_13_0]

		if arg_13_1 >= var_13_0.maxPoints then
			local var_13_2 = 20

			if var_13_1.radius == BIG_LARGE_CIRCLE then
				var_13_2 = 20
			elseif var_13_1.radius == LARGE_CIRCLE then
				var_13_2 = 15
			elseif var_13_1.radius == BIG_MEDIUM_CIRCLE then
				var_13_2 = 10
			elseif var_13_1.radius == MEDIUM_CIRCLE then
				var_13_2 = 8
			elseif var_13_1.radius == SMALL_CIRCLE then
				var_13_2 = 5
			end

			wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setImageSource(var_13_1.colorImageBase .. var_13_2)
			wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setOpacity(0.6)
			WheelOfDestiny.insertUnlockedThe(arg_13_0)

			local var_13_3 = wheelPanel:recursiveGetChildById("icon" .. arg_13_0)
			local var_13_4 = var_13_3:recursiveGetChildById("modIcon" .. arg_13_0)
			local var_13_5 = WheelIcons[WheelOfDestiny.vocationId][arg_13_0]

			if var_13_0 and table.contains(VesselIndex[var_13_0.domain - 1], arg_13_0 - 1) then
				local var_13_6 = GemAtelier.getEquipedGem(var_13_0.domain - 1)

				if var_13_6 then
					local var_13_7 = WheelOfDestiny.vesselEnabled[var_13_0.domain - 1]

					if #var_13_7 == 0 and var_13_6.lesserBonus > -1 then
						var_13_3:setImageSource("/images/game/destiny_wheel/icons-skillwheel-basicmods")
						var_13_3:setImageClip(30 * var_13_6.lesserBonus .. " 0 30 30")
						var_13_4:setVisible(true)

						WheelOfDestiny.equipedGemBonuses[arg_13_0] = {
							supreme = false,
							bonusID = var_13_6.lesserBonus,
							gemID = var_13_6.gemID
						}

						table.insert(WheelOfDestiny.vesselEnabled[var_13_0.domain - 1], arg_13_0)
					elseif #var_13_7 == 1 and var_13_6.regularBonus > -1 then
						var_13_3:setImageSource("/images/game/destiny_wheel/icons-skillwheel-basicmods")
						var_13_3:setImageClip(30 * var_13_6.regularBonus .. " 0 30 30")
						var_13_4:setVisible(true)

						WheelOfDestiny.equipedGemBonuses[arg_13_0] = {
							supreme = false,
							bonusID = var_13_6.regularBonus,
							gemID = var_13_6.gemID
						}

						table.insert(WheelOfDestiny.vesselEnabled[var_13_0.domain - 1], arg_13_0)
					elseif #var_13_7 == 2 and var_13_6.supremeBonus > -1 then
						var_13_3:setImageSource("/images/game/destiny_wheel/icons-skillwheel-suprememods")
						var_13_3:setImageClip(35 * var_13_6.supremeBonus .. " 0 35 35")
						var_13_3:setSize(tosize("35 35"))
						var_13_4:setVisible(true)

						WheelOfDestiny.equipedGemBonuses[arg_13_0] = {
							supreme = false,
							bonusID = var_13_6.supremeBonus,
							gemID = var_13_6.gemID
						}

						table.insert(WheelOfDestiny.vesselEnabled[var_13_0.domain - 1], arg_13_0)
					end
				else
					var_13_3:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
					var_13_3:setImageClip(var_13_5.iconRect)
					var_13_4:setVisible(false)
				end
			else
				var_13_3:setImageClip(var_13_5.iconRect)
			end
		else
			local var_13_8 = math.floor(arg_13_1 / 10) + 1

			if var_13_8 > 0 then
				wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setImageSource(var_13_1.colorImageBase .. var_13_8)
				wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setOpacity(0.6)
			end
		end
	elseif arg_13_0 ~= 15 and arg_13_0 ~= 16 and arg_13_0 ~= 21 and arg_13_0 ~= 22 then
		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_13_0):setVisible(false)
		wheelPanel:recursiveGetChildById("colorWheel_" .. arg_13_0):setVisible(false)
	end

	WheelOfDestiny.checkFilledVessels(arg_13_0)
end

function WheelOfDestiny.checkFilledVessels(arg_14_0)
	local var_14_0 = WheelBonus[arg_14_0 - 1]

	if not var_14_0 then
		return
	end

	local var_14_1 = var_14_0.domain - 1

	if not table.contains(VesselIndex[var_14_1], arg_14_0 - 1) then
		return
	end

	local var_14_2 = WheelDomainOrder[var_14_1]

	local function var_14_3(arg_15_0)
		for iter_15_0, iter_15_1 in ipairs(var_14_2) do
			if iter_15_1 == arg_15_0 then
				return iter_15_0
			end
		end

		return nil
	end

	local function var_14_4(arg_16_0, arg_16_1)
		return var_14_3(arg_16_0) < var_14_3(arg_16_1)
	end

	local var_14_5 = {}

	for iter_14_0, iter_14_1 in ipairs(VesselIndex[var_14_1]) do
		local var_14_6 = WheelBonus[iter_14_1]

		if WheelOfDestiny.pointInvested[iter_14_1 + 1] >= var_14_6.maxPoints then
			table.insert(var_14_5, iter_14_1 + 1)
		end
	end

	table.sort(var_14_5, var_14_4)

	WheelOfDestiny.vesselEnabled[var_14_1] = var_14_5

	for iter_14_2, iter_14_3 in ipairs(VesselIndex[var_14_1]) do
		local var_14_7 = iter_14_3 + 1
		local var_14_8 = wheelPanel:recursiveGetChildById("icon" .. var_14_7)
		local var_14_9 = var_14_8:recursiveGetChildById("modIcon" .. var_14_7)
		local var_14_10 = WheelIcons[WheelOfDestiny.vocationId][var_14_7]

		var_14_8:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
		var_14_8:setImageClip(var_14_10.iconRect)
		var_14_8:setSize(tosize("30 30"))
		var_14_9:setVisible(false)

		WheelOfDestiny.equipedGemBonuses[var_14_7] = {
			bonusID = -1,
			gemID = 0,
			supreme = false
		}
	end

	local var_14_11 = GemAtelier.getEquipedGem(var_14_1)

	if not var_14_11 then
		return
	end

	local var_14_12 = {
		{
			supreme = false,
			bonusID = var_14_11.lesserBonus
		},
		{
			supreme = false,
			bonusID = var_14_11.regularBonus
		},
		{
			supreme = true,
			bonusID = var_14_11.supremeBonus
		}
	}
	local var_14_13 = math.min(#var_14_5, var_14_11.gemType + 1)

	for iter_14_4 = 1, var_14_13 do
		local var_14_14 = var_14_12[iter_14_4]

		if var_14_14.bonusID <= -1 then
			break
		end

		local var_14_15 = var_14_5[iter_14_4]
		local var_14_16 = wheelPanel:recursiveGetChildById("icon" .. var_14_15)
		local var_14_17 = var_14_16:recursiveGetChildById("modIcon" .. var_14_15)

		if var_14_14.supreme then
			var_14_16:setImageSource("/images/game/destiny_wheel/icons-skillwheel-suprememods")
			var_14_16:setImageClip(35 * var_14_14.bonusID .. " 0 35 35")
			var_14_16:setSize(tosize("35 35"))
		else
			var_14_16:setImageSource("/images/game/destiny_wheel/icons-skillwheel-basicmods")
			var_14_16:setImageClip(30 * var_14_14.bonusID .. " 0 30 30")
		end

		var_14_17:setVisible(true)

		WheelOfDestiny.equipedGemBonuses[var_14_15] = {
			bonusID = var_14_14.bonusID,
			supreme = var_14_14.supreme,
			gemID = var_14_11.gemID
		}
	end
end

function WheelOfDestiny.removePoint(arg_17_0, arg_17_1)
	local var_17_0 = WheelBonus[arg_17_0 - 1]

	if arg_17_1 > 0 then
		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_17_0):setVisible(true)
		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_17_0):setOpacity(0.2)
		wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setVisible(true)

		local var_17_1 = WheelButtons[arg_17_0]

		if arg_17_1 >= var_17_0.maxPoints then
			local var_17_2 = 20

			if var_17_1.radius == BIG_LARGE_CIRCLE then
				var_17_2 = 20
			elseif var_17_1.radius == LARGE_CIRCLE then
				var_17_2 = 15
			elseif var_17_1.radius == BIG_MEDIUM_CIRCLE then
				var_17_2 = 10
			elseif var_17_1.radius == MEDIUM_CIRCLE then
				var_17_2 = 8
			elseif var_17_1.radius == SMALL_CIRCLE then
				var_17_2 = 5
			end

			wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setImageSource(var_17_1.colorImageBase .. var_17_2)
			wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setOpacity(0.6)
			WheelOfDestiny.insertUnlockedThe(arg_17_0)
		else
			if table.contains(VesselIndex[var_17_0.domain - 1], arg_17_0 - 1) then
				local var_17_3 = wheelPanel:recursiveGetChildById("icon" .. arg_17_0)
				local var_17_4 = var_17_3:recursiveGetChildById("modIcon" .. arg_17_0)
				local var_17_5 = WheelIcons[WheelOfDestiny.vocationId][arg_17_0]

				var_17_3:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
				var_17_3:setImageClip(var_17_5.iconRect)
				var_17_3:setSize(tosize("30 30"))
				var_17_4:setVisible(false)

				WheelOfDestiny.equipedGemBonuses[arg_17_0] = {
					bonusID = -1,
					gemID = 0,
					supreme = false
				}

				local var_17_6 = 0

				for iter_17_0, iter_17_1 in pairs(WheelOfDestiny.vesselEnabled[var_17_0.domain - 1]) do
					if iter_17_1 == arg_17_0 then
						var_17_6 = iter_17_0
					end
				end

				table.remove(WheelOfDestiny.vesselEnabled[var_17_0.domain - 1], var_17_6)
				WheelOfDestiny.checkFilledVessels(arg_17_0)
			end

			local var_17_7 = math.floor(arg_17_1 / 10) + 1

			if var_17_7 > 0 then
				wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setImageSource(var_17_1.colorImageBase .. var_17_7)
				wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setOpacity(0.6)
			end
		end
	else
		if table.contains(VesselIndex[var_17_0.domain - 1], arg_17_0 - 1) then
			local var_17_8 = wheelPanel:recursiveGetChildById("icon" .. arg_17_0)
			local var_17_9 = var_17_8:recursiveGetChildById("modIcon" .. arg_17_0)
			local var_17_10 = WheelIcons[WheelOfDestiny.vocationId][arg_17_0]

			var_17_8:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
			var_17_8:setImageClip(var_17_10.iconRect)
			var_17_8:setSize(tosize("30 30"))
			var_17_9:setVisible(false)

			WheelOfDestiny.equipedGemBonuses[arg_17_0] = {
				bonusID = -1,
				gemID = 0,
				supreme = false
			}

			local var_17_11 = 0

			for iter_17_2, iter_17_3 in pairs(WheelOfDestiny.vesselEnabled[var_17_0.domain - 1]) do
				if iter_17_3 == arg_17_0 then
					var_17_11 = iter_17_2
				end
			end

			table.remove(WheelOfDestiny.vesselEnabled[var_17_0.domain - 1], var_17_11)
			WheelOfDestiny.checkFilledVessels(arg_17_0)
		end

		wheelPanel:recursiveGetChildById("fullColorWheel_" .. arg_17_0):setVisible(true)
		wheelPanel:recursiveGetChildById("colorWheel_" .. arg_17_0):setVisible(false)
	end
end

function WheelOfDestiny.onDestinyWheel(arg_18_0, arg_18_1, arg_18_2, arg_18_3, arg_18_4, arg_18_5, arg_18_6, arg_18_7, arg_18_8, arg_18_9, arg_18_10, arg_18_11, arg_18_12, arg_18_13)
	if not table.isIn({
		1,
		2,
		3,
		4,
		5
	}, arg_18_3) then
		g_client.setInputLockWidget(nil)

		local function var_18_0()
			if var_0_0 then
				var_0_0:destroy()

				var_0_0 = nil
			end
		end

		if not var_0_0 then
			var_0_0 = displayGeneralBox(tr("Info"), tr("To be able to use the Wheel of Destiny, a character must be at leat level 51, be promoted and have active\nPremium Time."), {
				{
					text = tr("Ok"),
					callback = var_18_0
				}
			}, var_18_0)

			wheelWindow:hide()
			g_client.setInputLockWidget(nil)
		end

		return
	end

	if not wheelWindow:isVisible() then
		wheelWindow:show()
		WheelOfDestiny.resetPassiveFocus()
		g_client.setInputLockWidget(wheelWindow)
	end

	resetWheel(true)

	local var_18_1 = g_game.getLocalPlayer()
	local var_18_2 = var_18_1:getResourceValue(ResourceBank)
	local var_18_3 = var_18_1:getResourceValue(ResourceInventary)
	local var_18_4 = var_18_1:getResourceValue(ResourceLesserFragment)
	local var_18_5 = var_18_1:getResourceValue(ResourceGreaterFragment)
	local var_18_6 = var_18_2 + var_18_3

	wheelWindow.moneyPanel.gold:setText(formatMoney(var_18_6, ","))
	wheelWindow.lesserFragmentPanel.gold:setText(var_18_4)
	wheelWindow.greaterFragmentPanel.gold:setText(var_18_5)
	WheelOfDestiny.create(arg_18_0, arg_18_1, arg_18_2, arg_18_3, arg_18_4, arg_18_5, arg_18_6, arg_18_7, arg_18_8, arg_18_9, arg_18_10, arg_18_11, arg_18_12, arg_18_13)

	wheelPanel.onMouseRelease = WheelOfDestiny.onMouseRelease

	local var_18_7 = arg_18_2 == 1
	local var_18_8 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("managePresetsButton")

	if not var_18_7 then
		toggleTabBarButtons("informationButton")
	end

	var_18_8:setEnabled(var_18_7)

	if arg_18_3 == 1 then
		wheelPanel.vocationWheel:setImageSource("/images/game/destiny_wheel/wheel-vocations/backdrop_skillwheel_knight")
		wheelPanel:recursiveGetChildById("perkIconTopLeft"):setImageClip("0 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconTopRight"):setImageClip("34 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomLeft"):setImageClip("68 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomRight"):setImageClip("102 0 34 34")
	elseif arg_18_3 == 2 then
		wheelPanel.vocationWheel:setImageSource("/images/game/destiny_wheel/wheel-vocations/backdrop_skillwheel_paladin")
		wheelPanel:recursiveGetChildById("perkIconTopLeft"):setImageClip("0 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconTopRight"):setImageClip("136 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomLeft"):setImageClip("170 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomRight"):setImageClip("204 0 34 34")
	elseif arg_18_3 == 3 then
		wheelPanel.vocationWheel:setImageSource("/images/game/destiny_wheel/wheel-vocations/backdrop_skillwheel_sorcerer")
		wheelPanel:recursiveGetChildById("perkIconTopLeft"):setImageClip("0 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconTopRight"):setImageClip("238 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomLeft"):setImageClip("272 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomRight"):setImageClip("306 0 34 34")
	elseif arg_18_3 == 4 then
		wheelPanel.vocationWheel:setImageSource("/images/game/destiny_wheel/wheel-vocations/backdrop_skillwheel_druid")
		wheelPanel:recursiveGetChildById("perkIconTopLeft"):setImageClip("0 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconTopRight"):setImageClip("374 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomLeft"):setImageClip("340 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomRight"):setImageClip("408 0 34 34")
	elseif arg_18_3 == 5 then
		wheelPanel.vocationWheel:setImageSource("/images/game/destiny_wheel/wheel-vocations/backdrop_skillwheel_monk")
		wheelPanel:recursiveGetChildById("perkIconTopLeft"):setImageClip("0 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconTopRight"):setImageClip("442 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomLeft"):setImageClip("476 0 34 34")
		wheelPanel:recursiveGetChildById("perkIconBottomRight"):setImageClip("510 0 34 34")
	end

	if WheelOfDestiny.changeState == 1 then
		wheelWindow.reset:setEnabled(true)
		wheelWindow.apply:setEnabled(true)
		wheelWindow.ok:setEnabled(true)
	elseif WheelOfDestiny.changeState == 2 then
		wheelWindow.reset:setEnabled(false)
		wheelWindow.apply:setEnabled(true)
		wheelWindow.ok:setEnabled(true)
	else
		wheelWindow.reset:setEnabled(false)
		wheelWindow.apply:setEnabled(false)
		wheelWindow.ok:setEnabled(false)
	end

	WheelOfDestiny.onCreate(arg_18_3)
	WheelOfDestiny.checkApplyButton()
	WheelOfDestiny.determinateCurrentPreset()
	WheelOfDestiny.updateCurrentPreset()
end

function WheelOfDestiny.onCreate(arg_20_0)
	for iter_20_0, iter_20_1 in pairs(WheelIcons[arg_20_0]) do
		local var_20_0 = wheelPanel:recursiveGetChildById("icon" .. iter_20_0)
		local var_20_1 = var_20_0:recursiveGetChildById("modIcon" .. iter_20_0)

		if var_20_0 then
			local var_20_2 = WheelOfDestiny.pointInvested[iter_20_0]
			local var_20_3 = WheelBonus[iter_20_0 - 1]

			if var_20_3 and table.contains(VesselIndex[var_20_3.domain - 1], iter_20_0 - 1) then
				local var_20_4 = GemAtelier.getEquipedGem(var_20_3.domain - 1)

				if var_20_4 and var_20_2 >= var_20_3.maxPoints then
					if var_20_3.modType == 0 and var_20_4.lesserBonus > -1 then
						var_20_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-basicmods")
						var_20_0:setImageClip(30 * var_20_4.lesserBonus .. " 0 30 30")
						var_20_1:setVisible(true)
					elseif var_20_3.modType == 1 and var_20_4.regularBonus > -1 then
						var_20_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-basicmods")
						var_20_0:setImageClip(30 * var_20_4.regularBonus .. " 0 30 30")
						var_20_1:setVisible(true)
					elseif var_20_3.modType == 2 and var_20_4.supremeBonus > -1 then
						var_20_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-suprememods")
						var_20_0:setImageClip(35 * var_20_4.supremeBonus .. " 0 35 35")
						var_20_0:setSize(tosize("35 35"))
						var_20_1:setVisible(true)
					else
						var_20_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
						var_20_0:setImageClip(iter_20_1.iconRect)
						var_20_0:setSize(tosize("30 30"))
						var_20_1:setVisible(false)
					end
				else
					var_20_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
					var_20_0:setImageClip(iter_20_1.iconRect)
					var_20_0:setSize(tosize("30 30"))

					if var_20_1 then
						var_20_1:setVisible(false)
					end
				end
			else
				var_20_0:setImageClip(iter_20_1.iconRect)
			end
		end

		local var_20_5 = wheelPanel:recursiveGetChildById("smallicon" .. iter_20_0)

		if var_20_5 then
			var_20_5:setImageClip(iter_20_1.miniIconRect)
		end
	end

	for iter_20_2 = 1, 4 do
		WheelOfDestiny.vesselEnabled[iter_20_2 - 1] = {}

		for iter_20_3, iter_20_4 in pairs(WheelDomainOrder[iter_20_2 - 1]) do
			local var_20_6 = WheelBonus[iter_20_4 - 1]

			if WheelOfDestiny.pointInvested[iter_20_4] >= var_20_6.maxPoints and var_20_6.conviction == "vessel" then
				table.insert(WheelOfDestiny.vesselEnabled[var_20_6.domain - 1], iter_20_4)
				WheelOfDestiny.checkFilledVessels(iter_20_4)
			end
		end
	end

	local var_20_7 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText(var_20_7 - WheelOfDestiny.usedPoints .. " / " .. var_20_7)
	wheelPanel:recursiveGetChildById("fullColorWheel_15"):setVisible(true)
	wheelPanel:recursiveGetChildById("fullColorWheel_16"):setVisible(true)
	wheelPanel:recursiveGetChildById("fullColorWheel_21"):setVisible(true)
	wheelPanel:recursiveGetChildById("fullColorWheel_22"):setVisible(true)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()
	WheelOfDestiny.configureEquippedGems()

	if gemAtelierWindow:isVisible() then
		GemAtelier.showGems()
	end

	if fragmentWindow:isVisible() then
		Workshop.showFragmentList(true, false, true)
	end
end

function onAddMax(arg_21_0)
	local var_21_0 = arg_21_0 and arg_21_0 or WheelOfDestiny.clickIndex

	if var_21_0 == 0 then
		return
	end

	local var_21_1 = WheelBonus[var_21_0 - 1]
	local var_21_2 = WheelOfDestiny.pointInvested[var_21_0]

	if var_21_2 >= var_21_1.maxPoints then
		return
	end

	local var_21_3 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)
	local var_21_4 = math.max(var_21_3 - WheelOfDestiny.usedPoints, 0)

	if var_21_4 == 1 then
		return onAddOne(var_21_0)
	end

	local var_21_5 = math.max(var_21_1.maxPoints, 0)

	if not WheelOfDestiny.canAddPoints(var_21_0, true) then
		return
	end

	WheelOfDestiny.pointInvested[var_21_0] = math.min(var_21_2 + var_21_4, var_21_5)

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(WheelOfDestiny.pointInvested[var_21_0], 0, var_21_1.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(WheelOfDestiny.pointInvested[var_21_0] .. " / " .. var_21_1.maxPoints)
	WheelOfDestiny.configureDedication(var_21_0)
	WheelOfDestiny.configureConviction(var_21_0)
	WheelOfDestiny.insertPoint(var_21_0, WheelOfDestiny.pointInvested[var_21_0])
	WheelOfDestiny.insertUnlockedThe(var_21_0)

	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	local var_21_6 = 0

	for iter_21_0, iter_21_1 in pairs(WheelOfDestiny.pointInvested) do
		var_21_6 = var_21_6 + iter_21_1

		local var_21_7 = WheelBonus[iter_21_0 - 1]

		WheelOfDestiny.passivePoints[var_21_7.domain] = WheelOfDestiny.passivePoints[var_21_7.domain] + iter_21_1
	end

	WheelOfDestiny.usedPoints = var_21_6

	wheelOfDestinyWindow.selection.points:setText(var_21_3 - WheelOfDestiny.usedPoints .. " / " .. var_21_3)
	WheelOfDestiny.checkManagerPointsButtons(var_21_0)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()

	if WheelOfDestiny.changeState == 0 or WheelOfDestiny.changeState == 2 then
		onWheelOfDestinyApply(false, false)
	end

	WheelOfDestiny.checkApplyButton()
end

function onAddOne(arg_22_0)
	local var_22_0 = arg_22_0 and arg_22_0 or WheelOfDestiny.clickIndex

	if var_22_0 == 0 then
		return
	end

	local var_22_1 = WheelBonus[var_22_0 - 1]
	local var_22_2 = WheelOfDestiny.pointInvested[var_22_0]

	if var_22_2 >= var_22_1.maxPoints then
		return
	end

	if WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints) - WheelOfDestiny.usedPoints <= 0 then
		return
	end

	if not WheelOfDestiny.canAddPoints(var_22_0, true) then
		return
	end

	WheelOfDestiny.pointInvested[var_22_0] = var_22_2 + 1

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(WheelOfDestiny.pointInvested[var_22_0], 0, var_22_1.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(WheelOfDestiny.pointInvested[var_22_0] .. " / " .. var_22_1.maxPoints)
	WheelOfDestiny.configureDedication(var_22_0)
	WheelOfDestiny.configureConviction(var_22_0)
	WheelOfDestiny.insertPoint(var_22_0, WheelOfDestiny.pointInvested[var_22_0])
	WheelOfDestiny.insertUnlockedThe(var_22_0)

	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	local var_22_3 = 0

	for iter_22_0, iter_22_1 in pairs(WheelOfDestiny.pointInvested) do
		var_22_3 = var_22_3 + iter_22_1

		local var_22_4 = WheelBonus[iter_22_0 - 1]

		WheelOfDestiny.passivePoints[var_22_4.domain] = WheelOfDestiny.passivePoints[var_22_4.domain] + iter_22_1
	end

	WheelOfDestiny.usedPoints = var_22_3

	local var_22_5 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText(var_22_5 - WheelOfDestiny.usedPoints .. " / " .. var_22_5)
	WheelOfDestiny.checkManagerPointsButtons(var_22_0)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()

	if WheelOfDestiny.changeState == 0 or WheelOfDestiny.changeState == 2 then
		onWheelOfDestinyApply(false, false)
	end

	WheelOfDestiny.checkApplyButton()
end

function onAddCustom(arg_23_0, arg_23_1)
	local var_23_0 = arg_23_0 and arg_23_0 or WheelOfDestiny.clickIndex

	if var_23_0 == 0 then
		return
	end

	local var_23_1 = WheelBonus[var_23_0 - 1]
	local var_23_2 = WheelOfDestiny.pointInvested[var_23_0]

	if var_23_2 >= var_23_1.maxPoints then
		return
	end

	if not WheelOfDestiny.canAddPoints(var_23_0, true) then
		return
	end

	local var_23_3 = math.min(var_23_1.maxPoints, var_23_2 + arg_23_1)

	WheelOfDestiny.pointInvested[var_23_0] = var_23_3

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(WheelOfDestiny.pointInvested[var_23_0], 0, var_23_1.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(WheelOfDestiny.pointInvested[var_23_0] .. " / " .. var_23_1.maxPoints)
	WheelOfDestiny.configureDedication(var_23_0)
	WheelOfDestiny.configureConviction(var_23_0)
	WheelOfDestiny.insertPoint(var_23_0, WheelOfDestiny.pointInvested[var_23_0])
	WheelOfDestiny.insertUnlockedThe(var_23_0)

	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	local var_23_4 = 0

	for iter_23_0, iter_23_1 in pairs(WheelOfDestiny.pointInvested) do
		var_23_4 = var_23_4 + iter_23_1

		local var_23_5 = WheelBonus[iter_23_0 - 1]

		WheelOfDestiny.passivePoints[var_23_5.domain] = WheelOfDestiny.passivePoints[var_23_5.domain] + iter_23_1
	end

	WheelOfDestiny.usedPoints = var_23_4

	local var_23_6 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText(var_23_6 - WheelOfDestiny.usedPoints .. " / " .. var_23_6)
	WheelOfDestiny.checkManagerPointsButtons(var_23_0)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()

	if WheelOfDestiny.changeState == 0 or WheelOfDestiny.changeState == 2 then
		onWheelOfDestinyApply(false, false)
	end

	WheelOfDestiny.checkApplyButton()
end

function onRmvMax(arg_24_0)
	local var_24_0 = arg_24_0 and arg_24_0 or WheelOfDestiny.clickIndex

	if var_24_0 == 0 then
		return
	end

	if WheelOfDestiny.changeState ~= 1 then
		return false
	end

	if WheelOfDestiny.pointInvested[var_24_0] == 0 then
		return
	end

	if not WheelOfDestiny.canRemovePoints(var_24_0) then
		return
	end

	local var_24_1 = WheelBonus[var_24_0 - 1]

	WheelOfDestiny.pointInvested[var_24_0] = 0

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(WheelOfDestiny.pointInvested[var_24_0], 0, var_24_1.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(WheelOfDestiny.pointInvested[var_24_0] .. " / " .. var_24_1.maxPoints)
	WheelOfDestiny.configureDedication(var_24_0)
	WheelOfDestiny.configureConviction(var_24_0)
	WheelOfDestiny.removePoint(var_24_0, WheelOfDestiny.pointInvested[var_24_0])
	WheelOfDestiny.removeUnlockedThe(var_24_0)

	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	local var_24_2 = 0

	for iter_24_0, iter_24_1 in pairs(WheelOfDestiny.pointInvested) do
		var_24_2 = var_24_2 + iter_24_1

		local var_24_3 = WheelBonus[iter_24_0 - 1]

		WheelOfDestiny.passivePoints[var_24_3.domain] = WheelOfDestiny.passivePoints[var_24_3.domain] + iter_24_1
	end

	WheelOfDestiny.usedPoints = var_24_2

	local var_24_4 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText(var_24_4 - WheelOfDestiny.usedPoints .. " / " .. var_24_4)
	WheelOfDestiny.checkManagerPointsButtons(var_24_0)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()
	WheelOfDestiny.checkApplyButton()
end

function onRmvOne(arg_25_0)
	local var_25_0 = arg_25_0 and arg_25_0 or WheelOfDestiny.clickIndex

	if var_25_0 == 0 then
		return
	end

	if not WheelOfDestiny.canRemovePoints(var_25_0) then
		return
	end

	if WheelOfDestiny.changeState ~= 1 then
		return false
	end

	local var_25_1 = WheelOfDestiny.pointInvested[var_25_0]

	if var_25_1 == 0 then
		return
	end

	local var_25_2 = WheelBonus[var_25_0 - 1]

	WheelOfDestiny.pointInvested[var_25_0] = var_25_1 - 1

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(WheelOfDestiny.pointInvested[var_25_0], 0, var_25_2.maxPoints)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(WheelOfDestiny.pointInvested[var_25_0] .. " / " .. var_25_2.maxPoints)
	WheelOfDestiny.configureDedication(var_25_0)
	WheelOfDestiny.configureConviction(var_25_0)
	WheelOfDestiny.removePoint(var_25_0, WheelOfDestiny.pointInvested[var_25_0])
	WheelOfDestiny.removeUnlockedThe(var_25_0)

	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	local var_25_3 = 0

	for iter_25_0, iter_25_1 in pairs(WheelOfDestiny.pointInvested) do
		var_25_3 = var_25_3 + iter_25_1

		local var_25_4 = WheelBonus[iter_25_0 - 1]

		WheelOfDestiny.passivePoints[var_25_4.domain] = WheelOfDestiny.passivePoints[var_25_4.domain] + iter_25_1
	end

	WheelOfDestiny.usedPoints = var_25_3

	local var_25_5 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText(var_25_5 - WheelOfDestiny.usedPoints .. " / " .. var_25_5)
	WheelOfDestiny.checkManagerPointsButtons(var_25_0)
	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	WheelOfDestiny.configurePassives()
	WheelOfDestiny.checkApplyButton()
end

function resetWheel(arg_26_0)
	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	for iter_26_0, iter_26_1 in ipairs(WheelNodes) do
		if WheelOfDestiny.vocationId ~= 0 then
			local var_26_0 = wheelPanel:recursiveGetChildById("icon" .. iter_26_0)
			local var_26_1 = var_26_0:recursiveGetChildById("modIcon" .. iter_26_0)
			local var_26_2 = WheelIcons[WheelOfDestiny.vocationId][iter_26_0]

			var_26_0:setImageSource("/images/game/destiny_wheel/icons-skillwheel-mediumperks")
			var_26_0:setImageClip(var_26_2.iconRect)
			var_26_0:setSize(tosize("30 30"))

			if var_26_1 then
				var_26_1:setVisible(false)
			end
		end

		if WheelButtons[iter_26_0].radius == SMALL_CIRCLE then
			wheelPanel:recursiveGetChildById("fullColorWheel_" .. iter_26_0):setVisible(true)
			wheelPanel:recursiveGetChildById("colorWheel_" .. iter_26_0):setVisible(false)
		else
			wheelPanel:recursiveGetChildById("fullColorWheel_" .. iter_26_0):setVisible(false)
			wheelPanel:recursiveGetChildById("colorWheel_" .. iter_26_0):setVisible(false)
		end

		WheelOfDestiny.pointInvested[iter_26_0] = 0
	end

	for iter_26_2 = 0, 3 do
		WheelOfDestiny.vesselEnabled[iter_26_2] = {}
	end

	WheelOfDestiny.equipedGemBonuses = {}

	WheelOfDestiny.configureDedicationPerk()
	WheelOfDestiny.configureConvictionPerk()
	WheelOfDestiny.configureVessels()
	WheelOfDestiny.configureSummary()
	onWheelOfDestinyApply(false, arg_26_0)
end

function WheelOfDestiny.configureDedication(arg_27_0)
	wheelOfDestinyWindow.selection.tabContent.dedication:setWidth("185")
	wheelOfDestinyWindow.selection.tabContent.dedication:setHeight("29")
	wheelOfDestinyWindow.selection.tabContent.dedication:setText(getDedicationBonus(arg_27_0))
	wheelOfDestinyWindow.selection.tabContent.information:setTooltip(getDedicationTooltip(arg_27_0))

	if WheelOfDestiny.pointInvested[arg_27_0] > 0 then
		wheelOfDestinyWindow.selection.tabContent.dedication:setColor("$var-text-cip-color")
	else
		wheelOfDestinyWindow.selection.tabContent.dedication:setColor("$var-cip-inactive-color")
	end
end

function WheelOfDestiny.configureConviction(arg_28_0)
	local var_28_0 = WheelBonus[arg_28_0 - 1]
	local var_28_1 = getConvictionBonus(arg_28_0)
	local var_28_2 = getConvictionBonusTooltip(arg_28_0)

	if type(var_28_1) == "string" then
		wheelOfDestinyWindow.selection.tabContent.conviction:setTooltip(var_28_2)
		wheelOfDestinyWindow.selection.tabContent.conviction:setText(var_28_1)

		if WheelOfDestiny.pointInvested[arg_28_0] >= var_28_0.maxPoints then
			wheelOfDestinyWindow.selection.tabContent.conviction:setColor("$var-text-cip-color")
		else
			wheelOfDestinyWindow.selection.tabContent.conviction:setColor("$var-cip-inactive-color")
		end
	elseif type(var_28_1) == "table" then
		wheelOfDestinyWindow.selection.tabContent.conviction:setTooltip(var_28_2)
		wheelOfDestinyWindow.selection.tabContent.conviction:setColoredText(var_28_1)
	end
end

function WheelOfDestiny.configureDedicationPerk()
	local var_29_0 = 0
	local var_29_1 = 0
	local var_29_2 = 0
	local var_29_3 = 0
	local var_29_4 = WheelOfDestiny.vocationId

	for iter_29_0, iter_29_1 in pairs(WheelBonus) do
		local var_29_5 = iter_29_0 + 1

		if not WheelOfDestiny.isLit(var_29_5) then
			-- block empty
		else
			local var_29_6 = WheelOfDestiny.pointInvested[var_29_5]
			local var_29_7 = WheelConsts[iter_29_1.dedication]

			if iter_29_1.dedication == "capacity" then
				var_29_2 = var_29_2 + var_29_6 * var_29_7[var_29_4]
			elseif iter_29_1.dedication == "mana" then
				var_29_1 = var_29_1 + var_29_6 * var_29_7[var_29_4]
			elseif iter_29_1.dedication == "health" then
				var_29_0 = var_29_0 + var_29_6 * var_29_7[var_29_4]
			elseif iter_29_1.dedication == "mitigation" then
				var_29_3 = var_29_3 + var_29_6 * var_29_7
			elseif iter_29_1.dedication == "lifemana" then
				var_29_0 = var_29_0 + var_29_6 * var_29_7.life[var_29_4]
				var_29_1 = var_29_1 + var_29_6 * var_29_7.mana[var_29_4]
			end
		end
	end

	for iter_29_2, iter_29_3 in pairs(WheelOfDestiny.equipedGemBonuses) do
		if iter_29_3.bonusID == -1 then
			-- block empty
		else
			local var_29_8 = iter_29_3.supreme and SupremeGemDescription[iter_29_3.bonusID] or RegularGemDescription[iter_29_3.bonusID]

			if not iter_29_3.supreme then
				if var_29_8.type1 == "life" or var_29_8.type2 == "life" then
					var_29_0 = var_29_0 + (getValueByVocation(var_29_8.type1, var_29_8.step) + getValueByVocation(var_29_8.type2, var_29_8.step))
				end

				if var_29_8.type1 == "capacity" or var_29_8.type2 == "capacity" then
					var_29_2 = var_29_2 + (getValueByVocation(var_29_8.type1, var_29_8.step) + getValueByVocation(var_29_8.type2, var_29_8.step))
				end

				if var_29_8.type1 == "mana" or var_29_8.type2 == "mana" then
					var_29_1 = var_29_1 + (getValueByVocation(var_29_8.type1, var_29_8.step) + getValueByVocation(var_29_8.type2, var_29_8.step))
				end
			end
		end
	end

	wheelOfDestinyWindow.dedicationPerks.tabContent.hitPoints.value:setText((var_29_0 > 0 and "+" or "") .. var_29_0)
	wheelOfDestinyWindow.dedicationPerks.tabContent.manaPoints.value:setText((var_29_1 > 0 and "+" or "") .. var_29_1)
	wheelOfDestinyWindow.dedicationPerks.tabContent.capPoints.value:setText((var_29_2 > 0 and "+" or "") .. var_29_2)
	wheelOfDestinyWindow.dedicationPerks.tabContent.mitigationPoints.value:setText(string.format("%.2f%%", var_29_3))
end

function WheelOfDestiny.configureConvictionPerk()
	wheelOfDestinyWindow.convictionPerks.tabContent:destroyChildren()
	wheelOfDestinyWindow.convictionPerks.tabContentScroll:setVisible(false)

	local var_30_0 = getConvictionPerks()

	if #var_30_0 > 8 then
		wheelOfDestinyWindow.convictionPerks.tabContentScroll:setVisible(true)
	end

	for iter_30_0, iter_30_1 in pairs(var_30_0) do
		local var_30_1 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.convictionPerks.tabContent)

		var_30_1.perk:setText(iter_30_1.perk)

		if iter_30_1.stringPoint then
			var_30_1.value:setText(iter_30_1.stringPoint)
		else
			var_30_1.value:setVisible(false)
		end

		if iter_30_1.tooltip then
			var_30_1.info:setTooltip(iter_30_1.tooltip)
		else
			var_30_1.info:setVisible(false)
		end
	end
end

function WheelOfDestiny.configureVessels()
	wheelOfDestinyWindow.vessels.tabContent:destroyChildren()
	wheelOfDestinyWindow.vessels.tabContentScroll:setVisible(false)

	local var_31_0 = getVesselBonus()

	for iter_31_0, iter_31_1 in pairs(var_31_0) do
		local var_31_1 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.vessels.tabContent)

		if not iter_31_1.text then
			iter_31_1.text = "(Unkown)"
		end

		var_31_1.perk:setText(iter_31_1.text)

		if iter_31_1.value == -1 then
			var_31_1.value:setVisible(false)
		end

		if iter_31_1.tooltip then
			var_31_1.info:setVisible(true)
			var_31_1.info:setTooltip(iter_31_1.tooltip)
		end

		local var_31_2 = tostring(iter_31_1.value)

		if not var_31_2:match("[+-I]") then
			if iter_31_1.value and tonumber(iter_31_1.value) < 15 then
				var_31_1.value:setText("+" .. var_31_2 .. "%")
			else
				var_31_1.value:setText("+" .. var_31_2)
			end
		elseif iter_31_1.text:find("RM") then
			var_31_1.value:setText("+" .. var_31_2)
		elseif iter_31_1.bonusType == "augment" or iter_31_1.bonusType == "mitigation" then
			var_31_1.value:setText("+" .. var_31_2 .. "%")
		else
			var_31_1.value:setText(iter_31_1.value)
		end

		if wheelOfDestinyWindow.vessels.tabContentScroll:getMaximum() > 0 then
			wheelOfDestinyWindow.vessels.tabContentScroll:setVisible(true)
		end
	end
end

function WheelOfDestiny.configureSummary()
	if not wheelOfDestinyWindow.summary.tabContent:isVisible() then
		return
	end

	wheelOfDestinyWindow.summary.tabContent:destroyChildren()

	local var_32_0 = 0
	local var_32_1 = 0
	local var_32_2 = 0
	local var_32_3 = 0
	local var_32_4 = WheelOfDestiny.vocationId

	for iter_32_0, iter_32_1 in pairs(WheelBonus) do
		local var_32_5 = iter_32_0 + 1

		if not WheelOfDestiny.isLit(var_32_5) then
			-- block empty
		else
			local var_32_6 = WheelOfDestiny.pointInvested[var_32_5]
			local var_32_7 = WheelConsts[iter_32_1.dedication]

			if iter_32_1.dedication == "capacity" then
				var_32_2 = var_32_2 + var_32_6 * var_32_7[var_32_4]
			elseif iter_32_1.dedication == "mana" then
				var_32_1 = var_32_1 + var_32_6 * var_32_7[var_32_4]
			elseif iter_32_1.dedication == "health" then
				var_32_0 = var_32_0 + var_32_6 * var_32_7[var_32_4]
			elseif iter_32_1.dedication == "mitigation" then
				var_32_3 = var_32_3 + var_32_6 * var_32_7
			elseif iter_32_1.dedication == "lifemana" then
				var_32_0 = var_32_0 + var_32_6 * var_32_7.life[var_32_4]
				var_32_1 = var_32_1 + var_32_6 * var_32_7.mana[var_32_4]
			end
		end
	end

	for iter_32_2, iter_32_3 in pairs(WheelOfDestiny.equipedGemBonuses) do
		if iter_32_3.bonusID == -1 then
			-- block empty
		else
			local var_32_8 = iter_32_3.supreme and SupremeGemDescription[iter_32_3.bonusID] or RegularGemDescription[iter_32_3.bonusID]

			if not iter_32_3.supreme then
				if var_32_8.type1 == "life" or var_32_8.type2 == "life" then
					var_32_0 = var_32_0 + (getValueByVocation(var_32_8.type1, var_32_8.step) + getValueByVocation(var_32_8.type2, var_32_8.step))
				end

				if var_32_8.type1 == "capacity" or var_32_8.type2 == "capacity" then
					var_32_2 = var_32_2 + (getValueByVocation(var_32_8.type1, var_32_8.step) + getValueByVocation(var_32_8.type2, var_32_8.step))
				end

				if var_32_8.type1 == "mana" or var_32_8.type2 == "mana" then
					var_32_1 = var_32_1 + (getValueByVocation(var_32_8.type1, var_32_8.step) + getValueByVocation(var_32_8.type2, var_32_8.step))
				end

				if var_32_8.type1 == "mitigation" or var_32_8.type2 == "mitigation" then
					var_32_3 = var_32_3 + (getValueByVocation(var_32_8.type1, var_32_8.step) + getValueByVocation(var_32_8.type2, var_32_8.step))
				end
			end
		end
	end

	local var_32_9 = 0

	for iter_32_4, iter_32_5 in ipairs(WheelOfDestiny.passivePoints) do
		iter_32_5 = iter_32_5 + (WheelOfDestiny.extraPassivePoints[iter_32_4] or 0)

		if iter_32_5 >= 1000 then
			var_32_9 = var_32_9 + 20
		elseif iter_32_5 >= 500 then
			var_32_9 = var_32_9 + 9
		elseif iter_32_5 >= 250 then
			var_32_9 = var_32_9 + 4
		end
	end

	local var_32_10 = var_32_9 + GemAtelier:getDamageAndHealing()

	if var_32_10 > 0 then
		local var_32_11 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

		var_32_11.perk:setText("Damage and Healing")
		var_32_11.value:setText("+" .. var_32_10)
		var_32_11.info:setVisible(false)
		g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)
	end

	local var_32_12 = {
		"Hit Points",
		"Mana",
		"Capacity",
		"Mitigation Mult.",
		"Life Leech",
		"Mana Leech"
	}
	local var_32_13 = getConvictionPerks()

	for iter_32_6, iter_32_7 in ipairs(var_32_12) do
		local var_32_14 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

		var_32_14.perk:setText(iter_32_7)
		var_32_14.info:setVisible(false)

		if iter_32_7 == "Hit Points" then
			var_32_14.value:setText((var_32_0 > 0 and "+" or "") .. var_32_0)
		elseif iter_32_7 == "Mana" then
			var_32_14.value:setText((var_32_1 > 0 and "+" or "") .. var_32_1)
		elseif iter_32_7 == "Capacity" then
			var_32_14.value:setText((var_32_2 > 0 and "+" or "") .. var_32_2)
		elseif iter_32_7 == "Mitigation Mult." then
			var_32_14.value:setText(string.format("%.2f%%", var_32_3))
			var_32_14.info:setTooltip("Increase your mitigation multiplicatively.")
			var_32_14.info:setVisible(true)
		elseif iter_32_7 == "Life Leech" then
			local var_32_15 = var_32_13[4]

			if not var_32_15 or var_32_15.points == 0 then
				var_32_14:destroy()
			else
				var_32_14.value:setText(var_32_15.stringPoint)
				var_32_14.info:setVisible(false)
			end
		elseif iter_32_7 == "Mana Leech" then
			local var_32_16 = var_32_13[5]

			if not var_32_16 or var_32_16.points == 0 then
				var_32_14:destroy()
			else
				var_32_14.value:setText(var_32_16.stringPoint)
				var_32_14.info:setVisible(false)
			end
		else
			var_32_14:destroy()
		end
	end

	g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)

	local var_32_17 = {
		"special_1",
		"special_2",
		"skill"
	}
	local var_32_18 = false

	for iter_32_8, iter_32_9 in pairs(var_32_17) do
		local var_32_19 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

		if iter_32_9 == "special_1" then
			local var_32_20 = var_32_13[1]

			if not var_32_20 then
				var_32_19:destroy()
			else
				var_32_19.perk:setText(var_32_20.perk)
				var_32_19.value:setVisible(false)
				var_32_19.info:setVisible(true)
				var_32_19.info:setTooltip(var_32_20.tooltip)

				var_32_18 = true
			end
		elseif iter_32_9 == "special_2" then
			local var_32_21 = var_32_13[2]

			if not var_32_21 then
				var_32_19:destroy()
			else
				var_32_19.perk:setText(var_32_21.perk)
				var_32_19.value:setVisible(false)
				var_32_19.info:setVisible(true)
				var_32_19.info:setTooltip(var_32_21.tooltip)

				var_32_18 = true
			end
		elseif iter_32_9 == "skill" then
			local var_32_22 = var_32_13[3]

			if not var_32_22 then
				var_32_19:destroy()
			else
				var_32_19.perk:setText(var_32_22.perk)
				var_32_19.value:setText(var_32_22.stringPoint)
				var_32_19.info:setVisible(true)
				var_32_19.info:setTooltip(var_32_22.tooltip)

				var_32_18 = true
			end
		end
	end

	if var_32_18 then
		g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)
	end

	local var_32_23 = {
		nil,
		nil,
		nil,
		nil,
		nil,
		"spell_1",
		"spell_2",
		"spell_3",
		[9] = "spell_4",
		[10] = "spell_5"
	}
	local var_32_24 = false

	for iter_32_10, iter_32_11 in pairs(var_32_23) do
		local var_32_25 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)
		local var_32_26 = var_32_13[iter_32_10]

		if not var_32_26 then
			var_32_25:destroy()
		else
			var_32_25.perk:setText(var_32_26.perk)
			var_32_25.value:setText(var_32_26.stringPoint)
			var_32_25.info:setTooltip(var_32_26.tooltip)
			var_32_25.info:setVisible(true)

			var_32_24 = true
		end
	end

	local var_32_27 = getVesselBonus()

	for iter_32_12, iter_32_13 in pairs(var_32_27) do
		if iter_32_13.bonusType ~= "augment" then
			-- block empty
		else
			local var_32_28 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

			var_32_28.perk:setText(iter_32_13.text)

			if iter_32_13.value == -1 then
				var_32_28.value:setVisible(false)
			end

			if iter_32_13.tooltip then
				var_32_28.info:setVisible(true)
				var_32_28.info:setTooltip(iter_32_13.tooltip)
			end

			local var_32_29 = tostring(iter_32_13.value)

			if not var_32_29:match("[+-I]") then
				if tonumber(iter_32_13.value) < 15 then
					var_32_28.value:setText("+" .. var_32_29 .. "%")
				else
					var_32_28.value:setText("+" .. var_32_29)
				end
			else
				var_32_28.value:setText(iter_32_13.value)
			end

			var_32_24 = true
		end
	end

	if var_32_24 then
		g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)
	end

	local var_32_30 = "Avatar Of Nature"
	local var_32_31 = "Blessing of the Gr..."
	local var_32_32 = "Blessing of the Grave"
	local var_32_33 = "Blessing of the Gr..."
	local var_32_34 = "Blessing of the Grave"
	local var_32_35 = WheelOfDestiny.vocationId

	if var_32_35 == KNIGHT then
		var_32_30 = "Avatar of Steel"
		var_32_31 = "Executioner's T..."
		var_32_32 = "Executioner's Throw"
		var_32_33 = "Combat Mastery"
		var_32_34 = "Combat Mastery"
	elseif var_32_35 == PALADIN then
		var_32_30 = "Avatar of Light"
		var_32_31 = "Divine Grenade"
		var_32_32 = "Divine Grenade"
		var_32_33 = "Divine Empowerment"
		var_32_34 = "Divine Empowerment"
	elseif var_32_35 == SORCERER then
		var_32_30 = "Avatar of Storm"
		var_32_31 = "Beam Mastery"
		var_32_32 = "Beam Mastery"
		var_32_33 = "Lord of Destruction"
		var_32_34 = "Lord of Destruction"
	elseif var_32_35 == DRUID then
		var_32_30 = "Avatar of Nature"
		var_32_31 = "Blessing of the Gr..."
		var_32_32 = "Blessing of the Grave"
		var_32_33 = "Twin Bursts"
		var_32_34 = "Twin Bursts"
	elseif var_32_35 == MONK then
		var_32_30 = "Avatar of Balance"
		var_32_31 = "Spiritual Outburst"
		var_32_32 = "Spiritual Outburst"
		var_32_33 = "Ascetic"
		var_32_34 = "Ascetic"
	end

	local var_32_36, var_32_37 = getPassiveInfo(4)
	local var_32_38 = WheelOfDestiny.extraPassivePoints[4] or 0
	local var_32_39 = WheelOfDestiny.passivePoints[4] + var_32_38
	local var_32_40 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

	var_32_40.perk:setText(var_32_30)

	if var_32_39 >= 1000 then
		var_32_40.value:setText("Stage 3")
	elseif var_32_39 >= 500 then
		var_32_40.value:setText("Stage 2")
	elseif var_32_39 >= 250 then
		var_32_40.value:setText("Stage 1")
	else
		var_32_40.value:setText("Locked")
	end

	var_32_40.info:setTooltip(var_32_37)

	local var_32_41, var_32_42 = getPassiveInfo(2)
	local var_32_43 = WheelOfDestiny.extraPassivePoints[2] or 0
	local var_32_44 = WheelOfDestiny.passivePoints[2] + var_32_43
	local var_32_45 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

	var_32_45.perk:setText(var_32_31)
	var_32_45.perk:setTooltip(var_32_32)

	if var_32_44 >= 1000 then
		var_32_45.value:setText("Stage 3")
	elseif var_32_44 >= 500 then
		var_32_45.value:setText("Stage 2")
	elseif var_32_44 >= 250 then
		var_32_45.value:setText("Stage 1")
	else
		var_32_45.value:setText("Locked")
	end

	var_32_45.info:setTooltip(var_32_42)

	local var_32_46, var_32_47 = getPassiveInfo(1)
	local var_32_48 = WheelOfDestiny.extraPassivePoints[1] or 0
	local var_32_49 = WheelOfDestiny.passivePoints[1] + var_32_48
	local var_32_50 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

	var_32_50.perk:setText("Gift of Life")

	if var_32_49 >= 1000 then
		var_32_50.value:setText("Stage 3")
	elseif var_32_49 >= 500 then
		var_32_50.value:setText("Stage 2")
	elseif var_32_49 >= 250 then
		var_32_50.value:setText("Stage 1")
	else
		var_32_50.value:setText("Locked")
	end

	var_32_50.info:setTooltip(var_32_47)

	local var_32_51, var_32_52 = getPassiveInfo(3)
	local var_32_53 = WheelOfDestiny.extraPassivePoints[3] or 0
	local var_32_54 = WheelOfDestiny.passivePoints[3] + var_32_53
	local var_32_55 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

	var_32_55.perk:setText(var_32_33)
	var_32_55.perk:setTooltip(var_32_34)

	if var_32_54 >= 1000 then
		var_32_55.value:setText("Stage 3")
	elseif var_32_54 >= 500 then
		var_32_55.value:setText("Stage 2")
	elseif var_32_54 >= 250 then
		var_32_55.value:setText("Stage 1")
	else
		var_32_55.value:setText("Locked")
	end

	var_32_55.info:setTooltip(var_32_52)

	local var_32_56 = getVesselBonus()

	for iter_32_14, iter_32_15 in pairs(var_32_56) do
		if iter_32_15.bonusType ~= "revelation" then
			-- block empty
		else
			local var_32_57 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

			var_32_57.perk:setText(iter_32_15.text)

			if iter_32_15.value == -1 then
				var_32_57.value:setVisible(false)
			end

			if iter_32_15.tooltip then
				var_32_57.info:setVisible(true)
				var_32_57.info:setTooltip(iter_32_15.tooltip)
			end

			local var_32_58 = tostring(iter_32_15.value)

			if not var_32_58:match("[+-I]") then
				if tonumber(iter_32_15.value) < 15 then
					var_32_57.value:setText("+" .. var_32_58 .. "%")
				else
					var_32_57.value:setText("+" .. var_32_58)
				end
			else
				var_32_57.value:setText(iter_32_15.value)
			end
		end
	end

	g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)

	local var_32_59 = false
	local var_32_60 = getVesselBonus()

	for iter_32_16, iter_32_17 in pairs(var_32_60) do
		if iter_32_17.bonusType ~= "defense" then
			-- block empty
		else
			local var_32_61 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)

			var_32_61.perk:setText(iter_32_17.text)

			if iter_32_17.value == -1 then
				var_32_61.value:setVisible(false)
			end

			if iter_32_17.tooltip then
				var_32_61.info:setVisible(true)
				var_32_61.info:setTooltip(iter_32_17.tooltip)
			end

			local var_32_62 = tostring(iter_32_17.value)

			if not var_32_62:match("[+-I]") then
				if tonumber(iter_32_17.value) < 15 then
					var_32_61.value:setText("+" .. var_32_62 .. "%")
				else
					var_32_61.value:setText("+" .. var_32_62)
				end
			else
				var_32_61.value:setText(iter_32_17.value)
			end

			var_32_59 = true
		end
	end

	if var_32_59 then
		g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)
	end

	local var_32_63 = {
		[12] = "vessel.2",
		[14] = "vessel.4",
		[13] = "vessel.3",
		[11] = "vessel.1"
	}
	local var_32_64 = false

	for iter_32_18, iter_32_19 in pairs(var_32_63) do
		local var_32_65 = g_ui.createWidget("PerksPanel", wheelOfDestinyWindow.summary.tabContent)
		local var_32_66 = var_32_13[iter_32_18]

		if not var_32_66 then
			var_32_65:destroy()
		else
			var_32_65.perk:setText(var_32_66.perk)
			var_32_65.value:setText(var_32_66.stringPoint)
			var_32_65.info:setTooltip(var_32_66.tooltip)
			var_32_65.info:setVisible(true)

			var_32_64 = true
		end
	end

	if var_32_64 then
		g_ui.createWidget("HorizontalSeparator", wheelOfDestinyWindow.summary.tabContent)
	end
end

function WheelOfDestiny.create(arg_33_0, arg_33_1, arg_33_2, arg_33_3, arg_33_4, arg_33_5, arg_33_6, arg_33_7, arg_33_8, arg_33_9, arg_33_10, arg_33_11, arg_33_12, arg_33_13)
	WheelOfDestiny.playerId = arg_33_0
	WheelOfDestiny.canView = arg_33_1
	WheelOfDestiny.changeState = arg_33_2
	WheelOfDestiny.vocationId = arg_33_3
	WheelOfDestiny.points = arg_33_4
	WheelOfDestiny.levelPoints = arg_33_4
	WheelOfDestiny.scrollPoints = arg_33_5
	WheelOfDestiny.usedPromotionScrolls = arg_33_7
	WheelOfDestiny.equipedGems = arg_33_8
	WheelOfDestiny.atelierGems = arg_33_9
	WheelOfDestiny.basicModsUpgrade = arg_33_10
	WheelOfDestiny.supremeModsUpgrade = arg_33_11
	WheelOfDestiny.extraGemPoints = 0
	WheelOfDestiny.fromAchievementType = arg_33_12
	WheelOfDestiny.boughtPoints = arg_33_13 or 0
	WheelOfDestiny.passivePoints = table.reserve(4, 0)

	if WheelOfDestiny.vocationId == 0 then
		local var_33_0 = g_game.getLocalPlayer()

		if var_33_0 then
			WheelOfDestiny.vocationId = translateWheelVocation[var_33_0:getVocation()]
		end
	end

	local var_33_1 = {
		15,
		9,
		14,
		3,
		8,
		13,
		2,
		7,
		1,
		16,
		10,
		17,
		4,
		11,
		18,
		5,
		12,
		6,
		22,
		23,
		28,
		24,
		29,
		34,
		30,
		35,
		36,
		21,
		20,
		27,
		19,
		26,
		33,
		25,
		32,
		31
	}

	for iter_33_0, iter_33_1 in pairs(WheelOfDestiny.basicModsUpgrade) do
		if iter_33_1 == 3 then
			WheelOfDestiny.extraGemPoints = WheelOfDestiny.extraGemPoints + 1
		end
	end

	for iter_33_2, iter_33_3 in pairs(WheelOfDestiny.supremeModsUpgrade) do
		if iter_33_3 == 3 then
			WheelOfDestiny.extraGemPoints = WheelOfDestiny.extraGemPoints + 1
		end
	end

	WheelOfDestiny.setupPointsTooltip()

	local var_33_2 = 0

	for iter_33_4, iter_33_5 in pairs(arg_33_6) do
		var_33_2 = var_33_2 + iter_33_5
	end

	WheelOfDestiny.usedPoints = 0

	for iter_33_6, iter_33_7 in pairs(var_33_1) do
		_points = arg_33_6[iter_33_7]

		local var_33_3 = WheelBonus[iter_33_7 - 1]

		WheelOfDestiny.pointInvested[iter_33_7] = 0

		for iter_33_8 = 1, _points do
			WheelOfDestiny.usedPoints = WheelOfDestiny.usedPoints + 1
			WheelOfDestiny.passivePoints[var_33_3.domain] = WheelOfDestiny.passivePoints[var_33_3.domain] + 1
			WheelOfDestiny.pointInvested[iter_33_7] = WheelOfDestiny.pointInvested[iter_33_7] + 1
		end
	end

	local var_33_4 = 0

	for iter_33_9, iter_33_10 in pairs(WheelOfDestiny.pointInvested) do
		var_33_4 = var_33_4 + iter_33_10
	end

	for iter_33_11, iter_33_12 in pairs(WheelOfDestiny.pointInvested) do
		if not WheelOfDestiny.canAddPoints(iter_33_11, true) and iter_33_12 > 0 then
			local var_33_5 = WheelBonus[iter_33_11 - 1]

			WheelOfDestiny.usedPoints = WheelOfDestiny.usedPoints - iter_33_12
			WheelOfDestiny.passivePoints[var_33_5.domain] = WheelOfDestiny.passivePoints[var_33_5.domain] - iter_33_12
			iter_33_12 = 0
		end
	end

	for iter_33_13, iter_33_14 in pairs(WheelOfDestiny.pointInvested) do
		WheelOfDestiny.insertPoint(iter_33_13, iter_33_14)
	end

	for iter_33_15, iter_33_16 in pairs(WheelOfDestiny.pointInvested) do
		if iter_33_16 >= WheelBonus[iter_33_15 - 1].maxPoints then
			WheelOfDestiny.insertUnlockedThe(iter_33_15)
		end
	end

	local function var_33_6(arg_34_0, arg_34_1)
		if arg_34_0 ~= -1 then
			local var_34_0 = arg_34_1[tostring(arg_34_0)]

			if var_34_0 then
				arg_34_1[tostring(arg_34_0)] = var_34_0 + 1
			else
				arg_34_1[tostring(arg_34_0)] = 1
			end
		end
	end

	WheelOfDestiny.basicModCount = {}
	WheelOfDestiny.supremeModCount = {}

	for iter_33_17, iter_33_18 in pairs(WheelOfDestiny.atelierGems) do
		var_33_6(iter_33_18.lesserBonus, WheelOfDestiny.basicModCount)
		var_33_6(iter_33_18.regularBonus, WheelOfDestiny.basicModCount)
		var_33_6(iter_33_18.supremeBonus, WheelOfDestiny.supremeModCount)
	end

	local var_33_7 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	wheelOfDestinyWindow.selection.points:setText("[7]" .. var_33_7 - WheelOfDestiny.usedPoints .. " / " .. var_33_7)

	wheelPanel:recursiveGetChildById("perkIconTopLeft").onClick = function()
		WheelOfDestiny.onWheelPassiveClick(1)
	end
	wheelPanel:recursiveGetChildById("perkIconTopRight").onClick = function()
		WheelOfDestiny.onWheelPassiveClick(2)
	end
	wheelPanel:recursiveGetChildById("perkIconBottomLeft").onClick = function()
		WheelOfDestiny.onWheelPassiveClick(3)
	end
	wheelPanel:recursiveGetChildById("perkIconBottomRight").onClick = function()
		WheelOfDestiny.onWheelPassiveClick(4)
	end

	WheelOfDestiny.onCreate(arg_33_3)
end

function WheelOfDestiny.resetPassiveFocus()
	for iter_39_0 = 1, 4 do
		local var_39_0 = wheelPanel:recursiveGetChildById("selectPassive" .. iter_39_0)

		if var_39_0 then
			var_39_0:setVisible(false)
		end
	end
end

local function var_0_3(arg_40_0)
	local var_40_0 = {
		[GemDomains.GREEN] = {
			gemID = -1
		},
		[GemDomains.RED] = {
			gemID = -1
		},
		[GemDomains.ACQUA] = {
			gemID = -1
		},
		[GemDomains.PURPLE] = {
			gemID = -1
		}
	}
	local var_40_1 = arg_40_0 ~= nil and arg_40_0.equipedGems or WheelOfDestiny.equipedGems

	for iter_40_0, iter_40_1 in pairs(var_40_1) do
		local var_40_2 = GemAtelier.getGemDomainById(iter_40_1)

		if var_40_2 ~= -1 then
			var_40_0[var_40_2].hasGem = true
			var_40_0[var_40_2].gemID = iter_40_1
		end
	end

	return var_40_0
end

local function var_0_4()
	local var_41_0 = {
		[GemDomains.GREEN + 1] = 0,
		[GemDomains.RED + 1] = 0,
		[GemDomains.ACQUA + 1] = 0,
		[GemDomains.PURPLE + 1] = 0
	}

	for iter_41_0, iter_41_1 in pairs(WheelOfDestiny.equipedGems) do
		local var_41_1 = GemAtelier.getGemDomainById(iter_41_1)

		if var_41_1 == -1 then
			break
		end

		var_41_0[var_41_1 + 1] = iter_41_1
	end

	local var_41_2 = {}

	for iter_41_2 in pairs(var_41_0) do
		table.insert(var_41_2, iter_41_2)
	end

	table.sort(var_41_2)

	local var_41_3 = {}

	for iter_41_3, iter_41_4 in ipairs(var_41_2) do
		var_41_3[iter_41_4] = var_41_0[iter_41_4]
	end

	return var_41_3
end

function onWheelOfDestinyApply(arg_42_0, arg_42_1)
	local var_42_0 = var_0_3()

	if not arg_42_1 then
		WheelOfDestiny.currentPreset.equipedGems = var_42_0

		g_game.sendApplyWheelPoints(WheelOfDestiny.pointInvested, var_42_0[GemDomains.GREEN].gemID, var_42_0[GemDomains.RED].gemID, var_42_0[GemDomains.ACQUA].gemID, var_42_0[GemDomains.PURPLE].gemID)
	end

	if arg_42_0 then
		scheduleEvent(function()
			wheelWindow:hide()
			g_client.setInputLockWidget(nil)
		end, 100)
	end
end

function WheelOfDestiny.configurePassives()
	WheelOfDestiny.extraPassivePoints = table.reserve(4, 0)

	for iter_44_0 = 0, 3 do
		local var_44_0 = GemAtelier.getEquipedGem(iter_44_0)
		local var_44_1 = GemAtelier.getFilledVesselCount(iter_44_0)

		if var_44_0 and var_44_0.supremeBonus > 0 and var_44_1 == 3 then
			local var_44_2 = translateVocation(WheelOfDestiny.vocationId)
			local var_44_3 = var_44_0.supremeBonus > 5 and VocationSupremeMods[var_44_2] or FlatSupremeMods

			if var_44_3 then
				local var_44_4 = var_44_3[var_44_0.supremeBonus]

				if var_44_4 and var_44_4.domain then
					local var_44_5 = getBonusValueUpgrade(var_44_0.supremeBonus, var_44_0.gemID, true, true)
					local var_44_6 = WheelOfDestiny.extraPassivePoints[var_44_4.domain + 1] or 0

					WheelOfDestiny.extraPassivePoints[var_44_4.domain + 1] = var_44_5 + var_44_6
				end
			end
		end
	end

	local var_44_7 = "TL"

	for iter_44_1, iter_44_2 in ipairs(WheelOfDestiny.passivePoints) do
		if iter_44_1 == 1 then
			var_44_7 = "TL"
		elseif iter_44_1 == 2 then
			var_44_7 = "TR"
		elseif iter_44_1 == 3 then
			var_44_7 = "BL"
		elseif iter_44_1 == 4 then
			var_44_7 = "BR"
		end

		iter_44_2 = iter_44_2 + (WheelOfDestiny.extraPassivePoints[iter_44_1] or 0)

		local var_44_8 = wheelPanel:recursiveGetChildById("wheelPassive" .. iter_44_1)
		local var_44_9 = wheelPanel:recursiveGetChildById("revelationPerk" .. var_44_7)

		if iter_44_2 < 250 then
			var_44_8:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_largebonus_front0_" .. var_44_7)
			var_44_9:setPercent(math.floor((iter_44_2 - 0) / 250 * 100))
		elseif iter_44_2 < 500 then
			var_44_8:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_largebonus_front1_" .. var_44_7)
			var_44_9:setPercent(math.floor((iter_44_2 - 250) / 250 * 100))
		elseif iter_44_2 < 1000 then
			var_44_8:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_largebonus_front2_" .. var_44_7)
			var_44_9:setPercent(math.floor((iter_44_2 - 500) / 500 * 100))
		else
			var_44_8:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_largebonus_front3_" .. var_44_7)
			var_44_9:setPercent(100)
		end
	end

	WheelOfDestiny.configureRevelationPerks()
end

function WheelOfDestiny.onWheelPassiveClick(arg_45_0)
	if not wheelWindow:recursiveGetChildById("tabContent"):isVisible() then
		wheelWindow:recursiveGetChildById("tabContent"):setVisible(true)
	end

	WheelOfDestiny.resetPassiveFocus()
	wheelPanel:recursiveGetChildById("selectPassive" .. arg_45_0):setVisible(true)

	if WheelOfDestiny.lastSelectedGemVessel then
		WheelOfDestiny.lastSelectedGemVessel:setVisible(false)
	end

	if wheelOfDestinyWindow.selection.gemContent:isVisible() then
		wheelOfDestinyWindow.selection.gemContent:setVisible(false)
		wheelOfDestinyWindow.selection.tabContent:setVisible(true)
	end

	wheelOfDestinyWindow.selection.tabContent.dedicationTitle:setText("Revelation Perk")
	wheelOfDestinyWindow.selection.tabContent.convictionTitle:setText("More details: ")
	wheelOfDestinyWindow.selection.tabContent.convictionTitle:setTextAlign(AlignLeft)
	wheelOfDestinyWindow.selection.tabContent.information:setTooltip("To unlock a Revelation Perk, you need to distribute promotion \npoints in the corresponding domain.\nTo unlock stage 1 of a Revelation Perk, you need 250 promotion \npoints. Stage 2 requires 500 promotion points. As soon as you have \ndistributed 1000 promotion points, stage 3 is unlocked.\nRevelation Mastery, which can be found on some gems, provides \nadditional points to unlock Revelation Perks.\n\nUnlocked Revelation Perks grant a bonus to all damage and \nhealing:\n* Stage 1 grants a bonus of +4 damage and healing\n* Stage 2 increases this bonus to +9\n* Stage 3 increases this bonus to +20")

	local var_45_0 = WheelOfDestiny.passivePoints[arg_45_0]
	local var_45_1 = 250
	local var_45_2 = var_45_0 + (WheelOfDestiny.extraPassivePoints[arg_45_0] or 0)

	if var_45_2 >= 1000 then
		var_45_1 = 1000
	elseif var_45_2 >= 500 then
		var_45_1 = 1000
	elseif var_45_2 >= 250 then
		var_45_1 = 500
	end

	if var_45_2 < 0 then
		var_45_2 = 0
	end

	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setValue(var_45_2, 0, var_45_1)
	wheelOfDestinyWindow.selection.tabContent.dedicationPb:setText(var_45_2 .. " / " .. var_45_1)
	wheelPanel.borderSelectedWheel:setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("addMax"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("addOne"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("rmvMax"):setVisible(false)
	wheelOfDestinyWindow:recursiveGetChildById("rmvOne"):setVisible(false)

	local var_45_3, var_45_4 = getPassiveInfo(arg_45_0)
	local var_45_5 = (WheelDedicationHeight[WheelOfDestiny.vocationId] or {})[arg_45_0] or 0

	wheelOfDestinyWindow.selection.tabContent.dedication:setHeight(var_45_5)
	wheelOfDestinyWindow.selection.tabContent.dedication:setText(var_45_3)
	wheelOfDestinyWindow.selection.tabContent.information1:setTooltip(var_45_4)

	if var_45_2 == 1000 then
		wheelOfDestinyWindow.selection.tabContent.dedication:setColor("$var-text-cip-color")
	else
		wheelOfDestinyWindow.selection.tabContent.dedication:setColor("$var-cip-inactive-color")
	end

	wheelOfDestinyWindow.selection.tabContent.conviction:setText("Locked")
	wheelOfDestinyWindow.selection.tabContent.conviction:setColor("$var-text-cip-color")

	if var_45_2 >= 1000 then
		wheelOfDestinyWindow.selection.tabContent.conviction:setText("Stage 3")
	elseif var_45_2 >= 500 then
		wheelOfDestinyWindow.selection.tabContent.conviction:setText("Stage 2")
	elseif var_45_2 >= 250 then
		wheelOfDestinyWindow.selection.tabContent.conviction:setText("Stage 1")
	end
end

function WheelOfDestiny.configureRevelationPerks()
	local var_46_0 = 0

	for iter_46_0, iter_46_1 in ipairs(WheelOfDestiny.passivePoints) do
		iter_46_1 = iter_46_1 + (WheelOfDestiny.extraPassivePoints[iter_46_0] or 0)

		if iter_46_1 >= 1000 then
			var_46_0 = var_46_0 + 20
		elseif iter_46_1 >= 500 then
			var_46_0 = var_46_0 + 9
		elseif iter_46_1 >= 250 then
			var_46_0 = var_46_0 + 4
		end
	end

	if var_46_0 > 0 then
		wheelOfDestinyWindow.revelationPerks.tabContent.damage.value:setText("+" .. var_46_0)
	end

	local var_46_1, var_46_2 = getPassiveInfo(1)
	local var_46_3 = WheelOfDestiny.passivePoints[1] + (WheelOfDestiny.extraPassivePoints[1] or 0)

	wheelOfDestinyWindow.revelationPerks.tabContent.spell2.value:setText("Locked")

	if var_46_3 >= 1000 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell2.value:setText("Stage 3")
	elseif var_46_3 >= 500 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell2.value:setText("Stage 2")
	elseif var_46_3 >= 250 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell2.value:setText("Stage 1")
	end

	wheelOfDestinyWindow.revelationPerks.tabContent.infoSpell2:setTooltip(var_46_2)

	local var_46_4 = "Avatar Of Nature"
	local var_46_5 = "Blessing of the Gr..."
	local var_46_6 = "Blessing of the Grave"
	local var_46_7 = "Blessing of the Gr..."
	local var_46_8 = "Blessing of the Grave"
	local var_46_9 = WheelOfDestiny.vocationId

	if var_46_9 == KNIGHT then
		var_46_4 = "Avatar of Steel"
		var_46_5 = "Executioner's Throw"
		var_46_6 = "Executioner's Throw"
		var_46_7 = "Combat Mastery"
		var_46_8 = "Combat Mastery"
	elseif var_46_9 == PALADIN then
		var_46_4 = "Avatar of Light"
		var_46_5 = "Divine Grenade"
		var_46_6 = "Divine Grenade"
		var_46_7 = "Divine Empowerment"
		var_46_8 = "Divine Empowerment"
	elseif var_46_9 == SORCERER then
		var_46_4 = "Avatar of Storm"
		var_46_5 = "Beam Mastery"
		var_46_6 = "Beam Mastery"
		var_46_7 = "Lord of Destruction"
		var_46_8 = "Lord of Destruction"
	elseif var_46_9 == DRUID then
		var_46_4 = "Avatar of Nature"
		var_46_5 = "Blessing of the Gr..."
		var_46_6 = "Blessing of the Grave"
		var_46_7 = "Twin Bursts"
		var_46_8 = "Twin Bursts"
	elseif var_46_9 == MONK then
		var_46_4 = "Avatar of Balance"
		var_46_5 = "Spiritual Outburst"
		var_46_6 = "Spiritual Outburst"
		var_46_7 = "Ascetic"
		var_46_8 = "Ascetic"
	end

	local var_46_10, var_46_11 = getPassiveInfo(4)
	local var_46_12 = WheelOfDestiny.passivePoints[4] + (WheelOfDestiny.extraPassivePoints[4] or 0)

	wheelOfDestinyWindow.revelationPerks.tabContent.avatar.perk1:setText(var_46_4)
	wheelOfDestinyWindow.revelationPerks.tabContent.avatar.value:setText("Locked")

	if var_46_12 >= 1000 then
		wheelOfDestinyWindow.revelationPerks.tabContent.avatar.value:setText("Stage 3")
	elseif var_46_12 >= 500 then
		wheelOfDestinyWindow.revelationPerks.tabContent.avatar.value:setText("Stage 2")
	elseif var_46_12 >= 250 then
		wheelOfDestinyWindow.revelationPerks.tabContent.avatar.value:setText("Stage 1")
	end

	wheelOfDestinyWindow.revelationPerks.tabContent.infoAvatar:setTooltip(var_46_11)

	local var_46_13, var_46_14 = getPassiveInfo(2)
	local var_46_15 = WheelOfDestiny.passivePoints[2] + (WheelOfDestiny.extraPassivePoints[2] or 0)

	wheelOfDestinyWindow.revelationPerks.tabContent.spell1.perk2:setText(var_46_5)
	wheelOfDestinyWindow.revelationPerks.tabContent.spell1.perk2:setTooltip(var_46_6)
	wheelOfDestinyWindow.revelationPerks.tabContent.spell1.value:setText("Locked")

	if var_46_15 >= 1000 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell1.value:setText("Stage 3")
	elseif var_46_15 >= 500 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell1.value:setText("Stage 2")
	elseif var_46_15 >= 250 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell1.value:setText("Stage 1")
	end

	wheelOfDestinyWindow.revelationPerks.tabContent.infoSpell1:setTooltip(var_46_14)

	local var_46_16, var_46_17 = getPassiveInfo(3)
	local var_46_18 = WheelOfDestiny.passivePoints[3] + (WheelOfDestiny.extraPassivePoints[3] or 0)

	wheelOfDestinyWindow.revelationPerks.tabContent.spell3.perk4:setText(var_46_7)
	wheelOfDestinyWindow.revelationPerks.tabContent.spell3.perk4:setTooltip(var_46_8)
	wheelOfDestinyWindow.revelationPerks.tabContent.spell3.value:setText("Locked")

	if var_46_18 >= 1000 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell3.value:setText("Stage 3")
	elseif var_46_18 >= 500 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell3.value:setText("Stage 2")
	elseif var_46_18 >= 250 then
		wheelOfDestinyWindow.revelationPerks.tabContent.spell3.value:setText("Stage 1")
	end

	wheelOfDestinyWindow.revelationPerks.tabContent.infoSpell3:setTooltip(var_46_17)
end

local function var_0_5(arg_47_0)
	for iter_47_0, iter_47_1 in pairs(WheelOfDestiny.internalPreset) do
		if iter_47_1.presetName == arg_47_0 then
			return false
		end
	end

	return #arg_47_0 > 1
end

function WheelOfDestiny.showNewPreset(arg_48_0)
	wheelWindow:hide()
	newPresetWindow:show()
	g_client.setInputLockWidget(newPresetWindow)

	if not arg_48_0 then
		selectedNewPresetRadio:selectWidget(newPresetWindow.contentPanel.import)
	else
		selectedNewPresetRadio:selectWidget(newPresetWindow.contentPanel.useEmpty)
	end

	newPresetWindow.contentPanel.presetName:clearText()
	newPresetWindow.contentPanel.presetCode:clearText()
	newPresetWindow.contentPanel.copyPreset:setText(string.format("Copy preset '%s'", WheelOfDestiny.currentPreset.presetName))
end

function WheelOfDestiny.onImportConfig(arg_49_0)
	if not arg_49_0 or arg_49_0 == "" then
		return {}
	end

	if not base64.isValidBase64(arg_49_0) then
		g_logger.error(string.format("[WheelOfDestiny.onImportConfig]: Invalid base64 string: %s", arg_49_0))

		return {}
	end

	local var_49_0 = base64.decode(arg_49_0)
	local var_49_1 = string.unpack_custom("I2", var_49_0)
	local var_49_2 = {}
	local var_49_3 = {}
	local var_49_4 = 3
	local var_49_5 = 0

	while var_49_4 <= #var_49_0 do
		local var_49_6 = string.unpack_custom("I1", var_49_0:sub(var_49_4, var_49_4))

		table.insert(var_49_2, var_49_6)

		var_49_5 = var_49_5 + var_49_6
		var_49_4 = var_49_4 + 1

		if var_49_4 >= 39 then
			break
		end
	end

	while var_49_4 <= #var_49_0 do
		local var_49_7 = string.unpack_custom("I1", var_49_0:sub(var_49_4, var_49_4))

		table.insert(var_49_3, var_49_7)

		var_49_4 = var_49_4 + 1
	end

	if var_49_1 < var_49_5 or #var_49_2 ~= 36 or #var_49_3 ~= 4 then
		return {}
	end

	return {
		maxPoints = var_49_1,
		usedPoints = var_49_5,
		pointInvested = var_49_2,
		equipedGems = var_49_3
	}
end

function WheelOfDestiny.doExportCode()
	if exportCodeWindow then
		exportCodeWindow:destroy()
	end

	wheelWindow:hide()

	local function var_50_0()
		if exportCodeWindow then
			exportCodeWindow:destroy()

			exportCodeWindow = nil
		end

		wheelWindow:show()
		WheelOfDestiny.onExportConfig()

		return true
	end

	local function var_50_1()
		if exportCodeWindow then
			exportCodeWindow:destroy()

			exportCodeWindow = nil
		end

		wheelWindow:show()

		return false
	end

	exportCodeWindow = displayGeneralBox("Copy to Clipboard", tr("Copy export code or URL of the planner to clipboard."), {
		{
			text = tr("Code"),
			callback = var_50_0
		},
		{
			disabled = true,
			text = tr("URL")
		},
		{
			text = tr("Cancel"),
			callback = var_50_1
		}
	}, confirm, deny)
end

function WheelOfDestiny.onExportConfig()
	local var_53_0 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)
	local var_53_1 = WheelOfDestiny.pointInvested or {}

	if not WheelOfDestiny.equipedGems then
		local var_53_2 = {}
	end

	local var_53_3 = {}
	local var_53_4 = string.pack_custom("I2", var_53_0)

	if not var_53_4 or var_53_4 == "" then
		return ""
	end

	table.insert(var_53_3, var_53_4)

	for iter_53_0, iter_53_1 in ipairs(var_53_1) do
		local var_53_5 = string.pack_custom("I1", iter_53_1)

		if var_53_5 and var_53_5 ~= "" then
			table.insert(var_53_3, var_53_5)
		end
	end

	local var_53_6 = var_0_3()

	for iter_53_2, iter_53_3 in pairs(var_53_6) do
		local var_53_7 = string.pack_custom("I1", iter_53_3.gemID < 0 and 0 or iter_53_3.gemID)

		if var_53_7 and var_53_7 ~= "" then
			table.insert(var_53_3, var_53_7)
		end
	end

	local var_53_8 = table.concat(var_53_3)

	if not var_53_8 or var_53_8 == "" then
		return ""
	end

	local var_53_9 = base64.encode(var_53_8)
	local var_53_10 = string.format("%s%s", getVocationSt(WheelOfDestiny.vocationId), var_53_9)

	g_window.setClipboardText(var_53_10)
end

function WheelOfDestiny.getExportCode(arg_54_0)
	if not arg_54_0 or table.empty(arg_54_0) then
		return ""
	end

	local var_54_0 = arg_54_0.availablePoints
	local var_54_1 = arg_54_0.pointInvested or {}

	if not arg_54_0.equipedGems then
		local var_54_2 = {}
	end

	local var_54_3 = {}
	local var_54_4 = string.pack_custom("I2", var_54_0)

	if not var_54_4 or var_54_4 == "" then
		return ""
	end

	table.insert(var_54_3, var_54_4)

	for iter_54_0, iter_54_1 in ipairs(var_54_1) do
		local var_54_5 = string.pack_custom("I1", iter_54_1)

		if var_54_5 and var_54_5 ~= "" then
			table.insert(var_54_3, var_54_5)
		end
	end

	local var_54_6 = var_0_3(arg_54_0)

	for iter_54_2, iter_54_3 in pairs(var_54_6) do
		local var_54_7 = string.pack_custom("I1", iter_54_3.gemID < 0 and 0 or iter_54_3.gemID)

		if var_54_7 and var_54_7 ~= "" then
			table.insert(var_54_3, var_54_7)
		end
	end

	local var_54_8 = table.concat(var_54_3)

	if not var_54_8 or var_54_8 == "" then
		return ""
	end

	local var_54_9 = base64.encode(var_54_8)
	local var_54_10 = translateWheelVocation(LoadedPlayer:getVocation())

	return string.format("%s%s", getVocationSt(var_54_10), var_54_9)
end

function WheelOfDestiny.onCancelConfig()
	wheelWindow:show(true)
	g_client.setInputLockWidget(wheelWindow)
	newPresetWindow:hide()
end

function WheelOfDestiny.validadeImportCode(arg_56_0)
	if not arg_56_0 or #arg_56_0 < 3 then
		return "Export code does not match a valid Wheel of Destiny."
	end

	local var_56_0 = tonumber(arg_56_0:sub(1, 2)) or 0
	local var_56_1 = arg_56_0:sub(3)

	if getVocationSt(var_56_0) ~= getVocationSt(vocation) then
		return "Export code does not match the character's vocation."
	end

	if not base64.isValidBase64(var_56_1) or table.empty(WheelOfDestiny.onImportConfig(var_56_1)) then
		return "Export code does not match a valid Wheel of Destiny."
	end

	return ""
end

function WheelOfDestiny.onEditCode(arg_57_0)
	selectedNewPresetRadio:selectWidget(newPresetWindow.contentPanel.import)

	local var_57_0 = WheelOfDestiny.validadeImportCode(arg_57_0)

	if not string.empty(var_57_0) then
		newPresetWindow.contentPanel.importTooltip:setVisible(true)
		newPresetWindow.contentPanel.importTooltip:setTooltip(var_57_0)
		newPresetWindow.contentPanel.ok:setEnabled(false)

		return
	end

	newPresetWindow.contentPanel.importTooltip:setVisible(false)
	newPresetWindow.contentPanel.ok:setEnabled(var_0_5(newPresetWindow.contentPanel.presetName:getText()))
end

function WheelOfDestiny.onEditName(arg_58_0)
	newPresetWindow.contentPanel.presetNameTooltip:setVisible(not var_0_5(arg_58_0))

	local var_58_0 = var_0_5(arg_58_0)
	local var_58_1 = string.empty(WheelOfDestiny.validadeImportCode(newPresetWindow.contentPanel.presetCode:getText()))

	if selectedNewPresetRadio:getSelectedWidget() == newPresetWindow.contentPanel.import then
		newPresetWindow.contentPanel.ok:setEnabled(var_58_0 and var_58_1)

		return
	end

	newPresetWindow.contentPanel.ok:setEnabled(var_58_0)
end

function WheelOfDestiny.onNewPresetSelectionChange()
	local var_59_0 = selectedNewPresetRadio:getSelectedWidget()

	if not var_59_0 then
		return true
	end

	local var_59_1 = newPresetWindow.contentPanel.presetName:getText()
	local var_59_2 = var_0_5(var_59_1)

	if var_59_0 == newPresetWindow.contentPanel.import then
		local var_59_3 = newPresetWindow.contentPanel.presetCode:getText()
		local var_59_4 = string.empty(WheelOfDestiny.validadeImportCode(var_59_3))

		newPresetWindow.contentPanel.ok:setEnabled(var_59_2 and var_59_4)

		return
	end

	newPresetWindow.contentPanel.ok:setEnabled(var_59_2)
end

function WheelOfDestiny.onConfirmCreatePreset()
	local var_60_0 = selectedNewPresetRadio:getSelectedWidget()

	if not var_60_0 then
		return true
	end

	local var_60_1 = newPresetWindow.contentPanel.presetName:getText()

	if not var_0_5(var_60_1) then
		return
	end

	local var_60_2

	if var_60_0 == newPresetWindow.contentPanel.import then
		local var_60_3 = newPresetWindow.contentPanel.presetCode:getText()
		local var_60_4 = tonumber(var_60_3:sub(1, 2)) or 0

		if getVocationSt(var_60_4) ~= getVocationSt(vocation) then
			return
		end

		local var_60_5 = var_60_3:sub(3)
		local var_60_6 = WheelOfDestiny.onImportConfig(var_60_5)

		if table.empty(var_60_6) then
			return
		end

		var_60_2 = {
			presetName = var_60_1,
			availablePoints = var_60_6.maxPoints,
			usedPoints = var_60_6.usedPoints,
			pointInvested = var_60_6.pointInvested,
			equipedGems = var_60_6.equipedGems
		}
	elseif var_60_0 == newPresetWindow.contentPanel.copyPreset then
		var_60_2 = table.copy(WheelOfDestiny.currentPreset)
		var_60_2.presetName = var_60_1
	elseif var_60_0 == newPresetWindow.contentPanel.useEmpty then
		local var_60_7 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

		var_60_2 = {
			usedPoints = 0,
			presetName = var_60_1,
			availablePoints = var_60_7,
			pointInvested = table.reserve(36, 0),
			equipedGems = table.reserve(4, 0)
		}
	else
		return
	end

	wheelWindow:show(true)
	newPresetWindow:hide()
	WheelOfDestiny.createPreset(var_60_1, var_60_2)
	WheelOfDestiny.configurePresets()
	g_client.setInputLockWidget(wheelWindow)
end

function WheelOfDestiny.createPreset(arg_61_0, arg_61_1)
	WheelOfDestiny.currentPreset = arg_61_1

	table.insert(WheelOfDestiny.internalPreset, arg_61_1)
end

function WheelOfDestiny.changePresetName(arg_62_0)
	for iter_62_0, iter_62_1 in pairs(WheelOfDestiny.internalPreset) do
		if iter_62_1.presetName == WheelOfDestiny.currentPreset.presetName then
			iter_62_1.presetName = arg_62_0
		end
	end
end

function WheelOfDestiny.onRenamePreset()
	wheelWindow:hide()
	renamePresetWindow:show()
	renamePresetWindow.contentPanel.presetName:setText(WheelOfDestiny.currentPreset.presetName)
	g_client.setInputLockWidget(renamePresetWindow)
end

function WheelOfDestiny.onPresetNameChange(arg_64_0)
	local var_64_0 = var_0_5(arg_64_0)
	local var_64_1 = selectedNewPresetRadio:getSelectedWidget()

	renamePresetWindow.contentPanel.presetNameTooltip:setVisible(not var_64_0)
	renamePresetWindow.contentPanel.ok:setEnabled(var_64_0)
end

function WheelOfDestiny.onConfirmRenamePreset(arg_65_0)
	if arg_65_0 then
		renamePresetWindow:hide()
		wheelWindow:show(true)
		g_client.setInputLockWidget(wheelWindow)

		return
	end

	local var_65_0 = renamePresetWindow.contentPanel.presetName:getText()

	if not var_0_5(var_65_0) then
		return
	end

	WheelOfDestiny.changePresetName(var_65_0)

	WheelOfDestiny.currentPreset.presetName = var_65_0

	renamePresetWindow:hide()
	wheelWindow:show(true)
	WheelOfDestiny.configurePresets()
	g_client.setInputLockWidget(wheelWindow)
end

function WheelOfDestiny.onDeletePreset()
	if deletePresetWindow then
		deletePresetWindow:destroy()
	end

	wheelWindow:hide()

	local function var_66_0()
		deletePresetWindow:destroy()

		deletePresetWindow = nil

		wheelWindow:show(true)
		g_client.setInputLockWidget(wheelWindow)
	end

	local function var_66_1()
		WheelOfDestiny.deletePreset()
		wheelWindow:show(true)
		deletePresetWindow:destroy()

		deletePresetWindow = nil

		WheelOfDestiny.configurePresets()
		g_client.setInputLockWidget(wheelWindow)
	end

	local var_66_2 = string.format("Do you really  want to delete the preset '%s'?", WheelOfDestiny.currentPreset.presetName)

	deletePresetWindow = displayGeneralBox("Delete Preset", var_66_2, {
		{
			text = "Yes",
			callback = var_66_1
		},
		{
			text = "No",
			callback = var_66_0
		}
	})

	g_client.setInputLockWidget(deletePresetWindow)
end

function WheelOfDestiny.deletePreset()
	local var_69_0 = WheelOfDestiny.currentPreset

	for iter_69_0, iter_69_1 in pairs(WheelOfDestiny.internalPreset) do
		if iter_69_1.presetName == var_69_0.presetName then
			table.remove(WheelOfDestiny.internalPreset, iter_69_0)

			break
		end
	end

	WheelOfDestiny.currentPreset = WheelOfDestiny.internalPreset[1]
end

function WheelOfDestiny.configurePresets()
	local var_70_0 = wheelWindow:recursiveGetChildById("presetList")

	if not var_70_0 or not var_70_0:isVisible() then
		return
	end

	var_70_0:destroyChildren()

	function var_70_0.onChildFocusChange(arg_71_0, arg_71_1, arg_71_2)
		WheelOfDestiny.onPreparePresetClick(arg_71_0, arg_71_1, arg_71_2)
	end

	table.sort(WheelOfDestiny.internalPreset, function(arg_72_0, arg_72_1)
		return arg_72_0.presetName:lower() < arg_72_1.presetName:lower()
	end)

	for iter_70_0, iter_70_1 in pairs(WheelOfDestiny.internalPreset) do
		local var_70_1 = g_ui.createWidget("PresetLabel", var_70_0)

		var_70_1.name:setText(iter_70_1.presetName)
		var_70_1.points:setText(iter_70_1.availablePoints - iter_70_1.usedPoints)
		var_70_1:setBackgroundColor(iter_70_0 % 2 == 0 and "#484848" or "#414141")

		var_70_1.presetData = iter_70_1

		if WheelOfDestiny.currentPreset.presetName == iter_70_1.presetName then
			var_70_0:focusChild(var_70_1)
		end
	end

	wheelWindow:recursiveGetChildById("deletePreset"):setEnabled(#WheelOfDestiny.internalPreset > 1)
end

function WheelOfDestiny.onPreparePresetClick(arg_73_0, arg_73_1, arg_73_2)
	if not arg_73_2 then
		WheelOfDestiny.onPresetClick(arg_73_0, arg_73_1, arg_73_2)

		return
	end

	local var_73_0 = arg_73_2.presetData.pointInvested or {}

	if table.compare(var_73_0, WheelOfDestiny.pointInvested) then
		WheelOfDestiny.onPresetClick(arg_73_0, arg_73_1, arg_73_2)

		return
	end

	if checkSavePresetWindow then
		checkSavePresetWindow:destroy()
	end

	wheelWindow:hide()

	local function var_73_1()
		if checkSavePresetWindow then
			checkSavePresetWindow:destroy()

			checkSavePresetWindow = nil
		end

		wheelWindow:show(true)
		g_client.setInputLockWidget(wheelWindow)
		onWheelOfDestinyApply(false, false)
		WheelOfDestiny.updateCurrentPreset()

		return true
	end

	local function var_73_2()
		if checkSavePresetWindow then
			checkSavePresetWindow:destroy()

			checkSavePresetWindow = nil
		end

		wheelWindow:show(true)
		g_client.setInputLockWidget(wheelWindow)
		WheelOfDestiny.onPresetClick(arg_73_0, arg_73_1, arg_73_2)

		return false
	end

	local var_73_3 = string.format("You have not saved the changes you made to preset '%s'.\nDo you want to save your current changes and active the preset?", WheelOfDestiny.currentPreset.presetName)

	checkSavePresetWindow = displayGeneralBox("Save?", var_73_3, {
		{
			text = "Yes",
			callback = var_73_1
		},
		{
			text = "No",
			callback = var_73_2
		}
	})

	g_client.setInputLockWidget(checkSavePresetWindow)
end

function WheelOfDestiny.onPresetClick(arg_76_0, arg_76_1, arg_76_2)
	if arg_76_2 then
		local var_76_0 = arg_76_0:getChildIndex(arg_76_2)

		arg_76_2:setBackgroundColor(var_76_0 % 2 == 0 and "#484848" or "#414141")
		arg_76_2.name:setColor("#c0c0c0")
		arg_76_2.points:setColor("#c0c0c0")
	end

	local var_76_1 = g_game.getLocalPlayer()

	if var_76_1 and not var_76_1:isInProtectionZone() then
		local var_76_2 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("managePresetsButton")

		toggleTabBarButtons("informationButton")
		var_76_2:setEnabled(false)

		return
	end

	arg_76_1.name:setColor("#f4f4f4")
	arg_76_1.points:setColor("#f4f4f4")

	WheelOfDestiny.currentPreset = arg_76_1.presetData

	wheelWindow:recursiveGetChildById("presetLabel"):setText(string.format("Current Preset: %s", arg_76_1.presetData.presetName))

	wheelWindow:recursiveGetChildById("hotCopy").onClick = function()
		WheelOfDestiny.onExportConfig()
	end

	local var_76_3 = wheelWindow:recursiveGetChildById("manage")

	var_76_3.applyPresetChanges:setEnabled(false)
	var_76_3.renamePreset:setEnabled(true)
	wheelWindow:recursiveGetChildById("deletePreset"):setEnabled(#WheelOfDestiny.internalPreset > 1)

	local var_76_4 = table.copy(WheelOfDestiny.currentPreset.pointInvested)

	resetWheel(true)

	WheelOfDestiny.currentPreset.pointInvested = var_76_4

	local var_76_5 = arg_76_1.presetData.availablePoints - (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	WheelOfDestiny.create(WheelOfDestiny.playerId, WheelOfDestiny.canView, WheelOfDestiny.changeState, WheelOfDestiny.vocationId, var_76_5, WheelOfDestiny.scrollPoints, arg_76_1.presetData.pointInvested, WheelOfDestiny.usedPromotionScrolls, arg_76_1.presetData.equipedGems, WheelOfDestiny.atelierGems, WheelOfDestiny.basicModsUpgrade, WheelOfDestiny.supremeModsUpgrade, WheelOfDestiny.fromAchievementType, WheelOfDestiny.boughtPoints)
end

function WheelOfDestiny.determinateCurrentPreset()
	local var_78_0 = var_0_4()

	for iter_78_0, iter_78_1 in pairs(WheelOfDestiny.internalPreset) do
		local var_78_1 = iter_78_1.pointInvested
		local var_78_2 = iter_78_1.equipedGems

		if table.compare(var_78_1, WheelOfDestiny.pointInvested) and table.compare(var_78_2, var_78_0) then
			WheelOfDestiny.currentPreset = iter_78_1

			wheelWindow:recursiveGetChildById("presetLabel"):setText(string.format("Current Preset: %s", iter_78_1.presetName))

			wheelWindow:recursiveGetChildById("hotCopy").onClick = function()
				WheelOfDestiny.onExportConfig()
			end

			return
		end
	end
end

function WheelOfDestiny.updateCurrentPreset()
	if not WheelOfDestiny.currentPreset then
		return
	end

	WheelOfDestiny.currentPreset.pointInvested = WheelOfDestiny.pointInvested
	WheelOfDestiny.currentPreset.equipedGems = var_0_4()
	WheelOfDestiny.currentPreset.usedPoints = WheelOfDestiny.usedPoints

	local var_80_0 = WheelOfDestiny.points + (WheelOfDestiny.extraGemPoints + WheelOfDestiny.scrollPoints)

	WheelOfDestiny.currentPreset.availablePoints = var_80_0
	WheelOfDestiny.currentPreset.extraGemPoints = WheelOfDestiny.extraGemPoints
	WheelOfDestiny.currentPreset.presetName = WheelOfDestiny.currentPreset.presetName or "Default-Preset"

	for iter_80_0, iter_80_1 in pairs(WheelOfDestiny.internalPreset) do
		if iter_80_1.presetName == WheelOfDestiny.currentPreset.presetName then
			WheelOfDestiny.internalPreset[iter_80_0] = WheelOfDestiny.currentPreset

			break
		end
	end

	WheelOfDestiny.configurePresets()
end

function WheelOfDestiny.checkApplyButton()
	local var_81_0 = WheelOfDestiny.currentPreset.pointInvested or {}
	local var_81_1 = table.compare(var_81_0, WheelOfDestiny.pointInvested)
	local var_81_2 = wheelWindow:recursiveGetChildById("manage")

	var_81_2.applyPresetChanges:setEnabled(not var_81_1)
	var_81_2.renamePreset:setEnabled(var_81_1)

	local var_81_3 = wheelWindow:recursiveGetChildById("close")
	local var_81_4 = wheelWindow:recursiveGetChildById("ok")

	var_81_3:setText(var_81_1 and "Close" or "Cancel")
	var_81_4:setEnabled(not var_81_1)
end

function WheelOfDestiny.loadWheelPresets()
	WheelOfDestiny.externalPreset = {}
	WheelOfDestiny.internalPreset = {}

	if not LoadedPlayer:isLoaded() then
		return true
	end

	local var_82_0 = {
		presets = {
			{
				name = "Default-Preset",
				exportString = var_0_2[translateWheelVocation(LoadedPlayer:getVocation())]
			}
		}
	}
	local var_82_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/wheelOfDestiny.json"

	if g_resources.fileExists(var_82_1) then
		local var_82_2, var_82_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_82_1))
		end)

		if not var_82_2 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_82_3)
		end

		if var_82_3.presets == nil or #var_82_3.presets == 0 then
			WheelOfDestiny.externalPreset = var_82_0
		else
			WheelOfDestiny.externalPreset = var_82_3
		end
	else
		WheelOfDestiny.externalPreset = var_82_0
	end

	WheelOfDestiny.generateInternalPreset()
end

function WheelOfDestiny.generateInternalPreset()
	for iter_84_0, iter_84_1 in pairs(WheelOfDestiny.externalPreset.presets) do
		local var_84_0 = iter_84_1.exportString
		local var_84_1 = tonumber(var_84_0:sub(1, 2)) or 0
		local var_84_2 = getVocationSt(var_84_1)
		local var_84_3 = var_84_0:sub(3)
		local var_84_4 = WheelOfDestiny.onImportConfig(var_84_3)

		if table.empty(var_84_4) or var_84_2 ~= getVocationSt(vocation) then
			table.remove(WheelOfDestiny.externalPreset.presets, iter_84_0)
		else
			table.insert(WheelOfDestiny.internalPreset, {
				presetName = iter_84_1.name,
				availablePoints = var_84_4.maxPoints,
				usedPoints = var_84_4.usedPoints,
				pointInvested = var_84_4.pointInvested,
				equipedGems = var_84_4.equipedGems
			})
		end
	end
end

function WheelOfDestiny.saveWheelPresets()
	if not LoadedPlayer:isLoaded() then
		return true
	end

	local var_85_0 = {
		presets = {}
	}

	for iter_85_0, iter_85_1 in pairs(WheelOfDestiny.internalPreset) do
		local var_85_1 = WheelOfDestiny.getExportCode(iter_85_1)

		if not string.empty(var_85_1) and #var_85_1 < 10 then
			var_85_1 = var_0_2[translateWheelVocation(LoadedPlayer:getVocation())]
		end

		if not string.empty(var_85_1) then
			table.insert(var_85_0.presets, {
				exportString = var_85_1,
				name = iter_85_1.presetName
			})
		end
	end

	local var_85_2 = "/characterdata/" .. LoadedPlayer:getId() .. "/wheelOfDestiny.json"
	local var_85_3, var_85_4 = pcall(function()
		return json.encode(var_85_0, 2)
	end)

	if not var_85_3 then
		return g_logger.error("Error while saving wheel of destiny data. Data won't be saved. Details: " .. var_85_4)
	end

	if var_85_4:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_85_2, var_85_4)
end

function WheelOfDestiny.configureEquippedGems()
	for iter_87_0 = 0, 3 do
		local var_87_0 = GemAtelier.getEquipedGem(iter_87_0)
		local var_87_1 = wheelPanel:recursiveGetChildById("socketBackground" .. iter_87_0)
		local var_87_2 = wheelPanel:recursiveGetChildById("gemSocket" .. iter_87_0)
		local var_87_3 = var_87_2:recursiveGetChildById("gemIcon" .. iter_87_0)
		local var_87_4 = GemAtelier.getFilledVesselCount(iter_87_0)
		local var_87_5 = var_87_4 == 0 and "backdrop_skillwheel_largebonus_socketdisabled_" .. iter_87_0 or "backdrop_skillwheel_largebonus_socketenabled_" .. iter_87_0

		var_87_1:setImageSource("/images/game/destiny_wheel/" .. var_87_5)

		local var_87_6 = var_87_4 > 0

		var_87_2:setVisible(var_87_6)

		if var_87_6 then
			local var_87_7 = 442

			if var_87_0 and var_87_4 == var_87_0.gemType + 1 then
				var_87_7 = 34
			end

			local var_87_8 = var_87_7 + 102 * iter_87_0
			local var_87_9 = 34 * math.max(0, var_87_4 - 1)

			var_87_2:setImageClip(var_87_8 + var_87_9 .. " 0 34 34")
		end

		var_87_2:setVisible(true)
		var_87_3:setVisible(var_87_0 ~= nil)

		if var_87_0 then
			local var_87_10 = var_87_0.gemType * 32
			local var_87_11 = var_87_0.gemDomain * 96
			local var_87_12 = (WheelOfDestiny.vocationId - 1) * 384 + var_87_11 + var_87_10

			var_87_3:setImageClip(var_87_12 .. " 0 32 32")
			var_87_2:setImageSource("/images/game/destiny_wheel/icons-skillwheel-sockets")
			var_87_2:setVisible(true)

			if not var_87_6 then
				var_87_2:setImageClip("0 0 34 34")
			end
		else
			var_87_2:setImageSource("/images/game/destiny_wheel/backdrop_skillwheel_socket_inactive.png")
			var_87_2:setImageClip("0 0 34 34")
		end
	end
end

function WheelOfDestiny.onGemVesselClick(arg_88_0)
	if WheelOfDestiny.lastSelectedGemVessel then
		WheelOfDestiny.lastSelectedGemVessel:setVisible(false)
	end

	WheelOfDestiny.resetPassiveFocus()
	wheelPanel.borderSelectedWheel:setVisible(false)

	local var_88_0 = wheelPanel:recursiveGetChildById("selectVessel" .. arg_88_0)

	WheelOfDestiny.lastSelectedGemVessel = var_88_0

	WheelOfDestiny.lastSelectedGemVessel:setVisible(true)
	wheelOfDestinyWindow.selection.tabContent:setVisible(false)
	wheelOfDestinyWindow.selection.gemContent:setVisible(true)

	local var_88_1 = GemAtelier.getFilledVesselCount(arg_88_0)
	local var_88_2 = GemAtelier.getEquipedGem(arg_88_0)

	if not var_88_2 then
		wheelOfDestinyWindow.selection.gemContent.gemName:setText("Vessel contains no gem")
	end

	local var_88_3 = {
		"I",
		"II",
		"III"
	}
	local var_88_4 = "Sealed"

	if var_88_1 == 1 then
		var_88_4 = "Dormant"
	elseif var_88_1 == 2 then
		var_88_4 = "Awakened"
	elseif var_88_1 == 3 then
		var_88_4 = "Radiant"
	end

	wheelOfDestinyWindow.selection.gemContent.sealedInfo:setText(tr("%s Vessel (VR %s)", var_88_4, var_88_1 == 0 and "0" or var_88_3[var_88_1]))
	wheelOfDestinyWindow.selection.gemContent.VRBonus:setText("")
	wheelOfDestinyWindow.selection.gemContent.modification0:setText("")
	wheelOfDestinyWindow.selection.gemContent.modification1:setText("")
	wheelOfDestinyWindow.selection.gemContent.modification2:setText("")

	if var_88_2 then
		local var_88_5 = GemVocations[WheelOfDestiny.vocationId][var_88_2.gemType].name:gsub(" %(x 0%)", "")
		local var_88_6 = 0
		local var_88_7
		local var_88_8
		local var_88_9 = "(Unkown)"

		if var_88_2.gemType == 0 then
			local var_88_10 = {}
			local var_88_11

			var_88_11, var_88_6 = Workshop.getGemInformationByBonus(var_88_2.lesserBonus, false, var_88_2.gemID, 0)

			setStringColor(var_88_10, var_88_11, var_88_1 >= 1 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification0:setColoredText(var_88_10)
		elseif var_88_2.gemType == 1 then
			local var_88_12 = {}
			local var_88_13

			var_88_13, var_88_6 = Workshop.getGemInformationByBonus(var_88_2.lesserBonus, false, var_88_2.gemID, 0)

			setStringColor(var_88_12, var_88_13, var_88_1 >= 1 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification0:setColoredText(var_88_12)

			local var_88_14 = {}
			local var_88_15

			var_88_15, var_88_7 = Workshop.getGemInformationByBonus(var_88_2.regularBonus, false, var_88_2.gemID, 1)

			setStringColor(var_88_14, var_88_15, var_88_1 >= 2 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification1:setColoredText(var_88_14)
		elseif var_88_2.gemType == 2 then
			local var_88_16 = {}
			local var_88_17

			var_88_17, var_88_6 = Workshop.getGemInformationByBonus(var_88_2.lesserBonus, false, var_88_2.gemID, 0)

			setStringColor(var_88_16, var_88_17, var_88_1 >= 1 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification0:setColoredText(var_88_16)

			local var_88_18 = {}
			local var_88_19

			var_88_19, var_88_7 = Workshop.getGemInformationByBonus(var_88_2.regularBonus, false, var_88_2.gemID, 1)

			setStringColor(var_88_18, var_88_19, var_88_1 >= 2 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification1:setColoredText(var_88_18)

			local var_88_20 = {}
			local var_88_21

			var_88_21, var_88_8 = Workshop.getGemInformationByBonus(var_88_2.supremeBonus, true, var_88_2.gemID, 2)

			setStringColor(var_88_20, var_88_21, var_88_1 == 3 and "#c0c0c0" or "#707070")
			wheelOfDestinyWindow.selection.gemContent.modification2:setColoredText(var_88_20)
		end

		local var_88_22 = {}
		local var_88_23 = {
			[0] = 1,
			2,
			3
		}
		local var_88_24 = "#707070"

		if var_88_23[var_88_2.gemType] and var_88_1 >= var_88_23[var_88_2.gemType] then
			var_88_24 = "#c0c0c0"
		end

		setStringColor(var_88_22, tr("+%s Damage and Healing", var_88_2.gemType == 2 and 2 or 1), var_88_24)
		wheelOfDestinyWindow.selection.gemContent.VRBonus:setColoredText(var_88_22)

		local var_88_25 = {
			[0] = "?",
			"?",
			"?",
			"?"
		}
		local var_88_26 = {}

		setStringColor(var_88_26, var_88_5 .. " ", "$var-text-cip-color")

		if var_88_2 then
			setStringColor(var_88_26, var_88_25[var_88_6], "white")

			if var_88_2.gemType >= 1 then
				setStringColor(var_88_26, var_88_25[var_88_7], "white")
			end

			if var_88_2.gemType >= 2 then
				setStringColor(var_88_26, var_88_25[var_88_8], "white")
			end
		end

		wheelOfDestinyWindow.selection.gemContent.gemName:setColoredText(var_88_26)
	end
end

function WheelOfDestiny.onChangeGemButton(arg_89_0)
	if wheelOfDestinyWindow:isVisible() then
		wheelOfDestinyWindow:hide()
	end

	local var_89_0 = wheelWindow.optionsTabBar:getChildById("wheelMenu")
	local var_89_1 = wheelWindow.optionsTabBar:getChildById("gemMenu")

	var_89_0:setChecked(false)
	var_89_1:setChecked(true)
	gemAtelierWindow:show(true)
	var_89_0:setChecked(false)
	var_89_1:setChecked(true)

	local var_89_2 = WheelOfDestiny.lastSelectedGemVessel and WheelOfDestiny.lastSelectedGemVessel:getId():gsub("selectVessel", "") or 0
	local var_89_3 = GemAtelier.getEquipedGem(tonumber(var_89_2))

	if var_89_3 then
		GemAtelier.redirectToGem(var_89_3)
	else
		GemAtelier.resetFields()
		GemAtelier.showGems(true)
	end
end

function WheelOfDestiny.setupPointsTooltip()
	local var_90_0 = tr(WheelPointTooltip, WheelOfDestiny.levelPoints, WheelOfDestiny.extraGemPoints, WheelOfDestiny.scrollPoints)

	if WheelOfDestiny.scrollPoints > 0 then
		var_90_0 = var_90_0 .. "\nYou have received bonus promotion points by using the following items: "

		for iter_90_0, iter_90_1 in pairs(WheelOfDestiny.usedPromotionScrolls) do
			local var_90_1 = Item.create(iter_90_0):getMarketData()

			if var_90_1 then
				var_90_0 = var_90_0 .. "\n" .. string.format("%s (%s points)", var_90_1.name, iter_90_1)
			end
		end
	end

	if WheelOfDestiny.fromAchievementType and WheelOfDestiny.fromAchievementType > 0 then
		var_90_0 = var_90_0 .. "\nYou were rewarded 10 bonus promotion points for earning the achievement \"Path of Insight\"."
	end

	if WheelOfDestiny.boughtPoints and WheelOfDestiny.boughtPoints > 0 then
		var_90_0 = var_90_0 .. string.format("\nYou purchased %d bonus promotion point(s) in the Hunting Task Shop.", WheelOfDestiny.boughtPoints)
	end

	wheelOfDestinyWindow.selection.pointsDesc:setTooltip(var_90_0)
	wheelOfDestinyWindow.selection.points:setTooltip(var_90_0)
end

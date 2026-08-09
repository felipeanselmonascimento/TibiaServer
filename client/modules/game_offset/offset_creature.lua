local var_0_0 = OffsetEditor

function var_0_0.initCreatureTab()
	var_0_0.ui.creature = {
		tab = g_ui.createWidget("OffsetCreatureTab")
	}

	local var_1_0 = var_0_0.ui.creature.tab

	var_0_0.ui.creature.typeId = var_1_0:recursiveGetChildById("creatureTypeId")
	var_0_0.ui.creature.drawX = var_1_0:recursiveGetChildById("creatureDrawX")
	var_0_0.ui.creature.drawY = var_1_0:recursiveGetChildById("creatureDrawY")
	var_0_0.ui.creature.animX = var_1_0:recursiveGetChildById("creatureAnimX")
	var_0_0.ui.creature.animY = var_1_0:recursiveGetChildById("creatureAnimY")
	var_0_0.ui.creature.markTarget = var_1_0:recursiveGetChildById("creatureMarkTarget")
	var_0_0.ui.creature.circleTarget = var_1_0:recursiveGetChildById("creatureCircleTarget")
	var_0_0.ui.creature.collision = var_1_0:recursiveGetChildById("creatureCollision")
	var_0_0.ui.creature.drawFade = var_1_0:recursiveGetChildById("creatureDrawFade")
	var_0_0.ui.creature.targetCustom = var_1_0:recursiveGetChildById("creatureTargetCustom")
	var_0_0.ui.creature.targetScale = var_1_0:recursiveGetChildById("creatureTargetScale")
	var_0_0.ui.creature.targetOffX = var_1_0:recursiveGetChildById("creatureTargetOffX")
	var_0_0.ui.creature.targetOffY = var_1_0:recursiveGetChildById("creatureTargetOffY")
	var_0_0.ui.creature.status = var_1_0:recursiveGetChildById("creatureStatus")
	var_0_0.ui.creature.preview = var_1_0:recursiveGetChildById("creaturePreview")
	var_0_0.ui.creature.list = var_1_0:recursiveGetChildById("creatureList")
	var_0_0.ui.creature.searchBox = var_1_0:recursiveGetChildById("creatureSearchBox")
	var_0_0.currentOutfitIdx = #var_0_0.outfitTypes > 0 and 1 or 0
end

function var_0_0.getCurrentOutfitType()
	if #var_0_0.allOutfitIds == 0 or var_0_0.currentOutfitIdx < 1 or var_0_0.currentOutfitIdx > #var_0_0.allOutfitIds then
		return nil
	end

	return var_0_0.allOutfitIds[var_0_0.currentOutfitIdx]
end

function var_0_0.getCurrentOutfitData()
	local var_3_0 = var_0_0.getCurrentOutfitType()

	if not var_3_0 then
		return nil
	end

	return var_0_0.outfitIndex[var_3_0]
end

function var_0_0.getOrCreateOutfitData(arg_4_0)
	if not arg_4_0 then
		return nil
	end

	if not var_0_0.outfitIndex[arg_4_0] then
		var_0_0.outfitIndex[arg_4_0] = {
			type = arg_4_0
		}

		if not var_0_0.outfitTypes then
			var_0_0.outfitTypes = {}
		end

		table.insert(var_0_0.outfitTypes, arg_4_0)
		table.sort(var_0_0.outfitTypes)
	end

	return var_0_0.outfitIndex[arg_4_0]
end

function var_0_0.refreshCreatureList(arg_5_0)
	if not var_0_0.ui.creature or not var_0_0.ui.creature.list then
		return
	end

	var_0_0.populateList(var_0_0.ui.creature.list, var_0_0.allOutfitIds, var_0_0.currentOutfitIdx, function(arg_6_0)
		var_0_0.currentOutfitIdx = arg_6_0

		var_0_0.refreshCreatureFields()
	end, arg_5_0 or var_0_0.ui.creature.searchBox and var_0_0.ui.creature.searchBox:getText() or "", var_0_0.outfitIndex)
end

function var_0_0.updateCreaturePreview()
	if not var_0_0.ui.creature or not var_0_0.ui.creature.preview then
		return
	end

	local var_7_0 = var_0_0.getCurrentOutfitType()

	if var_7_0 then
		var_0_0.ui.creature.preview:setOutfitId(var_7_0)
	end
end

function var_0_0.applyCreaturePreview()
	local var_8_0 = var_0_0.getCurrentOutfitType()

	if not var_8_0 then
		return
	end

	local var_8_1 = g_game.getLocalPlayer()

	if not var_8_1 then
		return
	end

	local var_8_2 = var_8_1:getOutfit() or {}

	if var_8_2.type ~= var_8_0 then
		var_8_2.type = var_8_0

		var_8_1:setOutfit(var_8_2)
	end
end

function var_0_0.refreshCreatureFields()
	var_0_0.editing = true

	local var_9_0 = var_0_0.getCurrentOutfitType()
	local var_9_1 = var_9_0 and var_0_0.outfitIndex[var_9_0] or nil
	local var_9_2 = var_9_1 ~= nil

	var_0_0.ui.creature.typeId:setText(var_9_0 and tostring(var_9_0) or "")
	var_0_0.ui.creature.drawX:setValue(var_9_1 and var_9_1.draw and var_9_1.draw.x or 0)
	var_0_0.ui.creature.drawY:setValue(var_9_1 and var_9_1.draw and var_9_1.draw.y or 0)
	var_0_0.ui.creature.animX:setValue(var_9_1 and var_9_1.animated and var_9_1.animated.x or 0)
	var_0_0.ui.creature.animY:setValue(var_9_1 and var_9_1.animated and var_9_1.animated.y or 0)
	var_0_0.ui.creature.markTarget:setChecked(var_9_1 and var_9_1.marktarget == true or false)
	var_0_0.ui.creature.circleTarget:setChecked(var_9_1 and var_9_1.circletarget == true or false)
	var_0_0.ui.creature.collision:setValue(var_9_1 and var_9_1.collision or 0)
	var_0_0.ui.creature.drawFade:setChecked(var_9_1 and var_9_1.drawfade == true or false)
	var_0_0.ui.creature.targetCustom:setText(var_9_1 and var_9_1.targetcustom or "")
	var_0_0.ui.creature.targetScale:setText(tostring(var_9_1 and var_9_1.targetscale or 0))
	var_0_0.ui.creature.targetOffX:setValue(var_9_1 and var_9_1.targetoffset and var_9_1.targetoffset.x or 0)
	var_0_0.ui.creature.targetOffY:setValue(var_9_1 and var_9_1.targetoffset and var_9_1.targetoffset.y or 0)

	if var_9_0 then
		local var_9_3 = var_9_2 and "Outfit %d (%d/%d) *" or "Outfit %d (%d/%d)"

		var_0_0.ui.creature.status:setText(string.format(var_9_3, var_9_0, var_0_0.currentOutfitIdx, #var_0_0.allOutfitIds))
	else
		var_0_0.ui.creature.status:setText(#var_0_0.allOutfitIds == 0 and "No outfits in dat" or "No outfit selected")
	end

	var_0_0.updateCreaturePreview()

	var_0_0.editing = false
end

function var_0_0.shiftCreatureId(arg_10_0)
	if #var_0_0.allOutfitIds == 0 then
		return
	end

	var_0_0.currentOutfitIdx = var_0_0.currentOutfitIdx + arg_10_0

	if var_0_0.currentOutfitIdx > #var_0_0.allOutfitIds then
		var_0_0.currentOutfitIdx = 1
	end

	if var_0_0.currentOutfitIdx < 1 then
		var_0_0.currentOutfitIdx = #var_0_0.allOutfitIds
	end

	var_0_0.refreshCreatureList()
	var_0_0.refreshCreatureFields()
end

function var_0_0.adjustCreatureDrawOffset(arg_11_0, arg_11_1)
	local var_11_0 = var_0_0.getCurrentOutfitType()

	if not var_11_0 then
		return
	end

	local var_11_1 = var_0_0.outfitIndex[var_11_0] or var_0_0.getOrCreateOutfitData(var_11_0)

	if not var_11_1.draw then
		var_11_1.draw = {
			y = 0,
			x = 0
		}
	end

	var_11_1.draw[arg_11_0] = var_11_1.draw[arg_11_0] + arg_11_1

	var_0_0.applyCreatureOffset(var_11_1)
	var_0_0.markDirty()
	var_0_0.refreshCreatureFields()
end

local function var_0_1(arg_12_0)
	for iter_12_0, iter_12_1 in ipairs(var_0_0.allOutfitIds) do
		if iter_12_1 == arg_12_0 then
			return iter_12_0
		end
	end

	return nil
end

function var_0_0.useCurrentOutfit()
	local var_13_0 = g_game.getLocalPlayer()

	if not var_13_0 then
		return
	end

	local var_13_1 = var_13_0:getOutfit()

	if not var_13_1 or not var_13_1.type or var_13_1.type <= 0 then
		return
	end

	local var_13_2 = var_0_1(var_13_1.type)

	if var_13_2 then
		var_0_0.currentOutfitIdx = var_13_2
	end

	var_0_0.refreshCreatureList()
	var_0_0.refreshCreatureFields()
end

function var_0_0.addCreatureOffset()
	local var_14_0 = var_0_0.toNumber(var_0_0.ui.creature.typeId:getText())

	if not var_14_0 or var_14_0 <= 0 then
		return
	end

	local var_14_1 = math.floor(var_14_0)
	local var_14_2 = var_0_1(var_14_1)

	if var_14_2 then
		var_0_0.currentOutfitIdx = var_14_2
	end

	var_0_0.getOrCreateOutfitData(var_14_1)
	var_0_0.markDirty()
	var_0_0.refreshCreatureList()
	var_0_0.refreshCreatureFields()
end

function var_0_0.removeCreatureOffset()
	local var_15_0 = var_0_0.getCurrentOutfitType()

	if not var_15_0 or not var_0_0.outfitIndex[var_15_0] then
		return
	end

	var_0_0.outfitIndex[var_15_0] = nil

	for iter_15_0, iter_15_1 in ipairs(var_0_0.outfitTypes) do
		if iter_15_1 == var_15_0 then
			table.remove(var_0_0.outfitTypes, iter_15_0)

			break
		end
	end

	var_0_0.markDirty()
	var_0_0.refreshCreatureList()
	var_0_0.refreshCreatureFields()
end

function var_0_0.resetCreatureOffset()
	local var_16_0 = var_0_0.getCurrentOutfitType()

	if not var_16_0 or not var_0_0.outfitIndex[var_16_0] then
		return
	end

	var_0_0.outfitIndex[var_16_0] = {
		type = var_16_0,
		draw = {
			y = 0,
			x = 0
		}
	}

	var_0_0.applyCreatureOffset(var_0_0.outfitIndex[var_16_0])
	var_0_0.markDirty()
	var_0_0.refreshCreatureFields()
end

function var_0_0.copyCreatureOffset()
	local var_17_0 = var_0_0.getCurrentOutfitData()

	if not var_17_0 then
		return
	end

	var_0_0.clipboard = var_0_0.deepCopy(var_17_0)
	var_0_0.clipboard.type = nil

	g_logger.info("[game_offset] Copied offset from outfit " .. tostring(var_17_0.type))
end

function var_0_0.pasteCreatureOffset()
	if not var_0_0.clipboard then
		return
	end

	local var_18_0 = var_0_0.getCurrentOutfitType()

	if not var_18_0 then
		return
	end

	local var_18_1 = var_0_0.deepCopy(var_0_0.clipboard)

	var_18_1.type = var_18_0
	var_0_0.outfitIndex[var_18_0] = var_18_1

	if not var_0_0.outfitTypes then
		var_0_0.outfitTypes = {}
	end

	local var_18_2 = false

	for iter_18_0, iter_18_1 in ipairs(var_0_0.outfitTypes) do
		if iter_18_1 == var_18_0 then
			var_18_2 = true

			break
		end
	end

	if not var_18_2 then
		table.insert(var_0_0.outfitTypes, var_18_0)
		table.sort(var_0_0.outfitTypes)
	end

	var_0_0.applyCreatureOffset(var_18_1)
	var_0_0.markDirty()
	var_0_0.refreshCreatureList()
	var_0_0.refreshCreatureFields()
end

function var_0_0.updateCreatureField(arg_19_0, arg_19_1)
	if var_0_0.editing then
		return
	end

	local var_19_0 = var_0_0.getCurrentOutfitType()

	if not var_19_0 then
		return
	end

	local var_19_1 = var_0_0.outfitIndex[var_19_0] or var_0_0.getOrCreateOutfitData(var_19_0)

	if arg_19_0 == "drawX" then
		local var_19_2 = var_0_0.toNumber(arg_19_1)

		if not var_19_2 then
			return
		end

		if not var_19_1.draw then
			var_19_1.draw = {
				y = 0,
				x = 0
			}
		end

		var_19_1.draw.x = math.floor(var_19_2)
	elseif arg_19_0 == "drawY" then
		local var_19_3 = var_0_0.toNumber(arg_19_1)

		if not var_19_3 then
			return
		end

		if not var_19_1.draw then
			var_19_1.draw = {
				y = 0,
				x = 0
			}
		end

		var_19_1.draw.y = math.floor(var_19_3)
	elseif arg_19_0 == "animX" then
		local var_19_4 = var_0_0.toNumber(arg_19_1)

		if not var_19_4 then
			return
		end

		if not var_19_1.animated then
			var_19_1.animated = {
				y = 0,
				x = 0
			}
		end

		var_19_1.animated.x = math.floor(var_19_4)
	elseif arg_19_0 == "animY" then
		local var_19_5 = var_0_0.toNumber(arg_19_1)

		if not var_19_5 then
			return
		end

		if not var_19_1.animated then
			var_19_1.animated = {
				y = 0,
				x = 0
			}
		end

		var_19_1.animated.y = math.floor(var_19_5)
	elseif arg_19_0 == "markTarget" then
		var_19_1.marktarget = arg_19_1
	elseif arg_19_0 == "circleTarget" then
		var_19_1.circletarget = arg_19_1
	elseif arg_19_0 == "collision" then
		local var_19_6 = var_0_0.toNumber(arg_19_1)

		if not var_19_6 then
			return
		end

		var_19_1.collision = math.floor(var_19_6)
	elseif arg_19_0 == "drawFade" then
		var_19_1.drawfade = arg_19_1
	elseif arg_19_0 == "targetCustom" then
		var_19_1.targetcustom = arg_19_1 ~= "" and arg_19_1 or nil
	elseif arg_19_0 == "targetScale" then
		local var_19_7 = var_0_0.toNumber(arg_19_1)

		if not var_19_7 then
			return
		end

		var_19_1.targetscale = var_19_7
	elseif arg_19_0 == "targetOffX" then
		local var_19_8 = var_0_0.toNumber(arg_19_1)

		if not var_19_8 then
			return
		end

		if not var_19_1.targetoffset then
			var_19_1.targetoffset = {
				y = 0,
				x = 0
			}
		end

		var_19_1.targetoffset.x = math.floor(var_19_8)
	elseif arg_19_0 == "targetOffY" then
		local var_19_9 = var_0_0.toNumber(arg_19_1)

		if not var_19_9 then
			return
		end

		if not var_19_1.targetoffset then
			var_19_1.targetoffset = {
				y = 0,
				x = 0
			}
		end

		var_19_1.targetoffset.y = math.floor(var_19_9)
	end

	var_0_0.applyCreatureOffset(var_19_1)
	var_0_0.markDirty()
end

function onCreatureTypeIdChange(arg_20_0)
	if var_0_0.editing then
		return
	end

	local var_20_0 = var_0_0.toNumber(arg_20_0)

	if not var_20_0 or var_20_0 <= 0 then
		return
	end

	local var_20_1 = math.floor(var_20_0)
	local var_20_2 = var_0_1(var_20_1)

	if var_20_2 then
		var_0_0.currentOutfitIdx = var_20_2

		var_0_0.refreshCreatureList()
		var_0_0.refreshCreatureFields()
	end
end

function onCreatureSearch(arg_21_0)
	var_0_0.refreshCreatureList(arg_21_0)
end

function onCreatureDrawXChange(arg_22_0)
	var_0_0.updateCreatureField("drawX", arg_22_0)
end

function onCreatureDrawYChange(arg_23_0)
	var_0_0.updateCreatureField("drawY", arg_23_0)
end

function onCreatureAnimXChange(arg_24_0)
	var_0_0.updateCreatureField("animX", arg_24_0)
end

function onCreatureAnimYChange(arg_25_0)
	var_0_0.updateCreatureField("animY", arg_25_0)
end

function onCreatureMarkTargetChange(arg_26_0)
	var_0_0.updateCreatureField("markTarget", arg_26_0)
end

function onCreatureCircleTargetChange(arg_27_0)
	var_0_0.updateCreatureField("circleTarget", arg_27_0)
end

function onCreatureCollisionChange(arg_28_0)
	var_0_0.updateCreatureField("collision", arg_28_0)
end

function onCreatureDrawFadeChange(arg_29_0)
	var_0_0.updateCreatureField("drawFade", arg_29_0)
end

function onCreatureTargetCustomChange(arg_30_0)
	var_0_0.updateCreatureField("targetCustom", arg_30_0)
end

function onCreatureTargetScaleChange(arg_31_0)
	var_0_0.updateCreatureField("targetScale", arg_31_0)
end

function onCreatureTargetOffXChange(arg_32_0)
	var_0_0.updateCreatureField("targetOffX", arg_32_0)
end

function onCreatureTargetOffYChange(arg_33_0)
	var_0_0.updateCreatureField("targetOffY", arg_33_0)
end

function addCreatureOffset()
	var_0_0.addCreatureOffset()
end

function removeCreatureOffset()
	var_0_0.removeCreatureOffset()
end

function resetCreatureOffset()
	var_0_0.resetCreatureOffset()
end

function useCurrentOutfit()
	var_0_0.useCurrentOutfit()
end

function copyCreatureOffset()
	var_0_0.copyCreatureOffset()
end

function pasteCreatureOffset()
	var_0_0.pasteCreatureOffset()
end

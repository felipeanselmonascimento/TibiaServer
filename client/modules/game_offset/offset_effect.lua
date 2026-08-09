local var_0_0 = OffsetEditor

function var_0_0.initEffectTab()
	var_0_0.ui.effect = {
		tab = g_ui.createWidget("OffsetEffectTab")
	}

	local var_1_0 = var_0_0.ui.effect.tab

	var_0_0.ui.effect.typeId = var_1_0:recursiveGetChildById("effectTypeId")
	var_0_0.ui.effect.drawX = var_1_0:recursiveGetChildById("effectDrawX")
	var_0_0.ui.effect.drawY = var_1_0:recursiveGetChildById("effectDrawY")
	var_0_0.ui.effect.interval = var_1_0:recursiveGetChildById("effectInterval")
	var_0_0.ui.effect.intervalEdit = var_1_0:recursiveGetChildById("effectIntervalEdit")
	var_0_0.ui.effect.status = var_1_0:recursiveGetChildById("effectStatus")
	var_0_0.ui.effect.list = var_1_0:recursiveGetChildById("effectList")
	var_0_0.ui.effect.searchBox = var_1_0:recursiveGetChildById("effectSearchBox")
	var_0_0.currentEffectIdx = #var_0_0.effectTypes > 0 and 1 or 0
end

function var_0_0.getCurrentEffectType()
	if #var_0_0.allEffectIds == 0 or var_0_0.currentEffectIdx < 1 or var_0_0.currentEffectIdx > #var_0_0.allEffectIds then
		return nil
	end

	return var_0_0.allEffectIds[var_0_0.currentEffectIdx]
end

function var_0_0.getCurrentEffectData()
	local var_3_0 = var_0_0.getCurrentEffectType()

	if not var_3_0 then
		return nil
	end

	return var_0_0.effectIndex[var_3_0]
end

function var_0_0.refreshEffectList(arg_4_0)
	if not var_0_0.ui.effect or not var_0_0.ui.effect.list then
		return
	end

	var_0_0.populateList(var_0_0.ui.effect.list, var_0_0.allEffectIds, var_0_0.currentEffectIdx, function(arg_5_0)
		var_0_0.currentEffectIdx = arg_5_0

		var_0_0.refreshEffectFields()
	end, arg_4_0 or var_0_0.ui.effect.searchBox and var_0_0.ui.effect.searchBox:getText() or "", var_0_0.effectIndex)
end

function var_0_0.refreshEffectFields()
	var_0_0.editing = true

	local var_6_0 = var_0_0.getCurrentEffectData()

	if var_6_0 then
		var_0_0.ui.effect.typeId:setText(tostring(var_6_0.type))
		var_0_0.ui.effect.drawX:setValue(var_6_0.draw and var_6_0.draw.x or 0)
		var_0_0.ui.effect.drawY:setValue(var_6_0.draw and var_6_0.draw.y or 0)
		var_0_0.ui.effect.status:setText(string.format("Effect %d (%d/%d)", var_6_0.type, var_0_0.currentEffectIdx, #var_0_0.allEffectIds))
	else
		local var_6_1 = var_0_0.getCurrentEffectType()

		var_0_0.ui.effect.typeId:setText(var_6_1 and tostring(var_6_1) or "")
		var_0_0.ui.effect.drawX:setValue(0)
		var_0_0.ui.effect.drawY:setValue(0)
		var_0_0.ui.effect.status:setText(var_6_1 and string.format("Effect %d (%d/%d)", var_6_1, var_0_0.currentEffectIdx, #var_0_0.allEffectIds) or #var_0_0.allEffectIds == 0 and "No effects in dat" or "No effect selected")
	end

	var_0_0.ui.effect.interval:setValue(var_0_0.state.effectInterval)
	var_0_0.ui.effect.intervalEdit:setText(tostring(var_0_0.state.effectInterval))

	var_0_0.editing = false

	var_0_0.runEffectLoop()
end

function var_0_0.shiftEffectId(arg_7_0)
	if #var_0_0.allEffectIds == 0 then
		return
	end

	var_0_0.currentEffectIdx = var_0_0.currentEffectIdx + arg_7_0

	if var_0_0.currentEffectIdx > #var_0_0.allEffectIds then
		var_0_0.currentEffectIdx = 1
	end

	if var_0_0.currentEffectIdx < 1 then
		var_0_0.currentEffectIdx = #var_0_0.allEffectIds
	end

	var_0_0.refreshEffectList()
	var_0_0.refreshEffectFields()
end

function var_0_0.getOrCreateEffectData(arg_8_0)
	if not arg_8_0 then
		return nil
	end

	if not var_0_0.effectIndex[arg_8_0] then
		var_0_0.effectIndex[arg_8_0] = {
			type = arg_8_0,
			draw = {
				x = 0,
				y = 0
			}
		}

		table.insert(var_0_0.effectTypes, arg_8_0)
		table.sort(var_0_0.effectTypes)
	end

	return var_0_0.effectIndex[arg_8_0]
end

function var_0_0.adjustEffectDrawOffset(arg_9_0, arg_9_1)
	local var_9_0 = var_0_0.getCurrentEffectType()

	if not var_9_0 then
		return
	end

	local var_9_1 = var_0_0.effectIndex[var_9_0] or var_0_0.getOrCreateEffectData(var_9_0)

	if not var_9_1.draw then
		var_9_1.draw = {
			x = 0,
			y = 0
		}
	end

	var_9_1.draw[arg_9_0] = var_9_1.draw[arg_9_0] + arg_9_1

	var_0_0.applyEffectOffset(var_9_1)
	var_0_0.markDirty()
	var_0_0.refreshEffectFields()
end

local function var_0_1(arg_10_0)
	for iter_10_0, iter_10_1 in ipairs(var_0_0.allEffectIds) do
		if iter_10_1 == arg_10_0 then
			return iter_10_0
		end
	end

	return nil
end

function var_0_0.addEffectOffset()
	local var_11_0 = var_0_0.toNumber(var_0_0.ui.effect.typeId:getText())

	if not var_11_0 or var_11_0 <= 0 then
		return
	end

	local var_11_1 = math.floor(var_11_0)
	local var_11_2 = var_0_1(var_11_1)

	if var_11_2 then
		var_0_0.currentEffectIdx = var_11_2
	end

	var_0_0.getOrCreateEffectData(var_11_1)
	var_0_0.markDirty()
	var_0_0.refreshEffectList()
	var_0_0.refreshEffectFields()
end

function var_0_0.removeEffectOffset()
	local var_12_0 = var_0_0.getCurrentEffectType()

	if not var_12_0 or not var_0_0.effectIndex[var_12_0] then
		return
	end

	var_0_0.effectIndex[var_12_0] = nil

	for iter_12_0, iter_12_1 in ipairs(var_0_0.effectTypes) do
		if iter_12_1 == var_12_0 then
			table.remove(var_0_0.effectTypes, iter_12_0)

			break
		end
	end

	var_0_0.markDirty()
	var_0_0.refreshEffectList()
	var_0_0.refreshEffectFields()
end

function var_0_0.resetEffectOffset()
	local var_13_0 = var_0_0.getCurrentEffectType()

	if not var_13_0 or not var_0_0.effectIndex[var_13_0] then
		return
	end

	var_0_0.effectIndex[var_13_0] = {
		type = var_13_0,
		draw = {
			x = 0,
			y = 0
		}
	}

	var_0_0.applyEffectOffset(var_0_0.effectIndex[var_13_0])
	var_0_0.markDirty()
	var_0_0.refreshEffectFields()
end

function var_0_0.updateEffectField(arg_14_0, arg_14_1)
	if var_0_0.editing then
		return
	end

	local var_14_0 = var_0_0.getCurrentEffectType()

	if not var_14_0 then
		return
	end

	local var_14_1 = var_0_0.effectIndex[var_14_0] or var_0_0.getOrCreateEffectData(var_14_0)

	if arg_14_0 == "drawX" then
		local var_14_2 = var_0_0.toNumber(arg_14_1)

		if not var_14_2 then
			return
		end

		if not var_14_1.draw then
			var_14_1.draw = {
				x = 0,
				y = 0
			}
		end

		var_14_1.draw.x = math.floor(var_14_2)
	elseif arg_14_0 == "drawY" then
		local var_14_3 = var_0_0.toNumber(arg_14_1)

		if not var_14_3 then
			return
		end

		if not var_14_1.draw then
			var_14_1.draw = {
				x = 0,
				y = 0
			}
		end

		var_14_1.draw.y = math.floor(var_14_3)
	end

	var_0_0.applyEffectOffset(var_14_1)
	var_0_0.markDirty()
end

function onEffectTypeIdChange(arg_15_0)
	if var_0_0.editing then
		return
	end

	local var_15_0 = var_0_0.toNumber(arg_15_0)

	if not var_15_0 or var_15_0 <= 0 then
		return
	end

	local var_15_1 = math.floor(var_15_0)
	local var_15_2 = var_0_1(var_15_1)

	if var_15_2 then
		var_0_0.currentEffectIdx = var_15_2

		var_0_0.refreshEffectList()
		var_0_0.refreshEffectFields()
	end
end

function onEffectSearch(arg_16_0)
	var_0_0.refreshEffectList(arg_16_0)
end

function onEffectDrawXChange(arg_17_0)
	var_0_0.updateEffectField("drawX", arg_17_0)
end

function onEffectDrawYChange(arg_18_0)
	var_0_0.updateEffectField("drawY", arg_18_0)
end

function addEffectOffset()
	var_0_0.addEffectOffset()
end

function removeEffectOffset()
	var_0_0.removeEffectOffset()
end

function resetEffectOffset()
	var_0_0.resetEffectOffset()
end

function onEffectIntervalChange(arg_22_0)
	if var_0_0.editing or not var_0_0.ui.effect then
		return
	end

	var_0_0.state.effectInterval = math.max(1, math.min(10000, math.floor(var_0_0.toNumber(arg_22_0) or 200)))
	var_0_0.editing = true

	var_0_0.ui.effect.intervalEdit:setText(tostring(var_0_0.state.effectInterval))

	var_0_0.editing = false

	var_0_0.runEffectLoop()
end

function onEffectIntervalTextChange(arg_23_0)
	if var_0_0.editing or not var_0_0.ui.effect then
		return
	end

	local var_23_0 = var_0_0.toNumber(arg_23_0)

	if not var_23_0 then
		return
	end

	var_0_0.state.effectInterval = math.max(1, math.min(10000, math.floor(var_23_0)))
	var_0_0.editing = true

	var_0_0.ui.effect.interval:setValue(var_0_0.state.effectInterval)

	var_0_0.editing = false

	var_0_0.runEffectLoop()
end

function var_0_0.initItemTab()
	var_0_0.ui.item = {
		tab = g_ui.createWidget("OffsetItemTab")
	}

	local var_24_0 = var_0_0.ui.item.tab

	var_0_0.ui.item.typeId = var_24_0:recursiveGetChildById("itemTypeId")
	var_0_0.ui.item.drawX = var_24_0:recursiveGetChildById("itemDrawX")
	var_0_0.ui.item.drawY = var_24_0:recursiveGetChildById("itemDrawY")
	var_0_0.ui.item.status = var_24_0:recursiveGetChildById("itemStatus")
	var_0_0.ui.item.list = var_24_0:recursiveGetChildById("itemList")
	var_0_0.currentItemIdx = #var_0_0.itemTypes > 0 and 1 or 0
	var_0_0.itemSelectedId = nil
end

function var_0_0.getCurrentItemType()
	return var_0_0.itemSelectedId
end

function var_0_0.getCurrentItemData()
	local var_26_0 = var_0_0.getCurrentItemType()

	if not var_26_0 then
		return nil
	end

	return var_0_0.itemIndex[var_26_0]
end

function var_0_0.getOrCreateItemData(arg_27_0)
	if not arg_27_0 then
		return nil
	end

	if not var_0_0.itemIndex[arg_27_0] then
		var_0_0.itemIndex[arg_27_0] = {
			type = arg_27_0,
			draw = {
				x = 0,
				y = 0
			}
		}

		table.insert(var_0_0.itemTypes, arg_27_0)
		table.sort(var_0_0.itemTypes)
	end

	return var_0_0.itemIndex[arg_27_0]
end

function var_0_0.refreshItemList()
	if not var_0_0.ui.item or not var_0_0.ui.item.list then
		return
	end

	var_0_0.ui.item.list:destroyChildren()

	for iter_28_0, iter_28_1 in ipairs(var_0_0.itemTypes) do
		local var_28_0 = g_ui.createWidget("OffsetListLabel", var_0_0.ui.item.list)

		var_28_0:setText(tostring(iter_28_1))
		var_28_0:setColor("#e8c44a")

		var_28_0.itemTypeId = iter_28_1

		if iter_28_1 == var_0_0.itemSelectedId then
			var_28_0:focus()
		end
	end

	function var_0_0.ui.item.list.onChildFocusChange(arg_29_0, arg_29_1, arg_29_2)
		if arg_29_1 and arg_29_1.itemTypeId then
			var_0_0.itemSelectedId = arg_29_1.itemTypeId

			var_0_0.refreshItemFields()
		end
	end
end

function var_0_0.refreshItemFields()
	var_0_0.editing = true

	local var_30_0 = var_0_0.getCurrentItemType()
	local var_30_1 = var_30_0 and var_0_0.itemIndex[var_30_0] or nil

	var_0_0.ui.item.typeId:setValue(var_30_0 or 1)
	var_0_0.ui.item.drawX:setValue(var_30_1 and var_30_1.draw and var_30_1.draw.x or 0)
	var_0_0.ui.item.drawY:setValue(var_30_1 and var_30_1.draw and var_30_1.draw.y or 0)

	if var_30_0 and var_30_1 then
		var_0_0.ui.item.status:setText(string.format("Item %d (configured)", var_30_0))
	elseif var_30_0 then
		var_0_0.ui.item.status:setText(string.format("Item %d (not configured)", var_30_0))
	else
		var_0_0.ui.item.status:setText("Type an Item ID to edit")
	end

	var_0_0.editing = false
end

function var_0_0.shiftItemId(arg_31_0)
	if #var_0_0.itemTypes == 0 then
		return
	end

	local var_31_0 = 0

	for iter_31_0, iter_31_1 in ipairs(var_0_0.itemTypes) do
		if iter_31_1 == var_0_0.itemSelectedId then
			var_31_0 = iter_31_0

			break
		end
	end

	local var_31_1 = var_31_0 + arg_31_0

	if var_31_1 > #var_0_0.itemTypes then
		var_31_1 = 1
	end

	if var_31_1 < 1 then
		var_31_1 = #var_0_0.itemTypes
	end

	var_0_0.itemSelectedId = var_0_0.itemTypes[var_31_1]

	var_0_0.refreshItemList()
	var_0_0.refreshItemFields()
end

function var_0_0.adjustItemDrawOffset(arg_32_0, arg_32_1)
	local var_32_0 = var_0_0.getCurrentItemType()

	if not var_32_0 then
		return
	end

	local var_32_1 = var_0_0.itemIndex[var_32_0] or var_0_0.getOrCreateItemData(var_32_0)

	if not var_32_1.draw then
		var_32_1.draw = {
			x = 0,
			y = 0
		}
	end

	var_32_1.draw[arg_32_0] = var_32_1.draw[arg_32_0] + arg_32_1

	var_0_0.applyItemOffset(var_32_1)
	var_0_0.markDirty()
	var_0_0.refreshItemList()
	var_0_0.refreshItemFields()
end

function var_0_0.addItemOffset()
	local var_33_0 = var_0_0.toNumber(var_0_0.ui.item.typeId:getValue())

	if not var_33_0 or var_33_0 <= 0 then
		return
	end

	local var_33_1 = math.floor(var_33_0)

	var_0_0.getOrCreateItemData(var_33_1)

	var_0_0.itemSelectedId = var_33_1

	var_0_0.markDirty()
	var_0_0.refreshItemList()
	var_0_0.refreshItemFields()
end

function var_0_0.removeItemOffset()
	local var_34_0 = var_0_0.getCurrentItemType()

	if not var_34_0 or not var_0_0.itemIndex[var_34_0] then
		return
	end

	var_0_0.itemIndex[var_34_0] = nil

	for iter_34_0, iter_34_1 in ipairs(var_0_0.itemTypes) do
		if iter_34_1 == var_34_0 then
			table.remove(var_0_0.itemTypes, iter_34_0)

			break
		end
	end

	var_0_0.itemSelectedId = nil

	var_0_0.markDirty()
	var_0_0.refreshItemList()
	var_0_0.refreshItemFields()
end

function var_0_0.resetItemOffset()
	local var_35_0 = var_0_0.getCurrentItemType()

	if not var_35_0 or not var_0_0.itemIndex[var_35_0] then
		return
	end

	var_0_0.itemIndex[var_35_0] = {
		type = var_35_0,
		draw = {
			x = 0,
			y = 0
		}
	}

	var_0_0.applyItemOffset(var_0_0.itemIndex[var_35_0])
	var_0_0.markDirty()
	var_0_0.refreshItemFields()
end

function var_0_0.updateItemField(arg_36_0, arg_36_1)
	if var_0_0.editing then
		return
	end

	local var_36_0 = var_0_0.getCurrentItemType()

	if not var_36_0 then
		return
	end

	local var_36_1 = var_0_0.itemIndex[var_36_0] or var_0_0.getOrCreateItemData(var_36_0)

	if arg_36_0 == "drawX" then
		local var_36_2 = var_0_0.toNumber(arg_36_1)

		if not var_36_2 then
			return
		end

		if not var_36_1.draw then
			var_36_1.draw = {
				x = 0,
				y = 0
			}
		end

		var_36_1.draw.x = math.floor(var_36_2)
	elseif arg_36_0 == "drawY" then
		local var_36_3 = var_0_0.toNumber(arg_36_1)

		if not var_36_3 then
			return
		end

		if not var_36_1.draw then
			var_36_1.draw = {
				x = 0,
				y = 0
			}
		end

		var_36_1.draw.y = math.floor(var_36_3)
	end

	var_0_0.applyItemOffset(var_36_1)
	var_0_0.markDirty()
end

function onItemTypeIdChange(arg_37_0)
	if var_0_0.editing then
		return
	end

	local var_37_0 = var_0_0.toNumber(arg_37_0)

	if not var_37_0 or var_37_0 <= 0 then
		return
	end

	var_0_0.itemSelectedId = math.floor(var_37_0)

	var_0_0.refreshItemList()
	var_0_0.refreshItemFields()
end

function onItemDrawXChange(arg_38_0)
	var_0_0.updateItemField("drawX", arg_38_0)
end

function onItemDrawYChange(arg_39_0)
	var_0_0.updateItemField("drawY", arg_39_0)
end

function addItemOffset()
	var_0_0.addItemOffset()
end

function removeItemOffset()
	var_0_0.removeItemOffset()
end

function resetItemOffset()
	var_0_0.resetItemOffset()
end

local var_0_0
local var_0_1
local var_0_2
local var_0_3

PresetSlotStyles = {
	[InventorySlotHead] = "Slot1",
	[InventorySlotNeck] = "Slot2",
	[InventorySlotBack] = "Slot3",
	[InventorySlotBody] = "Slot4",
	[InventorySlotRight] = "Slot5",
	[InventorySlotLeft] = "Slot6",
	[InventorySlotLeg] = "Slot7",
	[InventorySlotFeet] = "Slot8",
	[InventorySlotFinger] = "Slot9",
	[InventorySlotAmmo] = "Slot10"
}

local var_0_4 = {
	equipSlot1 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot2 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot4 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot5 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot6 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot7 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot8 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot9 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	},
	equipSlot10 = {
		tier = 0,
		itemId = 0,
		smartMode = false,
		identifier = ""
	}
}
local var_0_5 = {
	"death",
	"earth",
	"energy",
	"fire",
	"holy",
	"ice",
	"physical",
	"speed"
}
local var_0_6 = {
	[6300] = 6299,
	[3099] = 3097,
	[23534] = 23533,
	[23528] = 23544,
	[16264] = 16114,
	[23532] = 23531,
	[3094] = 3091,
	[3088] = 3051,
	[9018] = 9019,
	[3095] = 3092,
	[30345] = 30344,
	[30343] = 30342,
	[3096] = 3093,
	[22134] = 22061,
	[23527] = 23543,
	[50148] = 50147,
	[50151] = 50150,
	[50153] = 50152,
	[23530] = 23529,
	[39187] = 39186,
	[50155] = 50154,
	[39184] = 39183,
	[3089] = 3052,
	[3087] = 3050,
	[32635] = 32621,
	[39181] = 39180,
	[23526] = 23542,
	[30402] = 30403,
	[39178] = 39177,
	[23476] = 23477,
	[23475] = 23474,
	[9392] = 9393,
	[39234] = 39233,
	[31616] = 31557,
	[3549] = 6529,
	[3100] = 3098,
	[3090] = 3053,
	[3086] = 3049
}

local function var_0_7(arg_1_0)
	if not arg_1_0 then
		return 0
	end

	local var_1_0 = arg_1_0:getId()

	if var_0_6[var_1_0] then
		var_1_0 = var_0_6[var_1_0]
	end

	return var_1_0
end

function isPresetWindowVisible()
	if not var_0_0 or not var_0_0:isVisible() then
		return false
	end

	return true
end

function closePresetWindow()
	if var_0_0 then
		var_0_0:hide()
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function assignEquipment(arg_4_0)
	if var_0_0 then
		var_0_0:destroy()
	end

	var_0_0 = g_ui.loadUI("equippreset", g_ui.getRootWidget())

	var_0_0:show()
	var_0_0:raise()
	scheduleEvent(function()
		var_0_0:focus()
	end, 50)

	var_0_3 = arg_4_0

	local var_4_0 = modules.game_inventory.getInventoryPanel():recursiveGetChildById("slot3")
	local var_4_1 = var_0_0.contentPanel:recursiveGetChildById("equipSlot3")
	local var_4_2 = var_4_0:getItem() and var_4_0:getItemId() or 0

	var_4_1:setItemId(var_4_2)
	var_4_1:setStyle(var_4_2 > 0 and "PresetEmptyItem" or PresetSlotStyles[3])

	for iter_4_0, iter_4_1 in pairs(arg_4_0.cache.equipmentPreset) do
		local var_4_3 = var_0_0:recursiveGetChildById(string.format(iter_4_0))
		local var_4_4 = tonumber(string.match(iter_4_0, "%d+"))

		var_4_3:setItemId(iter_4_1.itemId)
		var_4_3:setTier(iter_4_1.tier)

		if iter_4_1.itemId > 0 then
			var_4_3:getItem():setHash(iter_4_1.identifier)
		end

		var_4_3:setStyle(iter_4_1.itemId > 0 and "PresetEmptyItem" or PresetSlotStyles[var_4_4])
	end

	local var_4_5 = var_0_0:recursiveGetChildById("imageContainer")
	local var_4_6 = arg_4_0.cache.equipmentPresetIcon

	if not string.empty(var_4_6) then
		var_4_5:setImageSource("/images/game/actionbar/equip-preset/" .. var_4_6)
	end

	var_0_0.contentPanel.apply:setEnabled(not string.empty(var_4_6))
	var_0_0.contentPanel.missingIcon:setVisible(string.empty(var_4_6))

	function var_0_0.contentPanel.apply.onClick()
		local var_6_0 = var_0_0:recursiveGetChildById("imageContainer")
		local var_6_1 = string.match(var_6_0:getImageSource(), "([^/]+)$")
		local var_6_2 = 0

		for iter_6_0, iter_6_1 in pairs(EquipmentPresetSlots) do
			local var_6_3 = var_0_0:recursiveGetChildById(string.format("equipSlot%d", iter_6_1))
			local var_6_4 = var_6_3 and var_6_3:getItem() or nil

			if var_6_3 then
				if not arg_4_0.cache.equipmentPreset[var_6_3:getId()] then
					arg_4_0.cache.equipmentPreset[var_6_3:getId()] = table.recursivecopy(var_0_4)
				end

				local var_6_5 = var_6_4 and var_6_4:getId() or 0
				local var_6_6 = var_6_4 and var_6_4:getTier() or 0
				local var_6_7 = var_6_4 and var_6_4:getItemHash() or ""

				arg_4_0.cache.equipmentPreset[var_6_3:getId()].itemId = var_6_5
				arg_4_0.cache.equipmentPreset[var_6_3:getId()].tier = var_6_6
				arg_4_0.cache.equipmentPreset[var_6_3:getId()].identifier = var_6_7

				if var_6_5 > 0 then
					var_6_2 = var_6_2 + 1
				end
			end
		end

		if var_6_2 == 0 then
			arg_4_0.cache.equipmentPreset = {}

			var_0_0:hide()
			var_0_0:destroy()

			var_0_0 = nil

			return true
		end

		local var_6_8, var_6_9 = string.match(arg_4_0:getId(), "(.*)%.(.*)")

		Options.createOrUpdatePreset(tonumber(var_6_8), tonumber(var_6_9), arg_4_0.cache.equipmentPreset, var_6_1)
		updateButton(arg_4_0)
		var_0_0:hide()
		var_0_0:destroy()

		var_0_0 = nil
	end

	function var_0_0.contentPanel.close.onClick()
		var_0_0:hide()
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function assignItemPreset(arg_8_0, arg_8_1, arg_8_2)
	if arg_8_2 ~= MouseRightButton then
		return
	end

	local var_8_0 = g_ui.createWidget("PopupMenu")

	var_8_0:setGameMenu(true)

	if arg_8_0:getItemId() == 0 then
		var_8_0:addOption(tr("Select Item"), function()
			selectPresetItem(arg_8_0)
		end)
	else
		var_8_0:addOption(tr("Edit Item"), function()
			selectPresetItem(arg_8_0)
		end)

		if table.contains(var_0_6, arg_8_0:getItemId()) then
			var_8_0:addCheckBoxOption(tr("Smart Mode"), function()
				onEditSmartMode(arg_8_0)
			end, nil, smartModeEnabled(arg_8_0))
		end

		var_8_0:addOption(tr("Remove Item"), function()
			onRemovePresetItem(arg_8_0)
		end)
	end

	var_8_0:display(arg_8_1)
end

function selectPresetItem(arg_13_0)
	local var_13_0 = modules.game_actionbar.getGrabberWidget()

	g_mouse.updateGrabber(var_13_0, "target")
	var_13_0:grabMouse()
	g_mouse.pushCursor("target")

	function var_13_0.onMouseRelease(arg_14_0, arg_14_1, arg_14_2)
		onSelectPresetItem(arg_14_0, arg_14_1, arg_14_2, arg_13_0)
	end
end

function onSelectPresetItem(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	local var_15_0 = modules.game_actionbar.getGrabberWidget()
	local var_15_1 = modules.game_actionbar.getRootPanel()

	g_mouse.updateGrabber(var_15_0, "target")
	var_15_0:ungrabMouse()
	g_mouse.popCursor("target")

	var_15_0.onMouseRelease = modules.game_actionbar.onDropActionButton

	local var_15_2 = var_15_1:recursiveGetChildByPos(arg_15_1, false)

	if not var_15_2 then
		return true
	end

	local var_15_3

	if var_15_2:getClassName() == "UIItem" and not var_15_2:isVirtual() and var_15_2:getItem() then
		var_15_3 = var_15_2:getItem()
	elseif var_15_2:getClassName() == "UIGameMap" then
		local var_15_4 = var_15_2:getTile(arg_15_1)

		if var_15_4 then
			var_15_3 = var_15_4:getTopUseThing()
		end
	end

	if not var_15_3 then
		return
	end

	if not var_15_3:isPickupable() then
		modules.game_textmessage.displayFailureMessage("This item can't be assigned to this slot.")

		return true
	end

	local var_15_5 = tonumber(string.match(arg_15_3:getId(), "%d+"))
	local var_15_6, var_15_7 = isValidEquipSlot(var_15_3, var_15_5)

	if not var_15_6 then
		modules.game_textmessage.displayFailureMessage(var_15_7)

		return
	end

	local var_15_8 = var_0_7(var_15_3)

	if var_15_8 == 0 then
		return
	end

	local var_15_9 = Item.create(var_15_8)

	var_15_9:setTier(var_15_3:getTier())
	var_15_9:setHash(var_15_3:getItemHash())
	arg_15_3:setStyle("PresetEmptyItem")
	arg_15_3:setItem(var_15_9)
end

function onDropPresetItem(arg_16_0, arg_16_1)
	local var_16_0 = tonumber(arg_16_0:getId():match("%d+"))

	if not isValidEquipSlot(arg_16_1, var_16_0) then
		return
	end

	local var_16_1 = var_0_7(arg_16_1)

	if var_16_1 == 0 then
		return
	end

	local var_16_2 = Item.create(var_16_1)

	var_16_2:setTier(arg_16_1:getTier())
	var_16_2:setHash(arg_16_1:getItemHash())
	arg_16_0:setStyle("PresetEmptyItem")
	arg_16_0:setItem(var_16_2)
end

function assignPlayerEquipments()
	if not var_0_0 or not var_0_0:isVisible() then
		return
	end

	local var_17_0 = modules.game_inventory.getInventoryPanel()

	if not var_17_0 then
		return
	end

	for iter_17_0, iter_17_1 in pairs(EquipmentPresetSlots) do
		local var_17_1 = var_0_0:recursiveGetChildById(string.format("equipSlot%d", iter_17_1))
		local var_17_2 = var_17_0:recursiveGetChildById(string.format("slot%d", iter_17_1))

		if var_17_2:getItem() and not isValidEquipSlot(var_17_2:getItem(), iter_17_1) then
			-- block empty
		else
			local var_17_3 = var_0_7(var_17_2:getItem())
			local var_17_4 = var_17_2:getItem() and var_17_2:getTier() or 0
			local var_17_5 = var_17_2:getItem() and var_17_2:getItem():getItemHash() or "0"

			var_17_1:setItemId(var_17_3)
			var_17_1:setTier(var_17_4)
			var_17_1:setHash(var_17_5)
			var_17_1:setStyle(var_17_3 > 0 and "PresetEmptyItem" or PresetSlotStyles[iter_17_1])
		end
	end
end

function onRemovePresetItem(arg_18_0)
	local var_18_0 = tonumber(string.match(arg_18_0:getId(), "%d+"))

	arg_18_0:setItem(nil)
	arg_18_0:setStyle(PresetSlotStyles[var_18_0])
end

function editPresetIcon(arg_19_0, arg_19_1, arg_19_2)
	var_0_0:hide()

	var_0_1 = g_ui.createWidget("SelectEquipPresetIcon", g_ui.getRootWidget())

	if not var_0_1 then
		var_0_0:show()

		return
	end

	g_ui.setInputLockWidget(var_0_1)

	local var_19_0 = var_0_1:recursiveGetChildById("selectEquipPresetPanel")

	var_0_2 = UIRadioGroup.create()

	for iter_19_0, iter_19_1 in pairs(var_19_0:getChildren()) do
		var_0_2:addWidget(iter_19_1)
	end

	function var_0_2.onSelectionChange(arg_20_0, arg_20_1, arg_20_2)
		if arg_20_2 then
			arg_20_2:recursiveGetChildById("selectedFrame"):setVisible(false)
		end

		arg_20_1:recursiveGetChildById("selectedFrame"):setVisible(true)
		var_0_1:recursiveGetChildById("selectButton"):setEnabled(true)
	end
end

function onCloseSelectPresetIcon()
	if var_0_1 then
		var_0_1:hide()
		var_0_1:destroy()
		var_0_2:destroy()

		var_0_1 = nil
		var_0_2 = nil

		g_ui.setInputLockWidget(nil)
	end

	var_0_0:show()
end

function onSelectPresetIcon()
	local var_22_0 = var_0_2:getSelectedWidget()

	if var_22_0 then
		var_0_0:recursiveGetChildById("imageContainer"):setImageSource(var_22_0.imageContainer:getImageSource())
	end

	onCloseSelectPresetIcon()
	var_0_0.contentPanel.apply:setEnabled(true)
	var_0_0.contentPanel.missingIcon:setVisible(false)
end

function isValidEquipSlot(arg_23_0, arg_23_1)
	if not var_0_0 or not var_0_0:isVisible() then
		return false
	end

	local var_23_0 = arg_23_0:getClothSlot()
	local var_23_1 = var_23_0 == 0 and arg_23_0:getClassification() > 0

	if arg_23_1 ~= var_23_0 and (not var_23_1 or arg_23_1 ~= 6) or var_23_0 == 0 and not var_23_1 then
		return false, "You cannot dress this object there"
	end

	local var_23_2 = g_things.getThingType(arg_23_0:getId(), ThingCategoryItem)
	local var_23_3 = var_23_2:getMarketData()

	if arg_23_0:getId() == 28494 then
		var_23_3.category = MarketCategory.Shields
	end

	if arg_23_1 == 5 then
		local var_23_4 = var_0_0:recursiveGetChildById("equipSlot6"):getItemId()

		if var_23_4 > 0 then
			local var_23_5 = g_things.getThingType(var_23_4, ThingCategoryItem)
			local var_23_6 = var_23_5:getMarketData()
			local var_23_7 = var_23_5:getClothSlot() == 0 and (var_23_6.category == MarketCategory.Shields or var_23_5:getClassification() > 0)

			if var_23_3.category == MarketCategory.Shields and var_23_7 then
				return false, "Both hands need to be free"
			end
		end
	end

	if arg_23_1 == 6 then
		local var_23_8 = var_0_0:recursiveGetChildById("equipSlot5"):getItemId()

		if var_23_8 > 0 and g_things.getThingType(var_23_8, ThingCategoryItem):getMarketData().category == MarketCategory.Shields and var_23_2:getClothSlot() == 0 then
			return false, "Both hands need to be free"
		end
	end

	if (arg_23_1 == 2 or arg_23_1 == 9) and arg_23_0:hasWearout() and arg_23_0:hasCharges() then
		return false, "Items with charges are not allowed"
	end

	local var_23_9 = g_game.getLocalPlayer()
	local var_23_10 = var_23_9:getLevel()
	local var_23_11 = translateWheelVocation(var_23_9:getVocation())
	local var_23_12 = var_23_3.restrictVocation

	-- Original: `if #var_23_12 > 0 and not table.contains(var_23_12, var_23_11)`. La o
	-- restrictVocation e uma lista; aqui e bitmask, e o '#' estourava. O helper em
	-- compat.lua aceita as duas formas.
	if not vocationRestrictionAllows(var_23_12, var_23_11) then
		return false, "You don't have the required profession"
	end

	if var_23_3.requiredLevel > var_23_9:getLevel() then
		return false, "You do not have enough level"
	end

	return true
end

function offLineEvents()
	if var_0_1 then
		var_0_1:hide()
		var_0_1:destroy()
		var_0_2:destroy()

		var_0_1 = nil
		var_0_2 = nil

		g_ui.setInputLockWidget(nil)
	end

	if var_0_0 then
		var_0_0:hide()
		var_0_0:destroy()

		var_0_0 = nil
	end

	var_0_3 = nil
end

function onEditSmartMode(arg_25_0)
	if not var_0_3.cache.equipmentPreset[arg_25_0:getId()] then
		var_0_3.cache.equipmentPreset[arg_25_0:getId()] = {
			tier = 0,
			itemId = 0,
			smartMode = true,
			identifier = ""
		}

		return
	end

	local var_25_0 = var_0_3.cache.equipmentPreset[arg_25_0:getId()].smartMode

	var_0_3.cache.equipmentPreset[arg_25_0:getId()].smartMode = not var_25_0
end

function smartModeEnabled(arg_26_0)
	if not var_0_3.cache.equipmentPreset[arg_26_0:getId()] then
		return false
	end

	return var_0_3.cache.equipmentPreset[arg_26_0:getId()].smartMode
end

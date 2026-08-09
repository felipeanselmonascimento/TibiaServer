Options = {}
Options.array = {}
Options.hotkeySets = nil
Options.profiles = nil
Options.pinnedCharacters = nil
Options.currentHotkeySetName = nil
Options.currentHotkeySet = nil
Options.actionBarOptions = nil
Options.actionBarMappings = nil
Options.clientOptions = nil
Options.actionBar = {}
Options.isChatOnEnabled = false
Options.chatOptions = nil

function Options.setChatMode(arg_1_0)
	Options.chatOptions.chatModeOn = arg_1_0
	Options.isChatOnEnabled = arg_1_0
end

function Options.createOrUpdateText(arg_2_0, arg_2_1, arg_2_2, arg_2_3, arg_2_4)
	local var_2_0 = false

	for iter_2_0, iter_2_1 in pairs(Options.actionBarMappings) do
		if iter_2_1.actionBar == arg_2_0 and iter_2_1.actionButton == arg_2_1 then
			iter_2_1.actionsetting = {}
			iter_2_1.actionsetting.chatText = arg_2_2
			iter_2_1.actionsetting.sendAutomatically = arg_2_3
			iter_2_1.actionsetting.spellCastType = arg_2_4 or 0
			var_2_0 = true

			break
		end
	end

	if not var_2_0 then
		Options.actionBarMappings[#Options.actionBarMappings + 1] = {
			actionBar = arg_2_0,
			actionButton = arg_2_1,
			actionsetting = {
				chatText = arg_2_2,
				sendAutomatically = arg_2_3,
				spellCastType = arg_2_4 or 0
			}
		}
	end
end

function Options.createOrUpdateMultiText(arg_3_0, arg_3_1, arg_3_2, arg_3_3, arg_3_4, arg_3_5)
	local var_3_0 = false

	for iter_3_0, iter_3_1 in pairs(Options.actionBarMappings) do
		if iter_3_1.actionBar == arg_3_0 and iter_3_1.actionButton == arg_3_1 then
			if not iter_3_1.actionsetting then
				iter_3_1.actionsetting = {}
			end

			if type(iter_3_1.actionsetting.multiActions) ~= "table" then
				iter_3_1.actionsetting.multiActions = {
					{},
					{},
					{}
				}
			else
				local var_3_1 = false

				for iter_3_2, iter_3_3 in pairs(iter_3_1.actionsetting.multiActions) do
					if type(iter_3_2) ~= "number" then
						var_3_1 = true

						break
					end
				end

				if var_3_1 then
					iter_3_1.actionsetting.multiActions = {
						{},
						{},
						{}
					}
				else
					for iter_3_4 = 1, 3 do
						if not iter_3_1.actionsetting.multiActions[iter_3_4] then
							iter_3_1.actionsetting.multiActions[iter_3_4] = {}
						end
					end
				end
			end

			iter_3_1.actionsetting.multiActions[arg_3_2] = {
				chatText = arg_3_3,
				sendAutomatically = arg_3_4,
				spellCastType = arg_3_5 or 0
			}
			var_3_0 = true

			break
		end
	end

	if not var_3_0 then
		local var_3_2 = {
			{},
			{},
			{},
			[arg_3_2] = {
				chatText = arg_3_3,
				sendAutomatically = arg_3_4,
				spellCastType = arg_3_5 or 0
			}
		}

		Options.actionBarMappings[#Options.actionBarMappings + 1] = {
			actionBar = arg_3_0,
			actionButton = arg_3_1,
			actionsetting = {
				multiActions = var_3_2
			}
		}
	end
end

function Options.createOrUpdatePassive(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0 = false

	for iter_4_0, iter_4_1 in pairs(Options.actionBarMappings) do
		if iter_4_1.actionBar == arg_4_0 and iter_4_1.actionButton == arg_4_1 then
			iter_4_1.actionsetting = {}
			iter_4_1.actionsetting.passiveAbility = arg_4_2
			var_4_0 = true

			break
		end
	end

	if not var_4_0 then
		Options.actionBarMappings[#Options.actionBarMappings + 1] = {
			actionBar = arg_4_0,
			actionButton = arg_4_1,
			actionsetting = {
				passiveAbility = arg_4_2
			}
		}
	end
end

function Options.removeAction(arg_5_0, arg_5_1)
	for iter_5_0, iter_5_1 in pairs(Options.actionBarMappings) do
		if iter_5_1.actionBar == arg_5_0 and iter_5_1.actionButton == arg_5_1 then
			table.remove(Options.actionBarMappings, iter_5_0)

			break
		end
	end
end

function Options.removeMultiAction(arg_6_0, arg_6_1, arg_6_2)
	for iter_6_0, iter_6_1 in pairs(Options.actionBarMappings) do
		if iter_6_1.actionBar == arg_6_0 and iter_6_1.actionButton == arg_6_1 then
			if iter_6_1.actionsetting and type(iter_6_1.actionsetting.multiActions) == "table" then
				iter_6_1.actionsetting.multiActions[arg_6_2] = {}
			end

			break
		end
	end
end

function Options.removeHotkey(arg_7_0)
	if not arg_7_0 then
		return
	end

	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_7_0 = Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_7_0, iter_7_1 in pairs(var_7_0) do
		if iter_7_1.actionsetting and iter_7_1.actionsetting.action and iter_7_1.actionsetting.action == "TriggerActionButton_" .. arg_7_0 then
			table.remove(var_7_0, iter_7_0)

			break
		end
	end
end

function Options.getCurrentOption()
	Options.validateHotkeySet()

	if not Options.array then
		return
	end

	local var_8_0 = Options.array.hotkeyOptions

	if not var_8_0 or not var_8_0.hotkeySets then
		return
	end

	return Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff
end

function isCustomAction(arg_9_0)
	return not arg_9_0.actionsetting or not arg_9_0.actionsetting.action
end

function Options.clearHotkey(arg_10_0)
	local var_10_0 = Options.getCurrentOption()

	if not var_10_0 then
		return
	end

	for iter_10_0, iter_10_1 in pairs(var_10_0) do
		if isCustomAction(iter_10_1) then
			if iter_10_1.keysequence == arg_10_0 then
				iter_10_1.keysequence = ""
			end

			if iter_10_1.secondarySequence == arg_10_0 then
				iter_10_1.secondarySequence = ""
			end
		elseif iter_10_1.keysequence == arg_10_0 then
			table.remove(var_10_0, iter_10_0)
		end
	end
end

function Options.removeSecondHotkey(arg_11_0)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_11_0 = Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_11_0, iter_11_1 in pairs(var_11_0) do
		if iter_11_1.secondary and iter_11_1.actionsetting and iter_11_1.actionsetting.action and iter_11_1.actionsetting.action == "TriggerActionButton_" .. arg_11_0 then
			print("remove second")
			table.remove(var_11_0, iter_11_0)

			break
		end
	end
end

function Options.removeActionHotkey(arg_12_0, arg_12_1, arg_12_2)
	if arg_12_2 == nil then
		arg_12_2 = false
	end

	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	for iter_12_0, iter_12_1 in pairs(Options.currentHotkeySet[arg_12_0]) do
		if not iter_12_1.actionsetting or not iter_12_1.actionsetting.action or iter_12_1.actionsetting.action ~= arg_12_1 or not arg_12_2 and iter_12_1.secondary or arg_12_2 and not iter_12_1.secondary then
			-- block empty
		else
			table.remove(Options.currentHotkeySet[arg_12_0], iter_12_0)

			break
		end
	end
end

function Options.updateActionBarHotkey(arg_13_0, arg_13_1)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_13_0 = false
	local var_13_1 = Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_13_0, iter_13_1 in pairs(var_13_1) do
		if iter_13_1.actionsetting and iter_13_1.actionsetting.action and iter_13_1.actionsetting.action == arg_13_0 then
			iter_13_1.keysequence = arg_13_1
			var_13_0 = true

			break
		end
	end

	if not var_13_0 then
		var_13_1[#var_13_1 + 1] = {
			actionsetting = {
				action = arg_13_0
			},
			keysequence = arg_13_1
		}
	end
end

function Options.updateActionMenuHotkey(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_14_0 = false
	local var_14_1 = arg_14_0 and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_14_0, iter_14_1 in pairs(var_14_1) do
		if not iter_14_1.actionsetting or not iter_14_1.actionsetting.action or iter_14_1.actionsetting.action ~= arg_14_1 or not arg_14_3 and iter_14_1.secondary or arg_14_3 and not iter_14_1.secondary then
			-- block empty
		else
			iter_14_1.keysequence = arg_14_2
			var_14_0 = true

			break
		end
	end

	if not var_14_0 then
		var_14_1[#var_14_1 + 1] = {
			actionsetting = {
				action = arg_14_1
			},
			keysequence = arg_14_2,
			secondary = arg_14_3
		}
	end
end

function Options.updateGeneralHotkey(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	if arg_15_3 == nil then
		arg_15_3 = false
	end

	local var_15_0 = false

	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	for iter_15_0, iter_15_1 in pairs(Options.currentHotkeySet[arg_15_0]) do
		if not iter_15_1.actionsetting or not iter_15_1.actionsetting.action or iter_15_1.actionsetting.action ~= arg_15_1 or not arg_15_3 and iter_15_1.secondary or arg_15_3 and not iter_15_1.secondary then
			-- block empty
		else
			iter_15_1.keysequence = arg_15_2
			var_15_0 = true

			break
		end
	end

	if not var_15_0 then
		Options.currentHotkeySet[arg_15_0][#Options.currentHotkeySet[arg_15_0] + 1] = {
			actionsetting = {
				action = arg_15_1
			},
			keysequence = arg_15_2,
			secondary = arg_15_3
		}
	end
end

function Options.createOrUpdateMultiAction(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4, arg_16_5, arg_16_6)
	local var_16_0 = false

	for iter_16_0, iter_16_1 in pairs(Options.actionBarMappings) do
		if iter_16_1.actionBar == arg_16_0 and iter_16_1.actionButton == arg_16_1 then
			if type(iter_16_1.actionsetting) ~= "table" then
				iter_16_1.actionsetting = {}
			end

			if type(iter_16_1.actionsetting.multiActions) ~= "table" then
				iter_16_1.actionsetting.multiActions = {
					{},
					{},
					{}
				}
			else
				local var_16_1 = false

				for iter_16_2 in pairs(iter_16_1.actionsetting.multiActions) do
					if type(iter_16_2) ~= "number" then
						var_16_1 = true

						break
					end
				end

				if var_16_1 then
					iter_16_1.actionsetting.multiActions = {
						{},
						{},
						{}
					}
				else
					for iter_16_3 = 1, 3 do
						if type(iter_16_1.actionsetting.multiActions[iter_16_3]) ~= "table" then
							iter_16_1.actionsetting.multiActions[iter_16_3] = {}
						end
					end
				end
			end

			iter_16_1.actionsetting.multiActions[arg_16_2] = {
				useObject = arg_16_4,
				useType = arg_16_3,
				upgradeTier = arg_16_5,
				useEquipSmartMode = arg_16_6
			}
			var_16_0 = true

			break
		end
	end

	if not var_16_0 then
		local var_16_2 = {
			{},
			{},
			{},
			[arg_16_2] = {
				useObject = arg_16_4,
				useType = arg_16_3,
				upgradeTier = arg_16_5,
				useEquipSmartMode = arg_16_6
			}
		}

		Options.actionBarMappings[#Options.actionBarMappings + 1] = {
			actionBar = arg_16_0,
			actionButton = arg_16_1,
			actionsetting = {
				multiActions = var_16_2
			}
		}
	end
end

function Options.createOrUpdateAction(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5)
	local var_17_0 = false

	for iter_17_0, iter_17_1 in pairs(Options.actionBarMappings) do
		if iter_17_1.actionBar == arg_17_0 and iter_17_1.actionButton == arg_17_1 then
			iter_17_1.actionsetting = {}
			iter_17_1.actionsetting.upgradeTier = arg_17_4
			iter_17_1.actionsetting.useEquipSmartMode = arg_17_5
			iter_17_1.actionsetting.useObject = arg_17_3
			iter_17_1.actionsetting.useType = arg_17_2
			var_17_0 = true

			break
		end
	end

	if var_17_0 then
		return
	end

	Options.actionBarMappings[#Options.actionBarMappings + 1] = {
		actionBar = arg_17_0,
		actionButton = arg_17_1,
		actionsetting = {
			upgradeTier = arg_17_4,
			useEquipSmartMode = arg_17_5,
			useObject = arg_17_3,
			useType = arg_17_2
		}
	}
end

function Options.createOrUpdatePreset(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	arg_18_2 = arg_18_2 or {}

	local var_18_0 = false

	for iter_18_0, iter_18_1 in pairs(Options.actionBarMappings) do
		if iter_18_1.actionBar == arg_18_0 and iter_18_1.actionButton == arg_18_1 then
			iter_18_1.actionsetting = {}
			iter_18_1.actionsetting.equipmentPreset = arg_18_2
			iter_18_1.actionsetting.equipmentPresetIcon = arg_18_3
			var_18_0 = true

			break
		end
	end

	if var_18_0 then
		return
	end

	Options.actionBarMappings[#Options.actionBarMappings + 1] = {
		actionBar = arg_18_0,
		actionButton = arg_18_1,
		actionsetting = {
			equipmentPreset = arg_18_2,
			equipmentPresetIcon = arg_18_3
		}
	}
end

function Options.getAutoSwtichPreset()
	return Options.array.hotkeyOptions.autoSwitchHotkeyPreset
end

function Options.changeHotkeyProfile(arg_20_0)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	Options.array.hotkeyOptions.currentHotkeySetName = arg_20_0
	Options.currentHotkeySetName = arg_20_0
	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]

	if not Options.currentHotkeySet then
		return
	end

	Options.actionBarOptions = Options.currentHotkeySet.actionBarOptions

	if not Options.actionBarOptions then
		return
	end

	Options.actionBarMappings = Options.actionBarOptions.mappings
end

function Options.profileExist(arg_21_0)
	for iter_21_0, iter_21_1 in pairs(Options.profiles) do
		if iter_21_1:lower() == arg_21_0:lower() then
			return true
		end
	end

	return false
end

function Options.createProfile(arg_22_0)
	Options.hotkeySets[arg_22_0] = table.copy(Options.getDummyProfile())

	table.insert(Options.profiles, arg_22_0)
end

function Options.copyProfile(arg_23_0, arg_23_1)
	local var_23_0 = table.recursivecopy(Options.array.hotkeyOptions.hotkeySets[arg_23_1])

	Options.createProfile(arg_23_0)

	Options.hotkeySets[arg_23_0] = var_23_0
	Options.array.hotkeyOptions.hotkeySets[arg_23_0] = var_23_0

	Options.saveData()
end

function Options.renamePreset(arg_24_0, arg_24_1)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	for iter_24_0, iter_24_1 in pairs(Options.hotkeySets) do
		if iter_24_0 == arg_24_1 then
			Options.hotkeySets[arg_24_1] = nil
			Options.hotkeySets[arg_24_0] = iter_24_1

			break
		end
	end

	for iter_24_2, iter_24_3 in pairs(Options.profiles) do
		if iter_24_3 == arg_24_1 then
			Options.profiles[iter_24_2] = arg_24_0

			break
		end
	end

	Options.array.hotkeyOptions.currentHotkeySetName = arg_24_0
	Options.currentHotkeySetName = arg_24_0
end

function Options.removeProfile(arg_25_0)
	for iter_25_0, iter_25_1 in pairs(Options.array.hotkeyOptions.hotkeySets) do
		if iter_25_0 == arg_25_0 then
			Options.array.hotkeyOptions.hotkeySets[iter_25_0] = nil

			break
		end
	end

	for iter_25_2, iter_25_3 in pairs(Options.profiles) do
		if iter_25_3 == arg_25_0 then
			table.remove(Options.profiles, iter_25_2)

			break
		end
	end
end

function Options.getActionHotkey(arg_26_0, arg_26_1, arg_26_2)
	if not Options.hotkeySets or not Options.hotkeySets[arg_26_1] then
		return nil
	end

	local var_26_0 = arg_26_2 and Options.hotkeySets[arg_26_1].chatOn or Options.hotkeySets[arg_26_1].chatOff

	if not var_26_0 then
		return nil
	end

	for iter_26_0, iter_26_1 in pairs(var_26_0) do
		if not iter_26_1.secondary and iter_26_1.actionsetting and iter_26_1.actionsetting.action == "TriggerActionButton_" .. arg_26_0 then
			return iter_26_1.keysequence
		end
	end

	return nil
end

function Options.getSecondaryActionHotkey(arg_27_0, arg_27_1, arg_27_2)
	if not Options.hotkeySets or not Options.hotkeySets[arg_27_1] then
		return nil
	end

	local var_27_0 = arg_27_2 and Options.hotkeySets[arg_27_1].chatOn or Options.hotkeySets[arg_27_1].chatOff

	if not var_27_0 then
		return nil
	end

	for iter_27_0, iter_27_1 in pairs(var_27_0) do
		if iter_27_1.secondary and iter_27_1.secondary == true and iter_27_1.actionsetting and iter_27_1.actionsetting.action == "TriggerActionButton_" .. arg_27_0 then
			return iter_27_1.keysequence
		end
	end

	return nil
end

function Options.managePinnedCharacters(arg_28_0, arg_28_1)
	if not arg_28_1 then
		for iter_28_0, iter_28_1 in pairs(Options.pinnedCharacters) do
			if arg_28_0:lower() == iter_28_1:lower() then
				table.remove(Options.pinnedCharacters, iter_28_0)

				break
			end
		end

		Options.saveData()

		return
	end

	table.insert(Options.pinnedCharacters, arg_28_0)
	Options.saveData()
end

function Options.setOption(arg_29_0, arg_29_1)
	Options.array[arg_29_0] = arg_29_1

	Options.saveData()
end

function Options.getOption(arg_30_0)
	return Options.array[arg_30_0]
end

function Options.getActiveWidgets()
	return Options.array.controlButtonsOptions.enabledButtons
end

function Options.getInactiveWidgets()
	return Options.array.controlButtonsOptions.disabledButtons
end

function Options.updateControlButtons(arg_33_0, arg_33_1)
	Options.array.controlButtonsOptions[arg_33_0] = arg_33_1
end

function Options.resetControlButtons()
	Options.array.controlButtonsOptions = Options.getDefaultSideButtons()

	Options.saveData()
end

function Options.resetToDefault()
	Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName] = Options.getDummyProfile()
	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]

	Options.saveData()
end

function Options.getCustomHotkeys(arg_36_0, arg_36_1)
	local var_36_0 = {}

	if not Options.hotkeySets or not Options.hotkeySets[arg_36_1] or not Options.hotkeySets[arg_36_1][arg_36_0] then
		return var_36_0
	end

	local var_36_1 = Options.hotkeySets[arg_36_1][arg_36_0]

	for iter_36_0, iter_36_1 in pairs(var_36_1) do
		if iter_36_1.actionsetting and iter_36_1.actionsetting.action ~= nil then
			-- block empty
		else
			table.insert(var_36_0, iter_36_1)
		end
	end

	return var_36_0
end

function Options.createOrUpdateCustomText(arg_37_0, arg_37_1, arg_37_2, arg_37_3, arg_37_4)
	if not Options.currentHotkeySet then
		return
	end

	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_37_0 = false
	local var_37_1 = arg_37_4 and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_37_0, iter_37_1 in pairs(var_37_1) do
		if #arg_37_1 == 0 then
			break
		end

		if iter_37_1.actionsetting and not iter_37_1.actionsetting.action and iter_37_1.actionsetting.chatText and string.find(iter_37_1.actionsetting.chatText, arg_37_1) then
			iter_37_1.actionsetting.chatText = arg_37_0
			iter_37_1.actionsetting.sendAutomatically = arg_37_2
			iter_37_1.keysequence = arg_37_3
			var_37_0 = true

			break
		end
	end

	if not var_37_0 then
		var_37_1[#var_37_1 + 1] = {
			actionsetting = {
				chatText = arg_37_0,
				sendAutomatically = arg_37_2
			},
			keysequence = arg_37_3
		}
	end

	Options.saveData()

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.createOrUpdateCustomAction(arg_38_0, arg_38_1, arg_38_2, arg_38_3, arg_38_4, arg_38_5, arg_38_6)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_38_0 = false
	local var_38_1 = arg_38_6 and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_38_0, iter_38_1 in pairs(var_38_1) do
		if not iter_38_1.actionsetting or iter_38_1.actionsetting.action or not iter_38_1.actionsetting.useObject then
			-- block empty
		elseif iter_38_1.actionsetting.useObject == arg_38_0 and arg_38_2 == iter_38_1.actionsetting.useType or iter_38_1.actionsetting.useObject == arg_38_1 then
			iter_38_1.actionsetting.useObject = arg_38_0
			iter_38_1.actionsetting.useType = arg_38_2
			iter_38_1.actionsetting.upgradeTier = arg_38_3
			iter_38_1.actionsetting.useEquipSmartMode = arg_38_4
			iter_38_1.keysequence = arg_38_5
			var_38_0 = true

			break
		end
	end

	if not var_38_0 then
		var_38_1[#var_38_1 + 1] = {
			actionsetting = {
				upgradeTier = arg_38_3,
				useEquipSmartMode = arg_38_4,
				useObject = arg_38_0,
				useType = arg_38_2
			},
			keysequence = arg_38_5
		}
	end

	Options.saveData()

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.updateCustomHotkey(arg_39_0, arg_39_1, arg_39_2, arg_39_3)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_39_0 = arg_39_2 and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_39_0, iter_39_1 in pairs(var_39_0) do
		if not iter_39_1.actionsetting or iter_39_1.actionsetting.action then
			-- block empty
		else
			local var_39_1 = arg_39_3 and iter_39_1.secondarySequence or not arg_39_3 and iter_39_1.keysequence
			local var_39_2 = arg_39_3 and arg_39_0.secondary:getText() or arg_39_0.primary:getText()

			if arg_39_0.isItem then
				if iter_39_1.actionsetting.useObject == arg_39_0.item:getItemId() and iter_39_1.actionsetting.useType == arg_39_0.actionType then
					if arg_39_3 then
						iter_39_1.secondarySequence = arg_39_1

						break
					end

					iter_39_1.keysequence = arg_39_1

					break
				end
			elseif arg_39_0.isText or arg_39_0.isSpell then
				if arg_39_1 == "" and var_39_1 ~= "" and arg_39_0.words == iter_39_1.actionsetting.chatText then
					if arg_39_3 then
						iter_39_1.secondarySequence = arg_39_1

						break
					end

					iter_39_1.keysequence = arg_39_1

					break
				elseif var_39_1 and var_39_1 == var_39_2 and iter_39_1.actionsetting.chatText == arg_39_0.words and not iter_39_1.actionsetting.useType then
					if arg_39_3 then
						iter_39_1.secondarySequence = arg_39_1

						break
					end

					iter_39_1.keysequence = arg_39_1

					break
				elseif not var_39_1 and iter_39_1.actionsetting.chatText == arg_39_0.words and not iter_39_1.actionsetting.useType then
					if arg_39_3 then
						iter_39_1.secondarySequence = arg_39_1

						break
					end

					iter_39_1.keysequence = arg_39_1

					break
				end
			end
		end
	end

	Options.saveData()

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.removeCustomHotkey(arg_40_0, arg_40_1)
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	local var_40_0 = arg_40_1 and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_40_0, iter_40_1 in pairs(var_40_0) do
		if not iter_40_1.actionsetting or iter_40_1.actionsetting.action then
			-- block empty
		elseif arg_40_0.isItem then
			if iter_40_1.actionsetting.useObject == arg_40_0.item:getItemId() and iter_40_1.actionsetting.useType == arg_40_0.actionType then
				table.remove(var_40_0, iter_40_0)

				break
			end
		elseif (arg_40_0.isText or arg_40_0.isSpell) and iter_40_1.actionsetting.chatText == arg_40_0.words then
			table.remove(var_40_0, iter_40_0)

			break
		end
	end

	Options.saveData()

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.deleteCustomHotkeys()
	Options.validateHotkeySet()

	if not Options.array or not Options.array.hotkeyOptions or not Options.array.hotkeyOptions.hotkeySets then
		return
	end

	for iter_41_0, iter_41_1 in pairs(Options.currentHotkeySet.chatOn) do
		if iter_41_1.actionsetting and iter_41_1.actionsetting.action ~= nil then
			-- block empty
		else
			table.remove(Options.currentHotkeySet.chatOn, iter_41_0)
		end
	end

	for iter_41_2, iter_41_3 in pairs(Options.currentHotkeySet.chatOff) do
		if iter_41_3.actionsetting and iter_41_3.actionsetting.action ~= nil then
			-- block empty
		else
			table.remove(Options.currentHotkeySet.chatOff, iter_41_2)
		end
	end

	Options.saveData()

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.getSavedChannels()
	local var_42_0 = {}
	local var_42_1 = {}

	for iter_42_0, iter_42_1 in ipairs(Options.chatOptions.openChannels) do
		if not var_42_1[iter_42_1] then
			table.insert(var_42_0, iter_42_1)

			var_42_1[iter_42_1] = true
		end
	end

	Options.chatOptions.openChannels = var_42_0

	return var_42_0
end

function Options.addChannel(arg_43_0)
	if arg_43_0 == 0 or arg_43_0 == 100 then
		return
	end

	Options.chatOptions.openChannels[#Options.chatOptions.openChannels + 1] = arg_43_0
end

function Options.getChannelIndex(arg_44_0)
	for iter_44_0, iter_44_1 in pairs(Options.chatOptions.openChannels) do
		if iter_44_1 == arg_44_0 then
			return iter_44_0
		end
	end

	return nil
end

function Options.swapChannel(arg_45_0, arg_45_1)
	local var_45_0 = Options.chatOptions.openChannels

	var_45_0[arg_45_0], var_45_0[arg_45_1] = var_45_0[arg_45_1], var_45_0[arg_45_0]
end

function Options.setReadOnlyChannel(arg_46_0)
	Options.chatOptions.readOnlyChannel = arg_46_0
end

function Options.getReadOnlyChannel()
	return Options.chatOptions.readOnlyChannel
end

function Options.removeChannel(arg_48_0)
	for iter_48_0, iter_48_1 in pairs(Options.chatOptions.openChannels) do
		if iter_48_1 == arg_48_0 then
			table.remove(Options.chatOptions.openChannels, iter_48_0)

			break
		end
	end
end

function Options.resetChannels()
	Options.chatOptions.openChannels = {}
end

function Options.validateOpenChannels()
	local var_50_0 = {}

	for iter_50_0, iter_50_1 in pairs(Options.chatOptions.openChannels) do
		if iter_50_1 then
			var_50_0[#var_50_0 + 1] = iter_50_1
		end
	end

	Options.chatOptions.openChannels = var_50_0
end

function Options.isLootChannelOpen()
	return Options.chatOptions.lootChannelOpen
end

function Options.validateHotkeySet()
	if Options.currentHotkeySet then
		return true
	end

	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]
end

function Options.getOpenChannels()
	return Options.chatOptions.openChannels
end

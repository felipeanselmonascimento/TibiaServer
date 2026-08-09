ActionHotkey = {}
ActionHotkey.__index = ActionHotkey

local var_0_0 = 14
local var_0_1 = 20
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = 0
local var_0_5 = {}
local var_0_6 = {}
local var_0_7 = ""
local var_0_8

function ActionHotkey.createCache()
	local var_1_0 = loadedWindows.actionsHotkeys

	if not var_1_0 then
		return false
	end

	var_0_5 = {}

	local var_1_1 = var_1_0:recursiveGetChildById("chatOnCheckBox"):isChecked()
	local var_1_2 = var_1_0:recursiveGetChildById("profile"):getCurrentOption().text

	for iter_1_0 = 1, 9 do
		for iter_1_1 = 1, 50 do
			local var_1_3
			local var_1_4 = iter_1_0 < 4 and "Bottom" or iter_1_0 < 7 and "Left" or "Right"
			local var_1_5 = iter_1_0 .. "." .. iter_1_1
			local var_1_6 = var_1_4 .. " Action Bar: Action Button " .. var_1_5
			local var_1_7 = Options.getActionHotkey(var_1_5, var_1_2, var_1_1)
			local var_1_8 = Options.getSecondaryActionHotkey(var_1_5, var_1_2, var_1_1)

			var_0_5[#var_0_5 + 1] = {
				id = var_1_5,
				x = iter_1_1,
				barDesc = var_1_4,
				barN = iter_1_0,
				actionText = var_1_6,
				firstHotkey = var_1_7 and var_1_7 or "",
				secondHotkey = var_1_8 and var_1_8 or ""
			}
		end
	end

	local var_1_9 = loadedWindows.actionsHotkeys

	if not var_1_9 then
		return false
	end

	local var_1_10 = var_1_9:recursiveGetChildById("hotkeyList")

	if var_1_10:getChildCount() == 0 then
		for iter_1_2 = 1, var_0_0 do
			g_ui.createWidget("HotkeysLabel", var_1_10):setBackgroundColor(iter_1_2 % 2 == 0 and "#414141" or "#484848")
		end
	end
end

function ActionHotkey.onScrollValueChange(arg_2_0, arg_2_1, arg_2_2, arg_2_3, arg_2_4)
	local var_2_0 = math.max(var_0_2, arg_2_1)

	if var_2_0 + var_0_4 - 1 > var_0_3 then
		var_2_0 = var_0_3 - var_0_4 + 1
	end

	for iter_2_0, iter_2_1 in pairs(arg_2_3:getChildren()) do
		local var_2_1 = arg_2_1 > 0 and var_2_0 + iter_2_0 - 1 or var_2_0 + iter_2_0
		local var_2_2 = arg_2_4 and var_0_6[var_2_1] or var_0_5[var_2_1]

		if not var_2_2 then
			-- block empty
		else
			g_keyboard.setComboLabel(iter_2_1.firstKey, var_2_2.firstHotkey)
			g_keyboard.setComboLabel(iter_2_1.secondKey, var_2_2.secondHotkey)
			iter_2_1:setId(var_2_1)
			iter_2_1:setBackgroundColor(var_2_1 % 2 == 0 and "#414141" or "#484848")
			iter_2_1.firstKey.actionEdit:setVisible(false)
			iter_2_1.secondKey.actionEdit:setVisible(false)

			iter_2_1.id = var_2_2.id

			if var_0_7 == iter_2_1:getId() then
				var_0_8 = iter_2_1
				var_0_8.lastColor = iter_2_1:getBackgroundColor()

				iter_2_1:setBackgroundColor("#585858")
				iter_2_1.firstKey.actionEdit:setVisible(true)
				iter_2_1.secondKey.actionEdit:setVisible(true)
				arg_2_3:focusChild(nil)
			end

			local var_2_3 = {}

			setStringColor(var_2_3, var_2_2.barDesc .. " Action Bar:", "#f7f7f7")
			setStringColor(var_2_3, " Action Button " .. var_2_2.barN .. "." .. (var_2_2.x < 10 and "0" .. var_2_2.x or var_2_2.x), "$var-text-cip-color")
			iter_2_1.action:setColoredText(var_2_3)
		end
	end
end

function ActionHotkey.onSearch(arg_3_0)
	if string.empty(arg_3_0:getText()) then
		ActionHotkey.configureActionBarHotkeys()

		return true
	end

	var_0_6 = {}

	for iter_3_0, iter_3_1 in pairs(var_0_5) do
		if matchText(arg_3_0:getText():lower(), iter_3_1.actionText:lower()) or matchText(arg_3_0:getText():lower(), iter_3_1.firstHotkey:lower()) then
			var_0_6[#var_0_6 + 1] = iter_3_1
		end
	end

	local var_3_0 = loadedWindows.actionsHotkeys

	if not var_3_0 then
		return false
	end

	local var_3_1 = var_3_0:recursiveGetChildById("hotkeyList")

	for iter_3_2, iter_3_3 in pairs(var_3_1:getChildren()) do
		local var_3_2 = var_0_6[iter_3_2]

		if not var_3_2 then
			iter_3_3:setVisible(false)
		else
			iter_3_3:setVisible(true)
			g_keyboard.setComboLabel(iter_3_3.firstKey, var_3_2.firstHotkey)
			g_keyboard.setComboLabel(iter_3_3.secondKey, var_3_2.secondHotkey)
			iter_3_3:setId(iter_3_2)
			iter_3_3:setBackgroundColor(iter_3_2 % 2 == 0 and "#414141" or "#484848")
			iter_3_3.firstKey.actionEdit:setVisible(false)
			iter_3_3.secondKey.actionEdit:setVisible(false)

			if var_0_7 == iter_3_3:getId() then
				var_0_8 = iter_3_3
				var_0_8.lastColor = iter_3_3:getBackgroundColor()

				iter_3_3:setBackgroundColor("#585858")
				iter_3_3.firstKey.actionEdit:setVisible(true)
				iter_3_3.secondKey.actionEdit:setVisible(true)
				var_3_1:focusChild(nil)
			end

			local var_3_3 = {}

			setStringColor(var_3_3, var_3_2.barDesc .. " Action Bar:", "#f7f7f7")
			setStringColor(var_3_3, " Action Button " .. var_3_2.barN .. "." .. (var_3_2.x < 10 and "0" .. var_3_2.x or var_3_2.x), "$var-text-cip-color")
			iter_3_3.action:setColoredText(var_3_3)
		end
	end

	var_0_4 = math.floor(var_3_1:getHeight() / var_0_1)
	var_0_3 = #var_0_6
	var_0_2 = var_0_3 > 0 and 1 or 0

	local var_3_4 = var_3_0:recursiveGetChildById("hotkeyListScrollBar")

	var_3_4:setMinimum(var_0_2)
	var_3_4:setMaximum(math.max(0, var_0_3 - var_0_0 + 1))
	var_3_4:setValue(var_0_2)

	function var_3_4.onValueChange(arg_4_0, arg_4_1, arg_4_2)
		ActionHotkey.onScrollValueChange(arg_4_0, arg_4_1, arg_4_2, var_3_1, true)
	end

	if var_0_8 then
		var_0_8.firstKey.actionEdit:setVisible(false)
		var_0_8.secondKey.actionEdit:setVisible(false)
		var_0_8:setBackgroundColor(var_0_8.lastColor)

		var_0_7 = ""
		var_0_8 = nil
	end
end

function ActionHotkey.onHKFocusChange(arg_5_0)
	if not arg_5_0 or not arg_5_0:isFocused() or not g_game.isOnline() then
		return
	end

	if var_0_8 then
		var_0_8.firstKey.actionEdit:setVisible(false)
		var_0_8.secondKey.actionEdit:setVisible(false)
		var_0_8:setBackgroundColor(var_0_8.lastColor)
	end

	var_0_7 = arg_5_0:getId()
	var_0_8 = arg_5_0
	var_0_8.lastColor = arg_5_0:getBackgroundColor()

	var_0_8:setBackgroundColor("#585858")
	var_0_8.firstKey.actionEdit:setVisible(true)
	var_0_8.secondKey.actionEdit:setVisible(true)
end

function ActionHotkey.configureActionBarHotkeys()
	ActionHotkey.createCache()

	local var_6_0 = loadedWindows.actionsHotkeys

	if not var_6_0 then
		return false
	end

	local var_6_1 = var_6_0:recursiveGetChildById("hotkeyList")

	var_6_1:focusChild(nil)

	function var_6_1.onChildFocusChange(arg_7_0, arg_7_1, arg_7_2)
		ActionHotkey.onHKFocusChange(arg_7_1, arg_7_2)
	end

	for iter_6_0, iter_6_1 in pairs(var_6_1:getChildren()) do
		local var_6_2 = var_0_5[iter_6_0]

		g_keyboard.setComboLabel(iter_6_1.firstKey, var_6_2.firstHotkey)
		g_keyboard.setComboLabel(iter_6_1.secondKey, var_6_2.secondHotkey)
		iter_6_1:setVisible(true)
		iter_6_1:setId(iter_6_0)

		local var_6_3 = var_6_2.barN .. "." .. (var_6_2.x < 10 and "0" .. var_6_2.x or var_6_2.x)
		local var_6_4 = {}

		setStringColor(var_6_4, var_6_2.barDesc .. " Action Bar:", "#f7f7f7")
		setStringColor(var_6_4, " Action Button " .. var_6_3, "$var-text-cip-color")
		iter_6_1.action:setColoredText(var_6_4)

		function iter_6_1.firstKey.actionEdit.onClick()
			if not var_0_8 or not var_0_8.id then
				return true
			end

			if hotkeyAssignWindow then
				hotkeyAssignWindow:destroy()
			end

			optionsWindow:hide()
			g_client.setInputLockWidget(nil)

			local var_8_0 = g_ui.createWidget("ActionAssignWindow", rootWidget)

			var_8_0:setText("Edit Hotkey for: \"" .. iter_6_1.action:getText() .. "\"")
			var_8_0:grabKeyboard()
			g_keyboard.setComboLabel(var_8_0.display, g_keyboard.parseDisplayCombo(iter_6_1.firstKey:getText()))

			function var_8_0.onKeyDown(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
				local var_9_0 = determineKeyComboDesc(arg_9_1, arg_9_2, arg_9_3)
				local var_9_1 = {
					"Shift",
					"Ctrl",
					"Alt"
				}

				if table.contains(var_9_1, var_9_0) then
					g_keyboard.setComboLabel(arg_9_0.display, "")
					arg_9_0.warning:setVisible(false)
					arg_9_0.buttonOk:setEnabled(true)

					return true
				end

				local var_9_2 = var_9_0 == "HalfQuote" and "'" or var_9_0

				g_keyboard.setComboLabel(arg_9_0.display, var_9_2)

				arg_9_0.display.combo = var_9_0

				arg_9_0.warning:setVisible(false)
				arg_9_0.buttonOk:setEnabled(true)

				if KeyBinds:hotkeyIsUsed(var_9_0) or modules.game_actionbar.isHotkeyUsed(var_9_0) then
					arg_9_0.warning:setVisible(true)
					arg_9_0.warning:setText("This hotkey is already in use and will be overwritten.")
				end

				if table.contains(blockedKeys, var_9_0) then
					arg_9_0.warning:setVisible(true)
					arg_9_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
					arg_9_0.buttonOk:setEnabled(false)
				end

				return true
			end

			local var_8_1 = var_6_0:recursiveGetChildById("chatOnCheckBox"):isChecked()

			var_8_0.chatMode:setText(var_8_1 and "Mode: \"Chat On\"" or "Mode: \"Chat Off\"")
			var_8_0:insertLuaCall("onDestroy")

			function var_8_0.onDestroy(arg_10_0)
				if arg_10_0 == hotkeyAssignWindow then
					hotkeyAssignWindow = nil
				end
			end

			function var_8_0.buttonOk.onClick()
				if not var_0_8 or not var_0_8.id then
					return true
				end

				local var_11_0 = var_8_0.display.combo

				if var_11_0 and #var_11_0 == 0 then
					Options.removeHotkey(var_0_8.id)
					g_keyboard.unbindKeyPress(var_11_0, nil, m_interface.getRootPanel())
					g_keyboard.setComboLabel(iter_6_1.firstKey, "")
					var_8_0:destroy()
					optionsWindow:show(true)
					g_client.setInputLockWidget(optionsWindow)

					return true
				end

				removeGeneralUsedHotkey(var_11_0, iter_6_1, var_8_1)
				ActionHotkey.removeUsedHotkey(var_11_0, iter_6_1, var_8_1)
				KeyBinds:removeHotkey(var_11_0)
				modules.game_actionbar.removeHotkey(var_11_0)
				CustomHotkeys.checkAndRemoveUsedHotkey(var_11_0, var_8_1)
				g_keyboard.setComboLabel(iter_6_1.firstKey, g_keyboard.parseDisplayCombo(var_8_0.display:getText()))
				Options.updateActionMenuHotkey(var_8_1, "TriggerActionButton_" .. var_0_8.id, var_11_0)
				var_8_0:destroy()
				optionsWindow:show(true)
				g_client.setInputLockWidget(optionsWindow)
				ActionHotkey.createCache()
			end

			function var_8_0.buttonClear.onClick()
				if not var_0_8 or not var_0_8.id then
					return true
				end

				ActionHotkey.removeUsedHotkey(g_keyboard.parseDisplayCombo(var_0_8.firstKey:getText()), nil, var_8_1)
				var_8_0:destroy()
				optionsWindow:show(true)
				g_client.setInputLockWidget(optionsWindow)
			end

			hotkeyAssignWindow = var_8_0
		end

		function iter_6_1.secondKey.actionEdit.onClick()
			if not var_0_8 or not var_0_8.id then
				return true
			end

			if hotkeyAssignWindow then
				hotkeyAssignWindow:destroy()
			end

			optionsWindow:hide()
			g_client.setInputLockWidget(nil)

			local var_13_0 = g_ui.createWidget("ActionAssignWindow", rootWidget)

			var_13_0:setText("Edit Hotkey for: \"" .. iter_6_1.action:getText() .. "\"")
			var_13_0:grabKeyboard()
			g_keyboard.setComboLabel(var_13_0.display, var_6_2.secondHotkey)

			function var_13_0.onKeyDown(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
				local var_14_0 = determineKeyComboDesc(arg_14_1, arg_14_2, arg_14_3)
				local var_14_1 = {
					"Shift",
					"Ctrl",
					"Alt"
				}

				if table.contains(var_14_1, var_14_0) then
					g_keyboard.setComboLabel(arg_14_0.display, "")
					arg_14_0.warning:setVisible(false)
					arg_14_0.buttonOk:setEnabled(true)

					return true
				end

				local var_14_2 = var_14_0 == "HalfQuote" and "'" or var_14_0

				g_keyboard.setComboLabel(arg_14_0.display, var_14_2)

				arg_14_0.display.combo = var_14_0

				arg_14_0.warning:setVisible(false)
				arg_14_0.buttonOk:setEnabled(true)

				if KeyBinds:hotkeyIsUsed(var_14_0) or modules.game_actionbar.isHotkeyUsed(var_14_0) then
					arg_14_0.warning:setVisible(true)
					arg_14_0.warning:setText("This hotkey is already in use and will be overwritten.")
				end

				if table.contains(blockedKeys, var_14_0) then
					arg_14_0.warning:setVisible(true)
					arg_14_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
					arg_14_0.buttonOk:setEnabled(false)
				end

				if var_14_0 == var_6_2.firstHotkey then
					arg_14_0.warning:setVisible(true)
					arg_14_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
					arg_14_0.buttonOk:setEnabled(false)
				end

				return true
			end

			local var_13_1 = var_6_0:recursiveGetChildById("chatOnCheckBox"):isChecked()

			var_13_0.chatMode:setText(var_13_1 and "Mode: \"Chat On\"" or "Mode: \"Chat Off\"")
			var_13_0:insertLuaCall("onDestroy")

			function var_13_0.onDestroy(arg_15_0)
				if arg_15_0 == hotkeyAssignWindow then
					hotkeyAssignWindow = nil
				end
			end

			function var_13_0.buttonOk.onClick()
				if not var_0_8 or not var_0_8.id then
					return true
				end

				local var_16_0 = var_13_0.display.combo

				if var_16_0 and #var_16_0 == 0 then
					Options.removeSecondHotkey(var_0_8.id)
					g_keyboard.unbindKeyPress(var_16_0, nil, m_interface.getRootPanel())
					g_keyboard.setComboLabel(iter_6_1.secondKey, "")
					var_13_0:destroy()
					optionsWindow:show(true)
					g_client.setInputLockWidget(optionsWindow)

					return true
				end

				removeGeneralUsedHotkey(var_16_0, iter_6_1, var_13_1)
				ActionHotkey.removeUsedHotkey(var_16_0, iter_6_1, var_13_1)
				KeyBinds:removeHotkey(var_16_0)
				CustomHotkeys.checkAndRemoveUsedHotkey(var_16_0, var_13_1, true)
				g_keyboard.setComboLabel(iter_6_1.secondKey, g_keyboard.parseDisplayCombo(var_13_0.display:getText()))
				Options.updateActionMenuHotkey(var_13_1, "TriggerActionButton_" .. var_0_8.id, var_16_0, true)
				var_13_0:destroy()
				optionsWindow:show(true)
				g_client.setInputLockWidget(optionsWindow)
				ActionHotkey.createCache()
			end

			function var_13_0.buttonClear.onClick()
				if not var_0_8 or not var_0_8.id then
					return true
				end

				Options.removeSecondHotkey(var_0_8.id)

				local var_17_0 = g_keyboard.parseDisplayCombo(var_0_8.secondKey:getText())

				g_keyboard.setComboLabel(iter_6_1.secondKey, "")
				g_keyboard.unbindKeyPress(var_17_0, nil, m_interface.getRootPanel())
				g_keyboard.unbindKeyDown(var_17_0, nil, m_interface.getRootPanel())
				var_13_0:destroy()
				optionsWindow:show(true)
				g_client.setInputLockWidget(optionsWindow)
			end

			hotkeyAssignWindow = var_13_0
		end
	end

	var_0_4 = math.floor(var_6_1:getHeight() / var_0_1)
	var_0_3 = #var_0_5
	var_0_2 = var_0_3 > 0 and 1 or 0

	local var_6_5 = var_6_0:recursiveGetChildById("hotkeyListScrollBar")

	var_6_5:setMinimum(var_0_2)
	var_6_5:setMaximum(math.max(0, var_0_3 - var_0_0 + 1))
	var_6_5:setValue(var_0_2)

	function var_6_5.onValueChange(arg_18_0, arg_18_1, arg_18_2)
		ActionHotkey.onScrollValueChange(arg_18_0, arg_18_1, arg_18_2, var_6_1, false)
	end

	if var_0_8 then
		var_0_8.firstKey.actionEdit:setVisible(false)
		var_0_8.secondKey.actionEdit:setVisible(false)
		var_0_8:setBackgroundColor(var_0_8.lastColor)

		var_0_7 = ""
		var_0_8 = nil
	end
end

function ActionHotkey.checkAndRemoveSecondary(arg_19_0)
	for iter_19_0, iter_19_1 in pairs(var_0_5) do
		if iter_19_1.secondHotkey:lower() == arg_19_0:lower() then
			g_keyboard.unbindKeyPress(iter_19_1.secondHotkey, nil, m_interface.getRootPanel())
			g_keyboard.unbindKeyDown(iter_19_1.secondHotkey, nil, m_interface.getRootPanel())
			Options.updateActionMenuHotkey(chatOn, "TriggerActionButton_" .. iter_19_1.id, "", true)

			break
		end
	end
end

function ActionHotkey.removeUsedHotkey(arg_20_0, arg_20_1, arg_20_2)
	local var_20_0 = loadedWindows.actionsHotkeys:recursiveGetChildById("hotkeyList")

	for iter_20_0, iter_20_1 in pairs(var_20_0:getChildren()) do
		if iter_20_1 == arg_20_1 then
			-- block empty
		else
			local var_20_1 = arg_20_0 == g_keyboard.parseDisplayCombo(iter_20_1.firstKey:getText())
			local var_20_2 = arg_20_0 == g_keyboard.parseDisplayCombo(iter_20_1.secondKey:getText())

			if var_20_1 or var_20_2 then
				local var_20_3 = KeyBind:getKeyBindByHotkey(arg_20_0)

				iter_20_1[var_20_1 and "firstKey" or "secondKey"]:setText("")

				if var_20_3 then
					var_20_3[var_20_1 and "setFirstKey" or "setSecondKey"]("")
					Options.removeActionHotkey(arg_20_2 and "chatOn" or "chatOff", var_20_3.jsonName, var_20_2)
				end
			end
		end
	end

	for iter_20_2, iter_20_3 in pairs(var_0_5) do
		if iter_20_3.firstHotkey == arg_20_0 or iter_20_3.secondHotkey == arg_20_0 then
			Options.removeHotkey(iter_20_3.id)
		end

		if iter_20_3.secondHotkey == arg_20_0 then
			Options.removeSecondHotkey(iter_20_3.id)
		end
	end
end
